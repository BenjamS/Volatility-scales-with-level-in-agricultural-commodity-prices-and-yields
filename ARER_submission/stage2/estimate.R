# Run from the project root. All CSV and PDF outputs go to a new directory.
args <- commandArgs(TRUE)
if (length(args) != 1L || file.exists(args[1]) || !dir.create(args[1]))
  stop("Supply one new directory under an existing parent.")
out <- args[1]
save_csv <- function(x, name) {
  p <- file.path(out, paste0(name, ".csv"))
  stopifnot(!file.exists(p))
  write.csv(x, p, row.names = FALSE)
}
suppressPackageStartupMessages(library(dplyr))
years <- 1961:2024
yr <- paste0("Y", years)
read_world <- function(file) {
  # This vintage has one physical line per record. Strip countries before parsing.
  path <- file.path("Data", paste0(file, "_E_All_Data.csv"))
  f <- file(path, "r")
  on.exit(close(f))
  rows <- readLines(f, 1)
  stopifnot(startsWith(rows, "Area Code,"))
  repeat {
    b <- readLines(f, 10000L, warn = FALSE)
    if (!length(b)) break
    rows <- c(rows, grep('^"?5000"?,', b, value = TRUE, useBytes = TRUE))
  }
  dat <- read.csv(text = rows)
  stopifnot(all(dat$Area == "World"), all(yr %in% names(dat)))
  dat
}
element <- function(df, code, unit) {
  d <- df[df$Element.Code == code, ]
  stopifnot(nrow(d)>0, !anyDuplicated(d$Item.Code), all(d$Unit == unit))
  rownames(d) <- d$Item.Code
  d
}
matrix_of <- function(d, ids, flag = FALSE) {
  stopifnot(all(ids %in% rownames(d)))
  m <- t(as.matrix(d[ids, if (flag) paste0(yr,"F") else yr]))
  dimnames(m) <- list(years, ids)
  m
}
complete <- function(d) {
  z <- matrix_of(d, rownames(d))
  colnames(z)[colSums(is.finite(z) & z > 0) == length(years)]
}
metadata <- function(d, ids) {
  code <- sub("^'", "", d[ids, "Item.Code..CPC."])
  data.frame(id=ids, item=d[ids,"Item"], cpc=code, numeric_cpc=grepl("^[0-9]",code),
             prefix=ifelse(grepl("^[0-9]",code), substr(code,1,3), NA))
}

trade <- read_world("Trade_CropsLivestock")
q <- element(trade, 5910, "t")
v <- element(trade, 5922, "1000 USD")
ids <- intersect(complete(q), complete(v))
key <- metadata(q, ids)
stopifnot(all(q[ids,"Item"] == v[ids,"Item"]), all(q[ids,"Item.Code..CPC."] == v[ids,"Item.Code..CPC."]),
          all(key$numeric_cpc | grepl("^F",key$cpc)), !anyDuplicated(key$cpc))
Q <- matrix_of(q, ids)
V <- matrix_of(v, ids)
fq <- matrix_of(q, ids, TRUE)
fv <- matrix_of(v, ids, TRUE)
stopifnot(all(fq %in% c("A","E")),all(fv %in% c("A","E")))
official <- fq == "A" & fv == "A"
muv <- readxl::read_xlsx("Data/CMO-Historical-Data-Annual.xlsx",
                          sheet="Annual Indices (Real)", .name_repair="unique_quiet")
cpi <- readxl::read_xlsx("Data/Other stuff/historical-cpi-u-202512.xlsx",
                          sheet="Index Averages",col_names=FALSE,.name_repair="minimal")
deflator <- function(d, i, j) {
  a <- as.numeric(d[[j]][match(years,d[[i]])])
  stopifnot(all(is.finite(a) & a>0))
  mean(a[years %in% 2014:2016])/a
}
def <- deflator(muv,1,18)
nominal <- V/Q
real <- nominal * def
old <- read.csv("ARER_submission/figures/items.csv")
old_names <- function(panel_id) old$Item[old$panel==panel_id]
key$baseline <- key$item %in% old_names("A")
key$high_code <- as.integer(ids)>=1700
key$official_years <- colSums(official)
key$official_changes <- colSums(official[-1,] & official[-length(years),])
key$mean_usd_kg <- colMeans(real)
sd_cols <- function(z) apply(z,2,sd,na.rm=TRUE)
key$sd_change <- sd_cols(diff(real))
key$relative <- key$sd_change/key$mean_usd_kg
key$level_cv <- sd_cols(real)/key$mean_usd_kg
key$sd_log_change <- sd_cols(diff(log(real)))
stopifnot(all(!key$numeric_cpc[key$high_code]),sum(key$baseline)==length(old_names("A")))
save_csv(key, "export_items")
# Check arithmetic overlap directly for a plausible two-product sum.
stopifnot(all(c("1900","836","837") %in% ids))
rubber <- data.frame(year=years)
for (measure in c("quantity","value")) {
  x <- if(measure=="quantity") Q else V
  rubber[[paste0(measure,"_1900")]] <- x[,"1900"]
  rubber[[paste0(measure,"_836_plus_837")]] <- x[,"836"]+x[,"837"]
}
save_csv(rubber, "rubber")

