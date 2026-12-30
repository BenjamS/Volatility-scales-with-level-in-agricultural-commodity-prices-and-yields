# Runs after check.R, supplying its results directory. Never replace files.
args <- commandArgs(TRUE)
stopifnot(length(args)==1)
source("ARER_submission/stage3/country-windows/inputs.R")
load_table <- function(s) fread(file.path(args[1],paste0(s,".csv")))
out <- function(s) {
  f <- file.path(args[1],s)
  stopifnot(!file.exists(f))
  f
}
w <- load_table("world")
nat <- load_table("country")
nat[,status:=fifelse(official==end-start+1,"official",fifelse(estimated==end-start+1,"estimated","other"))]
byflag <- nat[,.(N=.N,small=sum(relative<.01),median_relative=median(relative)),by=.(start,end,status)]
fwrite(byflag,out("by_flag.csv"))
d <- fread("Data/Production_Crops_Livestock_E_All_Data.csv",check.names=TRUE,encoding="UTF-8")
d <- d[Area.Code==5000 & Element.Code==5412][match(w$id,Item.Code)]
stopifnot(all(w$item==d$Item))
z <- as.matrix(d[,paste0("Y",years),with=FALSE])/1000
ok <- as.matrix(d[,paste0("Y",years,"F"),with=FALSE])=="A"
stopifnot(all(rowSums(ok)==w$official))
check <- function(label,good,m=w$mean_t_ha,s=w$sd_change) {
  x <- log(m[good])
  y <- log(s[good])
  f <- lm(y~x)
  a <- unname(coef(f)[2])
  radius <- qt(.975,length(x)-2)*sqrt(sandwich::vcovHC(f,type="HC3")[2,2])
  data.table(label,N=length(x),a,lower=a-radius,upper=a+radius,R2=summary(f)$r.squared)
}
dz <- changes(z)
pair <- ok[,-1]&ok[,-ncol(z)]
dz[!pair] <- NA_real_
oz <- z
oz[!ok] <- NA_real_
results <- rbindlist(list(check("all",rep(TRUE,nrow(w))),
        check("at_least_half_A",w$official>=32),
        check("all_A",w$official==64),check("all_E",w$estimated==64),
        check("exclude_all_E",w$estimated<64),
        check("same_items_10_pairs",rowSums(pair)>=10),
        check("A_only_10_pairs",rowSums(pair)>=10,rowMeans(oz,na.rm=TRUE),apply(dz,1,sd,na.rm=TRUE))))
print(results)
fwrite(results,out("world_flags.csv"))
# Two examples with strong trends, plus the full distribution by reporting status.
ink <- "#18334B"
gray <- "#486177"
line <- "#D8E1E8"
green <- "#067970"
orange <- "#AD4B1A"
cairo_pdf(out("yield-variation.pdf"),width=10,height=8.2,pointsize=11,family="Fira Sans")
par(mar=rep(0,4),xaxs="i",yaxs="i",fg=ink,col=ink)
plot.new()
plot.window(c(0,10),c(0,8.2))
txt <- function(x,y,l,size=1,c=ink,b=FALSE,a=0) text(x,y,l,cex=size,col=c,font=if(b) 2 else 1,adj=c(a,.5))
txt(.37,7.86,"Annual fluctuations beneath long-run yield trends",1.55,ink,TRUE)
txt(.37,7.48,"FAOSTAT World yields, 1961–2024     /     Two crops with strong linear trends",1.05,gray)
for(i in 1:2) {
  name <- c("Rice","Wheat")[i]
  j <- match(name,w$item)
  x <- z[j,]
  left <- .8+4.68*(i-1)
  X <- function(t) left+(t-1961)*4.05/63
  L <- function(y) 5.12+(y-.7)*1.6/4.5
  D <- function(y) 4.24+.54*y/.31
  txt(left,7.09,sprintf("%s     /     Linear trend R² = %.3f",name,w$trend_R2[j]),1.1,ink,TRUE)
  segments(left,L(1:5),left+4.05,L(1:5),col=line)
  txt(left-.1,L(1:5),1:5,.83,gray,FALSE,1)
  lines(X(years),L(x),col=green,lwd=2)
  lines(X(years),L(fitted(lm(x~years))),col=ink,lty=2,lwd=1.5)
  txt(left,4.94,sprintf("SD of annual changes / mean level = %.2f%%",100*w$relative[j]),.94,ink,TRUE)
  ticks <- c(-.2,0,.2)
  segments(left,D(ticks),left+4.05,D(ticks),col=line)
  txt(left-.1,D(ticks),ticks,.78,gray,FALSE,1)
  segments(X(years[-1]),D(0),X(years[-1]),D(diff(x)),col=ifelse(diff(x)<0,orange,green),lwd=2.4)
  yrs <- c(1961,1980,2000,2024)
  txt(X(yrs),3.57,yrs,.82,gray,FALSE,.5)
}
txt(.37,3.26,"Top rows show yields and fitted linear trends in t/ha. Bars show the annual changes in t/ha.",.93,gray)
segments(.37,3.05,9.64,3.05,col=line)
txt(.37,2.77,"Very small fluctuations are concentrated in estimated national series",1.22,ink,TRUE)
txt(.37,2.46,"Country–crop pairs in the 2015–2024 regressions with SD of annual changes below 1% of mean yield",.97,gray)
tab <- byflag[start==2015][match(c("estimated","other","official"),status)]
for(i in 1:3) {
  y <- 2.03-.44*(i-1)
  txt(.38,y,c("Estimated every year","Other flag patterns","Official every year")[i],.94)
  rect(2.6,y-.1,7.76,y+.1,col="#E8EFF2",border=NA)
  rate <- tab$small[i]/tab$N[i]
  rect(2.6,y-.1,2.6+5.16*rate/.5,y+.1,col=c(orange,gray,green)[i],border=NA)
  txt(7.91,y,sprintf("%d / %d   (%.1f%%)",tab$small[i],tab$N[i],100*rate),.94,ink,TRUE)
}
txt(.37,.67,"The 1% cutoff is a diagnostic choice. The groups differ in crops and countries, so the comparison does not isolate",.93,gray)
txt(.37,.42,"the effect of FAO estimation. A smooth series alone cannot establish whether its fluctuations are random.",.93,gray)
invisible(dev.off())
