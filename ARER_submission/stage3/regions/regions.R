# From the root: Rscript --vanilla ARER_submission/stage3/regions/regions.R NEW_DIRECTORY [pilot|three]
library(data.table)
setDTthreads(3)
args <- commandArgs(TRUE)
pilot <- identical(args[2],"pilot")
six <- length(args)==1
stopifnot(six || (length(args)==2 && (pilot || args[2]=="three")),!file.exists(args[1]))
primary <- if(pilot) "country sums" else "FAO areas"
regions <- c("World","SE Asia",if(pilot) "CWANA" else "CWANA & Russia","Latin Am & Carib")
years <- 1961:2024
yrs <- paste0("Y",years)
book <- readxl::read_xlsx("Data/CMO-Historical-Data-Annual.xlsx",sheet="Annual Indices (Real)",col_names=FALSE,.name_repair="minimal")
muv <- as.numeric(book[[18]][match(years,book[[1]])])
stopifnot(all(muv>0),grepl("MUV",book[[18]][6]))
defl <- mean(muv[years%in%2014:2016])/muv
load_set <- function(file,codes) {
 d <- fread(paste0("Data/",file,"_E_All_Data.csv"),select=c("Area Code","Area","Item Code","Item Code (CPC)","Item","Element Code","Unit",yrs),check.names=TRUE)
 setnames(d,1:7,c("area","country","id","cpc","item","code","unit"))
 d[,cpc:=sub("^'","",cpc)]
 d[code%in%codes & grepl("^[0-9]",cpc)]
}
tr <- load_set("Trade_CropsLivestock",c(5910,5922))
q <- load_set("Production_Crops_Livestock",c(5312,5510,5412))
v <- load_set("Value_of_Production",57)
countries <- unique(rbindlist(lapply(list(tr,q,v),function(x)x[,.(area,country)])))
source("ARER_submission/geography.R")
geography <- read_geography("ARER_submission")
geo <- geography$areas
groups <- geography$pilot
if(!six) geo <- geo[1:3]
if(pilot) {
 # Reproduce only the archived exploratory comparison that excluded Russia.
 groups[["CWANA"]] <- setdiff(groups[["CWANA & Russia"]],185)
 geo[["CWANA"]] <- setdiff(geo[["CWANA & Russia"]],185)
} else regions <- c("World",names(geo))
world <- list("World"=5000)
members <- function(groups,design) rbindlist(lapply(names(groups),function(r)
 countries[area%in%groups[[r]],.(design,region=r,area,country)]))
