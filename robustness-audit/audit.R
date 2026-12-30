# From project root run Rscript --vanilla robustness-audit/audit.R NEW_DIRECTORY
args <- commandArgs(TRUE)
stopifnot(length(args)==1,!file.exists(args[1]),dir.create(args[1]))
out <- args[1]
emit <- function(x,n) {
  path <- file.path(out,paste0(n,".csv"))
  stopifnot(!file.exists(path))
  write.csv(x,path,row.names=FALSE)
}
source("robustness-audit/pipeline.R")
source("robustness-audit/supplement.R")
emit(bind_rows(lapply(panels,`[[`,"sample")),"sample")
results <- list()
record <- function(panel,spec,fit,se,df,method,null,clusters=NA_integer_) {
  a <- unname(coef(fit)["x"])
  r <- summary(fit)
  results[[length(results)+1]] <<- data.frame(panel,spec,N=nobs(fit),slope=a,
    lower=a-qt(.975,df)*se,upper=a+qt(.975,df)*se,R2=r$r.squared,adjR2=r$adj.r.squared,
    se,method,clusters,null,p=2*pt(-abs(a-null)/se,df))
  invisible(a)
}
disp <- function(x) apply(x,2,sd)
change <- function(z) diff(z)[-1,,drop=FALSE]
add <- function(panel,spec,z,s=disp(change(z)),m=colMeans(z),null=1,linear=FALSE) {
  stopifnot(length(s)==length(m),all(is.finite(s)&s>0),all(is.finite(m)&m>0))
  x <- log(m)
  y <- if(linear) s else log(s)
  f <- lm(y~x)
  se <- sqrt(sandwich::vcovHC(f,type="HC3")[2,2])
  record(panel,spec,f,se,df.residual(f),"HC3",null)
}
deflate <- muvRebaser/dfMUV$MUV[match(years,dfMUV$year)]
cpi <- readxl::read_excel("Data/Other stuff/historical-cpi-u-202512.xlsx",sheet="Index Averages",col_names=FALSE,.name_repair="minimal")
ci <- as.numeric(cpi[[5]][match(years,cpi[[2]])])
cdef <- mean(ci[years %in% 2014:2016])/ci
stopifnot(all(is.finite(deflate)),all(is.finite(cdef)))
proxy <- implied_rate()
cv <- factors <- counts <- bootstrap <- items <- list()
# Dependence sensitivity conditional on the observed means and item universe.
# Resample contiguous blocks of already computed annual change vectors together.
set.seed(19612024)
boot <- function(d,m,b,B=1999) {
  n <- nrow(d)
  x <- log(m); w <- (x-mean(x))/sum((x-mean(x))^2)
  a <- replicate(B,{
    idx <- (rep(sample.int(n,ceiling(n/b),replace=TRUE)-1,each=b)+rep(0:(b-1),ceiling(n/b)))[1:n]%%n+1
    z <- d[idx,]
    s <- sqrt((colSums(z*z)-n*colMeans(z)^2)/(n-1))
    if(any(s<=0)) NA_real_ else sum(log(s)*w)
  })
  data.frame(block=b,reps=B,valid=sum(is.finite(a)),lower=quantile(a,.025,na.rm=TRUE),upper=quantile(a,.975,na.rm=TRUE))
}
summ <- function(a) data.frame(min=min(a),q05=quantile(a,.05),q25=quantile(a,.25),
                   median=median(a),q75=quantile(a,.75),q95=quantile(a,.95),max=max(a),mean=mean(a))
