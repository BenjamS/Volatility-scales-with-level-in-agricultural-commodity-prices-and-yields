# Two figure pages and a supplementary set of crop-by-crop tables.
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(TRUE)
stopifnot(length(args)==2L,dir.exists(args[2]))
load_result <- function(s) fread(file.path(args[1],paste0(s,".csv")))
file_out <- function(name) {
  f <- file.path(args[2],name)
  stopifnot(!file.exists(f))
  f
}
w <- load_result("windows")
m <- load_result("anchor_models")
l <- load_result("lengths")
d <- load_result("replication_screen")[eligible==TRUE]
r <- load_result("replication")
sh <- load_result("shared_summary")
ink <- "#163047"
muted <- "#486178"
rule <- "#D5E0E6"
teal <- "#007469"
rust <- "#A7491A"
ocean <- "#365BAC"
page <- function(width,height) {
  par(mar=rep(0,4),xaxs="i",yaxs="i",fg=ink,col=ink)
  plot.new()
  plot.window(c(0,width),c(0,height))
}
txt <- function(x,y,z,s=1,c=ink,b=FALSE,a=0,...) {
  text(x,y,z,cex=s,col=c,font=if(b) 2 else 1,adj=c(a,.5),...)
}
fmt <- function(x) sprintf("%.3f",x)
cairo_pdf(file_out("figures.pdf"),width=11,height=8,pointsize=11,family="Fira Sans")
page(11,8)
txt(.48,7.58,"National yield variability in the three original crops",1.6,ink,TRUE)
txt(.48,7.17,"2004–2013    /    Each point is a country or territory. Both axes use logarithmic scales.",1.04,muted)
for(j in 1:3) {
  k <- c("Wheat","Rice","Potatoes")[j]
  u <- d[crop==k]
  v <- r[crop==k]
  clr <- c(teal,ocean,rust)[j]
  left <- .99+(j-1)*3.25
  right <- left+3
  txt(left,6.69,paste0(k,"   ·   N = ",nrow(u)),1.21,clr,TRUE)
  txt(left,6.35,sprintf("b = %.3f      a = %.3f      R² = %.3f",v$b,v$a,v$R2),.94,ink)
  X <- function(x) left+3*(x+.4)/2.17
  Y <- function(y) 2.63+3.48*(y+3.1)/5.6
  xt <- c(.5,1,2,5,10,20,50)
  yt <- -3:2
  segments(X(log10(xt)),2.63,X(log10(xt)),6.11,col=rule)
  segments(left,Y(yt),right,Y(yt),col=rule)
  txt(X(log10(xt)),2.46,xt,.83,muted,FALSE,.5)
  if(j==1) {
    txt(.89,Y(yt),c("0.001","0.01","0.1","1","10","100"),.8,muted,FALSE,1)
    txt(.19,4.36,"Yield variance (t²/ha²)",1,ink,TRUE,.5,srt=90)
  }
  x <- log10(u$mean)
  y <- 2*log10(u$levels)
  stopifnot(all(Y(y)>2.63 & Y(y)<6.11))
  z <- range(x)
  lines(X(z),Y(v$intercept_paper+v$b_paper*z),col=muted,lwd=1.9,lty=2)
  points(X(x),Y(y),pch=21,col="white",bg=adjustcolor(clr,.72),cex=1.02,lwd=.55)
  lines(X(z),Y(v$intercept_b+v$b*z),col=clr,lwd=2.6)
  txt(left,1.74,sprintf("Published    N = %d     b = %.3f",v$N_paper,v$b_paper),.99,muted)
  txt(left,1.39,sprintf("Current b    95%% CI [%.3f, %.3f]",v$b_lower,v$b_upper),.99,clr,TRUE)
}
txt(5.73,2.11,"Mean yield (t/ha)",1.01,ink,TRUE,.5)
segments(.47,1.11,10.57,1.11,col=rule)
txt(.47,.89,"Solid lines use the repository’s FAOSTAT series. Dashed lines use the rounded coefficients in Döring et al. (2015), Table 1.",.98)
txt(.47,.57,"The variance exponent b is twice the SD exponent a. Intervals use HC3 standard errors. Country samples differ by crop.",.96)
txt(.47,.26,"Complete ten-year series, mean harvested area ≥ 10,000 ha and the published rounding and repetition screens.",.93,muted)
page(11,8)
txt(.48,7.58,"How much does the choice of years matter?",1.6,ink,TRUE)
txt(.48,7.16,"Each window gives one median SD exponent across qualifying crop items. A value of 1 means proportional scaling.",1,muted)
for(j in 1:4) {
  price <- j%%2==1
  kind <- if(price) "price" else "yield"
  how <- if(j<3) "levels" else "changes"
  clr <- if(price) teal else rust
  a <- l[variable==kind & measure==how][order(years)]
  b <- w[variable==kind & measure==how & end==2024][order(years)]
  left <- if(price) .96 else 6.05
  top <- if(j<3) 6.33 else 3.68
  bot <- top-1.99
  right <- left+4.46
  X <- function(x) left+4.46*(x-10)/(max(a$years)-10)
  Y <- function(y) bot+1.99*(y-.55)/.79
  xt <- if(price) c(10,15,20,25,30,34) else c(10,20,30,40,50,64)
  yt <- seq(.6,1.3,.1)
  txt(left,top+.26,paste(if(price) "Implied prices" else "Yields","  /  ",if(j<3) "Levels" else "Annual changes"),1.11,clr,TRUE)
  segments(left,Y(yt),right,Y(yt),col=rule)
  txt(left-.1,Y(yt),sprintf("%.1f",yt),.77,muted,FALSE,1)
  txt(X(xt),bot-.12,xt,.81,muted,FALSE,.5)
  polygon(c(X(a$years),rev(X(a$years))),c(Y(a$min_a),rev(Y(a$max_a))),col=adjustcolor(clr,.19),border=NA)
  segments(left,Y(1),right,Y(1),col=muted,lty=2)
  lines(X(a$years),Y(a$middle_a),col=clr,lwd=2.6)
  points(X(b$years),Y(b$median_a),col=ink,pch=16,cex=.52)
}
txt(.28,4.04,"Median SD exponent a",1,ink,TRUE,.5,srt=90)
txt(5.7,1.22,"Window length in years",1,ink,TRUE,.5)
txt(.48,.88,"Shading spans the smallest to largest median across start dates. The line traces their median. Dots mark windows ending in 2024.",.96)
txt(.48,.55,"Windows overlap and samples can change. The shaded range describes date sensitivity and has no confidence level.",.94)
txt(.48,.25,"FAOSTAT    /    325 price windows from 1991–2024 and 1,540 yield windows from 1961–2024. At least 20 reporting units per crop.",.91,muted)
invisible(dev.off())