# OLS with intercept. Test a = 1 for absolute volatility and 0 for relative measures.
fits <- list()
reg <- function(sample, spec, m, s, null=1, cluster=NULL, linear=FALSE, fixed=FALSE) {
  stopifnot(length(m)==length(s), all(is.finite(m)&m>0), all(is.finite(s)&s>0))
  x <- log(m)
  y <- if(linear) s else log(s)
  f <- if(fixed) lm(y~x+factor(cluster)) else lm(y~x)
  df <- df.residual(f)
  G <- NA_integer_
  method <- "HC3"
  if (is.null(cluster)) {
    se <- sqrt(sandwich::vcovHC(f,type="HC3")[2,2])
  } else {
    stopifnot(!anyNA(cluster),length(cluster)==length(x))
    G <- length(unique(cluster))
    df <- G-1
    method <- "CPC3 cluster HC1"
    se <- sqrt(sandwich::vcovCL(f,cluster=cluster,type="HC1",cadjust=TRUE)[2,2])
  }
  a <- unname(coef(f)[2])
  r <- summary(f)
  fits[[length(fits)+1L]] <<- data.frame(sample,spec,N=length(m),slope=a,
    lower=a-qt(.975,df)*se,upper=a+qt(.975,df)*se,R2=r$r.squared,adjR2=r$adj.r.squared,
    intercept=unname(coef(f)[1]),se,method,G,null,p=2*pt(-abs((a-null)/se),df))
  if (is.null(cluster) && sample %in% c("numeric","numeric_01","numeric_2") &&
      spec!="prefix_centroids") {
    group_ids <- key$prefix[match(names(m),key$id)]
    reg(sample,paste0("cluster_",spec),m,s,null,cluster=group_ids,linear=linear)
  }
  invisible(a)
}
fit <- function(sample,spec,z,...) reg(sample,spec,colMeans(z),sd_cols(diff(z)),...)
baseline_check <- function(panel_id,z) {
  b <- old[old$panel==panel_id,]
  stopifnot(!anyNA(z),length(b$Item)==ncol(z),
            max(abs(log(colMeans(z)/b$mean_level)))<1e-10,
            max(abs(log(sd_cols(diff(z)[-1,])/b$sd_change)))<1e-10)
  reg(panel_id,"original_62",colMeans(z),sd_cols(diff(z)[-1,]))
  fit(panel_id,"all_63",z)
}
baseline_check("A", real[,ids[match(old_names("A"),key$item)]])
samples <- list(all=rep(TRUE,nrow(key)), baseline=key$baseline,
                low_code= !key$high_code, baseline_low=key$baseline & !key$high_code,
                baseline_numeric=key$baseline & key$numeric_cpc, numeric=key$numeric_cpc,
                high_code=key$high_code, low_F=!key$numeric_cpc & !key$high_code,
                F_only=!key$numeric_cpc, numeric_01=key$numeric_cpc & startsWith(key$cpc,"01"),
                numeric_2=key$numeric_cpc & startsWith(key$cpc,"2"))
