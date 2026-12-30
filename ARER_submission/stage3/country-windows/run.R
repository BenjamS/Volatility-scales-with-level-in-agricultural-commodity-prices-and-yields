# Run from repository root. No files will be replaced.
args <- commandArgs(TRUE)
stopifnot(length(args)==1L,!file.exists(args[1]),dir.create(args[1]))
out <- args[1]
source("ARER_submission/stage3/country-windows/inputs.R")
save_csv <- function(d,name,compress=FALSE) {
  f <- file.path(out,paste0(name,if(compress) ".csv.gz" else ".csv"))
  stopifnot(!file.exists(f))
  if(compress) {
    conn <- gzfile(f,"wt")
    on.exit(close(conn))
    write.csv(d,conn,row.names=FALSE)
  } else fwrite(d,f)
}
names_key <- unique(meta[,.(crop_id,crop)])
stopifnot(!anyDuplicated(names_key$crop_id))
add_names <- function(d) {
  d[,crop:=names_key$crop[match(crop_id,names_key$crop_id)]]
  setcolorder(d,c("variable","start","end","years","rule","crop_id","crop","measure"))
  setorder(d,variable,start,end,measure,-N,crop)
}
overview <- function(d) {
  d[,.(crops=.N,pairs=sum(N),median_N=median(as.numeric(N)),
       median_a=median(a),q25=unname(quantile(a,.25)),q75=unname(quantile(a,.75)),
       positive=sum(a>0),below_one=sum(a<1),ci_above_zero=sum(lower>0),
       ci_below_one=sum(upper<1),ci_above_one=sum(lower>1),median_R2=median(R2)),
      by=.(variable,start,end,years,rule,measure)]
}
# Reconstruct the published three crops and retain the inclusion decisions.
demo <- moments("yield",2004,2013,TRUE)
demo[, `:=`(crop=meta$crop,country=meta$country,country_id=meta$country_id,
           eligible=screen(demo,10,"scaled"))]
save_csv(demo[crop_id %in% focus],"replication_screen")
demo_fits <- fit(demo[eligible==TRUE & crop_id %in% focus],"yield",2004L,2013L)
published <- data.table(crop_id=focus,N_paper=c(90,73,89),b_paper=c(.781,.728,1.363),
     b_se_paper=c(.160,.311,.235),intercept_paper=c(-1.224,-1.300,-1.383),
     adj_R2_paper=c(.204,.058,.271))
compare <- merge(add_names(demo_fits)[measure=="levels"],published,by="crop_id")
save_csv(compare,"replication")
print(compare[,.(crop,N_paper,N,b_paper,b,b_se_ols,a,lower,upper,adj_R2)])
print(demo[crop_id%in%focus,.(complete=sum(observations==10 & area_years==10),
       area=sum(base),round_only=sum(base & rounded>=2 & equal_pairs<2),
       repeat_only=sum(base & rounded<2 & equal_pairs>=2),
       both=sum(base & rounded>=2 & equal_pairs>=2),kept=sum(eligible)),by=crop])
# Scan every possible window. Additional quality checks for anchor dates.
allfits <- checks <- matched <- ledger <- shared <- list()
for(kind in c("price","yield")) {
  first <- if(kind=="yield") 1961L else 1991L
  for(last in seq.int(2024L,first+9L)) {
    for(begin in first:(last-9L)) {
      n <- last-begin+1L
      anchor <- last %in% c(2013L,2024L) || begin==2004L
      d <- moments(kind,begin,last)
      main <- d[screen(d,n,"scaled")]
      allfits[[length(allfits)+1L]] <- fit(main,kind,begin,last,if(kind=="price") "area_only" else "scaled")
      if(!anchor) next
      if(kind=="yield") {
        for(rule0 in c("strict","area_only")) {
          checks[[length(checks)+1L]] <- fit(d[screen(d,n,rule0)],kind,begin,last,rule0)
        }
        nA <- rowSums(FY[main$idx,years>=begin & years<=last,drop=FALSE]=="A",na.rm=TRUE)
        for(prop in c(.5,.8,1)) {
          checks[[length(checks)+1L]] <- fit(main[nA>=prop*n],kind,begin,last,paste0("official_",prop*100))
        }
        if(begin>=1991) {
          pd <- moments("price",begin,last)
          keep <- intersect(pd$idx[pd$base],main$idx)
          shared[[length(shared)+1L]] <- fit(pd[idx %in% keep],"price",begin,last,"shared")
          shared[[length(shared)+1L]] <- fit(main[idx %in% keep],"yield",begin,last,"shared")
        }
      }
      if(begin<=2004 && last>=2013) {
        ref <- if(kind=="yield") demo else moments(kind,2004L,2013L)
        ref <- ref[screen(ref,10,"scaled")]
        cc <- intersect(main$idx,ref$idx)
        x <- fit(main[idx %in% cc],kind,begin,last,"matched")
        y <- fit(ref[idx %in% cc],kind,begin,last,"matched")
        z <- merge(x,y[,.(crop_id,measure,N,a_ref=a)],by=c("crop_id","measure","N"))
        matched[[length(matched)+1L]] <- z
      }
      if(n %in% c(10L,15L,20L,21L,25L,30L,34L,40L,50L,64L) || begin==first) {
        sub <- copy(d)
        sub[,`:=`(variable=kind,start=begin,end=last,country=meta$country[idx],
             country_id=meta$country_id[idx],kept=screen(d,n,"scaled"))]
        ledger[[length(ledger)+1L]] <- sub
      }
    }
    if(last==2024L) message("Finished latest windows for ",kind)
  }
}
main <- add_names(rbindlist(allfits))
aux <- add_names(rbindlist(checks))
pair_vars <- add_names(rbindlist(shared))
save_csv(pair_vars,"shared_models")
save_csv(overview(pair_vars),"shared_summary")
paired <- add_names(rbindlist(matched))
stopifnot(!anyDuplicated(main,by=c("variable","start","end","crop_id","measure")))
summary_w <- overview(main)
print(summary_w[end==2024 & years%in%c(10,15,20,25,30,34,40,50,64) & measure=="levels",
    .(variable,years,crops,pairs,median_a,q25,q75,positive,below_one)])
save_csv(summary_w,"windows")
save_csv(summary_w[end==2024|end==2013|start==2004],"anchors")
save_csv(overview(aux),"quality_sensitivity")
on_elig <- aux[rule=="official_100",.(variable,start,end,measure,crop_id)]
save_csv(overview(main[on_elig,on=.(variable,start,end,measure,crop_id),nomatch=0]),"same_crops_as_official")
save_csv(aux,"quality_models")
save_csv(main[end==2024|end==2013|start==2004],"anchor_models")
save_csv(paired,"paired")
save_csv(paired[,.(crops=.N,pairs=sum(N),median_ref=median(a_ref),median_a=median(a),
     median_shift=median(a-a_ref),median_abs_shift=median(abs(a-a_ref))),
     by=.(variable,start,end,years,measure)],"paired_summary")
save_csv(summary_w[,.(windows=.N,median_crops=median(as.numeric(crops)),min_crops=min(crops),
     max_crops=max(crops),min_a=min(median_a),middle_a=median(median_a),max_a=max(median_a)),
     by=.(variable,years,measure)][order(variable,measure,years)],"lengths")
save_csv(rbindlist(ledger),"country_moments",TRUE)
save_csv(main,"all_models",TRUE)
