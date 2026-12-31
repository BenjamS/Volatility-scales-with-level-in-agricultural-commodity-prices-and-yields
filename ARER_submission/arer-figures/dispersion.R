# Run from repo root. Optional argument selects a different existing output directory.
library(ggplot2)
library(patchwork)
base <- "ARER_submission/stage3"
working <- "ARER_submission/arer-figures"
args <- commandArgs(TRUE)
dest <- if(length(args)) args[1] else file.path(working,"plots")
targets <- file.path(dest,c("figure-3-unit-values.pdf","dispersion-eight.pdf"))
# In place, update only the working Figure 3. The alternative is for preview runs.
stopifnot(dir.exists(dest),length(args)<=1)
preview <- normalizePath(dest)!=normalizePath(file.path(working,"plots"))
if(preview) stopifnot(!any(file.exists(targets)))
ledger <- function(path) read.csv(file.path(base,path))
ex <- ledger("diagnostics/results/items.csv")
kg <- read.csv(file.path(working,"data/kg.csv"))
ha <- read.csv(file.path(working,"data/ha.csv"))
yd <- ledger("yield-smoothness/results/world.csv")
stopifnot(identical(kg$id,ha$id))
world <- function(name) {
 f <- file(paste0("Data/",name,"_E_All_Data.csv"),"r")
 on.exit(close(f))
 lines <- readLines(f,1)
 repeat {
   b <- readLines(f,10000,warn=FALSE)
   if(!length(b)) break
   lines <- c(lines,grep('^"?5000"?,',b,value=TRUE,useBytes=TRUE))
 }
 read.csv(text=lines)
}
getmat <- function(d,code,id,years,unit){
 z <- d[d$Element.Code==code,]
 stopifnot(!anyDuplicated(z$Item.Code))
 z <- z[match(id,z$Item.Code),]
 stopifnot(all(z$Area=="World"),all(z$Unit==unit))
 t(as.matrix(z[paste0("Y",years)]))
}
tr <- world("Trade_CropsLivestock")
pr <- world("Production_Crops_Livestock")
val <- world("Value_of_Production")
yr <- 1961:2024
muv <- readxl::read_xlsx("Data/CMO-Historical-Data-Annual.xlsx",sheet="Annual Indices (Real)",.name_repair="unique_quiet")
a <- as.numeric(muv[[18]][match(yr,muv[[1]])])
def <- mean(a[yr %in% 2014:2016])/a
p <- getmat(tr,5922,ex$id,yr,"1000 USD")/getmat(tr,5910,ex$id,yr,"t")*def
years <- 1991:2024
v <- getmat(val,57,kg$id,years,"1000 USD")*def[yr>=1991]
k <- v/getmat(pr,5510,kg$id,years,"t")
h <- 1000*v/getmat(pr,5312,ha$id,years,"ha")
y <- getmat(pr,5412,yd$id,yr,"kg/ha")/1000
series <- list(p,h,k,y)
check <- function(x,y) stopifnot(isTRUE(all.equal(as.numeric(x),as.numeric(y),tolerance=1e-8)))
for(i in 1:4){
 z <- series[[i]]
 stopifnot(all(is.finite(z)&z>0))
 check(colMeans(z),list(ex$mu,ha$mu,kg$mu,yd$mean_t_ha)[[i]])
 check(apply(diff(z),2,sd),list(ex$change,ha$sd,kg$sd,yd$sd_change)[[i]])
}
check(apply(log(p),2,sd),ex$s)
titles <- c("Export unit value (USD/kg)","Production value (USD/ha)","Producer price (USD/kg)","Yield (t/ha)")
calc <- function(i,right){
 z <- series[[i]]
 data.frame(x=colMeans(log(z)),y=apply(if(right) diff(z)/z[-nrow(z),] else log(z),2,sd))
}
limits <- lapply(c(FALSE,TRUE),function(r) range(unlist(lapply(1:4,function(i) calc(i,r)$y))))
panel <- function(i,right=FALSE,eight=FALSE){
 d <- calc(i,right)
 f <- lm(log(y)~x,d)
 V <- if(i==1) sandwich::vcovCL(f,cluster=ex$prefix,type="HC1") else sandwich::vcovHC(f,type="HC3")
 b <- unname(coef(f)[2])
 ci <- b+c(-1,1)*qt(.975,if(i==1) 40 else nrow(d)-2)*sqrt(V[2,2])
 label <- sprintf("N = %d    Slope %.3f [%.3f, %.3f]",nrow(d),b,ci[1],ci[2])
 title <- paste(LETTERS[if(eight) 2*i-1+right else i]," ",titles[i])
 message(title,"  ",label)
 ggplot(d,aes(x,y))+
   geom_point(size=1.35,colour="#164C62",alpha=.62)+
   geom_smooth(method="lm",formula=y~x,se=FALSE,colour="#BD4929",linewidth=.8)+
   scale_y_log10(limits=limits[[1+right]],breaks=c(.025,.05,.1,.2,.4,.8,1.6,3.2,6.4,12.8))+
   labs(title=title,subtitle=label,x="Mean of log levels",
        y=if(right) "SD of proportional changes" else "SD of log levels")+
   theme_bw(base_size=11)+theme(panel.grid.minor=element_blank(),plot.title=element_text(face="bold",size=12),
     plot.subtitle=element_text(size=9.5),axis.text=element_text(colour="#293743"))
}
four <- wrap_plots(lapply(1:4,panel),ncol=2)
if(preview) eight <- wrap_plots(lapply(1:8,function(j)panel(ceiling(j/2),j%%2==0,TRUE)),ncol=2)+
 plot_annotation(title="Dispersion of log levels and annual proportional changes",
 subtitle="World series, 1961–2024 for exports and yields, 1991–2024 for production values and producer prices. Prices in 2014–2016 USD.",
 caption=paste("Left column shows SD(log X). Right column shows SD of annual changes divided by the preceding level, (Xₜ − Xₜ₋₁)/Xₜ₋₁.",
 "Both columns use logarithmic vertical axes. Slopes relate log SD to mean log level. Brackets give 95% confidence intervals",
 "clustered by three-digit CPC group for exports and calculated with HC3 standard errors for the other series.",sep="\n"),
 theme=theme(plot.title=element_text(face="bold"),plot.caption=element_text(hjust=0,size=10)))
ggsave(targets[1],four,width=9,height=5.9,device=cairo_pdf)
if(preview) ggsave(targets[2],eight,width=10,height=13,device=cairo_pdf)
