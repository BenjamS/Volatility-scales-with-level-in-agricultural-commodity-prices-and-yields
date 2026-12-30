# Rscript --vanilla figures.R DATA_DIRECTORY NEW_FIGURE_DIRECTORY
args <- commandArgs(TRUE)
stopifnot(length(args)==2L,!file.exists(args[2]),dir.create(args[2]))
out <- function(n) file.path(args[2],n)
read <- function(n) read.csv(file.path("ARER_submission/arer-figures/data",paste0(n,".csv")))
stage <- function(n) read.csv(file.path("ARER_submission/stage3",n))
ledger <- list()
record <- function(title,m) {
  z <- summary(m)
  ledger[[title]] <<- data.frame(panel=title,n=nobs(m),slope=unname(coef(m)[2]),R2=z$r.squared,adj_R2=z$adj.r.squared)
}
g <- c("Animal products","Cereals & roots","Fruit & vegetables","Industrial, feed & other",
       "Pulses, nuts & oils","Sugar, spices & beverages")
fill <- c("#2584BB","#F4B739","#2A9978","#737291","#B6549A","#C64A22")
shape <- c(21,24,22,23,25,4)
ink <- "#132F44"
dimcol <- "#405669"
base <- function(fn,h) {
  cairo_pdf(fn,width=6.5,height=h,family="Fira Sans",pointsize=9)
  par(mar=rep(0,4),xaxs="i",yaxs="i",col=ink,fg=ink)
  plot.new()
  plot.window(c(0,6.5),c(0,h))
}
txt <- function(x,y,s,sz=1,just=0,b=FALSE,col=ink,rot=0) {
  text(x,y,s,cex=sz,adj=c(just,.5),font=if(b)2 else 1,col=col,srt=rot)
}
dots <- function(x,y,i,size=1) {
  cross <- i==6
  points(x,y,pch=shape[i],bg=adjustcolor(fill,.82)[i],
         col=ifelse(cross,fill[6],adjustcolor(ink,.8)),cex=size,
         lwd=ifelse(cross,1.15,.50))
}
panel <- function(data,left,bot,height,title,units,xlim,ylim,xt,yt,labels) {
  a <- log(data$mu)
  b <- log(data$sd)
  model <- lm(b~a)
  slope <- unname(coef(model)[2])
  stopifnot(all(data$mu>min(xlim) & data$mu<max(xlim)),
     all(data$sd>min(ylim)&data$sd<max(ylim)))
  record(title,model)
  right <- left+2.58
  top <- bot+height
  X <- function(z) left+2.58*(log(z)-log(xlim[1]))/diff(log(xlim))
  Y <- function(z) bot+height*(log(z)-log(ylim[1]))/diff(log(ylim))
  txt(left-.48,top+.34,title,1.13,0,TRUE)
  txt(left-.48,top+.145,sprintf("N = %d      a = %.3f      Adj. R² = %.3f",length(a),slope,summary(model)$adj.r.squared),.94,col=dimcol)
  segments(X(xt),bot,X(xt),top,col="#DAE3E8",lwd=.58)
  segments(left,Y(yt),right,Y(yt),col="#DAE3E8",lwd=.58)
  txt(X(xt),bot-.103,as.character(xt),.84,.5,col=dimcol)
  txt(left-.05,Y(yt),as.character(yt),.84,1,col=dimcol)
  txt(left+1.29,bot-.29,paste0("Mean (",units,")"),.95,.5)
  txt(left-.46,bot+height/2,paste0("SD of annual changes (",units,")"),.90,.5,rot=90)
  xx <- range(a)
  lines(X(exp(xx)),Y(exp(coef(model)[1]+slope*xx)),lwd=1.8,col=ink)
  group <- match(data$group,g)
  stopifnot(!anyNA(group),all(group %in% 1:6))
  dots(X(data$mu),Y(data$sd),group,.91)
  for(z in labels) {
    j <- match(as.numeric(z[1]),data$id)
    stopifnot(!is.na(j))
    from <- X(data$mu[j])
    fy <- Y(data$sd[j])
    to <- X(as.numeric(z[3]))
    ty <- Y(as.numeric(z[4]))
    direction <- if(to<from) -1 else 1
    segments(from,fy,to,ty,col="white",lwd=1.95)
    segments(from,fy,to,ty,col=dimcol,lwd=.7)
    points(from,fy,pch=21,col="white",bg="white",cex=1.2)
    dots(from,fy,group[j],1.05)
    txt(to+direction*.04,ty,z[2],.87,as.numeric(direction<0),TRUE)
  }
}

