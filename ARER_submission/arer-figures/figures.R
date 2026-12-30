# From the repository root, run Rscript --vanilla ARER_submission/arer-figures/figures.R
# With no arguments refresh only the working graphics and captions. Existing result CSVs stay untouched.
args <- commandArgs(TRUE)
working <- "ARER_submission/arer-figures"
if(!length(args)) args <- file.path(working,c("data","plots"))
stopifnot(length(args)==2L,dir.exists(args[1]))
if(!file.exists(args[2])) stopifnot(dir.create(args[2]))
live <- normalizePath(args[2])==normalizePath(file.path(working,"plots"),mustWork=FALSE)
if(!live) stopifnot(!length(list.files(args[2])))
out <- function(n) file.path(args[2],n)
read <- function(n) read.csv(file.path(args[1],paste0(n,".csv")))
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
  txt(left-.46,bot+height/2,paste0("SD of annual changes (",units,")"),.81,.5,rot=90)
  xx <- range(a)
  lines(X(exp(xx)),Y(exp(coef(model)[1]+slope*xx)),lwd=1.8,col=ink)
  reference(model,list(X=X,Y=Y,xlim=xlim,ylim=ylim))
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
ids <- c(15,27,116,56,125,176)
names6 <- c("Wheat","Rice","Potatoes","Maize","Cassava","Dry beans")
pr <- read("panel-1d")
stopifnot(nrow(pr)==269, all(pr$value_E==34))
# FAOSTAT area codes for the countries and territories in the price and yield panels.
# Custom geographic groups shared by Figures 1D and 2C.
# CWANA = Central and West Asia and North Africa. Include Türkiye, Russia,
# Afghanistan, the South Caucasus and Cyprus. Pakistan belongs to South Asia.
regions <- list(
  "East Asia" = c(41,110,116,117,141,214),
  "N Amer/Eur/Aus/NZ" = c(33,231,10,156,162,211,229,11,57,255,80,27,98,167,54,63,67,68,79,84,97,104,106,119,126,150,154,173,174,146,183,199,198,203,210,230,3,256),
  "Latin Am & Carib" = c(9,23,19,21,40,44,48,56,58,60,95,138,166,169,170,207,234,49,89,93,157,236,91),
  "CWANA & Russia" = c(4,59,102,105,112,121,143,194,222,249,2,103,212,299,124,223,185,1,52,50,73,108,113,208,235,213),
  "SE Asia" = c(28,101,115,120,131,171,176,216,237),
  "South Asia" = c(16,18,100,149,38,165),
  "Sub-Saharan Africa" = c(61,250,53,20,233,29,35,32,46,107,75,81,90,114,129,133,144,147,158,159,184,195,202,217,215,178,238,7,39,209,74,175,122,130,136,197,201,226,251,181,123)
)
region_ids <- unlist(regions,use.names=FALSE)
nat <- read("panel-2c")
stopifnot(!anyDuplicated(region_ids),all(union(pr$country_id,nat$country_id) %in% region_ids))
region_index <- function(x) rep(seq_along(regions),lengths(regions))[match(x,region_ids)]
pr$region <- region_index(pr$country_id)
nat$region <- region_index(nat$country_id)
stopifnot(nrow(nat)==479,!anyNA(nat$region),all(nat$flag%in%c("A","Other","E")),
          all((nat$flag=="A")==(nat$official==10)),all((nat$flag=="E")==(nat$estimated==10)))
# Colour identifies geography. Shape independently encodes quantity flags.
region_cols <- c("#1469C5","#8C4ABF","#008263","#E0620B","#374151","#CD489B","#C09504")
stopifnot(length(region_cols)==length(regions), !anyNA(pr$region),
          all((pr$flag=="A")==(pr$quantity_A==34)),all(pr$quantity_E<34))
