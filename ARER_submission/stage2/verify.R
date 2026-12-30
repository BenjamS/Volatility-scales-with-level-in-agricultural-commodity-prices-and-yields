# Independently check the stored fits and both uncertainty calculations.
args <- commandArgs(TRUE)
stopifnot(length(args)==1L)
read <- function(x) read.csv(file.path(args[1], paste0(x,".csv")))
d <- read("export_items")
m <- read("models")
stopifnot(!anyDuplicated(m[c("sample","spec")]), all(m$lower < m$slope & m$slope < m$upper),
          all(m$R2>=0 & m$R2<=1), all(is.finite(m$p)), all(m$N>2),
          nrow(d)==356, sum(d$baseline)==352, sum(d$numeric_cpc)==304,
          sum(d$numeric_cpc & !d$baseline)==1, sum(d$high_code)==34,
          all(abs(d$sd_change/d$mean_usd_kg-d$relative)<1e-10))
close_fit <- function(a,b) stopifnot(all(is.finite(a)), all(is.finite(b)),max(abs(a-b))<1e-9)
check <- function(sample_name, spec_name, dat, y, cluster=FALSE) {
  f <- subset(m, sample==sample_name & spec==spec_name)
  x <- log(dat$mean_usd_kg)
  x <- x-mean(x)
  n <- nrow(dat)
  den <- sum(x*x)
  a <- sum(x*y)/den
  u <- y-mean(y)-a*x
  stopifnot(nrow(f)==1L,f$N==n)
  if (cluster) {
    u_group <- tapply(x*u,dat$prefix,sum)
    g <- length(u_group)
    stopifnot(f$G==g)
    se <- sqrt(sum(u_group^2)*g/(g-1)*(n-1)/(n-2))/den
    df <- g-1
  } else {
    se <- sqrt(sum((x*u/(1-1/n-x*x/den))^2))/den
    df <- n-2
  }
  close_fit(c(f$slope,f$se,f$R2,f$lower,f$upper,f$p),
            c(a,se,cor(x,y)^2,a-qt(.975,df)*se,a+qt(.975,df)*se,2*pt(-abs((a-f$null)/se),df)))
}
for(s in c("all","baseline","numeric","low_code","baseline_numeric")) {
  z <- switch(s,all=d,baseline=subset(d,baseline),numeric=subset(d,numeric_cpc),
              low_code=subset(d,!high_code),baseline_numeric=subset(d,baseline & numeric_cpc))
  check(s,"all_63",z,log(z$sd_change))
}
z <- subset(d,numeric_cpc)
check("numeric","cluster_all_63",z,log(z$sd_change),TRUE)
check("numeric","cluster_relative",z,log(z$relative),TRUE)
check("numeric","cluster_log_changes",z,log(z$sd_log_change),TRUE)
check("numeric","cluster_level_cv",z,log(z$level_cv),TRUE)
strict <- subset(z,official_years==64)
check("numeric","cluster_official_63",strict,log(strict$sd_change),TRUE)
for (k in c("numeric","baseline","low_code")) {
  a <- subset(m,sample==k & spec=="all_63")
  b <- subset(m,sample==k & spec=="relative")
  close_fit(c(a$slope-1,a$lower-1,a$upper-1,a$p),c(b$slope,b$lower,b$upper,b$p))
}
old <- read.csv("robustness-audit/results/models.csv")
for(k in LETTERS[1:4]) for(spec_id in c("original_62","all_63")) {
  name <- if(spec_id=="original_62") "manuscript" else "all 63 changes"
  cols <- c("N","slope","lower","upper","R2")
  close_fit(unlist(m[m$sample==k & m$spec==spec_id,cols]),
            unlist(old[old$panel==k & old$spec==name,cols]))
}
b <- read("year_blocks")
stopifnot(all(b$valid==b$B), nrow(read("omit_prefix"))==length(unique(z$prefix)))
cat("Verified sample counts, baseline fits, HC3 and clustered uncertainty, ratio identity and resampling counts.\n")

