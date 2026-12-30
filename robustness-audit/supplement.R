# Rebuild export unit values from national records and compare matched national
# producer series. Neither exercise replaces the manuscript's World records.
national <- function(file,codes) {
  d <- as.data.frame(data.table::fread(paste0("Data/",file,".csv"),select=c(1,4,7,9,grep("^Y[0-9]+F?$",names(data.table::fread(paste0("Data/",file,".csv"),nrows=0)))),nThread=3))
  names(d)[1:4] <- c("area","item","element","unit")
  d[d$area<5000 & !(d$area %in% c(261,265,266,268,269,351)) & d$element %in% codes,]
}
pair <- function(d,code,ids) {
  u <- d[d$element==code & d$item %in% ids,]
  stopifnot(!anyDuplicated(u[c("area","item")]))
  u
}
values <- function(d,yr) as.matrix(d[paste0("Y",yr)])
flags <- function(d,yr) as.matrix(d[paste0("Y",yr,"F")])
align <- function(...) {
  l <- list(...)
  key <- lapply(l,function(x) paste(x$area,x$item))
  both <- Reduce(intersect,key)
  Map(function(x,k) x[match(both,k),],l,key)
}
national_export <- function() {
  T <- national("Trade_CropsLivestock_E_All_Data",c(5910,5922))
  id <- trade$Item.Code[match(colnames(X$A),trade$Item)]
  D <- align(pair(T,5910,id),pair(T,5922,id))
  q <- values(D[[1]],years); v <- values(D[[2]],years)
  good <- is.finite(q) & is.finite(v) & q>0 & v>0
  official <- good & flags(D[[1]],years)=="A" & flags(D[[2]],years)=="A"
  official[is.na(official)] <- FALSE
  total <- function(x,ok) {
    x[!ok] <- 0
    z <- rowsum(x,D[[1]]$item)
    t(z[match(id,rownames(z)),])
  }
  allv <- total(v,good); allq <- total(q,good)
  offv <- total(v,official); offq <- total(q,official)
  valid <- function(w) colSums(is.finite(w)&w>0)==length(years)
  keep <- valid(allv)&valid(allq)&valid(offv)&valid(offq)
  cat("National export paired positive, paired official, complete items",sum(good),sum(official),sum(keep),"\n")
  print(quantile((offv/allv)[,keep],c(0,.1,.25,.5,.75,.9,1)))
  z <- function(v,q) (v/q*deflate)[,keep]
  add("A","national paired positive, matched",z(allv,allq))
  add("A","national official A/A, matched",z(offv,offq))
  emit(data.frame(item=colnames(X$A),included=keep,official_value_share=colSums(offv)/colSums(allv),
                  official_quantity_share=colSums(offq)/colSums(allq)),"official_coverage")
}
implied_rate <- function() {
  # Proxy only. Canada is area 33. Compare current SLC with current USD.
  v <- national("Value_of_Production_E_All_Data",c(56,57))
  v <- v[v$area==33,]
  d <- align(pair(v,56,v$item),pair(v,57,v$item))
  yy <- 1991:2024
  r <- values(d[[1]],yy)/values(d[[2]],yy)
  r[!is.finite(r)|r<=0] <- NA
  a <- apply(r,2,median,na.rm=TRUE)
  emit(data.frame(year=yy,items=colSums(!is.na(r)),median=a,mad=apply(r,2,mad,na.rm=TRUE)),"canada_proxy")
  stopifnot(all(is.finite(a)))
  a
}
national_producer <- function() {
  P <- national("Production_Crops_Livestock_E_All_Data",5510)
  V <- national("Value_of_Production_E_All_Data",55:58)
  ids <- prod$Item.Code[match(colnames(X$C),prod$Item)]
  stats <- list()
  for(i in 1:3) {
    yr <- if(i==1) years else 1991:2024
    dollars <- if(i==3) "current" else "constant"
    D <- align(pair(P,5510,ids),pair(V,if(i==3)57 else 58,ids),pair(V,if(i==3)56 else 55,ids))
    stopifnot(all(D[[1]]$unit=="t"),all(D[[2]]$unit=="1000 USD"),all(D[[3]]$unit=="1000 SLC"))
    m <- lapply(D,values,yr)
    ok <- Reduce(`&`,lapply(m,function(a) rowSums(is.finite(a)&a>0)==length(yr)))
    z <- lapply(m[2:3],function(a) t((a/m[[1]])[ok,,drop=FALSE]))
    key <- D[[1]][ok,c("area","item")]
    if(nrow(key)<5) next
    good <- Reduce(`&`,lapply(z,function(a) apply(diff(a)[-1,],2,sd)>0))
    use <- good & key$area %in% names(which(table(key$area[good])>=2))
    key <- key[use,]
    if(nrow(key)<5) next
    for(j in 1:2) {
      a <- z[[j]][,use]
      unit <- paste(dollars,c("USD","SLC")[j])
      stats[[length(stats)+1]] <- data.frame(start=min(yr),unit,N=nrow(key),areas=length(unique(key$area)),
          items=length(unique(key$item)),summ(disp(change(a))/colMeans(a)))
      x <- log(colMeans(a)); y <- log(apply(diff(a)[-1,],2,sd))
      cat("Currency test",min(yr),j,ncol(a),length(unique(key$area)),length(unique(key$item)),"\n")
      for(fe in c(FALSE,TRUE)) {
        fit <- if(fe) lm(y~x+factor(area),data=key) else lm(y~x)
        g <- length(unique(key$item))
        se <- sqrt(sandwich::vcovCL(fit,cluster=key$item,type="HC1")["x","x"])
        spec <- paste(min(yr),"to 2024",unit,if(fe)"area FE" else "pooled")
        record("National C",spec,fit,se,g-1,"commodity CR1",1,g)
      }
    }
  }
  emit(bind_rows(stats),"national_dispersion")
}