component <- function(k,z,d,tag) {
  R <- cor(d); v <- R[upper.tri(R)]
  a <- scale(d)
  pc <- svd(a,nu=1,nv=0)
  u <- pc$u
  e <- scale(d,scale=FALSE)
  r <- e-u%*%crossprod(u,e)
  add(k,paste("PC1 removed",tag),z,disp(r),null=if(tag=="changes") 1 else 0)
  data.frame(panel=k,measure=tag,pairs=length(v),summ(v),pc1=pc$d[1]^2/sum(pc$d^2),
             residual_mean_cor=mean(cor(r)[upper.tri(R)]))
}
checkflags <- function(k,d,code) {
  v <- d[d$Element.Code==code,]
  idx <- match(colnames(X[[k]]),v$Item)
  stopifnot(!anyNA(idx))
  fl <- flags(v[idx,],years)
  tab <- as.data.frame(table(fl,useNA="ifany"))
  data.frame(panel=k,element=v$Element[1],code,tab)
}
for(k in names(X)) {
 z <- X[[k]]; m <- colMeans(z); d <- change(z); s <- disp(d)
 a <- add(k,"manuscript",z)
 add(k,"all 63 changes",z,disp(diff(z)))
 add(k,"raw levels",z,disp(z))
 h <- add(k,"change SD / level mean",z,s/m,null=0)
 stopifnot(abs(h-a+1)<1e-10)
 add(k,"level CV",z,disp(z)/m,null=0)
 add(k,"log change SD",z,disp(change(log(z))),null=0)
 add(k,"log change SD (linear response)",z,disp(change(log(z))),null=0,linear=TRUE)
 add(k,"Figure 2",z,disp(log(z)),exp(colMeans(log(z))),null=0)
 cv[[k]] <- rbind(data.frame(panel=k,measure="change SD / level mean",N=length(m),summ(s/m)),
                  data.frame(panel=k,measure="level CV",N=length(m),summ(disp(z)/m)))
 v <- if(k=="A") trade else prod
 ix <- match(colnames(z),v$Item)
 cpc <- v$Item.Code..CPC.[ix]
 basic <- grepl("^'[0-9]",cpc)
 items[[k]] <- data.frame(panel=k,item=colnames(z),code=v$Item.Code[ix],cpc,mean=m,sd_change=s,
               ratio=s/m,cv=disp(z)/m,sd_log_change=disp(change(log(z))),
               shapiro_log_p=apply(log(z),2,function(w) shapiro.test(w)$p.value))
 add(k,"numeric CPC only",z[,basic])
 pp <- panels[[k]]$sample
 pp <- pp[is.finite(pp$lsPrice)&is.finite(pp$lmPrice),]
 add(k,"all classified and unclassified",z,exp(pp$lsPrice),exp(pp$lmPrice))
 if(k=="A") counts[[k]] <- rbind(checkflags(k,trade,5910),checkflags(k,trade,5922))
 if(k=="B"||k=="C") counts[[k]] <- rbind(checkflags(k,vap,58),checkflags(k,prod,if(k=="B")5312 else 5510))
 if(k=="D") counts[[k]] <- checkflags(k,prod,5412)
 factors[[k]] <- rbind(component(k,z,d,"changes"),component(k,z,change(log(z)),"log changes"))
 bootstrap[[k]] <- data.frame(panel=k,N=ncol(z),slope=a,bind_rows(lapply(c(3,5,8),function(b) boot(d,m,b))))
 if(k=="D") next
 check <- add(k,"common x100",100*z)
 stopifnot(abs(a-check)<1e-10)
 if(k=="A") {
   add(k,"nominal USD",z/deflate)
   add(k,"CPI-U USD",z/deflate*cdef)
   curr <- (z/deflate)[years>=1991,]
   add(k,"current USD 1991-2024",curr)
   add(k,"Canada SLC proxy 1991-2024",curr*proxy)
   add(k,"MUV USD 1991-2024",curr*deflate[years>=1991])
   ab <- world("Data/Trade_CropsLivestock_E_All_Data_exportOnly.csv")
   pick <- function(f,code) {u <- f[f$Element.Code==code,]; values(u[match(colnames(z),u$Item),],years)}
   for(code in c(5910,5922)) {
     delta <- pick(trade,code)-pick(ab,code)
     cat("World exportOnly difference",code,sum(delta!=0),range(delta),"\n")
   }
   add(k,"exportOnly on same items",t(pick(ab,5922)/pick(ab,5910))*deflate)
 } else {
   den <- prod[prod$Element.Code==if(k=="B")5312 else 5510,]
   denom <- t(values(den[match(colnames(z),den$Item),],years))
   for(code in c(57,152)) {
     u <- vap[vap$Element.Code==code,]
     yy <- if(code==57) 1991:2024 else years
     x <- t(values(u[match(colnames(z),u$Item),],yy))/denom[years %in% yy,]*(if(k=="B")1000 else 1)
     use <- colSums(is.finite(x)&x>0)==length(yy)
     cat(k,code,"complete",sum(use),"\n")
     if(sum(use)>2) {
       add(k,paste("USD baseline matched to",code),z[years %in% yy,use])
       add(k,if(code==57)"current USD 1991-2024" else "constant international dollars",x[,use])
       if(code==57) {
          add(k,"CPI-U USD 1991-2024",x[,use]*cdef[years %in% yy])
          add(k,"MUV USD 1991-2024",x[,use]*deflate[years %in% yy])
          add(k,"Canada SLC proxy 1991-2024",x[,use]*proxy)
       }
     }
   }
 }
 add(k,"MAD",z,apply(d,2,mad))
 add(k,"trimmed SD",z,apply(d,2,function(w) {j <- floor(length(w)*.1);sd(sort(w)[(1+j):(length(w)-j)])}))
 keep <- !years %in% c(1973,1974,2007,2008)
 add(k,"omit spikes and touching changes",z,disp(d[(keep[-1]&keep[-64])[-1],]),colMeans(z[keep,]))
}
emit(bind_rows(counts),"flags")
emit(bind_rows(items),"item_metrics")
emit(bind_rows(cv),"dispersion")
emit(bind_rows(factors),"correlations")
emit(bind_rows(bootstrap),"time_bootstrap")
# Apply the World flags directly, with no interpolation over gaps.
selected_flags <- function(k,d,code) {
  u <- d[d$Element.Code==code,]
  t(flags(u[match(colnames(X[[k]]),u$Item),],years))
}
good <- selected_flags("A",trade,5910)=="A" & selected_flags("A",trade,5922)=="A"
strict <- colSums(good)==64
z <- X$A
adj <- (good[-1,]&good[-64,])[-1,]
emit(data.frame(item=colnames(z),official_years=colSums(good),official_changes=colSums(adj)),"world_official")
if(sum(strict)>2) add("A","World official entire period",z[,strict])
z[!good] <- NA
for(n in c(2,30)) {
  take <- colSums(adj)>=n
  sel <- z[,take]
  add("A",paste("World matched before filter",n),X$A[,take])
  add("A",paste("World official changes at least",n),sel,
      apply(change(sel),2,sd,na.rm=TRUE),colMeans(sel,na.rm=TRUE))
}
z <- X$D
good <- selected_flags("D",prod,5412)=="A"
adj <- (good[-1,]&good[-64,])[-1,]
take <- colSums(adj)>=2
z[!good] <- NA
if(sum(take)>2) add("D","World official changes at least 2",z[,take],
  apply(change(z[,take]),2,sd,na.rm=TRUE),colMeans(z[,take],na.rm=TRUE))
national_export()
national_producer()
z <- X$D
for(deg in 1:2) {
 trend <- function(w) lm.fit(cbind(1,poly(years,deg)),w)$residuals
 add("D",paste("polynomial",deg),z,disp(trend(z)))
 add("D",paste("log polynomial",deg),z,disp(trend(log(z))),null=0)
}
smooth <- function(w) apply(w,2,function(y) residuals(loess(y~years,degree=1,span=.35)))
add("D","LOESS",z,disp(smooth(z)))
add("D","log LOESS",z,disp(smooth(log(z))),null=0)
emit(bind_rows(results),"models")
writeLines(c(capture.output(sessionInfo()),capture.output(tools::md5sum(Sys.glob("robustness-audit/*.R")))),file.path(out,"session.txt"))
