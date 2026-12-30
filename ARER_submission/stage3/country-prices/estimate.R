# Run from the project root with a fresh output directory as the only argument.
suppressPackageStartupMessages(library(data.table))
setDTthreads(2)
args <- commandArgs(TRUE)
stopifnot(length(args)==1, !file.exists(args[1]), dir.create(args[1]))
save_table <- function(d,name) {
  path <- file.path(args[1], paste0(name,".csv"))
  stopifnot(!file.exists(path))
  fwrite(d,path)
}
years <- 1991:2024
focus <- c(15,27,116)
read_fao <- function(file) {
  x <- fread(file.path("Data", paste0(file,"_E_All_Data.csv")),
             check.names=TRUE, encoding="UTF-8")
  # Country and territory codes, excluding the overlapping China total.
  x[Area.Code < 5000 & Area.Code != 351 & startsWith(Item.Code..CPC.,"'01")]
}
v <- read_fao("Value_of_Production")
q <- read_fao("Production_Crops_Livestock")
stopifnot(!any(as.matrix(v[Element.Code==57, paste0("Y",1961:1990),with=FALSE]) > 0,na.rm=TRUE))
base <- q[Element.Code==5312,.(country_id=Area.Code,country=Area,crop_id=Item.Code,crop=Item)]
key <- function(a,b) paste(a,b)
id <- base[,key(country_id,crop_id)]
stopifnot(!anyDuplicated(id))
get_element <- function(d,code,unit,flags=FALSE) {
  sub <- d[Element.Code==code]
  k <- sub[,key(Area.Code,Item.Code)]
  ix <- match(id,k)
  ok <- !is.na(ix)
  stopifnot(all(sub$Unit==unit), !anyDuplicated(k), any(ok),
            all(sub$Area[ix[ok]]==base$country[ok]),all(sub$Item[ix[ok]]==base$crop[ok]))
  cols <- paste0("Y",years,if(flags) "F" else "")
  m <- as.matrix(sub[,..cols])[ix,,drop=FALSE]
  colnames(m) <- years
  m
}
V <- get_element(v,57,"1000 USD")
K <- get_element(v,58,"1000 USD")
Q <- get_element(q,5510,"t")
A <- get_element(q,5312,"ha")
Fv <- get_element(v,57,"1000 USD",TRUE)
Fq <- get_element(q,5510,"t",TRUE)
stopifnot(all(Fv[is.finite(V)&V>0]=="E"))
muv <- readxl::read_xlsx("Data/CMO-Historical-Data-Annual.xlsx",
                         sheet="Annual Indices (Real)",.name_repair="unique_quiet")
cpi <- readxl::read_xlsx("Data/Other stuff/historical-cpi-u-202512.xlsx",
                         sheet="Index Averages",col_names=FALSE,.name_repair="minimal")
deflate <- function(d,i,j) {
  a <- as.numeric(d[[j]][match(years,d[[i]])])
  stopifnot(all(is.finite(a)&a>0))
  mean(a[years %in% 2014:2016])/a
}
M <- deflate(muv,1,18)
C <- deflate(cpi,2,5)
save_table(data.table(year=years,muv_multiplier=M,cpi_multiplier=C),"deflators")
nom <- V/Q
nom[!is.finite(nom)|!(V>0 & Q>0)] <- NA_real_
real <- sweep(nom,2,M,"*")
alt <- sweep(nom,2,C,"*")
fixed <- K/Q
fixed[!is.finite(fixed)|!(K>0 & Q>0)] <- NA_real_
deltas <- function(p) p[,-1,drop=FALSE]-p[,-ncol(p),drop=FALSE]
sds <- function(p) sqrt(rowSums((p-rowMeans(p))^2)/(ncol(p)-1))
series <- function(first,last,small=FALSE) {
  t <- which(years>=first & years<=last)
  i <- if(small) which(base$crop_id %in% focus) else seq_len(nrow(base))
  p <- real[i,t,drop=FALSE]
  h <- A[i,t,drop=FALSE]
  n <- nom[i,t,drop=FALSE]
  z <- alt[i,t,drop=FALSE]
  k <- fixed[i,t,drop=FALSE]
  d <- copy(base[i])
  d[, `:=`(start=first,end=last,price_years=rowSums(is.finite(p)),
      area_years=rowSums(is.finite(h)),mean_ha=rowMeans(h),
      official_Q=rowSums(Fq[i,t,drop=FALSE]=="A",na.rm=TRUE),
      repeated_nominal=rowSums(abs(deltas(n))<1e-12),
      mean_price=rowMeans(p),sd_level=sds(p),sd_change=sds(deltas(p)),
      cpi_mean=rowMeans(z),cpi_level=sds(z),cpi_change=sds(deltas(z)),
      cv_fixed=sds(k)/rowMeans(k),cv_real=sds(p)/rowMeans(p))]
  d[, eligible:=price_years==length(t) & area_years==length(t) & mean_ha>=10000 &
                   sd_level>0 & sd_change>0]
  stopifnot(!anyNA(d$eligible))
  d
}
specs <- list(levels=c("mean_price","sd_level"),changes=c("mean_price","sd_change"),
              cpi_levels=c("cpi_mean","cpi_level"),cpi_changes=c("cpi_mean","cpi_change"))