ref <- stage("country-windows/results/anchor_models.csv")
stopifnot(identical(kg$id,ha$id),nrow(kg)==151,nrow(p)==304)
countryfit <- function(x,y,k,price){
  fit <- lm(log(y)~log(x))
  refrow <- if(price) subset(ref,variable=="price"&start==1991&end==2024&measure=="changes"&crop_id==ids[k]) else
    subset(ref,variable=="yield"&start==2004&end==2013&measure=="levels"&crop_id==ids[k])
  stopifnot(nrow(refrow)==1,nobs(fit)==refrow$N,abs(coef(fit)[2]-refrow$a)<1e-7,
    abs(summary(fit)$adj.r.squared-refrow$adj_R2)<1e-7)
  record(paste(if(price)"1D" else "2C",names6[k]),fit)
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
  list(X=X,Y=Y,xlim=x,ylim=y)
}
linefit <- function(fit,x,ax,col) {
  xx <- range(x)
  yy <- exp(coef(fit)[1]+coef(fit)[2]*log(xx))
  segments(ax$X(xx[1]),ax$Y(yy[1]),ax$X(xx[2]),ax$Y(yy[2]),col=col,lwd=1.6)
}
country_lines <- function(fit,x,ax){
  linefit(fit,x,ax,ink)
  reference(fit,ax,"32")
}
reference <- function(fit,ax,pattern="13"){
  # The centroid uses only the observations fitted in this panel.
  centre <- colMeans(model.frame(fit))
  ratio <- exp(centre[1]-centre[2])
  # Clip the reference to this subplot in data coordinates.
  xx <- c(max(ax$xlim[1],ax$ylim[1]/ratio),min(ax$xlim[2],ax$ylim[2]/ratio))
  yy <- ratio*xx
  stopifnot(xx[2]>xx[1],abs(diff(log(yy))/diff(log(xx))-1)<1e-10,
            abs(log(ratio)+centre[2]-centre[1])<1e-10)
  segments(ax$X(xx[1]),ax$Y(yy[1]),ax$X(xx[2]),ax$Y(yy[2]),
           lty=pattern,lend=if(pattern=="13") "round" else "butt",lwd=1.4,col="#C04832")
}
region_key <- function(){
 txt(.06,3.63,"Region",.90,0,TRUE)
 xx <- c(1.76,3.16,4.94,.13,1.76,3.16,4.94)
 for(i in seq_along(regions)){
   yy <- if(i<=3)3.63 else 3.425
   rect(xx[i]-.043,yy-.043,xx[i]+.043,yy+.043,col=region_cols[i],border=NA)
   lab <- names(regions)[i]
   txt(xx[i]+.09,yy,lab,.845)
 }
}
# Label positions in inches relative to the bottom left of the subplot.
tag <- function(ax,left,bot,x,y,name,tx,ty,color,world=FALSE){
  xp <- ax$X(x)
  yp <- ax$Y(y)
  tx <- left+tx
  ty <- bot+ty
  dir <- if(tx>xp) 1 else -1
  length <- sqrt((xp-tx)^2+(yp-ty)^2)
  stopifnot(length>.05)
  x0 <- xp+.038*(tx-xp)/length
  y0 <- yp+.038*(ty-yp)/length
  segments(x0,y0,tx,ty,col="white",lwd=1.9)
  segments(x0,y0,tx,ty,col=color,lwd=.75)
  if(world) points(xp,yp,pch=23,bg=color,col="white",cex=1.37,lwd=.8)
  else points(xp,yp,pch=1,col=color,cex=1.21,lwd=.65)
  txt(tx+.033*dir,ty,name,.80,as.numeric(dir<0),TRUE,col=color)
}
fig1 <- function(){
 panel(p,.54,6.67,1.39,"A   World export unit value","USD/kg",c(.045,97),c(.008,42),c(.1,.5,2,10,50),c(.02,.1,.5,2,10),
       c(callouts(c(6,26),c(.76,3.2),c(8,.088),c(.65,.014)),
         list(c(58,"Maize flour",1.85,.035))))
 panel(kg,3.84,6.67,1.39,"B   World production value per kg","USD/kg",c(.015,11),c(.001,3),c(.02,.1,.5,2,10),c(.002,.01,.05,.2,1),
       callouts(c(1.3,1.95),c(.38,1.02),c(2.65,.026),c(.107,.29)))
 panel(ha,.54,4.48,1.34,"C   World production value per hectare","USD/ha",c(24,60000),c(5,12500),c(50,250,1000,5000,25000),c(10,50,250,1000,5000),
       callouts(c(215,470),c(1700,22),c(10300,80),c(764,2260)))

 txt(3.76,5.95,"Commodity groups in A–C",1.09,0,TRUE)
 for(j in 1:6){
   yy <- 5.68-.24*(j-1)
   dots(3.83,yy,j,1.15)
   txt(4.00,yy,g[j],.99)
 }
 segments(.07,4.05,6.42,4.05,col="#C4D3DF")
 txt(.06,3.86,"D   Producer prices by country, 1991–2024",1.14,0,TRUE)
 region_key()
 fl <- c("A","Other")
 stopifnot(setequal(unique(pr$flag),fl))
 sym <- c(21,24)
 txt(.06,3.20,"Quantity flags",.91,0,TRUE)
 for(i in seq_along(fl)){
   xx <- c(1.38,3.16)[i]
   lab <- c("Official every year","Mixed or other flags")
   points(xx,3.20,pch=sym[i],col=ink,bg=ink,cex=.91)
   txt(xx+.09,3.20,lab[i],.87)
 }
 worldcol <- "#B32948"
 points(5.03,3.20,pch=23,col=worldcol,bg=worldcol,cex=1.05)
 txt(5.12,3.20,"World (reference)",.87)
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
   # The point from B is a reference only. Keep national fits and sample sizes fixed.
   world <- subset(kg,id==ids[k])
   stopifnot(nrow(world)==1)
   # Some crops have no qualifying countries in a region (e.g., wheat in SE Asia).
   stopifnot(all(z$region %in% seq_along(regions)))
   x <- lim(c(z$mean,world$mu))
   y <- lim(c(z$changes,world$sd,exp(fitted(fit))))
   ax <- axes(x,y,left,bot,1.64,.80,ticks(x),ticks(y),.78)
   txt(left-.21,bot+1.115,sprintf("%s   (N = %d)",names6[k],nrow(z)),1.00,0,TRUE)
   txt(left-.21,bot+.946,sprintf("a = %.3f    Adj. R² = %.3f",coef(fit)[2],summary(fit)$adj.r.squared),.837,col=dimcol)
   country_lines(fit,z$mean,ax)
   flag_index <- match(z$flag,fl)
   points(ax$X(z$mean),ax$Y(z$changes),pch=sym[flag_index],
          cex=c(.78,.83)[flag_index],bg=region_cols[z$region],col="white",lwd=.42)
   country <- c("Paraguay","Suriname","Japan","Colombia","Nigeria","Colombia")[k]
   cc <- z[z$country==country,]
   stopifnot(nrow(cc)==1)
   tag(ax,left,bot,cc$mean,cc$changes,country,c(.33,.32,1.18,1.02,.50,.63)[k],
       c(.71,.68,.76,.08,.72,.73)[k],ink)
   tag(ax,left,bot,world$mu,world$sd,"World",c(.69,.86,.77,.335,.91,.88)[k],
       c(.06,.09,.10,.73,.12,.07)[k],worldcol,TRUE)
 }
}

