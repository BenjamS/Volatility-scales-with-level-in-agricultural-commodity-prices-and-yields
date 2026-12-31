# ARER numerical demo. Run from the project root with Rscript --vanilla ARER_submission/demo.R Data
# Also accepts the v1.3 data directory after unpacking production and value
# of production. CPI-U checks use historical-cpi-u-202512.xlsx.
# No files are written or downloaded.
# Requires data.table, readxl and sandwich. See replication-check.md for scope.
suppressPackageStartupMessages(library(data.table))
setDTthreads(min(3L,getDTthreads()))
args <- commandArgs(TRUE)
if(length(args)!=1L) stop("Provide one directory containing the input files.")
input <- function(name) file.path(args[1], name)
years <- 1961:2024
later <- 1991:2024
book <- input("CMO-Historical-Data-Annual.xlsx")
if(!file.exists(book)) stop("Missing World Bank annual workbook: ",book)
muv <- readxl::read_xlsx(book, sheet="Annual Indices (Real)", col_names=FALSE, .name_repair="unique_quiet")
stopifnot(grepl('MUV', muv[[18]][6]))
index <- as.numeric(muv[[18]][match(years,muv[[1]])])
stopifnot(all(is.finite(index) & index>0))
deflator <- mean(index[years %in% 2014:2016])/index
trade <- input("Trade_CropsLivestock_E_All_Data.csv")
if(!file.exists(trade)) trade <- input("Trade_World_exports.csv")
if(!file.exists(trade)) trade <- input("Trade_CropsLivestock_E_All_Data_exportOnly.csv")
message("Export input: ",basename(trade))
# Read the World rows of the full or export-only file, which differ in header syntax.
world <- function(path) {
  con <- file(path,"r")
  on.exit(close(con))
  rows <- readLines(con,1)
  repeat {
    b <- readLines(con,10000,warn=FALSE)
    if(!length(b)) break
    rows <- c(rows,grep('^"?5000"?,',b,value=TRUE,useBytes=TRUE))
  }
  as.data.table(read.csv(text=rows))
}
tr <- world(trade)
q <- fread(input("Production_Crops_Livestock_E_All_Data.csv"), check.names=TRUE)
v <- fread(input("Value_of_Production_E_All_Data.csv"), check.names=TRUE)
# Rows are calendar years, columns are items for World fits and areas for national fits.
series <- function(d,code,unit,period=years,crop=NULL,pattern="^[0-9]") {
  a <- d[Element.Code==code]
  if(is.null(crop)){
    a <- a[Area.Code==5000 & grepl(pattern,sub("^'","",Item.Code..CPC.))]
    ids <- a$Item.Code
  } else {
    a <- a[Area.Code<5000 & Area.Code!=351 & Item.Code==crop]
    ids <- a$Area.Code
  }
  stopifnot(nrow(a)>0,!anyDuplicated(ids),all(a$Unit==unit))
  z <- t(as.matrix(a[,paste0("Y",period),with=FALSE]))
  colnames(z) <- ids
  ok <- is.finite(z) & z>0
  if(!is.null(crop) && code %in% c(5312,5412)) ok <- is.finite(z) & z>=0
  z[,colSums(ok)==length(period),drop=FALSE]
}
common <- function(...) Reduce(intersect,lapply(list(...),colnames))
fit <- function(panel,z,mode="changes",group=NULL) {
  x <- log(colMeans(z))
  y <- switch(mode, changes=diff(z),levels=z,dispersion=log(z))
  if(mode=="dispersion") x <- colMeans(log(z))
  regress(panel,x,sd_cols(y),group)
}
sd_cols <- function(z) apply(z,2,sd,na.rm=TRUE)
regress <- function(panel,x,d,group=NULL) {
  stopifnot(all(d>0),length(x)>=20)
  model <- lm(log(d)~x)
  if(is.null(group)){
    covar <- sandwich::vcovHC(model,type="HC3")
    df <- df.residual(model)
  } else {
    stopifnot(length(group)==length(x),!anyNA(group))
    covar <- sandwich::vcovCL(model,cluster=group,type="HC1",cadjust=TRUE)
    df <- length(unique(group))-1
  }
  slope <- unname(coef(model)[2])
  half <- qt(.975,df)*sqrt(covar[2,2])
  data.frame(panel,N=nobs(model),slope,lower=slope-half,upper=slope+half,
             R2=summary(model)$r.squared,adj_R2=summary(model)$adj.r.squared)
}
quantity <- series(tr,5910,"t")
value <- series(tr,5922,"1000 USD")
ids <- common(quantity,value)
exports <- value[,ids]/quantity[,ids]*deflator
key <- tr[Element.Code==5910]
prefix <- substr(sub("^'","",key$Item.Code..CPC.[match(ids,key$Item.Code)]),1,3)
stopifnot(ncol(exports)==304,length(unique(prefix))==41)
production <- series(q,5510,"t",later,pattern="^01")
area <- series(q,5312,"ha",later,pattern="^01")
gross <- series(v,57,"1000 USD",later,pattern="^01")
ids <- common(production,area,gross)
real <- gross[,ids]*deflator[years %in% later]
kg <- real/production[,ids]
ha <- 1000*real/area[,ids]
yields <- series(q,5412,"kg/ha")/1000
stopifnot(ncol(kg)==151,ncol(yields)==151)
results <- rbind(fit("1A exports",exports,group=prefix),fit("1B producer prices",kg),
                 fit("1C value/ha",ha),fit("2A yields",yields),
                 fit("3A exports",exports,"dispersion",prefix),
                 fit("3B value/ha",ha,"dispersion"),fit("3C producer prices",kg,"dispersion"),
                 fit("3D yields",yields,"dispersion"))
