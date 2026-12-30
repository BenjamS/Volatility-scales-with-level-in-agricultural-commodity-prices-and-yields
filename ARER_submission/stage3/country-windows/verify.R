# Independent regressions and source checks. Reads only.
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(TRUE)
stopifnot(length(args)==1L)
load_result <- function(name) fread(file.path(args[1],paste0(name,".csv")))
models <- load_result("anchor_models")
w <- load_result("windows")
check <- function(x,y) stopifnot(length(x)>0,length(x)==length(y),max(abs(x-y))<1e-8)
stopifnot(nrow(w[variable=="price"])==325*2,nrow(w[variable=="yield"])==1540*3)
old <- fread("ARER_submission/stage3/country-prices/results/models.csv")[measure%in%c("levels","changes")]
new <- models[variable=="price" & ((start==2004&end==2013)|(end==2024&start%in%c(1991,2015)))]
bycols <- c("start","end","crop_id","measure","N")
pr <- merge(old,new,by=bycols)
stopifnot(nrow(pr)==nrow(old),nrow(old)==nrow(new))
check(pr$a.x,pr$a.y)
check(pr$a_low,pr$lower)
check(pr$a_high,pr$upper)
check(pr$R2.x,pr$R2.y)
# Separate parser for the nationally reported series in Figure 3.
con <- file("Data/Production_Crops_Livestock_E_All_Data.csv","r")
lines <- readLines(con,1)
repeat {
  z <- readLines(con,8000L,warn=FALSE)
  if(!length(z)) break
  lines <- c(lines,grep(',"(Wheat|Rice|Potatoes)","(5412|5312)",',z,value=TRUE,useBytes=TRUE))
}
close(con)
d <- subset(read.csv(text=lines),Area.Code<300)
ledger <- load_result("replication_screen")
for(k in c("Wheat","Rice","Potatoes")) {
  x <- d[d$Item==k & d$Element.Code==5412,]
  h <- d[d$Item==k & d$Element.Code==5312,]
  h <- h[match(x$Area,h$Area),]
  cols <- paste0("Y",2004:2013)
  z <- as.matrix(x[,cols])
  keep <- which(rowMeans(h[,cols])>=10000 & apply(z,1,function(z)
      all(is.finite(z)) && sum(z%%100==0)<2 && sum(diff(z)==0)<2 && sd(z)>0))
  l <- ledger[crop==k & eligible==TRUE]
  stopifnot(setequal(l$country,x$Area[keep]))
  y <- z[keep,]/1000
  fit0 <- lm(log10(apply(y,1,var))~log10(rowMeans(y)))
  r <- models[start==2004 & end==2013 & crop==k & measure=="levels" & variable=="yield"]
  check(c(coef(fit0),summary(fit0)$coefficients[2,2],summary(fit0)$adj.r.squared),
    c(r$intercept_b,r$b,r$b_se_ols,r$adj_R2))
}
# Refit all crops in selected windows using standard R lm and sandwich, including
# a separate per-series trend fit. Verify the quality screens and membership.
source("ARER_submission/stage3/country-windows/inputs.R")
target <- models[(start==2004&end==2013)|(end==2013&start==1994)|
                 (end==2024&start%in%c(1961,1991,2004,2005,2010,2015))]
for(i in seq_len(nrow(target))) {
  r <- target[i]
  ids <- which(meta$crop_id==r$crop_id)
  t <- which(years>=r$start&years<=r$end)
  lev <- if(r$variable=="price") P else Y
  z <- lev[ids,t,drop=FALSE]
  ok <- which(complete.cases(z)&rowMeans(A[ids,t,drop=FALSE])>=10000)
  if(r$variable=="yield") ok <- ok[apply(z[ok,,drop=FALSE],1,function(y) {
    v <- round(10000*y)
    sum(v%%1000==0)*5<length(t) && sum(diff(v)==0)*5<length(t)
  })]
  z <- z[ok,,drop=FALSE]
  mu <- rowMeans(z)
  spread <- switch(r$measure,levels=apply(z,1,sd),changes=apply(z,1,function(y) sd(diff(y))),
      linear=apply(lm.fit(cbind(1,t),t(z))$residuals,2,sd))
  mod <- lm(log(spread)~log(mu),subset=spread>1e-13*mu & mu>0)
  slope <- unname(coef(mod)[2])
  m <- qt(.975,mod$df.residual)*sqrt(sandwich::vcovHC(mod,type="HC3")[2,2])
  check(c(nobs(mod),slope,2*slope,slope-m,slope+m,summary(mod)$r.squared),
        c(r$N,r$a,r$b,r$lower,r$upper,r$R2))
}
cat("Verified",nrow(pr),"prior price fits, three source-level replications and",nrow(target),
    "regressions by independent lm fits. Window counts verified.\n")
