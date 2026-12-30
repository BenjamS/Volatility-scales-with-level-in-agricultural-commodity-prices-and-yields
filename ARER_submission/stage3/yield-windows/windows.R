# From the repository root, run Rscript --vanilla windows.R NEW.csv
# Window sensitivity on the fixed Stage 2 yield sample. This is not a replication
# of Döring et al.'s cross-country regressions or their country quality screens.
args <- commandArgs(TRUE)
stopifnot(length(args)==1L, !file.exists(args[1]))
base <- "ARER_submission/stage2/results"
items <- subset(read.csv(file.path(base,"yield_items.csv")),numeric_cpc)
stopifnot(nrow(items)==151,!anyDuplicated(items$id))
f <- file("Data/Production_Crops_Livestock_E_All_Data.csv", "r")
world <- readLines(f,1)
repeat {
  b <- readLines(f,10000L,warn=FALSE)
  if(!length(b)) break
  world <- c(world,grep('^"?5000"?,',b,useBytes=TRUE,value=TRUE))
}
close(f)
data <- subset(read.csv(text=world),Element.Code==5412 & Unit=="kg/ha" & Area=="World")
stopifnot(!anyDuplicated(data$Item.Code))
data <- data[match(items$id,data$Item.Code),]
stopifnot(all(data$Item==items$item))
fit <- function(t) {
  Y <- t(as.matrix(data[paste0("Y",t)]))
  stopifnot(all(is.finite(Y)&Y>0))
  m <- colMeans(Y)
  x <- log(m)
  resid <- lm.fit(cbind(1,t-mean(t)),Y)$residuals
  spec <- list(raw_levels=Y,degree_1=resid,all_changes=diff(Y))
  do.call(rbind,lapply(names(spec),function(s) {
    sd_y <- apply(spec[[s]],2,sd)
    stopifnot(all(sd_y>0))
    mod <- lm(log(sd_y)~x)
    a <- unname(coef(mod)[2])
    b <- unname(coef(lm(log10(sd_y^2)~log10(m)))[2])
    stopifnot(abs(2*a-b)<1e-10)
    se <- sqrt(sandwich::vcovHC(mod,type="HC3")[2,2])
    margin <- qt(.975,df.residual(mod))*se
    data.frame(start=min(t),end=max(t),years=length(t),measure=s,N=length(m),
               SD_slope=a,lower95=a-margin,upper95=a+margin,variance_slope=b,
               R2=summary(mod)$r.squared)
  }))
}
full <- fit(1961:2024)
ref <- subset(read.csv(file.path(base,"models.csv")),sample=="yield_numeric")
idx <- match(c("raw_levels","degree_1","all_63"),ref$spec)
stopifnot(max(abs(full$SD_slope-ref$slope[idx]))<1e-9,max(abs(full$lower95-ref$lower[idx]))<1e-9)
decades <- do.call(rbind,lapply(1961:2015,function(i)fit(i:(i+9))))
ans <- rbind(full,decades)
print(subset(ans,years==64|start==2004),digits=5,row.names=FALSE)
print(tapply(decades$SD_slope,decades$measure,summary))
write.csv(ans,args[1],row.names=FALSE)
