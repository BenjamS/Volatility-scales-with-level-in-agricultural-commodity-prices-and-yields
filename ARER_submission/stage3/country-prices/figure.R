# Run after estimate.R. Both output PDFs must be new.
args <- commandArgs(TRUE)
stopifnot(length(args)==2, dir.exists(args[2]))
out <- file.path(args[2],c("three-crops.pdf","all-crops.pdf"))
stopifnot(!any(file.exists(out)))
read_res <- function(s) read.csv(file.path(args[1],paste0(s,".csv")))
d <- subset(read_res("countries"),eligible & start==2004)
r <- subset(read_res("models"),start==2004 & measure %in% c("levels","changes"))
ink <- "#152D42"
gray <- "#536576"
grid <- "#E2E8EF"
cols <- c("#00796F","#AF481C")
font <- "Fira Sans"
canvas <- function(w,h,i) {
  cairo_pdf(out[i],width=w,height=h,family=font,pointsize=11)
  par(mar=rep(0,4),xaxs="i",yaxs="i",fg=ink,col=ink)
  plot.new()
  plot.window(c(0,w),c(0,h))
}
label <- function(x,y,z,s=1,colour=ink,bold=FALSE,adj=0,...) {
  text(x,y,labels=z,cex=s,col=colour,font=if(bold) 2 else 1,adj=c(adj,.5),...)
}
canvas(11,8,1)
label(.42,7.62,"Price variation across countries within a crop",1.65,bold=TRUE)
label(.42,7.24,"2004–2013     /     Each point represents one country or territory. Both axes use logarithmic scales.",1.02,gray)
crops <- c("Wheat","Rice","Potatoes")
for(j in 1:3) {
  item <- crops[j]
  s <- subset(d,crop==item)
  left <- 1.06+(j-1)*3.27
  right <- left+3.02
  label((left+right)/2,6.82,paste0(item,"   ·   N = ",nrow(s)),1.11,bold=TRUE,adj=.5)
  for(i in 1:2) {
    top <- 6.31-2.61*(i-1)
    bottom <- top-2.05
    X <- function(x) left+(right-left)*(x+1.06)/1.52
    Y <- function(y) bottom+(top-bottom)*(y+4.17)/3.83
    ticks <- c(.1,.2,.5,1,2)
    segments(X(log10(ticks)),bottom,X(log10(ticks)),top,col=grid)
    segments(left,Y(-4:-1),right,Y(-4:-1),col=grid)
    if(j==1) {
      label(left-.09,Y(-4:-1),c("0.0001","0.001","0.01","0.1"),.84,gray,adj=1)
      label(.19,(bottom+top)/2,c("Variance of levels","Variance of changes")[i],1,cols[i],TRUE,.5,srt=90)
    }
    if(i==2) label(X(log10(ticks)),bottom-.15,ticks,.86,gray,adj=.5)
    fit <- r[r$crop==item & r$measure==c("levels","changes")[i],]
    label(left,top+.15,sprintf("b = %.2f      a = %.2f      R² = %.2f",fit$b,fit$a,fit$R2),.98,cols[i],TRUE)
    x <- log10(s$mean_price)
    y <- 2*log10(if(i==1) s$sd_level else s$sd_change)
    z <- range(x)
    lines(X(z),Y(mean(y)+2*(z-mean(x))),col=gray,lty=2,lwd=1.6)
    points(X(x),Y(y),pch=21,bg=adjustcolor(cols[i],alpha.f=.64),col="white",lwd=.55,cex=.99)
    lines(X(z),Y(fit$intercept+fit$b*z),lwd=2.4,col=cols[i])
  }
}
label(5.84,1.18,"Mean implied price   (2014–2016 USD/kg)",1.07,ink,TRUE,.5)
segments(.42,.96,10.62,.96,col=grid)
label(.42,.75,"Solid lines show the fitted variance exponent b. Dashed lines show proportional SD scaling (b = 2, a = 1) through the log means.",.94)
label(.42,.49,"The top row uses ten annual prices. The bottom row uses nine first differences. Both use the same mean price and countries.",.94)
label(.42,.23,"FAOSTAT estimated gross production value / production quantity, deflated by World Bank MUV. Mean harvested area ≥ 10,000 ha.",.88,gray)
invisible(dev.off())

canvas(10.4,12.5,2)
label(.36,12.13,"Within-crop price scaling in 42 FAO crop items",1.58,ink,TRUE)
label(.36,11.75,"2004–2013     /     SD exponent a with 95% HC3 intervals, ordered by number of countries and territories.",1.0,gray)
s <- subset(r,measure=="levels")
s <- s[order(-s$N,s$crop),]
n <- nrow(s)
y <- seq(10.98,1.28,length.out=n)
rect(.27,y-.11,10.16,y+.11,border=NA,col=rep(c("#F2F5F8","white"),length.out=n))
label(.36,11.33,"Crop item",.99,ink,TRUE)
label(3.42,11.33,"N",.99,ink,TRUE,1)
nm <- s$crop
nm[grepl("^Onions and shallots",nm)] <- "Onions and shallots, dry"
nm[grepl("^Groundnuts",s$crop)] <- "Groundnuts, excluding shelled"
nm[grepl("^Other vegetables",s$crop)] <- "Other vegetables, fresh n.e.c."
label(.36,y,nm,.84)
label(3.42,y,s$N,.84,gray,adj=1)
for(i in 1:2) {
  left <- 3.61+(i-1)*3.34
  right <- left+3.08
  X <- function(x) left+(right-left)*(x+2.5)/5.6
  label((left+right)/2,11.33,c("Price levels","Annual changes")[i],1.05,cols[i],TRUE,.5)
  ticks <- -2:3
  segments(X(ticks),1.16,X(ticks),11.10,col=ifelse(ticks==1,gray,grid),lty=ifelse(ticks==1,2,1))
  label(X(ticks),.99,ticks,.85,gray,adj=.5)
  z <- subset(r,measure==c("levels","changes")[i])
  z <- z[match(s$crop_id,z$crop_id),]
  stopifnot(all(z$a_low > -2.5),all(z$a_high < 3.1),all(z$N==s$N))
  segments(X(z$a_low),y,X(z$a_high),y,lwd=1.45,col=cols[i])
  points(X(z$a),y,col=cols[i],pch=16,cex=.85)
}
label(.36,.63,"Dashed lines mark proportional scaling (a = 1). Intervals are individual and do not account for shared shocks across countries.",.9)
label(.36,.38,"Each item has at least 20 qualifying countries or territories. The two measures use the same countries within each item.",.9)
label(.36,.15,"Source   FAOSTAT estimated gross production value and production quantity, World Bank MUV. Selected crop names abbreviated.",.83,gray)
invisible(dev.off())