for (s in names(samples)) {
  z <- real[,samples[[s]]]
  fit(s,"all_63",z)
  reg(s,"original_62",colMeans(z),sd_cols(diff(z)[-1,]))
}
# Contrast the baseline universe, broad low-code screen and numeric CPC sample.
stats <- deps <- omissions <- list()
summary_vec <- function(v) {
  q <- unname(quantile(v,c(0,.05,.25,.5,.75,.95,1)))
  data.frame(min=q[1],p05=q[2],q1=q[3],median=q[4],q3=q[5],p95=q[6],max=q[7],mean=mean(v))
}
for (s in c("baseline","low_code","numeric")) {
  use <- samples[[s]]
  z <- real[,use]
  d <- diff(z)
  m <- colMeans(z)
  vol <- sd_cols(d)
  good <- official[,use]
  for (field in c("mean_usd_kg","sd_change","relative","level_cv","sd_log_change")) {
    stats[[length(stats)+1L]] <- data.frame(sample=s,measure=field,N=ncol(z),
                                            summary_vec(key[[field]][use]))
  }
  reg(s,"relative",m,vol/m,0)
  reg(s,"level_cv",m,sd_cols(z)/m,0)
  reg(s,"log_changes",m,sd_cols(diff(log(z))),0)
  reg(s,"log_changes_linear",m,sd_cols(diff(log(z))),0,linear=TRUE)
  fit(s,"nominal",nominal[,use])
  fit(s,"cpi_u",nominal[,use]*deflator(cpi,2,5))
  reg(s,"MAD",m,apply(d,2,mad))
  trim <- function(a) {
    j <- floor(length(a)*.10)
    sd(sort(a)[(1+j):(length(a)-j)])
  }
  reg(s,"trimmed",m,apply(d,2,trim))
  keep <- !years %in% c(1973,1974,2007,2008)
  change_ok <- keep[-1] & keep[-length(keep)]
  stopifnot(sum(change_ok)==57)
  reg(s,"no_spikes",colMeans(z[keep,]),sd_cols(d[change_ok,]))
  # Never bridge a missing or excluded year. Recompute both axes after filtering.
  f <- z
  f[!good] <- NA
  for (min_pairs in c(2,30,63)) {
    sel <- colSums(is.finite(diff(f)))>=min_pairs
    zz <- f[,sel]
    reg(s,paste0("official_", min_pairs),colMeans(zz,na.rm=TRUE),sd_cols(diff(zz)))
    fit(s,paste0("matched_",min_pairs),z[,sel])
  }
  pc <- svd(scale(d),nu=1,nv=0)
  centered <- scale(d,scale=FALSE)
  residual <- centered - pc$u %*% crossprod(pc$u,centered)
  reg(s,"remove_pc1",m,sd_cols(residual))
  R <- cor(d)
  pairs <- R[upper.tri(R)]
  deps[[s]] <- data.frame(sample=s,pairs=length(pairs),summary_vec(pairs),
                         over_95=sum(pairs>.95),pc1=pc$d[1]^2/sum(pc$d^2),
                         residual_mean=mean(cor(residual)[upper.tri(R)]))
  if (s=="baseline" || s=="numeric") {
    pairs_idx <- which(upper.tri(R) & R>.90,arr.ind=TRUE)
    names_here <- key$item[use]
    save_csv(data.frame(item1=names_here[pairs_idx[,1]],item2=names_here[pairs_idx[,2]],
                        r=R[pairs_idx]),paste0("pairs_",s))
  }
  # Two disjoint windows. Also estimate cross-window means vs dispersion.
  early <- z[years<=1992,]
  late <- z[years>=1993,]
  fit(s,"1961_1992",early)
  fit(s,"1993_2024",late)
  reg(s,"early_mean_late_sd",colMeans(early),sd_cols(diff(late)))
  reg(s,"late_mean_early_sd",colMeans(late),sd_cols(diff(early)))
  if (s=="numeric") {
    group <- key$prefix[use]
    for (g in unique(group)) {
      sel <- group!=g
      omissions[[g]] <- data.frame(prefix=g,omitted=sum(!sel),N=sum(sel),
           slope=unname(coef(lm(log(vol[sel])~log(m[sel])))[2]))
    }
    # Equal weight per 3-digit group via mean log coordinates.
    reg(s,"prefix_centroids",exp(tapply(log(m),group,mean)),exp(tapply(log(vol),group,mean)))
    reg(s,"prefix_within",m,vol,cluster=group,fixed=TRUE)
  }
}
save_csv(bind_rows(stats),"distribution")
save_csv(bind_rows(deps),"dependence")
save_csv(bind_rows(omissions),"omit_prefix")

