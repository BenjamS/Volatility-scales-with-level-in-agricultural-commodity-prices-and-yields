# From the repository root, run
# Rscript --vanilla ARER_submission/stage3/diagnostics/level-shifts.R Data
# Optional: set SHIFT_CSV to an unused filename for a per-series audit.
# This descriptive screen identifies candidates, not statistical break dates.
out <- Sys.getenv("SHIFT_CSV")
if (nzchar(out)) stopifnot(!file.exists(out))
invisible(capture.output(source("ARER_submission/demo.R")))

screen <- function(label, z, yr, path, group=NULL) {
  d <- read.csv(path)
  stopifnot(nrow(z)==length(yr), all(diff(yr)==1), nrow(d)==ncol(z),
            setequal(d$id,colnames(z)), all(z>0))
  d <- d[match(colnames(z), d$id),]
  if ("change" %in% names(d)) d$sd <- d$change
  dz <- diff(z)
  mu <- colMeans(z)
  s <- sd_cols(dz)
  stopifnot(max(abs(mu/d$mu-1)) < 1e-10, max(abs(s/d$sd-1)) < 1e-10)

  # A boundary after row i compares i-4,...,i with i+1,...,i+5.
  # Ratios use the higher level divided by the lower in either direction.
  idx <- 5:(nrow(z)-5)
  ratios <- t(vapply(idx, function(i) {
    apply(z[(i+1):(i+5),,drop=FALSE],2,median) /
      apply(z[(i-4):i,,drop=FALSE],2,median)
  },numeric(ncol(z))))
  annual <- z[idx+1,]/z[idx,]
  factor_med <- pmax(ratios,1/ratios)
  joint <- function(f) (ratios>=f & annual>=f) | (ratios<=1/f & annual<=1/f)
  any_hit <- function(x) colSums(x)>0
  hit <- joint(1.5)
  # Omit the individual changes only, keeping every level for the mean.
  # This avoids creating artificial changes across gaps.
  trimmed <- dz
  trimmed[idx,] <- replace(dz[idx,], hit, NA_real_)
  stopifnot(sum(is.na(trimmed))==sum(hit))
  dates <- function(mask) apply(mask,2,function(h) paste(yr[idx+1][h],collapse=" "))
  cat("\n",label,range(yr),"\n")
  print(data.frame(factor=c(1.25,1.5,2),
    median_shift=sapply(c(1.25,1.5,2),function(f) sum(any_hit(factor_med>=f))),
    with_jump=sapply(c(1.25,1.5,2),function(f) sum(any_hit(joint(f))))))
  print(rbind(regress("Baseline",log(mu),s,group),
              regress("Skip flagged changes",log(mu),sd_cols(trimmed),group)))
  # Restrict the search to boundaries with all ten years inside 1991-2024.
  common <- yr[idx-4]>=1991
  cat("Series with a jump and median shift in 1991-2024:",
      sum(any_hit(hit[common,,drop=FALSE])),"\n")
  data.frame(panel=label,first=min(yr),last=max(yr),id=d$id,item=d$item,
    max_median_factor=apply(factor_med,2,max),
    median_shift_1.5=any_hit(factor_med>=1.5),jump_and_shift_1.5=any_hit(hit),
    jump_and_shift_2=any_hit(joint(2)),rise_years_1.5=dates(hit & annual>1),
    fall_years_1.5=dates(hit & annual<1),mean_level=mu,sd_changes=s,
    sd_skipping_flagged_changes=sd_cols(trimmed),row.names=NULL)
}
audit <- rbind(
  screen("1A exports",exports,years,"ARER_submission/stage3/diagnostics/results/items.csv",prefix),
  screen("1B producer price",kg,later,"ARER_submission/arer-figures/data/kg.csv"),
  screen("1C value per ha",ha,later,"ARER_submission/arer-figures/data/ha.csv"))
if (nzchar(out)) {
  con <- file(out,open="wx")
  tryCatch(write.csv(audit,con,row.names=FALSE),finally=close(con))
}
