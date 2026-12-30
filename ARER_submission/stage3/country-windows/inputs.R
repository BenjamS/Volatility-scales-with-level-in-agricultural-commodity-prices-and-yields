suppressPackageStartupMessages(library(data.table))
setDTthreads(2L)
focus <- c(15L,27L,116L)
years <- 1961:2024
read_fao <- function(src) {
  d <- fread(file.path("Data",paste0(src,"_E_All_Data.csv")),encoding="UTF-8",check.names=TRUE)
  d[Area.Code<5000 & Area.Code!=351 & startsWith(Item.Code..CPC.,"'01")]
}
q <- read_fao("Production_Crops_Livestock")
v <- read_fao("Value_of_Production")
meta <- q[Element.Code==5312,.(country_id=Area.Code,country=Area,crop_id=Item.Code,crop=Item)]
id <- with(meta,paste(country_id,crop_id))
stopifnot(!anyDuplicated(id))
get_data <- function(df,code,unit,flags=FALSE) {
  d <- df[Element.Code==code]
  key <- d[,paste(Area.Code,Item.Code)]
  ix <- match(id,key)
  ii <- which(!is.na(ix))
  stopifnot(!anyDuplicated(key),length(ii)>0,all(d$Unit==unit),
            all(d$Area[ix[ii]]==meta$country[ii]), all(d$Item[ix[ii]]==meta$crop[ii]))
  cols <- paste0("Y",years,if(flags) "F" else "")
  as.matrix(d[,..cols])[ix,,drop=FALSE]
}
A <- get_data(q,5312,"ha")
Y <- get_data(q,5412,"kg/ha")
FY <- get_data(q,5412,"kg/ha",TRUE)
Q <- get_data(q,5510,"t")
V <- get_data(v,57,"1000 USD")
FV <- get_data(v,57,"1000 USD",TRUE)
stopifnot(!any(V[,years<1991]>0,na.rm=TRUE),all(FV[V>0&is.finite(V)]=="E"),
          all(Y[is.finite(Y)]>=0),all(abs(Y*10-round(Y*10))<1e-7,na.rm=TRUE))
muv <- readxl::read_xlsx("Data/CMO-Historical-Data-Annual.xlsx",
                         sheet="Annual Indices (Real)",col_names=FALSE,.name_repair="minimal")
index <- as.numeric(muv[[18]][match(years,muv[[1]])])
stopifnot(all(is.finite(index)),grepl("MUV",muv[[18]][6]))
P <- V/Q
P[!is.finite(P) | V<=0 | Q<=0] <- NA_real_
P <- sweep(P,2,mean(index[years %in% 2014:2016])/index,"*")
rm(q,v,V,FV,Q)
# Keep every area eligible in principle. A country with less than 10,000 ha in
# every single year cannot pass the area screen in any window.
possible <- which(rowSums(A>=10000,na.rm=TRUE)>0)
meta <- meta[possible]
A <- A[possible,]
Y <- Y[possible,]
FY <- FY[possible,]
P <- P[possible,]
hg <- round(10*Y)
rounded <- hg%%1000==0
changes <- function(z) z[,-1,drop=FALSE]-z[,-ncol(z),drop=FALSE]
repeats <- changes(hg)==0
Y <- Y/1000
sdrows <- function(z) sqrt(rowSums((z-rowMeans(z))^2)/(ncol(z)-1))
# Store moments for both measures of dispersion plus a linear detrending check.
moments <- function(kind,start,end,full=FALSE) {
  t <- which(years>=start & years<=end)
  n <- length(t)
  raw <- if(kind=="yield") Y else P
  a <- rowMeans(A[,t,drop=FALSE])
  m <- rowMeans(raw[,t,drop=FALSE])
  ok <- is.finite(a) & a>=10000 & is.finite(m) & m>0
  j <- if(full) seq_along(a) else which(ok)
  r <- u <- rep(0L,length(j))
  if(kind=="yield") {
    r <- rowSums(rounded[j,t,drop=FALSE])
    u <- rowSums(repeats[j,t[-n],drop=FALSE])
  }
  z <- raw[j,t,drop=FALSE]
  y <- z-m[j]
  time <- t-mean(t)
  slope <- rowSums(sweep(y,2,time,"*"))/sum(time^2)
  resid <- y-tcrossprod(slope,time)
  lev <- sdrows(z)
  lin <- sdrows(resid)
  diff <- sdrows(changes(z))
  d <- data.table(idx=j, crop_id=meta$crop_id[j],mean=m[j],area=a[j],
      rounded=r,equal_pairs=u,base=ok[j] & lev>0,levels=lev,changes=diff,linear=lin)
  if(full) {
    d[, `:=`(observations=rowSums(is.finite(z)),area_years=rowSums(is.finite(A[,t,drop=FALSE])),
            zeros=rowSums(z==0,na.rm=TRUE),official_yields=if(kind=="yield")
            rowSums(FY[,t,drop=FALSE]=="A",na.rm=TRUE) else NA_integer_)]
  }
  d
}
screen <- function(d,n,rule) {
  lim <- switch(rule,scaled=n/5,strict=2,area_only=Inf)
  d$base & d$rounded<lim & d$equal_pairs<lim
}
# Compute separate, unweighted, intercept-included regressions simultaneously.
# Work on log10 SD, then multiply the slope, its SE and intercept by 2 for variance.
fit <- function(d,kind,first,last,rule="scaled",measures=if(kind=="yield")
           c("levels","changes","linear") else c("levels","changes")) {
  if(!nrow(d)) return(NULL)
  z <- as.matrix(d[,..measures])
  # A perfectly linear series can have zero SD in changes or residuals.
  # Drop that observation only for the affected measure, then retest N >= 20.
  if(any(z<=1e-13*d$mean)) {
    return(rbindlist(lapply(measures,function(nm) {
      valid <- d[[nm]]>1e-13*d$mean
      fit(d[valid],kind,first,last,rule,nm)
    })))
  }
  g <- d$crop_id
  ids <- sort(unique(g))
  ix <- match(g,ids)
  n <- tabulate(ix,nbins=length(ids))
  total <- function(z) rowsum(z,ix,reorder=TRUE)
  x <- log10(d$mean)
  xbar <- drop(total(x))/n
  dx <- x-xbar[ix]
  sxx <- drop(total(dx^2))
  h <- 1/n[ix]+dx^2/sxx[ix]
  y <- log10(z)
  ybar <- total(y)/n
  dy <- y-ybar[ix,,drop=FALSE]
  a <- total(dx*dy)/sxx
  e <- dy-dx*a[ix,,drop=FALSE]
  ssr <- total(e^2)
  se <- sqrt(total((dx*e/(1-h))^2))/sxx
  half <- qt(.975,pmax(n-2,1))*se
  r2 <- 1-ssr/total(dy^2)
  m <- length(measures)
  res <- data.table(variable=kind,start=first,end=last,years=last-first+1L,rule=rule,
        crop_id=rep(ids,m),measure=rep(measures,each=length(ids)),N=rep(n,m),
        a=c(a),lower=c(a-half),upper=c(a+half),R2=c(r2),b=c(2*a),
        b_lower=c(2*(a-half)),b_upper=c(2*(a+half)),b_se_hc3=c(2*se),
        b_se_ols=c(2*sqrt(ssr/(pmax(n-2,1)*sxx))),intercept_b=c(2*(ybar-a*xbar)))
  res <- res[N>=20 & is.finite(a) & is.finite(lower)]
  res[,adj_R2:=1-(1-R2)*(N-1)/(N-2)]
  res
}
