# Run from the repository root with a fresh output directory as sole argument.
args <- commandArgs(TRUE)
stopifnot(length(args)==1L,!file.exists(args[1]))
source("ARER_submission/analysis.R")
stage <- "ARER_submission/stage2/results"
ledger <- function(n) subset(read.csv(file.path(stage,paste0(n,"_items.csv"))),numeric_cpc)
p <- ledger("export")
y <- ledger("yield")
years <- 1961:2024
series <- function(d,key,code,units) {
  s <- d[d$Element.Code==code,]
  stopifnot(!anyDuplicated(s$Item.Code),all(s$Unit==units))
  s <- s[match(key$id,s$Item.Code),]
  stopifnot(all(s$Item==key$item))
  z <- t(as.matrix(s[,paste0("Y",years)]))
  stopifnot(all(is.finite(z)&z>0))
  z
}
trade <- world_rows("Data/Trade_CropsLivestock_E_All_Data.csv")
prod <- world_rows("Data/Production_Crops_Livestock_E_All_Data.csv")
book <- readxl::read_xlsx("Data/CMO-Historical-Data-Annual.xlsx",
                          sheet="Annual Indices (Real)",.name_repair="unique_quiet")
muv <- as.numeric(book[[18]][match(years,book[[1]])])
prices <- series(trade,p,5922,"1000 USD")/series(trade,p,5910,"t")*(mean(muv[years%in%2014:2016])/muv)
yields <- series(prod,y,5412,"kg/ha")/1000
stopifnot(ncol(prices)==304,ncol(yields)==151,length(unique(p$prefix))==41)
fit <- function(z,start,k,variable,measure) {
  w <- z[years>=start & years<start+k,]
  x <- log(colMeans(w))
  dispersion <- apply(if(measure=="changes") diff(w) else w,2,sd)
  stopifnot(nrow(w)==k,all(dispersion>0))
  f <- lm(log(dispersion)~x)
  clustered <- variable=="export"
  V <- if(clustered) sandwich::vcovCL(f,cluster=p$prefix,type="HC1",cadjust=TRUE) else sandwich::vcovHC(f,type="HC3")
  a <- unname(coef(f)[2])
  half <- qt(.975,if(clustered) 40 else df.residual(f))*sqrt(V[2,2])
  data.frame(variable,measure,years=k,start,end=start+k-1,N=ncol(w),
             slope=a,lower=a-half,upper=a+half,R2=summary(f)$r.squared,
             method=if(clustered) "CPC3 cluster HC1" else "HC3")
}
rows <- list()
for(k in c(10,15,20,32,64)) for(i in 1961:(2025-k)) {
  rows[[length(rows)+1]] <- rbind(fit(prices,i,k,"export","changes"),
    fit(yields,i,k,"yield","changes"),fit(yields,i,k,"yield","levels"))
}
res <- do.call(rbind,rows)
ref <- read.csv(file.path(stage,"models.csv"))
ep <- subset(res,variable=="export" & ((years==32 & start%in%c(1961,1993))|years==64))
existing <- ref[match(c("cluster_1961_1992","cluster_1993_2024","cluster_all_63"),
                     ifelse(ref$sample=="numeric",ref$spec,NA)),]
cols <- c("slope","lower","upper","R2")
stopifnot(max(abs(as.matrix(ep[cols])-as.matrix(existing[cols])))<1e-8)
refy <- read.csv("ARER_submission/stage3/yield-windows/windows.csv")
for(m in c("changes","levels")){
  got <- subset(res,variable=="yield" & measure==m & years==10)
  original <- subset(refy,years==10 & measure==(if(m=="changes") "all_changes" else "raw_levels"))
  stopifnot(all(got$start==original$start),max(abs(got$slope-original$SD_slope))<1e-8)
}
summary_rows <- res |> group_by(variable,measure,years,N) |>
  summarise(windows=n(),minimum=min(slope),median=median(slope),maximum=max(slope),
            below_one=sum(slope<1),.groups="drop")
print(as.data.frame(summary_rows),digits=4)
stopifnot(dir.create(args[1]))
write.csv(res,file.path(args[1],"windows.csv"),row.names=FALSE)
write.csv(summary_rows,file.path(args[1],"summary.csv"),row.names=FALSE)