# Secondary series. Reproduce draft samples, then free yields of the value join.
prod <- read_world("Production_Crops_Livestock")
val <- read_world("Value_of_Production")
prod_t <- element(prod,5510,"t")
area <- element(prod,5312,"ha")
yield <- element(prod,5412,"kg/ha")
vap <- element(val,58,"1000 USD")
id_by_name <- function(d,nm) {
  ids <- rownames(d)[match(nm,d$Item)]
  stopifnot(!anyNA(ids))
  ids
}
for (k in c("B","C","D")) {
  nm <- old_names(k)
  den <- switch(k,B=area,C=prod_t,D=yield)
  bottom <- matrix_of(den,id_by_name(den,nm))
  z <- if(k=="D") bottom else {
    iv <- id_by_name(vap,nm)
    stopifnot(all(matrix_of(vap,iv,TRUE)=="E"))
    matrix_of(vap,iv)/bottom*(if(k=="B")1000 else 1)
  }
  baseline_check(k,z)
}
yi <- complete(yield)
yk <- metadata(yield,yi)
yk$baseline <- yk$item %in% old_names("D")
save_csv(yk,"yield_items")
for (s in c("yield_baseline","yield_all","yield_numeric")) {
  use <- switch(s,yield_baseline=yk$baseline,yield_all=rep(TRUE,nrow(yk)),yield_numeric=yk$numeric_cpc)
  z <- matrix_of(yield,yi[use])
  m <- colMeans(z)
  fit(s,"all_63",z)
  reg(s,"raw_levels",m,sd_cols(z))
  for (i in 1:2) {
    detrend <- function(w) lm.fit(cbind(1,poly(years,i)),w)$residuals
    reg(s,paste0("degree_",i),m,sd_cols(detrend(z)))
    reg(s,paste0("log_degree_",i),m,sd_cols(detrend(log(z))),0)
  }
  smooth <- function(w) apply(w,2,function(y) residuals(loess(y~years,degree=1,span=.35)))
  reg(s,"loess",m,sd_cols(smooth(z)))
  reg(s,"log_loess",m,sd_cols(smooth(log(z))),0)
}

# Exploratory contrast of code prefixes with an interaction in the pooled model.
sel <- samples$numeric_01 | samples$numeric_2
contrast <- data.frame(x=log(key$mean_usd_kg[sel]),y=log(key$sd_change[sel]),
                       family=as.integer(samples$numeric_2[sel]), group=key$prefix[sel])
f <- lm(y~x*family,contrast)
gap <- unname(coef(f)["x:family"])
G <- length(unique(contrast$group))
gap_stats <- function(se,df,method) {
  data.frame(method,N=nrow(contrast),slope_2_minus_01=gap,se,df,
             lower=gap-qt(.975,df)*se,upper=gap+qt(.975,df)*se,
             p=2*pt(-abs(gap/se),df))
}
save_csv(rbind(gap_stats(sqrt(sandwich::vcovHC(f,type="HC3")[4,4]),df.residual(f),"HC3"),
               gap_stats(sqrt(sandwich::vcovCL(f,cluster=contrast$group,type="HC1")[4,4]),
                         G-1,"CPC3 cluster HC1")),"prefix_contrast")

# Common resampling across columns retains the contemporaneous shock structure.
# Means and items stay fixed. Resample precomputed changes to avoid artificial jumps.
set.seed(19612024)
z <- real[,key$numeric_cpc]
delta <- diff(z)
x <- log(colMeans(z))
w <- (x-mean(x))/sum((x-mean(x))^2)
time_check <- function(block,B=1999) {
  n <- nrow(delta)
  a <- replicate(B,{
    starts <- sample.int(n,ceiling(n/block),replace=TRUE)
    idx <- as.vector(outer(0:(block-1),starts-1L,"+"))[1:n] %% n + 1
    d <- delta[idx,]
    s2 <- (colSums(d*d)-n*colMeans(d)^2)/(n-1)
    if(any(s2<=0)) NA_real_ else sum(w*log(s2)/2)
  })
  data.frame(block,B,valid=sum(is.finite(a)),lower=unname(quantile(a,.025,na.rm=TRUE)),
             upper=unname(quantile(a,.975,na.rm=TRUE)))
}
save_csv(bind_rows(lapply(c(3,5,8),time_check)),"year_blocks")
# Previously audited Canada conversion proxy. Compare like nominal series and years.
fx <- read.csv("robustness-audit/results/canada_proxy.csv")
stopifnot(all(fx$year==1991:2024))
short <- nominal[years>=1991,key$numeric_cpc]
fit("numeric","usd_1991_2024",short)
fit("numeric","cad_proxy_1991_2024",short*fx$median)
models <- bind_rows(fits)
stopifnot(!anyDuplicated(models[c("sample","spec")]))
save_csv(models,"models")
writeLines(capture.output(sessionInfo()),file.path(out,"session.txt"))


# A compact candidate table, with the full precision behind its estimates.
specs <- c("all_63","cpi_u","MAD","trimmed","no_spikes","official_2",
           "official_63","remove_pc1","relative","log_changes")
labels <- c("All annual changes","CPI-U deflator","Median absolute deviation",
            "Trimmed standard deviation","Omit spike years and adjacent changes",
            "Official observations only","Official in every year","First component removed",
            "Change SD divided by mean","SD of log changes")
sel <- match(paste0("numeric/cluster_",specs),paste(models$sample,models$spec,sep="/"))
stopifnot(!anyNA(sel))
tab <- data.frame(specification=labels,models[sel,c("N","G","slope","lower","upper","R2","null","p")])
save_csv(tab,"candidate_table")