# No World diamonds in these fits. Each crop has its own sample in each period.
crops <- c(Wheat=15,Rice=27,Potatoes=116,Maize=56,Cassava=125,"Dry beans"=176)
for(name in names(crops)){
  id <- crops[[name]]
  prod <- series(q,5510,"t",later,id)
  val <- series(v,57,"1000 USD",later,id)
  a <- series(q,5312,"ha",later,id)
  ids <- common(prod,val,a)
  ids <- ids[colMeans(a[,ids,drop=FALSE])>=10000]
  p <- val[,ids]/prod[,ids]*deflator[years %in% later]
  p <- p[,sd_cols(p)>0]
  a <- series(q,5312,"ha",2004:2013,id)
  y <- series(q,5412,"kg/ha",2004:2013,id)
  ids <- common(a,y)
  hg <- round(10*y[,ids])
  keep <- colMeans(y[,ids])>0 & colMeans(a[,ids])>=10000 & colSums(hg%%1000==0)<2 & colSums(diff(hg)==0)<2
  results <- rbind(results,fit(paste("1D",name),p),
                   fit(paste("2C",name),y[,ids[keep]]/1000,"levels"))
}
show_fits <- function(title,tab) {
  old <- options(width=120,scipen=5)
  on.exit(options(old))
  cat("\n",title,"\n",sep="")
  print(tab,digits=6,row.names=FALSE,right=FALSE)
}
show_fits("Figures 1, 2A, 2C and 3",results)
# Figure 2B uses all consecutive windows and the fixed 151-crop World sample.
windows <- do.call(rbind,lapply(c(10,15,20,32,64),function(k) {
  slopes <- vapply(seq_len(nrow(yields)-k+1),function(i){
    y <- yields[i:(i+k-1),]
    x <- log(colMeans(y))
    slope <- function(z) unname(coef(lm(log(apply(z,2,sd))~x))[2])
    c(levels=slope(y),changes=slope(diff(y)))
  },numeric(2))
  data.frame(years=k,measure=rownames(slopes),windows=ncol(slopes),minimum=apply(slopes,1,min),
             median=apply(slopes,1,median),maximum=apply(slopes,1,max))
}))
show_fits("Figure 2B",windows)

