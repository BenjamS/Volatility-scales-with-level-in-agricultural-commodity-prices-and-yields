# Draw a proposed exhibit. Reads the results of estimate.R. Writes a new PDF.
args <- commandArgs(TRUE)
stopifnot(length(args)==2, dir.exists(args[1]), !file.exists(args[2]))
suppressPackageStartupMessages({
  library(ggplot2)
  library(patchwork)
})
items <- read.csv(file.path(args[1],"export_items.csv"))
items <- subset(items,numeric_cpc)
models <- read.csv(file.path(args[1],"models.csv"))
items$x <- log(items$mean_usd_kg)
ink <- "#172F43"
accent <- "#B54420"
panel <- function(rel) {
  code <- if(rel) "cluster_relative" else "cluster_all_63"
  r <- models[models$sample=="numeric" & models$spec==code,]
  stopifnot(nrow(r)==1,r$N==nrow(items))
  items$y <- log(if(rel) items$relative else items$sd_change)
  target <- c("Bananas","Coffee, green","Tea leaves","Vanilla, raw")
  labels <- items[match(target,items$item),]
  labels$name <- c("Bananas","Green coffee","Tea leaves","Raw vanilla")
  labels$tx <- log(if(rel) c(.17,2.9,12.9,29) else c(1.3,.49,15,12))
  labels$ty <- log(if(rel) c(.044,.776,.064,.54) else c(.016,2.8,.145,27))
  labels$just <- if(rel) c(1,1,0,1) else c(0,1,0,1)
  labels$end <- labels$tx + ifelse(labels$just==1,.055,-.055)
  yt <- if(rel) c(.05,.1,.2,.5,1) else c(.02,.1,.5,2,10)
  ylab <- if(rel) paste0(100*yt,"%") else c("0.02","0.10","0.50","2","10")
  title <- if(rel) "B   Relative volatility" else "A   Absolute volatility"
  desc <- if(rel) "SD of annual changes / mean unit value" else "SD of annual changes (USD/kg)"
  stat <- sprintf("Slope %s    95%% CI [%.3f, %.3f]",
                  if(rel) sprintf("%.4f",r$slope) else sprintf("%.3f",r$slope),r$lower,r$upper)
  ggplot(items,aes(x,y)) +
    geom_point(size=1.7,alpha=.58,shape=16,color="#24718A") +
    geom_segment(data=labels,aes(xend=end,yend=ty),colour="#546977",linewidth=.35) +
    geom_segment(data=r,inherit.aes=FALSE,
                 aes(x=min(items$x),xend=max(items$x),
                     y=intercept+slope*min(items$x),yend=intercept+slope*max(items$x)),
                 colour=accent,linewidth=.85) +
    geom_point(data=labels,shape=21,stroke=.5,size=2.5,fill=ink,colour="white") +
    geom_text(data=labels,aes(tx,ty,label=name,hjust=just),size=3.2,colour=ink) +
    scale_x_continuous(breaks=log(c(.1,.5,2,10,50)),labels=c("0.10","0.50","2","10","50"),
                       limits=log(c(.052,90)),expand=c(0,0)) +
    scale_y_continuous(breaks=log(yt),labels=ylab,limits=log(if(rel) c(.037,1.6) else c(.009,35)),
                       expand=c(0,0)) +
    labs(x="Mean export unit value (USD/kg)",y=desc,title=title,subtitle=stat) +
    theme_minimal(base_size=11) +
    theme(text=element_text(colour=ink),plot.title=element_text(size=13,face="bold"),
          plot.subtitle=element_text(size=10,margin=margin(b=9)),
          panel.grid.minor=element_blank(),panel.grid.major=element_line(colour="#E0E6E9",linewidth=.32),
          axis.title=element_text(size=10),axis.text=element_text(colour=ink,size=9),
          axis.title.x=element_text(margin=margin(t=6)),axis.title.y=element_text(margin=margin(r=6)),
          plot.margin=margin(7,10,5,5))
}
p <- (panel(FALSE) | panel(TRUE)) +
  plot_annotation(
    title="Export unit values and annual volatility across agricultural products",
    subtitle="304 FAOSTAT World items   ·   1961–2024   ·   Constant 2014–2016 US dollars",
    caption=paste0("Each point represents one item. Both axes use logarithmic scales. Orange lines show ordinary least squares fits.\n",
                   "Means use 64 annual levels. Standard deviations use 63 consecutive changes. Intervals allow for clustering by 41 product groups."),
    theme=theme(plot.title=element_text(size=16,face="bold",colour=ink),
                plot.subtitle=element_text(size=11,colour="#40576B",margin=margin(b=10)),
                plot.caption=element_text(hjust=0,size=9,colour="#40576B",lineheight=1.2,margin=margin(t=9)),
                plot.margin=margin(14,15,13,14)))
ggsave(args[2],p,device=cairo_pdf,width=10.2,height=5.65,bg="white")

