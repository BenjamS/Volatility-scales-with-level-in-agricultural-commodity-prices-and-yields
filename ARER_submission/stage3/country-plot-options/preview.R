# Rscript --vanilla preview.R NEW_DIRECTORY from the repository root
args <- commandArgs(TRUE)
stopifnot(length(args)==1,!file.exists(args[1]),dir.create(args[1]))
root <- "ARER_submission/stage3/country-windows/results"
mom <- read.csv(file.path(root,"country_moments.csv.gz"))
models <- read.csv(file.path(root,"anchor_models.csv"))
ink <- "#172F47"
muted <- "#486178"
palette6 <- c("#1467A1","#C04D19","#08836F","#814A99","#9F7522","#AC365B")
six <- c(15,27,116,56,44,176)
labels <- c("Wheat","Rice","Potatoes","Maize","Barley","Dry beans")
out <- function(s) file.path(args[1],s)
page <- function(v,s,e,m,title,fig2=FALSE) {
  model <- subset(models,variable==v & start==s & end==e & measure==m)
  d <- subset(mom,variable==v & start==s & end==e & kept & crop_id%in%model$crop_id)
  d <- d[d[[m]]>1e-13*d$mean,]
  d$x <- log10(d$mean)
  d$y <- log10(d[[m]])
  d$i <- match(d$crop_id,six)
  stopifnot(all(six%in%model$crop_id))
  stats <- do.call(rbind,lapply(seq_len(nrow(model)),function(j) {
    z <- d[d$crop_id==model$crop_id[j],]
    fit <- lm(y~x,z)
    stopifnot(nrow(z)==model$N[j],abs(coef(fit)[2]-model$a[j])<1e-7,
              abs(summary(fit)$r.squared-model$R2[j])<1e-7)
    data.frame(l=min(z$x),r=max(z$x),b=coef(fit)[1],a=coef(fit)[2],i=z$i[1])
  }))
  u <- if(v=="price") "USD/kg" else "t/ha"
  outcome <- if(m=="changes") "SD of annual changes" else "SD of levels"
  txt <- function(x,y,label,size=1,b=FALSE,col=ink,adj=0,rot=0)
    text(x,y,label,cex=size,font=if(b)2 else 1,col=col,adj=c(adj,.5),srt=rot)
  par(mar=rep(0,4),xaxs="i",yaxs="i")
  plot.new()
  plot.window(c(0,10),c(0,7.6))
  txt(.2,7.29,title,1.65,TRUE)
  if(fig2) txt(.2,6.94,'Panels A and B cover 151 crops. Panel B shows the median and range across all windows of each length.',1.04,col=muted) else txt(.2,6.94,sprintf("%d–%d    /    %s    /    Each point represents one reporting country or territory for one crop.",s,e,outcome),1.04,col=muted)
  axis_ticks <- function(r) {
    t <- c(1,2,5)
    z <- sort(as.vector(outer(t,10^(-6:4))))
    z <- z[log10(z)>=r[1] & log10(z)<=r[2]]
    if(length(z)>8) z <- z[seq(1,length(z),2)]
    z
  }
  plotset <- function(z,f,x,y,w,h,label,mode) {
    lim <- function(x) range(x)+c(-1,1)*max(diff(range(x))*.04,.03)
    xr <- lim(z$x)
    yr <- lim(c(z$y,f$b+f$a*f$l,f$b+f$a*f$r))
    X <- function(t) x+w*(t-xr[1])/diff(xr)
    Y <- function(t) y+h*(t-yr[1])/diff(yr)
    tx <- axis_ticks(xr)
    ty <- axis_ticks(yr)
    if(mode==3) {
      tx <- tx[unique(round(seq(1,length(tx),length.out=min(4,length(tx)))))]
      ty <- ty[unique(round(seq(1,length(ty),length.out=min(3,length(ty)))))]
    }
    txt(x,y+h+.17,label,if(mode==3) .98 else 1.16,TRUE)
    segments(X(log10(tx)),y,X(log10(tx)),y+h,col="#DDE5EB")
    segments(x,Y(log10(ty)),x+w,Y(log10(ty)),col="#DDE5EB")
    fmt <- function(q) vapply(q,function(t)format(t,scientific=FALSE,trim=TRUE),"")
    txt(X(log10(tx)),y-.115,fmt(tx),.81,col=muted,adj=.5)
    txt(x-.06,Y(log10(ty)),fmt(ty),.81,col=muted,adj=1)
    colors <- if(mode==1) "#2A677A" else palette6[z$i]
    points(X(z$x),Y(z$y),pch=if(mode==2)c(16,17,15,18,3,4)[z$i] else 16,
       col=adjustcolor(colors,if(mode==1 && !fig2).25 else .65),cex=c(if(fig2).84 else .44,.68,.69)[mode])
    segments(X(f$l),Y(f$b+f$a*f$l),X(f$r),Y(f$b+f$a*f$r),
      col=if(mode==1)adjustcolor(ink,.53) else palette6[f$i],lwd=if(mode==1 && !fig2).85 else 1.9)
  }
  if(fig2) {
    w <- read.csv("ARER_submission/stage3/yield-smoothness/results/world.csv")
    w$x <- log10(w$mean_t_ha)
    w$y <- log10(w$sd_change)
    reg <- lm(y~x,w)
    stopifnot(abs(coef(reg)[2]-.77364668)<1e-6, nrow(w)==151)
    f <- data.frame(l=min(w$x),r=max(w$x),a=coef(reg)[2],b=coef(reg)[1])
    plotset(w,f,.8,4.07,4.13,2.32,"A   World yields, 1961–2024      a = 0.774",1)
    txt(2.86,3.67,"Mean yield (t/ha)",1,adj=.5)
    txt(.16,5.22,"SD of annual changes (t/ha)",.98,adj=.5,rot=90)
    txt(5.7,6.56,"B   Sensitivity to window length",1.16,TRUE)
    r <- subset(read.csv("ARER_submission/stage3/world-windows/summary.csv"),variable=="yield")
    X <- function(i) 5.96+(i-1)*.86
    Y <- function(a) 4.07+(a-.68)*6.9
    ticks <- seq(.7,1,.1)
    segments(5.64,Y(ticks),9.74,Y(ticks),col="#DDE5EB")
    txt(5.57,Y(ticks),sprintf("%.1f",ticks),.9,adj=1)
    txt(5.23,5.22,"SD exponent",.98,adj=.5,rot=90)
    txt(X(1:5),3.94,c(10,15,20,32,64),.88,adj=.5)
    txt(7.69,3.67,"Window length (years)",1,adj=.5)
    for(j in 1:2){
      u1 <- r[r$measure==c("levels","changes")[j],]
      xx <- X(1:5)+(j-1.5)*.15
      cc <- palette6[c(2,1)[j]]
      segments(xx,Y(u1$minimum),xx,Y(u1$maximum),col=cc,lwd=2)
      points(xx,Y(u1$median),pch=c(17,16)[j],col=cc,cex=1.2)
      txt(if(j==1)6.4 else 8.95,if(j==1)6.15 else 4.33,c("Yield levels","Annual changes")[j],1,TRUE,col=cc,adj=.5)
    }
    txt(.21,3.45,"C   Across countries within crops, 2004–2013     /     Six crops with the most qualifying countries",1.16,TRUE)
    txt(.19,1.78,"SD of yield levels (t/ha)",.98,adj=.5,rot=90)
  } else {
  plotset(d,stats,.8,4.07,4.13,2.32,sprintf("All %d crops   /   %s observations",nrow(model),format(nrow(d),big.mark=",")),1)
  plotset(subset(d,!is.na(i)),subset(stats,!is.na(i)),5.62,4.07,4.13,2.32,"Six crops on shared axes",2)
  }
  for(k in 1:6) {
    x <- .82+((k-1)%%3)*3.2
    y <- if(k<=3)2.05 else .52
    data <- subset(d,i==k)
    f <- subset(stats,i==k)
    z <- subset(model,crop_id==six[k])
    plotset(data,f,x,y,2.52,if(fig2 && k<=3).88 else .99,sprintf("%s    N = %d    a = %.2f",labels[k],z$N,z$a),3)
    if(!fig2) points(.85+1.51*(k-1),3.57,pch=c(16,17,15,18,3,4)[k],col=palette6[k],cex=1)
    if(!fig2) txt(.96+1.51*(k-1),3.57,labels[k],.93)
  }
  if(!fig2) txt(.19,5.22,paste0(outcome," (",u,")"),.93,adj=.5,rot=90)
  if(!fig2) txt(.19,1.78,paste0(outcome," (",u,")"),.93,adj=.5,rot=90)
  if(fig2) txt(5,.135,"Mean yield (t/ha)     /     Logarithmic axes in A and C. Each crop in C has a separate fit and axis limits.",.95,adj=.5) else txt(5,.135,paste0("Mean (",u,")     /     Logarithmic axes     /     Each line is fitted separately within a crop. Small panels have individual scales."),.92,col=muted,adj=.5)
  data.frame(variable=v,start=s,end=e,measure=m,crops=nrow(model),pairs=nrow(d),median_a=median(model$a),
    median_R2=median(model$R2),pooled_R2=summary(lm(y~x,d))$r.squared)
}
cairo_pdf(out("country-plots.pdf"),width=10,height=7.6,family="Fira Sans",pointsize=10)
results <- rbind(page("price",1991,2024,"changes","Implied producer prices across countries"),
  page("yield",1961,2024,"changes","Crop yields across countries"),
  page("yield",2004,2013,"levels","Crop yields over the Döring et al. observation period"),
  page("price",2004,2013,"changes","Implied producer prices over the same decade"))
invisible(dev.off())
print(results)
write.csv(results,out("summary.csv"),row.names=FALSE)
cairo_pdf(out("figure-2.pdf"),width=10,height=7.6,family="Fira Sans",pointsize=10)
invisible(page("yield",2004,2013,"levels","Fluctuation scaling in crop yields",TRUE))
invisible(dev.off())
