# Run from the project root. Read only the World rows before the original functions.
suppressPackageStartupMessages({library(dplyr);library(tidyr);library(stringr)})
src <- readLines(Sys.glob("Scientific_reports_sub/*_SR.Rmd"),warn=FALSE,encoding="UTF-8")
block <- function(i,j) eval(parse(text=src[i:j]),envir=.GlobalEnv)
stopifnot(grepl("processDf <-",src[71]),grepl("df <- dfAreaProd",src[412]))
block(71,182)
thisFolder <- "Data/"
world <- function(path,...) {
  con <- pipe(sprintf("LC_ALL=C grep -a -E %s %s",shQuote('^(Area Code,|"Area.Code",|"5000",|5000,)'),shQuote(path)))
  open(con,"r")
  on.exit(close(con))
  x <- utils::read.csv(con,stringsAsFactors=FALSE)
  stopifnot(all(x$Area=="World"),nrow(x)>0)
  x
}
environment(processDf) <- list2env(list(read.csv=world),parent=.GlobalEnv)
block(238,257)
trade <- world("Data/Trade_CropsLivestock_E_All_Data.csv")
export <- df
block(402,414)
prod <- world("Data/Production_Crops_Livestock_E_All_Data.csv")
vap <- world(thisFilepath)
joint <- df
years <- 1961:2024
series <- function(d,field,name) {
  z <- categorizeItems(d)
  z$priceSeries <- z[[field]]
  p <- processRiskRewardDf(z) |> ungroup()
  p$panel <- name
  p$included <- with(p, group!="Other" & (name!="A" | Item!="Crude Materials nes") &
                       is.finite(lmPrice) & is.finite(lsPrice))
  q <- p[p$included,]
  print(name);print(getSlopeEtc(q));print(table(p$group,p$included))
  print(p$Item[!p$included & is.finite(p$lmPrice)])
  a <- split(z,z$Item)
  X <- sapply(q$Item,function(k) {
    w <- a[[k]]
    stopifnot(all(as.integer(w$year)==years),nrow(w)==64,all(w$priceSeries>0))
    w$priceSeries
  })
  rownames(X) <- years
  stopifnot(max(abs(log(colMeans(X))-q$lmPrice))<1e-10,
            max(abs(log(apply(diff(X)[-1,],2,sd))-q$lsPrice))<1e-10)
  list(X=X,sample=p)
}
panels <- list(A=series(export,"priceSeries","A"),B=series(joint,"haPrice","B"),
               C=series(joint,"kgPrice","C"),D=series(joint,"Yield","D"))
X <- lapply(panels,`[[`,"X")