fig2 <- function(){
 w <- stage("yield-smoothness/results/world.csv")
 w$mu <- w$mean_t_ha
 w$sd <- w$sd_change
 w$group <- groups$group[match(w$id,groups$id)]
 # A single population in the world panel uses the same marker for all crops.
 f <- lm(log(sd)~log(mu),w)
 record("2A World yields",f)
 txt(.06,6.42,"A   World yields, 1961–2024",1.14,0,TRUE)
 txt(.06,6.22,sprintf("N = 151     a = %.3f     Adj. R² = %.3f",coef(f)[2],summary(f)$adj.r.squared),.96,col=dimcol)
 ax <- axes(c(.045,97),c(.009,7.5),.54,4.41,2.58,1.65,c(.1,.5,2,10,50),c(.02,.1,.5,2,5))
 linefit(f,w$mu,ax,ink)
 reference(f,ax)
 points(ax$X(w$mu),ax$Y(w$sd),pch=16,cex=.73,col="#106E83B0")
 crops <- c("Vanilla, raw","Wheat","Rice","Potatoes","Tea leaves","Sugar cane")
 for(j in seq_along(crops)){
   crop <- w[w$item==crops[j],]
   stopifnot(nrow(crop)==1)
   tag(ax,.54,4.41,crop$mu,crop$sd,c("Vanilla",crops[-1])[j],
       c(.59,1.41,1.79,1.83,.96,2.39)[j],c(.07,.13,.23,.58,1.26,.44)[j],ink)
 }
 txt(.09,5.24,"SD of annual changes (t/ha)",.9,.5,rot=90)
 txt(1.83,4.16,"Mean yield (t/ha)",.96,.5)
 txt(3.39,6.42,"B   Sensitivity to window length",1.14,0,TRUE)
 txt(3.39,6.22,"Median and min–max range across windows",.96,col=dimcol)
 r <- subset(stage("world-windows/summary.csv"),variable=="yield")
 X <- function(i) 4.03+(i-1)*.53
 Y <- function(a) 4.41+(a-.68)*4.8
 ticks <- seq(.7,1,.1)
 segments(3.84,Y(ticks),6.4,Y(ticks),col="#DDE5EB")
 txt(3.79,Y(ticks),sprintf("%.1f",ticks),.85,1,col=dimcol)
 txt(3.47,5.24,"SD exponent",.93,.5,rot=90)
 txt(X(1:5),4.31,c(10,15,20,32,64),.86,.5)
 txt(5.13,4.16,"Window length (years)",.96,.5)
 for(j in 1:2){
   u <- r[r$measure==c("levels","changes")[j],]
   xx <- X(1:5)+(j-1.5)*.105
   cc <- c("#B14416","#1467A1")[j]
   segments(xx,Y(u$minimum),xx,Y(u$maximum),col=cc,lwd=1.8)
   points(xx,Y(u$median),pch=c(17,16)[j],col=cc,cex=1.12)
   txt(if(j==1)4.52 else 5.85,if(j==1)5.86 else 4.56,c("Yield levels","Annual changes")[j],.91,.5,TRUE,col=cc)
 }
 segments(.07,4.05,6.42,4.05,col="#C4D3DF")
 txt(.06,3.86,"C   National yields within crops, 2004–2013",1.14,0,TRUE)
 region_key()
 fl <- c("A","Other","E")
 sym <- c(21,24,4)
 txt(.06,3.20,"Yield flags",.91,0,TRUE)
 for(i in 1:3){
   xx <- c(1.10,2.79,4.64)[i]
   points(xx,3.20,pch=sym[i],col=ink,bg=ink,cex=.91,lwd=1.2)
   txt(xx+.09,3.20,c("Official throughout","Mixed or other flags","Estimated throughout")[i],.87)
 }
 txt(.08,1.65,"SD of yield levels (t/ha)",.94,.5,rot=90)
 txt(3.4,.09,"Mean yield (t/ha)",.96,.5)
 lim <- function(z) exp(range(log(z))+c(-.07,.07)*diff(range(log(z))))
 ticks <- function(r) {
   s <- sort(as.vector(outer(c(1,2,5),10^(-5:3))))
   t <- s[s>=r[1]&s<=r[2]]
   t[unique(round(seq(1,length(t),length.out=min(length(t),3))))]
 }
 for(k in 1:6){
   z <- subset(nat,crop_id==ids[k])
   fit <- countryfit(z$mean_t_ha,z$sd_level,k,FALSE)
   left <- .55+2.10*((k-1)%%3)
   bot <- if(k<4)1.77 else .36
   x <- lim(z$mean_t_ha)
   y <- lim(c(z$sd_level,exp(fitted(fit))))
   ax <- axes(x,y,left,bot,1.64,.80,ticks(x),ticks(y),.78)
   txt(left-.21,bot+1.115,sprintf("%s   (N = %d)",names6[k],nrow(z)),1.00,0,TRUE)
   txt(left-.21,bot+.946,sprintf("a = %.3f    Adj. R² = %.3f",coef(fit)[2],summary(fit)$adj.r.squared),.837,col=dimcol)
   country_lines(fit,z$mean_t_ha,ax)
   for(i in 1:3){
     sub <- subset(z,flag==fl[i])
     if(!nrow(sub)) next
     xx <- ax$X(sub$mean_t_ha)
     yy <- ax$Y(sub$sd_level)
     if(i==3) {
       points(xx,yy,pch=4,cex=.97,col="white",lwd=2.35)
       points(xx,yy,pch=4,cex=.97,col=region_cols[sub$region],lwd=1.45)
     } else {
       points(xx,yy,pch=sym[i],cex=c(.72,.79)[i],bg=region_cols[sub$region],col="white",lwd=.4)
     }
   }
   country <- c("Rwanda","Mozambique","Canada","Congo","Haiti","Colombia")[k]
   cc <- z[z$country==country,]
   stopifnot(nrow(cc)==1)
   tag(ax,left,bot,cc$mean_t_ha,cc$sd_level,country,
       c(.61,.52,.79,.99,.90,1.17)[k],c(.07,.05,.74,.055,.085,.095)[k],ink)
 }
}
# Use the working manuscript captions for the standalone preview too.
source_lines <- readLines(file.path(dirname(working),"arer.qmd"),warn=FALSE)
caps <- vapply(1:2,function(i){
  marker <- sprintf("](arer-figures/plots/figure-%d.pdf)",i)
  line <- source_lines[startsWith(source_lines,"![") & grepl(marker,source_lines,fixed=TRUE)]
  stopifnot(length(line)==1)
  caption <- substr(line,3,regexpr(marker,line,fixed=TRUE)[1]-1)
  paste0("Figure ",i,". ",gsub("@doering2015taylor","Döring et al. (2015)",caption,fixed=TRUE))
},character(1))
writeLines(paste(caps,collapse="\n\n"),out("captions.md"))
for(i in 1:2){
 h <- c(8.57,6.63)[i]
 render <- list(fig1,fig2)[[i]]
 base(out(paste0("figure-",i,".pdf")),h)
 render()
 dev.off()
}
est <- do.call(rbind,ledger)
est_file <- out("panel-estimates.csv")
if(file.exists(est_file)){
  old <- read.csv(est_file)
  stopifnot(identical(est$panel,old$panel))
  stopifnot(isTRUE(all.equal(est[,-1],old[,-1],check.attributes=FALSE)))
} else write.csv(est,est_file,row.names=FALSE)
cairo_pdf(out("figures-with-captions.pdf"),width=8.5,height=11,family="Fira Sans",pointsize=9)
for(i in 1:2){
 par(mar=rep(0,4),xaxs="i",yaxs="i",col=ink,fg=ink)
 plot.new()
 plot.window(c(-1,7.5),if(i==1) c(-2.04,8.96) else c(-3.32,7.68))
 list(fig1,fig2)[[i]]()
 words <- strsplit(caps[i]," ")[[1]]
 lines <- ""
 for(word in words){
   j <- length(lines)
   nextline <- trimws(paste(lines[j],word))
   if(strwidth(nextline,cex=if(i==1) 1.02 else 1.1)>6.45)lines <- c(lines,word) else lines[j] <- nextline
 }
 if(i==1){
   stopifnot(length(lines)<=11)
   for(j in seq_along(lines)) txt(.025,-.14-.172*(j-1),lines[j],1.02)
 } else {
   stopifnot(length(lines)<=15)
   for(j in seq_along(lines)) txt(.025,-.20-.189*(j-1),lines[j],1.1)
 }
}
invisible(dev.off())