# Recompute both axes when observations are omitted. NA prevents
# first differences from bridging any gaps in the official-only series.
flags <- function(d,code,z) {
  rows <- d[Area.Code==5000 & Element.Code==code]
  i <- match(colnames(z), rows$Item.Code)
  stopifnot(!anyNA(i))
  t(as.matrix(rows[i,paste0("Y",years,"F"),with=FALSE]))=="A"
}
official <- function(label,z,good,min_pairs,group=NULL) {
  z[!good | is.na(good)] <- NA_real_
  keep <- colSums(is.finite(diff(z)))>=min_pairs
  z <- z[,keep]
  regress(label,log(colMeans(z,na.rm=TRUE)),sd_cols(diff(z)),group[keep])
}
cpi_name <- "historical-cpi-u-202512.xlsx"
paths <- c(input(cpi_name), input(file.path("Other stuff",cpi_name)))
cpi_deflator <- NULL
if(any(file.exists(paths))) {
  cpi <- readxl::read_xlsx(paths[file.exists(paths)][1],sheet="Index Averages",
                           col_names=FALSE,.name_repair="minimal")
  ci <- as.numeric(cpi[[5]][match(years,cpi[[2]])])
  stopifnot(all(is.finite(ci) & ci>0))
  cpi_deflator <- mean(ci[years %in% 2014:2016])/ci
} else warning("Skipping CPI-U checks. Missing ",cpi_name,immediate.=TRUE)
good <- flags(tr,5910,exports) & flags(tr,5922,exports)
# Table 1A. Each column uses its own Figure 1 sample. Keep that sample
# fixed in the shorter window. All models use the log mean LEVEL on x.
price_checks <- function(z,yr,group=NULL,short=FALSE) {
  stopifnot(nrow(z)==length(yr),all(is.finite(z)),all(z>0))
  where <- match(yr,years)
  check <- fit("SD",z,group=group)
  if(short) check <- rbind(check,fit("2005-2024",z[yr>=2005,,drop=FALSE],group=group))
  if(!is.null(cpi_deflator)){
    alt <- z * (cpi_deflator[where]/deflator[where])
    check <- rbind(check,fit("CPI-U",alt,group=group))
  }
  x <- log(colMeans(z))
  rbind(check,regress("MAD",x,apply(diff(z),2,mad),group),
        regress("Log changes",x,sd_cols(diff(log(z))),group))
}
price_world <- rbind(
  data.frame(measure="Export",price_checks(exports,years,prefix,TRUE)),
  data.frame(measure="Producer",price_checks(kg,later,short=TRUE)),
  data.frame(measure="Per ha",price_checks(ha,later,short=TRUE)))
show_fits("Table 1A",price_world)
# Only exports have official observations for both numerator and denominator.
show_fits("Official export values and quantities",official("Official only",exports,good,2,prefix))

# Table 2A. Use the mean yield level for the horizontal axis in each trend check.
trend <- function(k) lm.fit(cbind(1,poly(years,k)),yields)$residuals
smooth <- apply(yields,2,function(y) residuals(loess(y~years,degree=1,span=.35)))
trend_R2 <- 1-(sd_cols(trend(1))/sd_cols(yields))^2
short <- yields[years %in% 2004:2013,]
resid_row <- function(label,r) regress(label,log(colMeans(yields)),sd_cols(r))
world_yield <- rbind(results[4,],fit("Levels",yields,"levels"),
  resid_row("Linear",trend(1)),resid_row("Quadratic",trend(2)),resid_row("LOESS",smooth),
  official("Official only",yields,flags(q,5412,yields),10),
  fit("Exclude strong trends",yields[,trend_R2<.95]),
  fit("Levels 2004-13",short,"levels"),fit("Changes 2004-13",short))

