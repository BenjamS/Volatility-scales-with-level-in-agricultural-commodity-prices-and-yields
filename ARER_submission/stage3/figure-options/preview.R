# Rscript --vanilla preview.R RESULTS_DIR NEW_FIGURE_DIR (from repository root)
args <- commandArgs(TRUE)
stopifnot(length(args)==2L,!file.exists(args[2]),dir.create(args[2]))
read_new <- function(name) read.csv(file.path(args[1],paste0(name,".csv")))
groups <- read_new("groups")
items <- read_new("matched_items")
fits <- read_new("matched_models")
p <- read.csv("ARER_submission/stage3/diagnostics/results/items.csv")
y <- read.csv("ARER_submission/stage3/yield-smoothness/results/world.csv")
p$sd <- p$change
y$mu <- y$mean_t_ha
y$sd <- y$sd_change
g <- c("Animal products","Cereals & roots","Fruit & vegetables","Industrial, feed & other",
       "Pulses, nuts & oils","Sugar, spices & beverages")
fill <- c("#2584BB","#F4B739","#2A9978","#737291","#B6549A","#C64A22")
shape <- c(21,24,22,23,25,4)
ink <- "#132F44"
dimcol <- "#405669"
base <- function(fn,h) {
  cairo_pdf(file.path(args[2],fn),width=6.5,height=h,family="Fira Sans",pointsize=9)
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
key <- function(y,subset=1:6) {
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
  stopifnot(abs(slope-ref)<1e-6,all(data$mu>min(xlim) & data$mu<max(xlim)),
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
  group <- match(groups$group[match(data$id,groups$id)],g)
  stopifnot(!anyNA(group),!is.null(labels) || all(group %in% 2:6))
  dots(X(data$mu),Y(data$sd),group,.91)
  if(!is.null(labels)) for(z in labels) {
    j <- match(as.numeric(z[1]),data$id)
    stopifnot(!is.na(j))
    from <- X(data$mu[j])
    fy <- Y(data$sd[j])
    to <- X(as.numeric(z[3]))
    ty <- Y(as.numeric(z[4]))
    sign <- if(to<from) -1 else 1
    segments(from,fy,to,ty,col="white",lwd=1.95)
    segments(from,fy,to,ty,col=dimcol,lwd=.7)
    points(from,fy,pch=21,col="white",bg="white",cex=1.2)
    dots(from,fy,group[j],1.05)
    txt(to+sign*.04,ty,z[2],.87,as.numeric(sign<0),TRUE)
  }
}
base("scaling-categories.pdf",3.62)
xs <- c(.1,.5,2,10,50)
ys <- c(.02,.1,.5,2,10)
panel(p,.54,.96,2.18,"A   Export prices","USD/kg",c(.045,97),c(.008,42),xs,ys,
      list(c(692,"Vanilla",6,26),c(656,"Green coffee",.76,3.2),
           c(667,"Tea leaves",8,.088),c(56,"Maize",.93,.016)),1-.00008308647654)
panel(y,3.84,.96,2.18,"B   Crop yields","t/ha",c(.045,97),c(.009,7.5),xs,c(.02,.1,.5,2,5),
      list(c(116,"Potatoes",20,.28),c(27,"Rice",10,.029),c(15,"Wheat",2.6,.016),
           c(692,"Vanilla",.15,.012)),.77364668)
segments(.10,.50,6.39,.50,col="#CCD9E2")
key(.34)
invisible(dev.off())
base("matched-comparison.pdf",6.58)
txt(.08,6.39,"Four measures for the same 107 crops",1.39,0,TRUE)
txt(.08,6.15,"FAOSTAT World    /    1991–2024    /    33 annual changes    /    Constant 2014–2016 US dollars",.91,col=dimcol)
for(j in 1:4) {
  nm <- c("export","production_kg","yield","production_ha")[j]
  ha <- j==4
  panel(items[items$measure==nm,],if(j%%2) .56 else 3.84, if(j<=2) 3.66 else 1.03,1.77,
       c("A   Export unit value","B   Production value per kg","C   Yield","D   Production value per hectare")[j],
       c("USD/kg","USD/kg","t/ha","USD/ha")[j],if(ha) c(120,58000) else c(.034,107),
       if(ha) c(13,7100) else if(j==3) c(.007,5) else c(.003,45),
       if(ha) c(200,1000,5000,25000) else xs,
       if(ha) c(20,100,500,2500) else if(j==3) c(.01,.05,.2,1,4) else c(.005,.025,.1,.5,2,10),
       NULL,fits$slope[match(nm,fits$measure)])
}
segments(.1,.60,6.38,.60,col="#CCD9E2")
txt(.20,.45,"Commodity group",.91,0,TRUE)
key(.45,2:6)
txt(.08,.065,"Values use the World Bank MUV deflator. Lines show log–log fits. FAOSTAT flags gross production values as estimated.",.80,col=dimcol)
invisible(dev.off())