# Align components by area and product before aggregating. Missing cells
# contribute to neither side of a ratio. A zero total cannot enter the logs.
component <- function(d,k) {
 a <- d[code==k]
 key <- paste(a$area,a$id)
 stopifnot(!anyDuplicated(key))
 z <- as.matrix(a[,..yrs]); rownames(z)<-key
 list(info=a[,.(area,id,cpc,item)],z=z)
}
trade <- list(component(tr,5910),component(tr,5922))
prod <- list(component(q,5510),component(q,5312),component(v,57))
yield <- component(q,5412)
totals <- function(parts,ids,pattern) {
 info <- parts[[1]]$info
 sel <- which(info$area%in%ids & grepl(pattern,info$cpc))
 info <- info[sel]
 key <- paste(info$area,info$id)
 mats <- lapply(parts,function(p)p$z[match(key,rownames(p$z)),,drop=FALSE])
 ok <- Reduce("&",lapply(mats,is.finite))
 sumby <- function(z) rowsum(z,info$id)
 sums <- lapply(mats,function(z){z[!ok]<-0;sumby(z)})
 list(meta=info[match(rownames(sums[[1]]),id)],s=sums,n=sumby(1*ok))
}
make <- function(groups,design) {
 rbindlist(lapply(names(groups),function(r) {
  ids <- groups[[r]]
  ex <- totals(trade,ids,"^[0-9]")
  g <- totals(prod,ids,"^01")
  y <- totals(prod[1:2],ids,"^01")
  tab <- function(label,d,z,yr,keep=rep(TRUE,nrow(z))) {
   z <- z[,years%in%yr,drop=FALSE]
   use <- keep & rowSums(!is.finite(z)|z<=0)==0
   z <- z[use,,drop=FALSE]
   n <- d$n[use,years%in%yr,drop=FALSE]
   data.table(design,region=r,panel=label,id=d$meta$id[use],item=d$meta$item[use],
     cpc=d$meta$cpc[use],start=min(yr),end=max(yr),mu=rowMeans(z),sd=apply(z,1,function(x)sd(diff(x))),
     min_contributors=apply(n,1,min),max_contributors=apply(n,1,max))
  }
  # Reproduce World reported yields exactly. For regional aggregates use
  # total production in tonnes / total area in hectares.
  yz <- y$s[[1]]/y$s[[2]]
  if(r=="World"){
   yy<-totals(list(yield),ids,"^[0-9]")
   y <- yy; yz <- yy$s[[1]]/1000
  }
  rbindlist(lapply(c(1961,1993),function(startyr){
   y1 <- startyr:2024
   y2 <- max(startyr,1991):2024
   same <- Reduce("&",lapply(g$s,function(m)rowSums(m[,years%in%y2]<=0)==0))
   real <- function(z)sweep(z,2,defl,"*")
   z <- rbind(tab("1A",ex,real(ex$s[[2]]/ex$s[[1]]),y1),
              tab("1B",g,real(g$s[[3]]/g$s[[1]]),y2,same),
              tab("1C",g,real(1000*g$s[[3]]/g$s[[2]]),y2,same),
              tab("2A",y,yz,y1))
   z[,window:=if(startyr==1961)"paper" else "1993-2024"]
   z
  }))
 }))
}
items <- rbind(make(world,"World"),make(groups,"country sums"),make(geo,"FAO areas"))
stopifnot(all(items$sd>0),!anyDuplicated(items,by=c("design","region","panel","id","window")))
fit <- function(x,y,cpc,label) {
 m <- lm(log(y)~log(x))
 cl <- substr(cpc,1,3)
 export <- label=="1A"
 V <- if(export) sandwich::vcovCL(m,cluster=cl,type="HC1",cadjust=TRUE) else sandwich::vcovHC(m,type="HC3")
 a <- unname(coef(m)[2])
 h <- qt(.975,if(export)uniqueN(cl)-1 else length(x)-2)*sqrt(V[2,2])
 list(N=length(x),clusters=if(export)uniqueN(cl) else NA_integer_,a=a,lower=a-h,upper=a+h,adj_R2=summary(m)$adj.r.squared)
}
runs <- function(x) x[,fit(mu,sd,cpc,.BY$panel),by=.(design,window,region,panel,start,end)]
main <- runs(items)
stopifnot(all(main[region=="World" & window=="paper"][order(panel),round(a,3)]==c(1,.962,.905,.774)))
# Require identical products across the World and all displayed regions.
chosen <- c("World",primary)
items[,shared:=uniqueN(region[design%in%chosen & region%in%regions])==length(regions),
 by=.(window,panel,id)]
items[!design%in%chosen | !region%in%regions,shared:=FALSE]
matched <- runs(items[shared==TRUE])
stopifnot(all(matched[,uniqueN(N),by=.(panel,window)]$V1==1))
checks <- rbind(main[,sample:="all"],matched[,sample:="shared"])
for(p in unique(items$panel)){
 ref <- items[design=="World" & window=="paper" & panel==p]
 stopifnot(abs(checks[design=="World" & window=="paper" & panel==p & sample=="all",a]-
  coef(lm(log(sd)~log(mu),ref))[2])<1e-10)
}
print(checks[window=="paper" & sample=="shared",.(region,panel,N,a,lower,upper)],digits=4)
stopifnot(dir.create(args[1]))
out <- function(name) file.path(args[1],name)
fwrite(checks,out("estimates.csv"))
fwrite(items,out("items.csv"))
fwrite(rbind(members(groups,"country sums"),members(geo,"FAO areas")),out("membership.csv"))