# Tables 1B and 2B. Match by country and crop. Exclude the China
# aggregate (351) to avoid counting its component areas twice.
national <- q[Area.Code<5000 & Area.Code!=351 & startsWith(Item.Code..CPC.,"'01")]
areas <- national[Element.Code==5312]
output <- national[Element.Code==5412]
keys <- function(d) paste(d$Area.Code,d$Item.Code)
stopifnot(!anyDuplicated(keys(areas)),!anyDuplicated(keys(output)))
ix <- match(keys(areas),keys(output))
columns <- paste0("Y",years)
A <- t(as.matrix(areas[,..columns]))
Y <- t(as.matrix(output[ix,..columns]))

# Table 1B. Repeat the price checks within each eligible crop. Reapply
# the completeness and mean area screens separately in each time window.
aligned <- function(d,code,unit) {
  rows <- d[Element.Code==code]
  stopifnot(!anyDuplicated(keys(rows)),all(rows$Unit==unit))
  t(as.matrix(rows[match(keys(areas),keys(rows)),..columns]))
}
Q <- aligned(national,5510,"t")
V <- aligned(v,57,"1000 USD")
P <- V/Q * deflator
P[!is.finite(P) | V<=0 | Q<=0] <- NA_real_
country_price <- function(first,last) {
  k <- years>=first & years<=last
  ok <- which(colMeans(A[k,])>=10000 & is.finite(colMeans(P[k,])))
  groups <- split(ok,areas$Item.Code[ok])
  rbindlist(lapply(groups[lengths(groups)>=20],function(i){
    tab <- price_checks(P[k,i,drop=FALSE],years[k])
    data.table(first,last,crop_id=areas$Item.Code[i[1]],tab)
  }))
}
price_fits <- rbindlist(Map(country_price,c(1991,2005,2004,2015),c(2024,2024,2013,2024)))
stopifnot(!anyDuplicated(price_fits,by=c("first","last","crop_id","panel")),
          all(price_fits$N>=20))
country_prices <- price_fits[,.(crops=.N,pairs=sum(N),median=median(slope),
  q25=quantile(slope,.25),q75=quantile(slope,.75)),by=.(first,last,panel)]
stopifnot(identical(country_prices[panel=="SD",crops],c(30L,35L,42L,36L)),
          all(country_prices[panel=="SD",pairs]==c(944,1255,1681,1347)))
show_fits("Table 1B",as.data.frame(country_prices))
show_fits("Table 2A",world_yield)
country_summary <- function(first,last) {
  period <- years>=first & years<=last
  n <- sum(period)
  candidates <- which(colMeans(A[period,])>=10000 & colMeans(Y[period,])>0)
  hg <- round(10*Y[period,candidates])
  # Convert kg/ha to integer tenths. Each threshold is one fifth of the years.
  valid <- colSums(hg%%1000==0)<n/5 & colSums(diff(hg)==0)<n/5
  selected <- candidates[valid]
  z <- Y[period,selected]/1000
  mu <- colMeans(z)
  spreads <- cbind(levels=sd_cols(z),changes=sd_cols(diff(z)),
                   linear=sd_cols(lm.fit(cbind(1,seq_len(n)),z)$residuals))
  groups <- split(seq_along(mu),areas$Item.Code[selected])
  groups <- groups[lengths(groups)>=20]
  by_crop <- vapply(groups,function(i) {
    apply(spreads[i,],2,function(s) {
      ok <- s>1e-13*mu[i]
      if(sum(ok)<20) return(NA_real_)
      unname(coef(lm(log(s[ok])~log(mu[i][ok])))[2])
    })
  },numeric(3))
  stopifnot(!anyNA(by_crop))
  data.frame(first,last,crops=length(groups),pairs=sum(lengths(groups)),
             as.list(apply(by_crop,1,median)))
}
country_yield <- do.call(rbind,Map(country_summary,c(2004,1994,2015,2005,1991,1961),
                                  c(2013,2013,2024,2024,2024,2024)))
show_fits("Table 2B",country_yield)