sel <- m[(start==2004 & end==2013)|(start==1994 & end==2013)|
          (end==2024 & start%in%c(1961,1991,2005,2010,2015))]
fwrite(sel,file_out("crop-tables.csv"))
sets <- unique(sel[,.(variable,start,end)])[order(end,-start,variable)]
cairo_pdf(file_out("crop-tables.pdf"),width=8.5,height=11.7,pointsize=10,family="Fira Sans")
for(i in seq_len(nrow(sets))) {
  v <- sets[i]
  price <- v$variable=="price"
  clr <- if(price) teal else rust
  page(8.5,11.7)
  u <- sel[variable==v$variable & start==v$start & end==v$end]
  a <- u[measure=="levels"][order(-N,crop)]
  lookup <- a$crop_id
  z <- u[measure=="changes"][match(lookup,crop_id)]
  stopifnot(all(a$N==z$N),nrow(a)<=58)
  txt(.33,11.32,sprintf("Table S%d     /     %s, %d–%d",i,if(price) "Implied prices" else "Crop yields",v$start,v$end),1.46,clr,TRUE)
  txt(.33,10.99,sprintf("%d crops    ·    %s country–crop pairs    ·    Median a for levels  %.3f    ·    Median a for changes  %.3f",
       nrow(a),format(sum(a$N),big.mark=","),median(a$a),median(z$a)),.96)
  txt(4.55,10.63,"Levels",1.01,clr,TRUE,.5)
  txt(6.99,10.63,"Annual changes",1.01,clr,TRUE,.5)
  txt(.33,10.38,"FAO crop item",.89,ink,TRUE)
  txt(3.02,10.38,"N",.89,ink,TRUE,1)
  for(left in c(3.23,5.68)) {
    txt(left+.39,10.38,"a",.88,ink,TRUE,1)
    txt(left+1.18,10.38,"95% CI",.88,ink,TRUE,.5)
    txt(left+2.35,10.38,"R²",.88,ink,TRUE,1)
  }
  y <- 10.15-(seq_len(nrow(a))-1)*min(.222,9.01/(nrow(a)-1))
  rect(.27,y-.078,8.18,y+.078,col=rep(c("#F0F5F8","white"),length.out=nrow(a)),border=NA)
  nm <- a$crop
  nm[a$crop_id==403] <- "Onions and shallots, dry"
  nm[a$crop_id==401] <- "Chillies and peppers, green"
  txt(.33,y,nm,.805)
  txt(3.02,y,a$N,.8,muted,FALSE,1)
  for(j in 1:2) {
    left <- c(3.23,5.68)[j]
    b <- if(j==1) a else z
    txt(left+.39,y,fmt(b$a),.82,clr,TRUE,1)
    txt(left+1.18,y,sprintf("[%.3f, %.3f]",b$lower,b$upper),.79,ink,FALSE,.5)
    txt(left+2.35,y,fmt(b$R2),.8,muted,FALSE,1)
  }
  segments(.28,.94,8.18,.94,col=rule)
  txt(.33,.78,"N counts countries and territories. Each crop has its own log–log fit against mean level. Variance exponent b = 2a.",.83)
  txt(.33,.57,"Intervals use HC3 and t critical values. Complete series and mean harvested area ≥ 10,000 ha. Long item names abbreviated.",.81)
  txt(.33,.36,if(price) "FAOSTAT estimated current USD value divided by tonnes, deflated with World Bank MUV. Units are 2014–2016 USD/kg." else
    "FAOSTAT yields in t/ha. Exclude series with rounded yields or identical adjacent values in ≥ 20% of window years.",.81,muted)
}
invisible(dev.off())
