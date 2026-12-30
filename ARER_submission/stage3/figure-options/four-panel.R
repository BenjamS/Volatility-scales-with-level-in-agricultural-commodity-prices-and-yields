# Run from the repository root with a new PDF filename as the sole argument.
# Rscript --vanilla ARER_submission/stage3/figure-options/four-panel.R my-figure.pdf
args <- commandArgs(TRUE)
stopifnot(length(args)==1L, !file.exists(args[1]), dir.exists(dirname(args[1])))
results <- "ARER_submission/stage3/figure-options/results"
items <- read.csv(file.path(results,"matched_items.csv"))
fits <- read.csv(file.path(results,"matched_models.csv"))
stopifnot(nrow(fits)==4, all(fits$N==107), nrow(items)==428,
          all(table(items$measure,items$id)==1), length(unique(items$id))==107)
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
key <- function(y,subset=2:6) {
  xx <- c(.32,2.34,4.25)
  for(i in subset) {
    x <- xx[(i-1)%%3+1]
    v <- y-.2*((i-1)%/%3)
    dots(x,v,i,1.10)
    txt(x+.11,v,g[i],.89)
  }
}
panel <- function(data,left,bot,height,title,units,xlim,ylim,xt,yt,labels,ref) {
  a <- log(data$mu)
  b <- log(data$sd)
  model <- lm(b~a)
  slope <- unname(coef(model)[2])
  stopifnot(nrow(ref)==1, abs(slope-ref$slope)<1e-8, abs(summary(model)$r.squared-ref$R2)<1e-8,all(data$mu>min(xlim) & data$mu<max(xlim)),
     all(data$sd>min(ylim)&data$sd<max(ylim)))
  right <- left+2.58
  top <- bot+height
  X <- function(z) left+2.58*(log(z)-log(xlim[1]))/diff(log(xlim))
  Y <- function(z) bot+height*(log(z)-log(ylim[1]))/diff(log(ylim))
  txt(left-.48,top+.34,title,1.13,0,TRUE)
  txt(left-.48,top+.145,sprintf("N = %d      Slope = %.3f      R² = %.3f",length(a),slope,summary(model)$r.squared),.94,col=dimcol)
  segments(X(xt),bot,X(xt),top,col="#DAE3E8",lwd=.58)
  segments(left,Y(yt),right,Y(yt),col="#DAE3E8",lwd=.58)
  txt(X(xt),bot-.103,as.character(xt),.84,.5,col=dimcol)
  txt(left-.05,Y(yt),as.character(yt),.84,1,col=dimcol)
  txt(left+1.29,bot-.29,paste0("Mean (",units,")"),.95,.5)
  txt(left-.46,bot+height/2,paste0("SD of annual changes (",units,")"),.90,.5,rot=90)
  xx <- range(a)
  lines(X(exp(xx)),Y(exp(coef(model)[1]+slope*xx)),lwd=1.8,col=ink)
  group <- match(data$group,g)
  stopifnot(!anyNA(group),all(group %in% 2:6))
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
labels <- list(
  export=callouts(c(14,18),c(.74,3.4),c(7,.055),c(.5,.008)),
  production_kg=callouts(c(10,5),c(.53,1.8),c(6,.044),c(.13,.5)),
  production_ha=callouts(c(316,880),c(1450,40),c(10500,130),c(965,1980)),
  yield=callouts(c(.15,.011),c(.56,.21),c(12,.11),c(1.55,1.25))
)
base(args[1],6.66)
txt(.08,6.47,"Fluctuation scaling across 107 crops, 1991–2024",1.36,0,TRUE)
txt(.08,6.23,"FAOSTAT World    /    34 annual levels and 33 changes per crop    /    Constant 2014–2016 US dollars",.91,col=dimcol)
xs <- c(.1,.5,2,10,50)
for(j in seq_along(labels)) {
  nm <- names(labels)[j]
  ha <- j==3
  panel(items[items$measure==nm,],if(j%%2) .56 else 3.84, if(j<=2) 3.70 else 1.03,1.81,
       c("A   Export unit value","B   Production value per kg","C   Production value per hectare","D   Crop yield")[j],
       c("USD/kg","USD/kg","USD/ha","t/ha")[j],if(ha) c(120,58000) else c(.034,107),
       if(ha) c(13,7100) else if(j==4) c(.007,5) else c(.003,45),
       if(ha) c(200,1000,5000,25000) else xs,
       if(ha) c(20,100,500,2500) else if(j==4) c(.01,.05,.2,1,4) else c(.005,.025,.1,.5,2,10),
       labels[[nm]],fits[fits$measure==nm,])
}
segments(.1,.60,6.38,.60,col="#CCD9E2")
txt(.20,.45,"Commodity group",.91,0,TRUE)
key(.45)
txt(.08,.065,"Values use the World Bank MUV deflator. Lines show log–log fits. FAOSTAT flags gross production values as estimated.",.80,col=dimcol)
invisible(dev.off())
