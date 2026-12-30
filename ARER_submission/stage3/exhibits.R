# Recreate the two manuscript figures from the checked Stage 3 item ledgers.
# Rscript --vanilla ARER_submission/stage3/exhibits.R NEW_DIRECTORY
draw_exhibits <- function(stage3, dest) {
  suppressPackageStartupMessages({
    library(ggplot2)
    library(patchwork)
  })
  targets <- file.path(dest, c("world-scaling.pdf", "price-dispersion.pdf"))
  stopifnot(dir.exists(dest), !any(file.exists(targets)))
  price <- read.csv(file.path(stage3, "diagnostics/results/items.csv"))
  yield <- read.csv(file.path(stage3, "yield-smoothness/results/world.csv"))
  pf <- read.csv(file.path(stage3, "diagnostics/results/fits.csv"))
  yf <- read.csv(file.path(stage3, "yield-smoothness/results/world_models.csv"))
  stopifnot(nrow(price)==304L, nrow(yield)==151L, !anyDuplicated(price$id),
            !anyDuplicated(yield$id), all(abs(price$ratio-price$change/price$mu)<1e-10))
  ink <- "#183249"
  teal <- "#096676"
  rust <- "#AC421B"
  means <- c(.1,.5,2,10,50)
  plot_fit <- function(x,y,title,xlab,ylab,yticks,spec,percent=FALSE) {
    z <- data.frame(x=log(x),y=log(y))
    f <- lm(y~x,z)
    a <- unname(coef(f)[2])
    r2 <- summary(f)$r.squared
    if (spec=="yield") {
      row <- subset(yf,keep=="all" & measure=="sd_change")
      ref <- row$a
    } else {
      row <- pf[pf$spec==spec,]
      ref <- row$slope
    }
    stopifnot(nrow(row)==1,abs(a-ref)<1e-9,abs(r2-row$R2)<1e-9)
    subtitle <- sprintf("N = %d     Slope = %s     R² %s", nrow(z),
       if(percent) sprintf("−%.4f",abs(a)) else sprintf("%.3f",a),
       if(r2<.001) "< 0.001" else sprintf("= %.3f",r2))
    if(percent) stopifnot(a<0)
    ylabels <- if(percent) paste0(round(100*yticks),"%") else as.character(yticks)
    xr <- range(z$x)
    yr <- as.numeric(predict(f,newdata=data.frame(x=xr)))
    ggplot(z,aes(x,y)) +
      geom_point(shape=16,colour=teal,alpha=.61,size=1.75) +
      annotate("segment",x=xr[1],xend=xr[2],y=yr[1],yend=yr[2],
               colour=rust,linewidth=.8) +
      scale_x_continuous(breaks=log(means),labels=as.character(means),
                         limits=log(c(.052,88)),expand=c(0,0)) +
      scale_y_continuous(breaks=log(yticks),labels=ylabels,expand=expansion(mult=.075)) +
      labs(title=title,subtitle=subtitle,x=xlab,y=ylab) +
      theme_minimal(base_size=11) +
      theme(text=element_text(colour=ink),
            plot.title.position="plot",plot.title=element_text(face="bold",size=13),
            plot.subtitle=element_text(size=10.5,margin=margin(t=1,b=8)),
            plot.margin=margin(4,9,4,5),
            panel.grid.minor=element_blank(),
            panel.grid.major=element_line(linewidth=.33,colour="#DCE4E8"),
            axis.text=element_text(colour=ink,size=10),
            axis.title.x=element_text(size=11,margin=margin(t=6)),
            axis.title.y=element_text(size=11,margin=margin(r=6)))
  }
  p <- plot_fit(price$mu,price$change,"A   Export prices",
      "Mean export unit value (USD/kg)","SD of annual changes (USD/kg)",
      c(.02,.1,.5,2,10),"annual_change_sd")
  y <- plot_fit(yield$mean_t_ha,yield$sd_change,"B   Crop yields",
      "Mean yield (t/ha)","SD of annual changes (t/ha)",
      c(.02,.1,.5,2,5),"yield")
  r <- plot_fit(price$mu,price$ratio,"A   Relative price volatility",
      "Mean export unit value (USD/kg)","SD of changes / mean price",
      c(.05,.1,.2,.5,1),"annual_change_sd_over_mean",TRUE)
  s <- plot_fit(exp(price$m),price$s,"B   Dispersion of log prices",
      "Geometric mean price (USD/kg)","SD of log price levels (s)",
      c(.1,.2,.5,1),"original_fig2_log_sd_vs_mean_of_logs")
  ggsave(targets[1],p | y,width=8.6,height=3.72,device=cairo_pdf,bg="white")
  ggsave(targets[2],r | s,width=8.6,height=3.40,device=cairo_pdf,bg="white")
}
if (sys.nframe()==0L) {
  args <- commandArgs(TRUE)
  stopifnot(length(args)==1L,!file.exists(args[1]),dir.create(args[1]))
  script <- sub("^--file=","",grep("^--file=",commandArgs(FALSE),value=TRUE)[1])
  draw_exhibits(dirname(normalizePath(script)),args[1])
}
