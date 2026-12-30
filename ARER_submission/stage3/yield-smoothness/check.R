# Run from the project root with a new output directory.
args <- commandArgs(TRUE)
stopifnot(length(args)==1L,!file.exists(args[1]),dir.create(args[1]))
out <- function(s) {
  f <- file.path(args[1],s)
  stopifnot(!file.exists(f))
  f
}
save_new <- function(d,name) fwrite(d,out(paste0(name,".csv")))
source("ARER_submission/stage3/country-windows/inputs.R")
old <- fread("ARER_submission/stage3/country-windows/results/anchor_models.csv")
source_data <- fread("Data/Production_Crops_Livestock_E_All_Data.csv",check.names=TRUE,
                     encoding="UTF-8")[Area.Code==5000 & Element.Code==5412 & Unit=="kg/ha"]
key <- fread("ARER_submission/stage2/results/yield_items.csv")[numeric_cpc==TRUE]
rows <- match(key$id,source_data$Item.Code)
stopifnot(nrow(key)==151,all(key$item==source_data$Item[rows]))
W <- as.matrix(source_data[rows,paste0("Y",years),with=FALSE])/1000
WF <- as.matrix(source_data[rows,paste0("Y",years,"F"),with=FALSE])
stopifnot(all(is.finite(W)&W>0))
# SD of changes / mean level is a dimensionless measure of absolute variation
# relative to the series mean. It is not the SD of percentage growth rates.
diagnose <- function(z,flags) {
  d <- changes(z)
  n <- ncol(z)
  y <- seq_len(n)
  resid <- t(lm.fit(cbind(1,y),t(z))$residuals)
  m <- rowMeans(z)
  reversals <- apply(d,1,function(x) sum(diff(sign(x[x!=0]))!=0))
  data.table(mean_t_ha=m,sd_level=sdrows(z),sd_linear=sdrows(resid),
      sd_change=sdrows(d),relative=sdrows(d)/m,trend_R2=1-(sdrows(resid)/sdrows(z))^2,
      official=rowSums(flags=="A"),estimated=rowSums(flags=="E"),
      flat_steps=rowSums(d==0),reversals,
      lag1_change=apply(d,1,function(x) cor(x[-1],x[-length(x)])),
      max_change_share=apply(d,1,function(x) max((x-mean(x))^2)/sum((x-mean(x))^2)),
      mad_change=apply(d,1,mad))
}
w <- cbind(key[,.(id,item)],diagnose(W,WF))
e <- t(apply(W,1,function(x) residuals(loess(x~years,degree=1,span=.35))))
w[, `:=`(sd_loess=sdrows(e),sd_change_after_loess=sdrows(changes(e)),
       sd_quad=sdrows(t(lm.fit(cbind(1,years,years^2),t(W))$residuals)))]
# Rolling 10-year screens avoid letting a single jump conceal a smooth spell.
tiny_windows <- function(z) {
  r <- sapply(seq_len(ncol(z)-9),function(i) {
    x <- z[,i:(i+9),drop=FALSE]
    sdrows(changes(x))/rowMeans(x)
  })
  rowSums(r<.01,na.rm=TRUE)
}
w[,tiny_decades:=tiny_windows(W)]
save_new(w[order(relative)],"world")
spec <- list(all=w,exclude_R2_95=w[trend_R2<.95],exclude_R2_90=w[trend_R2<.90],
    exclude_low_3pct=w[relative>=.03],exclude_low_5pct=w[relative>=.05],
    exclude_tiny_decades=w[tiny_decades==0],exclude_large_jump=w[max_change_share<.5])