# Place leaders in data coordinates. Use the same crops throughout.
callouts <- function(vanilla,coffee,tea,maize) {
  list(c(692,"Vanilla",vanilla),c(656,"Green coffee",coffee),
       c(667,"Tea leaves",tea),c(56,"Maize",maize))
}

p <- stage("diagnostics/results/items.csv")
groups <- stage("figure-options/results/groups.csv")
p$group <- groups$group[match(p$id,groups$id)]
p$sd <- p$change
kg <- read("kg")
ha <- read("ha")
ids <- c(15,27,116,56,44,176)
names6 <- c("Wheat","Rice","Potatoes","Maize","Barley","Dry beans")
colors <- c("#1467A1","#B14416","#008269","#8546A1","#966306","#B62762")
symbols6 <- c(16,17,15,18,3,4)
pr <- read.csv(file.path(args[1],"national_prices.csv"))
ref <- stage("country-windows/results/anchor_models.csv")
nat <- read("illustrated")
stopifnot(identical(kg$id,ha$id),nrow(kg)==151,nrow(p)==304)
countryfit <- function(x,y,k,price){
  fit <- lm(log(y)~log(x))
  refrow <- if(price) subset(ref,variable=="price"&start==1991&end==2024&measure=="changes"&crop_id==ids[k]) else
    subset(ref,variable=="yield"&start==2004&end==2013&measure=="levels"&crop_id==ids[k])
  stopifnot(nrow(refrow)==1,nobs(fit)==refrow$N,abs(coef(fit)[2]-refrow$a)<1e-7,
    abs(summary(fit)$adj.r.squared-refrow$adj_R2)<1e-7)
  record(paste(if(price)"1C" else "2C",names6[k]),fit)
  fit
}
axes <- function(x,y,l,b,w,h,xt,yt,fs=.85){
  tr <- function(z,lim) (log(z)-log(lim[1]))/diff(log(lim))
  X <- function(t) l+w*tr(t,x)
  Y <- function(t) b+h*tr(t,y)
  segments(X(xt),b,X(xt),b+h,col="#DAE3E8",lwd=.6)
  segments(l,Y(yt),l+w,Y(yt),col="#DAE3E8",lwd=.6)
  fmt <- function(q) vapply(q,function(t)format(t,scientific=FALSE,trim=TRUE),"")
  txt(X(xt),b-.093,fmt(xt),fs,.5,col=dimcol)
  txt(l-.045,Y(yt),fmt(yt),fs,1,col=dimcol)
  list(X=X,Y=Y)
}
linefit <- function(fit,x,ax,col) {
  xx <- range(x)
  yy <- exp(coef(fit)[1]+coef(fit)[2]*log(xx))
  segments(ax$X(xx[1]),ax$Y(yy[1]),ax$X(xx[2]),ax$Y(yy[2]),col=col,lwd=1.6)
}
fig1 <- function(anyE){
 panel(p,.54,6.24,1.39,"A   World export unit value","USD/kg",c(.045,97),c(.008,42),c(.1,.5,2,10,50),c(.02,.1,.5,2,10),
       callouts(c(6,26),c(.76,3.2),c(8,.088),c(.93,.016)))
 panel(kg,3.84,6.24,1.39,"B1   World production value per kg","USD/kg",c(.015,11),c(.001,3),c(.02,.1,.5,2,10),c(.002,.01,.05,.2,1),
       callouts(c(1.3,1.95),c(.38,1.02),c(2.65,.026),c(.107,.29)))
 panel(ha,.54,4.05,1.34,"B2   Production value per hectare","USD/ha",c(24,60000),c(5,12500),c(50,250,1000,5000,25000),c(10,50,250,1000,5000),
       callouts(c(215,470),c(1700,22),c(10300,80),c(764,2260)))

 txt(3.76,5.51,"Commodity groups in A, B1 and B2",1.11,0,TRUE)
 for(j in 1:6){
   yy <- 5.22-.24*(j-1)
   dots(3.83,yy,j,1.20)
   txt(4.00,yy,g[j],1.01)
 }
 segments(.07,3.62,6.42,3.62,col="#C4D3DF")
 txt(.06,3.43,"C   Implied producer prices by country, 1991–2024",1.14,0,TRUE)
 fl <- if(anyE) c("A","Other","E") else c("A","Other")
 if(anyE) pr$flag[pr$quantity_E>0] <- "E"
 stopifnot(setequal(unique(pr$flag),fl))
 cl <- c("#116A85B0","#916414B5","#C33725")
 sym <- c(16,17,4)
 txt(.06,3.20,"Output quantity",.91,0,TRUE)
 for(i in seq_along(fl)){
   xx <- if(anyE) c(1.37,2.98,4.56)[i] else c(1.56,3.86)[i]
   lab <- if(anyE) c("Official every year","Other, no E flags","Estimated in 1+ years") else c("Official every year","Mixed or other flags")
   points(xx,3.20,pch=sym[i],col=cl[i],cex=.95)
   txt(xx+.09,3.20,lab[i],.87)
 }
 txt(.08,1.65,"SD of annual changes (USD/kg)",.94,.5,rot=90)
 txt(3.4,.09,"Mean price (USD/kg)",.96,.5)
 lim <- function(z) exp(range(log(z))+c(-.07,.07)*diff(range(log(z))))
 ticks <- function(r) {
   s <- sort(as.vector(outer(c(1,2,5),10^(-5:3))))
   t <- s[s>=r[1]&s<=r[2]]
   t[unique(round(seq(1,length(t),length.out=min(length(t),3))))]
 }
 for(k in 1:6){
   z <- subset(pr,crop_id==ids[k])
   fit <- countryfit(z$mean,z$changes,k,TRUE)
   left <- .55+2.10*((k-1)%%3)
   bot <- if(k<4)1.77 else .36
   x <- lim(z$mean)
   y <- lim(c(z$changes,exp(fitted(fit))))
   ax <- axes(x,y,left,bot,1.64,.80,ticks(x),ticks(y),.78)
   txt(left-.21,bot+1.115,sprintf("%s   (N = %d)",names6[k],nrow(z)),1.00,0,TRUE)
   txt(left-.21,bot+.946,sprintf("a = %.3f    Adj. R² = %.3f",coef(fit)[2],summary(fit)$adj.r.squared),.837,col=dimcol)
   linefit(fit,z$mean,ax,ink)
   for(i in seq_along(fl)){
     sub <- subset(z,flag==fl[i])
     if(nrow(sub)) points(ax$X(sub$mean),ax$Y(sub$changes),pch=sym[i],cex=c(.65,.69,.97)[i],col=cl[i])
   }
 }
}

