# Run from repository root. Output must be a new directory.
args <- commandArgs(TRUE)
stopifnot(length(args)==1L,!file.exists(args[1]),dir.create(args[1]))
save_new <- function(d,name) {
  f <- file.path(args[1],paste0(name,".csv"))
  stopifnot(!file.exists(f))
  write.csv(d,f,row.names=FALSE)
}
source("ARER_submission/analysis.R")
root <- "ARER_submission"
p <- read.csv(file.path(root,"stage3/diagnostics/results/items.csv"))
y <- read.csv(file.path(root,"stage3/yield-smoothness/results/world.csv"))
stopifnot(nrow(p)==304,nrow(y)==151)
g <- unique(rbind(p[,c("id","item")],y[,c("id","item")]))
stopifnot(!anyDuplicated(g$id))
g$original <- categorizeItems(data.frame(Item=g$item))$group
# Editorial categories used only for plotting. Keep all items, even unmatched names.
cats <- c("Animal products","Cereals & starchy roots","Fruit & vegetables",
          "Industrial/feed/non-food","Pulses, nuts, oils","Sugar, spices, stimulants")
names2 <- c("Animal products","Cereals & roots","Fruit & vegetables",
            "Industrial, feed & other","Pulses, nuts & oils","Sugar, spices & beverages")
reclass <- list(c(1185,1186,1187,920,928,173),c(135,92,101),
    c(399,372,414,417,420,423,471,591),
    c(109,777,1274,1276,1277,1296,652,628,169,635,310,328,753,737,1173),
    c(197,205,210,340,254,299,60),
    c(661,662,664,711,689,51,517,565))
g$group <- names2[match(g$original,cats)]
for(i in seq_along(reclass)) g$group[g$id %in% reclass[[i]]] <- names2[i]
stopifnot(!anyNA(g$group))
g$export <- g$id%in%p$id
g$yield <- g$id%in%y$id
save_new(g,"groups")
world <- function(s) world_rows(paste0("Data/",s,"_E_All_Data.csv"))
q <- world("Production_Crops_Livestock")
v <- world("Value_of_Production")
tdata <- world("Trade_CropsLivestock")
muv <- read.csv(file.path(root,"stage3/country-prices/results/deflators.csv"))
stopifnot(all(muv$year==1991:2024))
cols <- paste0("Y",muv$year)
# Align by FAO code and check labels. Retain the World samples of the current figure.
ids <- g$id
extract <- function(d,code,unit) {
  s <- d[d$Element.Code==code,]
  stopifnot(all(s$Unit==unit),!anyDuplicated(s$Item.Code))
  ix <- match(ids,s$Item.Code)
  ok <- !is.na(ix)
  stopifnot(all(g$item[ok]==s$Item[ix[ok]]))
  if(code==57) {
    fl <- as.matrix(s[ix,paste0(cols,"F")])
    stopifnot(all(fl[as.matrix(s[ix,cols])>0 & !is.na(as.matrix(s[ix,cols]))]=="E"))
  }
  z <- t(as.matrix(s[ix,cols]))
  z[!is.finite(z)|z<=0] <- NA
  colnames(z) <- as.character(ids)
  z
}
value <- extract(v,57,"1000 USD")*muv$muv_multiplier
tonnes <- extract(q,5510,"t")
ha <- extract(q,5312,"ha")
vars <- list(export=extract(tdata,5922,"1000 USD")*muv$muv_multiplier/extract(tdata,5910,"t"),
             production_kg=value/tonnes,production_ha=1000*value/ha,
             yield=extract(q,5412,"kg/ha")/1000)
same <- which(g$export & g$yield & Reduce("&",lapply(vars,function(x) colSums(is.na(x))==0)))
stopifnot(max(abs((vars$production_kg*1000*tonnes/ha-vars$production_ha)[,same]))<1e-8)
prefix <- read.csv(file.path(root,"stage2/results/export_items.csv"))
cpc <- prefix$prefix[match(ids[same],prefix$id)]
stopifnot(!anyNA(cpc))
fit <- function(z) {
  x <- log(colMeans(z))
  b <- log(apply(diff(z),2,sd))
  f <- lm(b~x)
  a <- unname(coef(f)[2])
  hc <- qt(.975,ncol(z)-2)*sqrt(sandwich::vcovHC(f,type="HC3")[2,2])
  G <- length(unique(cpc))
  cl <- qt(.975,G-1)*sqrt(sandwich::vcovCL(f,cluster=cpc,type="HC1",cadjust=TRUE)[2,2])
  data.frame(N=ncol(z),slope=a,hc_lower=a-hc,hc_upper=a+hc,G,
    cluster_lower=a-cl,cluster_upper=a+cl,R2=summary(f)$r.squared)
}
metrics <- do.call(rbind,lapply(names(vars),function(nm) {
   z <- vars[[nm]][,same]
   data.frame(measure=nm,id=ids[same],item=g$item[same],group=g$group[same],
              mu=colMeans(z),sd=apply(diff(z),2,sd))
}))
models <- do.call(rbind,lapply(names(vars),function(nm)
    data.frame(measure=nm,fit(vars[[nm]][,same]))))
print(models)
save_new(metrics,"matched_items")
save_new(models,"matched_models")
