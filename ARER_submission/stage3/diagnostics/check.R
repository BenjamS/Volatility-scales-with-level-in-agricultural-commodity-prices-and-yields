# From the project root run Rscript --vanilla ARER_submission/stage3/diagnostics/check.R NEW_DIRECTORY
args <- commandArgs(TRUE)
if(length(args)!=1 || file.exists(args[1]) || !dir.create(args[1]))
  stop("Supply a new directory under an existing parent.")
out <- args[1]
p <- "ARER_submission/stage2/results"
read_stage2 <- function(file) read.csv(file.path(p,paste0(file,".csv")),colClasses="character")
k <- subset(read_stage2("export_items"),numeric_cpc=="TRUE")
id <- k$id
y <- 1961:2024
stopifnot(length(id)==304, length(unique(k$prefix))==41, !anyDuplicated(id))
# Read just the World records, retaining the full trade file's original precision.
f <- file("Data/Trade_CropsLivestock_E_All_Data.csv","r")
lines <- readLines(f,1)
repeat {
  block <- readLines(f,10000L,warn=FALSE)
  if(!length(block)) break
  lines <- c(lines, grep('^"?5000"?,',block,value=TRUE,useBytes=TRUE))
}
close(f)
trade <- read.csv(text=lines)
get_series <- function(code,unit) {
  d <- trade[trade$Element.Code==code,]
  stopifnot(!anyDuplicated(d$Item.Code))
  d <- d[match(id,d$Item.Code),]
  stopifnot(all(d$Area=="World"),all(d$Item==k$item),all(d$Unit==unit))
  t(as.matrix(d[paste0("Y",y)]))
}
muv <- readxl::read_xlsx("Data/CMO-Historical-Data-Annual.xlsx",
                         sheet="Annual Indices (Real)",.name_repair="unique_quiet")
a <- as.numeric(muv[[18]][match(y,muv[[1]])])
P <- get_series(5922,"1000 USD")/get_series(5910,"t") * (mean(a[y %in% 2014:2016])/a)
colnames(P) <- id
stopifnot(all(is.finite(P)&P>0))
sd_col <- function(z) apply(z,2,sd)
mu <- colMeans(P)
m <- colMeans(log(P))
s <- sd_col(log(P))
level <- sd_col(P)
change <- sd_col(diff(P))
logchange <- sd_col(diff(log(P)))
rho <- apply(P,2,function(x) cor(x[-1],x[-length(x)]))
SW <- apply(log(P),2,function(x) shapiro.test(x)$p.value)
cv <- level/mu
ratio <- change/mu
lognormal_cv <- sqrt(expm1(s^2))
# A population benchmark under equal means and variances at consecutive dates.
# Empirical lag correlation is in levels. These values are in-sample diagnostics.
persistence <- sqrt(2*(1-rho))
implied <- persistence*lognormal_cv
z <- data.frame(id,item=k$item,prefix=k$prefix,mu,m,s,change,level,logchange,cv,ratio,
                rho,lognormal_cv,persistence,implied,nominal_shapiro_p=SW)
check <- function(x,y) stopifnot(max(abs(x-y)) < 1e-9)
check(mu,as.numeric(k$mean_usd_kg))
check(change,as.numeric(k$sd_change))
check(logchange,as.numeric(k$sd_log_change))
check(cv,as.numeric(k$level_cv))
# Explicit small-sample-corrected cluster variance for a slope with intercept.
fit <- function(spec,x,response,benchmark=0) {
  yy <- log(response)
  l <- lm(yy~x)
  n <- length(x)
  xc <- x-mean(x)
  h <- tapply(xc*resid(l),k$prefix,sum)
  G <- length(h)
  se <- sqrt(sum(h^2)*G/(G-1)*(n-1)/(n-2))/sum(xc^2)
  check(se,sqrt(sandwich::vcovCL(l,cluster=k$prefix,type="HC1",cadjust=TRUE)[2,2]))
  b <- unname(coef(l)[2])
  data.frame(spec,n,G,intercept=unname(coef(l)[1]),slope=b,se,
             lower=b-qt(.975,G-1)*se,upper=b+qt(.975,G-1)*se,R2=summary(l)$r.squared,
             benchmark,p=2*pt(-abs(b-benchmark)/se,G-1))
}
x <- log(mu)
res <- rbind(fit("annual_change_sd",x,change,1),
             fit("annual_change_sd_over_mean",x,ratio),
             fit("original_fig2_log_sd_vs_mean_of_logs",m,s),
             fit("log_sd_vs_log_of_mean",x,s),
             fit("log_change_sd",x,logchange),
             fit("level_sd",x,level,1),
             fit("level_cv",x,cv),
             fit("change_to_level_sd",x,change/level),
             fit("lognormal_implied_level_cv",x,lognormal_cv),
             fit("lag_correlation_factor",x,persistence),
             fit("lognormal_implied_change_sd_over_mean",x,implied))
check(res$slope[1]-1,res$slope[2])
check(res$slope[7]+res$slope[8],res$slope[2])
check(res$slope[9]+res$slope[10],res$slope[11])
prev <- read_stage2("models")
for (j in c(1,2,5,7)) {
  what <- c("cluster_all_63","cluster_relative","","","cluster_log_changes","","cluster_level_cv")[j]
  matchrow <- prev[prev$sample=="numeric" & prev$spec==what,]
  stopifnot(nrow(matchrow)==1)
  for (nm in c("slope","lower","upper","R2")) check(res[[nm]][j],as.numeric(matchrow[[nm]]))
}
summ <- function(x) setNames(as.numeric(quantile(x,c(0,.1,.25,.5,.75,.9,1))),
                              c("min","p10","q1","median","q3","p90","max"))
stats <- as.data.frame(t(sapply(list(s=s,rho=rho,cv=cv,ratio=ratio,change_to_level_sd=change/level,
  relative_error_cv=abs(lognormal_cv/cv-1),relative_error_implied=abs(implied/ratio-1),
  relative_error_equal_moments=abs(persistence*cv/ratio-1)),summ)))
print(res[,c(1,5,7:9,11)],row.names=FALSE,digits=5)
print(stats,digits=4)
print(table(SW<.05))
write.csv(z,file.path(out,"items.csv"),row.names=FALSE)
write.csv(res,file.path(out,"fits.csv"),row.names=FALSE)
write.csv(data.frame(measure=rownames(stats),stats),file.path(out,"distribution.csv"),row.names=FALSE)