models <- rbindlist(lapply(names(spec),function(k) {
  u <- spec[[k]]
  rbindlist(lapply(c("sd_level","sd_change","sd_linear","sd_quad","sd_loess",
                     "sd_change_after_loess","mad_change"),function(nm) {
    m <- u$mean_t_ha
    s <- u[[nm]]
    stopifnot(all(s>0))
    f <- lm(log(s)~log(m))
    a <- unname(coef(f)[2])
    me <- qt(.975,df.residual(f))*sqrt(sandwich::vcovHC(f,type="HC3")[2,2])
    data.table(keep=k,measure=nm,N=nobs(f),a,lower=a-me,upper=a+me,R2=summary(f)$r.squared)
  }))
}))
previous <- fread("ARER_submission/stage2/results/models.csv")[sample=="yield_numeric"]
ref <- previous[match(c("raw_levels","all_63","degree_1","degree_2","loess"),spec)]
stopifnot(max(abs(models$a[1:5]-ref$slope))<1e-8,max(abs(models$lower[1:5]-ref$lower))<1e-8)
save_new(models,"world_models")
print(models[keep=="all"|measure=="sd_change"],digits=4)
print(w[,.(min_rev=min(reversals),median_rev=median(reversals),trend=median(trend_R2),
    median_rel=median(relative),lag1=median(lag1_change),negative=sum(lag1_change<0),
    median_loess=median(sd_loess/mean_t_ha),flat=sum(flat_steps),max_decades=max(tiny_decades),
    E=sum(estimated),A=sum(official))])
print(w[id%in%focus])
# Country screens, using the same data and eligibility criteria as the window analysis.
periods <- list(c(1961,2024),c(1991,2024),c(2004,2013),c(2005,2024),c(2015,2024))
details <- sensitivity <- list()
for(period in periods) {
  first <- period[1]
  last <- period[2]
  t <- which(years>=first & years<=last)
  n <- length(t)
  obs <- moments("yield",first,last)
  obs <- obs[screen(obs,n,"scaled")]
  obs <- obs[,if(.N>=20) .SD,by=crop_id]
  z <- Y[obs$idx,t,drop=FALSE]
  u <- diagnose(z,FY[obs$idx,t,drop=FALSE])
  stopifnot(max(abs(u$sd_change-obs$changes))<1e-9)
  u[, `:=`(start=first,end=last,crop_id=obs$crop_id,crop=meta$crop[obs$idx],
            country=meta$country[obs$idx],country_id=meta$country_id[obs$idx],
            tiny_decades=tiny_windows(z))]
  details[[length(details)+1L]] <- u
  cases <- list(all=rep(TRUE,nrow(u)),exclude_low_1pct=u$relative>=.01,
     exclude_low_3pct=u$relative>=.03,exclude_R2_95=u$trend_R2<.95,
     exclude_tiny_decades=u$tiny_decades==0,exclude_large_jump=u$max_change_share<.5,
     official_only=u$official==n,at_least_half_official=u$official>=n/2)
  for(k in names(cases)) {
    v <- fit(obs[cases[[k]]],"yield",first,last,k,"changes")
    sensitivity[[length(sensitivity)+1L]] <- v
  }
}
nat <- rbindlist(details)
save_new(nat,"country")
s <- rbindlist(sensitivity)
r0 <- old[variable=="yield" & measure=="changes"]
s0 <- s[rule=="all"]
b <- merge(s0,r0,by=c("crop_id","start","end","N"))
stopifnot(nrow(b)==nrow(s0),max(abs(b$a.x-b$a.y))<1e-8)
s <- merge(s,s0[,.(start,end,crop_id,original_a=a)],by=c("start","end","crop_id"))
s[,crop:=meta$crop[match(crop_id,meta$crop_id)]]
save_new(s,"country_models")
summ <- s[,.(crops=.N,pairs=sum(N),median_a=median(a),
     original_median_same_crops=median(original_a),median_paired_shift=median(a-original_a)),
     by=.(start,end,rule)]
save_new(summ,"country_sensitivity")
diagnostics <- nat[,.(pairs=.N,crops=uniqueN(crop_id),median_relative=median(relative),
  below_1pct=sum(relative<.01),below_1pct_all_E=sum(relative<.01&estimated==end-start+1),
  below_1pct_all_A=sum(relative<.01&official==end-start+1),
  any_tiny_decade=sum(tiny_decades>0),trend_95=sum(trend_R2>=.95),
  no_reversal=sum(reversals==0),flat_steps=sum(flat_steps),
  mad_zero=sum(mad_change==0),median_lag1=median(lag1_change)),by=.(start,end)]
save_new(diagnostics,"country_diagnostics")
print(diagnostics)
print(summ[rule%in%c("all","exclude_low_1pct","exclude_R2_95","exclude_tiny_decades","official_only")],digits=4)