main <- paste("Figure 1. Fluctuation scaling in agricultural prices and production values.",
 "Lines relate the SD of annual changes to the arithmetic mean level by ordinary least squares on logarithmic axes.",
 "A shows world export value per kg for 304 products in 1961–2024.",
 "B1 and B2 divide world gross production value by output and harvested area, respectively, for 151 crops in 1991–2024.",
 "C shows value per kg across countries and territories within each crop. Each point represents one national series.",
 "FAOSTAT flags all gross production values as estimated. Symbols in C classify the output quantities used as denominators.")
caps <- paste(main,c("Circles indicate official quantities every year and triangles all other histories. No series was estimated throughout.",
 "Circles indicate official quantities every year, crosses at least one estimated quantity and triangles all other histories."),
 "All values use constant 2014–2016 US dollars based on the World Bank Manufactures Unit Value Index.")
writeLines(paste(caps,collapse="\n\n"),out("captions.md"))
for(i in 1:2){
 name <- c("figure-1","figure-1-any-E")[i]
 base(out(paste0(name,".pdf")),8.14)
 fig1(i==2)
 dev.off()
 cairo_pdf(out(paste0(name,"-captioned.pdf")),width=8.5,height=11,family="Fira Sans",pointsize=9)
 par(mar=rep(0,4),xaxs="i",yaxs="i",col=ink,fg=ink)
 plot.new()
 plot.window(c(-1,7.5),c(-2.28,8.72))
 fig1(i==2)
 lines <- ""
 for(word in strsplit(caps[i]," ")[[1]]){
   j <- length(lines)
   nextline <- trimws(paste(lines[j],word))
   if(strwidth(nextline,cex=1.02)>6.45) lines <- c(lines,word) else lines[j] <- nextline
 }
 stopifnot(length(lines)<=11)
 for(j in seq_along(lines)) txt(.025,-.14-.172*(j-1),lines[j],1.02)
 dev.off()
}
est <- do.call(rbind,ledger)
old <- read.csv("ARER_submission/arer-figures/plots/plot-estimates.csv")
stopifnot(nrow(est)==9,max(abs(est$slope-old$slope[1:9]))<1e-8,max(abs(est$adj_R2-old$adj_R2[1:9]))<1e-8)
write.csv(est,out("plot-estimates.csv"),row.names=FALSE)
