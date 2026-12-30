# From repository root run Rscript --vanilla prepare.R NEW_DATA_DIRECTORY
args <- commandArgs(TRUE)
stopifnot(length(args)==1, !file.exists(args[1]), dir.create(args[1]))
out <- function(n) file.path(args[1],paste0(n,".csv"))
source("ARER_submission/analysis.R")
library(data.table)
setDTthreads(3)
path <- "ARER_submission/stage3"
readstage <- function(n) fread(file.path(path,n))
q <- fread("Data/Production_Crops_Livestock_E_All_Data.csv",check.names=TRUE)
v <- fread("Data/Value_of_Production_E_All_Data.csv",check.names=TRUE)
yrs <- 1991:2024
muv <- readstage("country-prices/results/deflators.csv")
stopifnot(all(muv$year==yrs))
getseries <- function(d,code,unit){
 s <- d[Area.Code==5000 & Element.Code==code & startsWith(Item.Code..CPC.,"'01")]
 stopifnot(all(s$Unit==unit),!anyDuplicated(s$Item.Code))
 x <- as.matrix(s[,paste0("Y",yrs),with=FALSE])
 flags <- as.matrix(s[,paste0("Y",yrs,"F"),with=FALSE])
 if(code==57)stopifnot(all(flags[is.finite(x)&x>0]=="E"))
 rownames(x) <- s$Item.Code
 x[rowSums(is.finite(x)&x>0)==length(yrs),,drop=FALSE]
}
a <- getseries(q,5312,"ha")
b <- getseries(q,5510,"t")
cval <- getseries(v,57,"1000 USD")
ids <- Reduce(intersect,lapply(list(a,b,cval),rownames))
val <- sweep(cval[ids,],2,muv$muv_multiplier,"*")
x <- data.frame(id=as.integer(ids),item=v[Area.Code==5000 & Element.Code==57][match(ids,Item.Code),Item])
x$group <- as.character(categorizeItems(x |> transform(Item=item))$group)
f <- readstage("figure-options/results/groups.csv")
x$group <- ifelse(x$id%in%f$id,f$group[match(x$id,f$id)],x$group)
x$group[x$id==97] <- "Cereals & roots"
for(n in c("kg","ha")){
 z <- if(n=="kg") val/b[ids,] else 1000*val/a[ids,]
 x$mu <- rowMeans(z)
 x$sd <- apply(z,1,function(t) sd(diff(t)))
 stopifnot(all(x$sd>0))
 print(summary(lm(log(sd)~log(mu),x))$adj.r.squared)
 fwrite(x,out(n))
}
print(x[!x$id%in%f$id,c("id","item","group")])
# Verify flags and recompute time series moments for the screened national samples.
s <- readstage("yield-smoothness/results/country.csv")
world <- readstage("yield-smoothness/results/world.csv")
raw <- q[Element.Code==5412]
qa <- function(d,st,en) {
 z <- raw[match(paste(d$country_id,d$crop_id),paste(raw$Area.Code,raw$Item.Code))]
 yrs <- st:en
 y <- as.matrix(z[,paste0("Y",yrs),with=FALSE])/1000
 flags <- as.matrix(z[,paste0("Y",yrs,"F"),with=FALSE])
 stopifnot(all(rowSums(flags=="A")==d$official),all(rowSums(flags=="E")==d$estimated),
 max(abs(rowMeans(y)-d$mean_t_ha))<1e-8,max(abs(apply(y,1,sd)-d$sd_level))<1e-8,
 max(abs(apply(y,1,function(t)sd(diff(t)))-d$sd_change))<1e-8)
 list(y=y,flags=flags)
}
w <- qa(copy(world)[, `:=`(country_id=5000,crop_id=id)],1961,2024)
annual <- w$flags=="A"
pairs <- annual[,1:63]&annual[,2:64]
dif <- w$y[,2:64]-w$y[,1:63]
dif[!pairs] <- NA
wl <- w$y
wl[!annual] <- NA
idx <- rowSums(pairs)>=10
worldtest <- function(name,x,y,keep){
 fit <- lm(log(y[keep])~log(x[keep]))
 data.frame(rule=name,N=sum(keep),a=unname(coef(fit)[2]),adj_R2=summary(fit)$adj.r.squared)
}
wc <- rbind(worldtest("all",world$mean_t_ha,world$sd_change,rep(TRUE,151)),
worldtest("same_items_10_pairs",world$mean_t_ha,world$sd_change,idx),
worldtest("A_only_10_pairs",rowMeans(wl,na.rm=TRUE),apply(dif,1,sd,na.rm=TRUE),idx))
ref <- readstage("yield-smoothness/results/world_flags.csv")
stopifnot(max(abs(wc$a-ref$a[match(wc$rule,ref$label)]))<1e-8)
fwrite(wc,out("world"))
# Keep sample composition separate from observations omitted within crop.
ref <- readstage("country-windows/results/anchor_models.csv")[variable=="yield"]
six <- c(15,27,116,56,125,176)
# Use the same six crops in both panels. Verify the screened national prices
# against raw FAOSTAT data and recover flags for the quantity denominator.
prices <- as.data.table(read.csv(file.path(path,"country-windows/results/country_moments.csv.gz")))[
  variable=="price" & start==1991 & end==2024 & kept & crop_id %in% six]
