# Rscript --vanilla figure.R RESULTS_DIR NEW_PDF
args <- commandArgs(TRUE)
stopifnot(length(args)==2L,!file.exists(args[2]))
suppressPackageStartupMessages({
  library(ggplot2)
  library(patchwork)
})
z <- read.csv(file.path(args[1],"items.csv"))
fits <- read.csv(file.path(args[1],"fits.csv"))
navy <- "#172F43"
teal <- "#126674"
panel <- function(i) {
  fit <- fits[i,]
  stopifnot(nrow(z)==fit$n)
  z$xx <- if(i==3) z$m else log(z$mu)
  z$yy <- log(switch(i,z$change,z$ratio,z$s))
  xr <- range(z$xx)
  ci <- sprintf("Slope %s     95%% CI [%.3f, %.3f]     R² %s",
                sprintf(if(i==2) "%.4f" else "%.3f",fit$slope),
                fit$lower,fit$upper,if(fit$R2<.001) "< 0.001" else sprintf("%.3f",fit$R2))
  xt <- if(i==1) c(.1,.2,.5,1,2,5,10,20,50) else c(.1,.5,2,10,50)
  yt <- switch(i,c(.02,.05,.1,.2,.5,1,2,5,10,20),c(.05,.1,.2,.5,1),c(.1,.2,.5,1))
  title <- switch(i,"A   Volatility of annual changes","B   Volatility relative to the mean","C   Dispersion of log price levels")
  ylab <- switch(i,"SD of annual changes (USD/kg)","SD of annual changes / mean","SD of log unit values")
  ggplot(z,aes(xx,yy)) +
    geom_point(size=if(i==1) 2.1 else 1.5,colour="#146B80",alpha=.62,stroke=0) +
    annotate("segment",x=xr[1],xend=xr[2],y=fit$intercept+fit$slope*xr[1],
             yend=fit$intercept+fit$slope*xr[2],colour="#AE461B",linewidth=.85) +
    scale_x_continuous(breaks=log(xt),labels=as.character(xt),limits=log(c(.05,87)), expand=c(0,0)) +
    scale_y_continuous(breaks=log(yt),labels=if(i==2) paste0(100*yt,"%") else as.character(yt),
                       expand=expansion(mult=.07)) +
    labs(x=if(i==3) "Geometric mean unit value (USD/kg)" else "Arithmetic mean unit value (USD/kg)",
         y=ylab,title=title,subtitle=ci) +
    theme_minimal(base_size=11) +
    theme(text=element_text(colour=navy),axis.text=element_text(size=9.5,colour=navy),
          plot.title=element_text(face="bold",size=if(i==1) 14 else 12,colour=teal),
          plot.subtitle=element_text(size=10,margin=margin(b=6)),
          axis.title=element_text(size=10.5),
          plot.margin=margin(8,13,9,6),panel.grid.minor=element_blank(),
          panel.grid.major=element_line(linewidth=.32,colour="#DBE5E9"))
}
desc <- paste0("Each dot represents one product. Both axes use logarithmic scales. Lines show ordinary least squares fits with slope intervals\n",
               "clustered by 41 product groups. Panel B divides the dispersion in A by the arithmetic mean. Panel C uses the 64 log levels.\n",
               "Its horizontal coordinate on a log scale equals the mean of those log levels.")
fig <- wrap_plots(panel(1),panel(2),panel(3),design="AA\nBC",heights=c(1.45,1)) +
  plot_annotation(title="Fluctuation scaling in agricultural export unit values",
                  subtitle="304 products   ·   FAOSTAT World exports   ·   1961–2024   ·   Constant 2014–2016 US dollars",
                  caption=desc,
                  theme=theme(plot.title=element_text(size=17,colour=navy,face="bold"),
                              plot.subtitle=element_text(size=11,colour="#40576B",margin=margin(b=9)),
                              plot.caption=element_text(hjust=0,size=9.4,colour="#40576B",lineheight=1.16,
                                                       margin=margin(t=7)),plot.margin=margin(14,14,14,14)))
ggsave(args[2],fig,width=9.8,height=9.6,device=cairo_pdf,bg="white")