labels <- c("1A   Export unit value","1B   Producer price","1C   Value per hectare","2A   Yield")
units <- c("2014–16 USD/kg","2014–16 USD/kg","2014–16 USD/ha","t/ha")
colors <- c("#375570","#23657f","#bd5423","#007660","#2958af","#943f86","#926719")
cairo_pdf(out("regional-scaling.pdf"),width=12,height=10,family="Fira Sans",onefile=TRUE)
for(scope in c("all","shared")) for(block in if(six) 1:2 else 1L){
 par(oma=c(5,6,7,1.2),mar=c(2.3,2.6,2.3,.65),mfrow=c(4,4),family="Fira Sans",mgp=c(2,.4,0),
     tcl=-.18,las=1,fg="#43596A",col.axis="#43596A",cex=1,ps=10)
 for(i in 1:4){
   ix <- if(i==1) 1 else i+3*(block-1)
   reg <- regions[ix]
   for(j in 1:4){
    code <- c("1A","1B","1C","2A")[j]
    dd <- items[design%in%chosen & region%in%regions & panel==code & window=="paper"]
    if(scope=="shared") dd <- dd[shared==TRUE]
    d <- dd[region==reg]
    s <- checks[design%in%chosen & window=="paper" & panel==code & region==reg & sample==scope]
    stopifnot(nrow(d)==s$N)
    plot(d$mu,d$sd,type="n",log="xy",xlim=range(dd$mu),ylim=range(dd$sd),xlab="",ylab="",axes=FALSE)
    rect(0.00000001,0.00000001,1e10,1e10,col="#f1f6f8",border=NA)
    for(side in 1:2){
     tt <- axTicks(side)
     tt <- tt[abs(log10(tt)-round(log10(tt)))<1e-6]
     if(side==1) abline(v=tt,col="white") else abline(h=tt,col="white")
     axis(side,at=tt,labels=sapply(tt,format,scientific=FALSE,trim=TRUE),lwd=0,lwd.ticks=.6,cex.axis=.85)
    }
    points(d$mu,d$sd,pch=16,cex=.53,col=adjustcolor(colors[ix],.65))
    abline(mean(log10(d$sd/d$mu)),1,col="#b12848",lwd=1.5,lty="32")
    abline(mean(log10(d$sd))-s$a*mean(log10(d$mu)),s$a,col="#132c43",lwd=1.7)
    mtext(sprintf("a = %.3f   [%.3f, %.3f]",s$a,s$lower,s$upper),3,adj=0,line=1,font=2,col=colors[ix],cex=.99)
    mtext(sprintf("N = %d     Adj. R² = %.3f",s$N,s$adj_R2),3,adj=0,line=.04,cex=.9,col="#43596a")
    if(i==1){
     mtext(labels[j],3,line=4.65,cex=1.27,font=2,col="#173149")
     mtext(paste(units[j],if(j%in%c(1,4))"1961–2024" else "1991–2024",sep="   ·   "),3,line=3.48,cex=.97,col="#43596a")
    }
    if(j==1)mtext(reg,2,line=2.72,cex=1.18,font=2,col=colors[ix],las=0)
   }
 }
 mtext(if(scope=="all") "Fluctuation scaling across commodities by region" else "Fluctuation scaling for products shared across regions",3,outer=TRUE,line=4.6,cex=1.88,font=2,col="#173149",adj=.018)
 mtext("SD of annual changes",2,outer=TRUE,line=3.65,cex=1.24,font=2,col="#173149",las=0)
 mtext("Mean level",1,outer=TRUE,line=.25,cex=1.24,font=2,col="#173149")
 mtext("Logarithmic axes. Solid lines show OLS fits. Dashed lines show slope one. Brackets give 95% intervals. Each point is a product or crop.",1,outer=TRUE,line=2.1,cex=1.04,col="#43596a")
 mtext(if(!pilot) "FAOSTAT areas and World Bank MUV. CWANA & Russia includes Iran and Afghanistan where available. Geographic coverage varies by year." else "FAOSTAT and World Bank MUV. Regions use the supplement’s country groups. CWANA excludes Russia. Country coverage varies by year.",1,outer=TRUE,line=3.25,cex=1.04,col="#43596a")
}
invisible(dev.off())