price_input <- function(d,code) {
  src <- d[Element.Code==code & Item.Code %in% six]
  key <- paste(src$Area.Code,src$Item.Code)
  pos <- match(paste(prices$country_id,prices$crop_id),key)
  stopifnot(!anyNA(pos), !anyDuplicated(key))
  list(x=as.matrix(src[pos,paste0("Y",yrs),with=FALSE]),
       flags=as.matrix(src[pos,paste0("Y",yrs,"F"),with=FALSE]))
}
gross <- price_input(v,57)
output <- price_input(q,5510)
real <- sweep(gross$x/output$x,2,muv$muv_multiplier,"*")
stopifnot(all(gross$flags=="E"),max(abs(rowMeans(real)-prices$mean))<1e-8,
          max(abs(apply(real,1,function(x) sd(diff(x)))-prices$changes))<1e-8)
prices[, `:=`(value_E=rowSums(gross$flags=="E"),quantity_E=rowSums(output$flags=="E"),
             quantity_A=rowSums(output$flags=="A"))]
prices[,flag:=ifelse(quantity_A==34,"A",ifelse(quantity_E==34,"E","Other"))]
fwrite(prices,out("panel-1d"))
res <- list()
for(st in unique(s$start)){
 for(en in unique(s[start==st,end])){
  d <- s[start==st & end==en]
  qa(d,st,en)
  d[,flag:=ifelse(official==en-st+1,"A",ifelse(estimated==en-st+1,"E","Other"))]
  s[start==st & end==en,flag:=d$flag]
  for(meas in c("levels","changes")){
   d[,vol:=if(meas=="levels") sd_level else sd_change]
   for(rule in c("baseline","only_A","omit_all_E","omit_smooth","omit_smooth_E")){
    keep <- switch(rule,baseline=rep(TRUE,nrow(d)),only_A=d$flag=="A",omit_all_E=d$flag!="E",
      omit_smooth=d$relative>=.01,omit_smooth_E=d$relative>=.01|d$flag!="E")
    z <- d[keep,if(.N>=20){
     fit <- lm(log(vol)~log(mean_t_ha))
     list(N=.N,a=unname(coef(fit)[2]),adj_R2=summary(fit)$adj.r.squared)
    },by=.(crop_id,crop)]
    z[, `:=`(start=st,end=en,measure=meas,screen=rule)]
    orig <- ref[start==st & end==en & measure==meas]
    z[,base_a:=orig$a[match(crop_id,orig$crop_id)]]
    if(rule=="baseline")stopifnot(nrow(z)==nrow(orig),max(abs(z$a-z$base_a))<1e-7)
    res[[length(res)+1]] <- z
   }
  }
 }
}
fits <- rbindlist(res)
fwrite(fits,out("screen_fits"))
comparison <- fits[,.(crops=.N,pairs=sum(N),before=median(base_a),after=median(a)),by=.(start,end,measure,screen)]
fwrite(comparison,out("screen_summary"))
fwrite(s[,.(series=.N,under_one_percent=sum(relative<.01)),by=.(start,end,flag)],out("flags"))
fwrite(s[start==2004 & end==2013 & crop_id%in%six],out("panel-2c"))
print(comparison[(start==2004 & measure=="levels") | (start%in%c(1961,2015) & measure=="changes")])

# For each window fix the crop set before comparing official observations with full histories.
windows <- list()
for(k in c(10,15,20,32,64))for(first in 1:(65-k)){
 ii <- first:(first+k-1)
 yy <- w$y[,ii]; aa <- annual[,ii]
 yyA <- yy; yyA[!aa] <- NA
 dy <- yy[,-1]-yy[,-k]
 dyA <- yyA[,-1]-yyA[,-k]
 ok <- rowSums(is.finite(dyA))>=ceiling((k-1)/2)
 for(m in c("levels","changes")){
  all_s <- if(m=="levels") yy else dy
  off_s <- if(m=="levels") yyA else dyA
  rows <- rbind(worldtest("full",rowMeans(yy),apply(all_s,1,sd),rep(TRUE,nrow(yy))),
    worldtest("same crops",rowMeans(yy),apply(all_s,1,sd),ok),
    worldtest("A only",rowMeans(yyA,na.rm=TRUE),apply(off_s,1,sd,na.rm=TRUE),ok))
  windows[[length(windows)+1]] <- data.table(rows,k,start=1960+first,measure=m)
 }
}
win <- rbindlist(windows)
stopifnot(all(is.finite(win$a)))
fwrite(win,out("flag_windows"))
ws <- win[,.(min_n=min(N),max_n=max(N),med_a=median(a),min_a=min(a),max_a=max(a)),by=.(measure,rule,k)]
fwrite(ws,out("flag_window_summary"))
print(ws)
