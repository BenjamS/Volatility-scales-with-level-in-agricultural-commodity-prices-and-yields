# From the repository root run Rscript --vanilla ARER_submission/stage3/figure-options/sensitivity.R NEW_DIRECTORY
# compare.R creates the new directory, checks flags and units, and constructs the four panels.
folder <- "ARER_submission/stage3/figure-options"
source(file.path(folder,"compare.R"))
old <- read.csv(file.path(folder,"results/matched_models.csv"))
stopifnot(isTRUE(all.equal(models,old,check.attributes=FALSE)),length(same)==107)
measure_fit <- function(nm,spec,mu,spread,keep=rep(TRUE,length(mu)),omit="") {
  stopifnot(all(mu>0),all(spread>0),length(mu)==length(cpc),length(spread)==length(cpc))
  x <- log(mu[keep])
  y <- log(spread[keep])
  m <- lm(y~x)
  G <- length(unique(cpc[keep]))
  ci <- qt(.975,G-1)*sqrt(sandwich::vcovCL(m,cluster=cpc[keep],type="HC1",cadjust=TRUE)[2,2])
  a <- unname(coef(m)[2])
  data.frame(measure=nm,spec,omit,N=length(x),G,slope=a,lower=a-ci,upper=a+ci,R2=summary(m)$r.squared)
}
sd_cols <- function(z) apply(z,2,sd)
checks <- function(nm) {
  z <- vars[[nm]][,same]
  mu <- colMeans(z)
  d <- diff(z)
  s <- sd_cols(d)
  rows <- list(measure_fit(nm,"baseline",mu,s),
               measure_fit(nm,"MAD",mu,apply(d,2,mad)),
               measure_fit(nm,"SD log changes",mu,sd_cols(diff(log(z)))))
  if(nm!="yield") {
    alt <- z*(muv$cpi_multiplier/muv$muv_multiplier)
    rows$cpi <- measure_fit(nm,"CPI-U",colMeans(alt),sd_cols(diff(alt)))
    u <- svd(scale(d),nu=1,nv=0)$u
    cen <- scale(d,scale=FALSE)
    rows$pc <- measure_fit(nm,"remove PC1",mu,sd_cols(cen-u%*%crossprod(u,cen)))
  }
  if(nm %in% c("yield","production_ha")) {
    t <- seq_len(nrow(z))
    rows$linear <- measure_fit(nm,"linear residuals",mu,sd_cols(resid(lm(z~t))))
  }
  if(nm=="export") {
    idx <- match(ids[same],p$id)
    rows$long <- measure_fit(nm,"1961-2024 same crops",p$mu[idx],p$change[idx])
  }
  if(nm=="yield") {
    idx <- match(ids[same],y$id)
    rows$long <- measure_fit(nm,"1961-2024 same crops",y$mean_t_ha[idx],y$sd_change[idx])
  }
  groups_out <- lapply(unique(cpc),function(k) measure_fit(nm,"omit CPC",mu,s,cpc!=k,sprintf("%03d",as.integer(k))))
  items_out <- lapply(seq_along(same),function(k) measure_fit(nm,"omit crop",mu,s,seq_along(same)!=k,g$item[same[k]]))
  do.call(rbind,c(rows,groups_out,items_out))
}
res <- do.call(rbind,lapply(names(vars),checks))
stopifnot(max(abs(res$slope[res$spec=="baseline"]-old$slope))<1e-10)
save_new(res[res$omit=="",],"sensitivity")
save_new(res[res$omit!="",],"influence")
print(res[res$omit=="",c("measure","spec","slope","lower","upper")],row.names=FALSE)