estimate <- function(x,y,who) {
  # x = log10(mean price), y = log10(sample variance).
  n <- length(x)
  fit <- lm(y ~ x)
  b <- unname(coef(fit)[2])
  se <- sqrt(sandwich::vcovHC(fit,type="HC3")[2,2])
  margin <- qt(.975,n-2)*se
  loo <- (b - dfbeta(fit)[,2])/2
  j <- which.max(abs(loo-b/2))
  sm <- summary(fit)
  stopifnot(isTRUE(all.equal(b/2,unname(coef(lm((y/2)~x))[2]), tolerance=1e-9)))
  list(N=n,a=b/2,a_low=(b-margin)/2,a_high=(b+margin)/2,
       b=b,b_low=b-margin,b_high=b+margin,R2=sm$r.squared,adj_R2=sm$adj.r.squared,
       intercept=unname(coef(fit)[1]),b_se=se,b_ols_se=sm$coefficients[2,2],
       p_b0=2*pt(-abs(b/se),n-2),p_b2=2*pt(-abs((b-2)/se),n-2),
       loo_min=min(loo),loo_max=max(loo),most_influential=who[j],a_without=loo[j],
       delta_aic_quadratic=AIC(lm(y~x+I(x^2)))-AIC(fit),
       mean_range_ratio=10^diff(range(x)))
}
models <- function(d,rule="main",what=names(specs),min_n=20L) {
  d <- d[eligible==TRUE]
  d <- d[,if(.N>=min_n) .SD,by=.(start,end,crop_id,crop)]
  if(!nrow(d)) return(NULL)
  rbindlist(lapply(what,function(m) {
    cols <- specs[[m]]
    ans <- d[,estimate(log10(get(cols[1])),log10(get(cols[2])^2),country),
             by=.(start,end,crop_id,crop)]
    ans[,`:=`(filter=rule,measure=m)]
    ans[]
  }))
}
windows <- list(c(2004,2013),c(2015,2024),c(1991,2024))
ledger <- rbindlist(lapply(windows,function(t) series(t[1],t[2])))
save_table(ledger,"countries")
save_table(ledger[,.(n_complete=sum(price_years==end-start+1),n_eligible=sum(eligible),
                    n_official=sum(eligible & official_Q==end-start+1)),
                  by=.(start,end,crop_id,crop)],"coverage")
results <- models(ledger)
setcolorder(results,c("start","end","crop_id","crop","filter","measure"))
save_table(results,"models")
overview <- results[,.(crops=.N,positive=sum(a>0),lower_above_zero=sum(a_low>0),
                        below_one=sum(a_high<1),above_one=sum(a_low>1),
                        median_a=median(a),q25=quantile(a,.25),q75=quantile(a,.75)),
                    by=.(start,end,measure)]
save_table(overview,"overview")
main <- ledger[crop_id %in% focus & eligible==TRUE]
# Same-country contrast. The slope of log(SD change / SD level) on log mean
# equals the difference of the two SD slopes and accounts for their covariance.
contrast <- main[,{
  x <- log(mean_price)
  f <- lm(log(sd_change/sd_level)~x)
  delta <- unname(coef(f)[2])
  se <- sqrt(sandwich::vcovHC(f,type="HC3")[2,2])
  margin <- qt(.975,.N-2)*se
  .(N=.N,change_minus_level=delta,lower=delta-margin,upper=delta+margin,
    p=2*pt(-abs(delta/se),.N-2))
},by=.(start,end,crop_id,crop)]
save_table(contrast,"contrast")
common <- main[,if(.N==length(windows)) .SD,by=.(crop_id,country_id)]
checks <- rbindlist(list(models(main[official_Q==end-start+1],"official_quantity",names(specs)[1:2],10),
  models(main[repeated_nominal<2],"exclude_repeat",names(specs)[1:2],10),
  models(common,"same_countries",names(specs)[1:2],10),
  models(ledger[crop_id %in% focus & price_years==end-start+1 & sd_level>0 & sd_change>0][,eligible:=TRUE],
         "no_area_screen",names(specs)[1:2],10)))
save_table(checks,"sensitivity")
roll <- rbindlist(lapply(1991:2015,function(y) series(y,y+9,TRUE)))
r <- models(roll,"rolling",names(specs)[1:2])
save_table(r,"decades")
save_table(results[crop_id %in% focus & measure %in% c("levels","changes"),
  .(start,end,crop,measure,N,a,a_low,a_high,b,b_low,b_high,R2,adj_R2,delta_aic_quadratic)],
  "three_crops")
save_table(main[,.(N=.N,official_Q_all=sum(official_Q==end-start+1),
    repeated=sum(repeated_nominal>=2),n_fixed=sum(is.finite(cv_fixed)),
    median_cv_fixed=median(cv_fixed,na.rm=TRUE),median_cv_real=median(cv_real)),
    by=.(start,end,crop)],"diagnostics")
print(results[crop_id %in% focus & measure %in% c("levels","changes"),
  .(start,end,crop,measure,N,a,a_low,a_high,R2,most_influential,a_without,delta_aic_quadratic)])
print(r[,.(lo=min(a),median=median(a),hi=max(a),includes_one=sum(a_low<=1 & a_high>=1)),
        by=.(crop,measure)])
