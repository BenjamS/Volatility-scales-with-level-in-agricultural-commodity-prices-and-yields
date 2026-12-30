# Independent reading, joins, statistics and inference for the three crops.
args <- commandArgs(TRUE)
stopifnot(length(args)==1)
read_result <- function(name) read.csv(file.path(args[1],paste0(name,".csv")))
read_rows <- function(src) {
  con <- file(file.path("Data",paste0(src,"_E_All_Data.csv")),"r")
  on.exit(close(con))
  dat <- readLines(con,1)
  repeat {
    rows <- readLines(con,10000,warn=FALSE)
    if(!length(rows)) break
    dat <- c(dat,grep(',"(Wheat|Potatoes|Rice)","(57|5510|5312)",',rows,value=TRUE,useBytes=TRUE))
  }
  subset(read.csv(text=dat),Area.Code<=299)
}
v <- read_rows("Value_of_Production")
p <- read_rows("Production_Crops_Livestock")
m <- readxl::read_xlsx("Data/CMO-Historical-Data-Annual.xlsx",sheet="Annual Indices (Real)",
                        col_names=FALSE,.name_repair="minimal")
stopifnot(grepl("MUV",m[[18]][6]))
index <- function(t) as.numeric(m[[18]][match(t,m[[1]])])
models <- read_result("three_crops")
ledger <- subset(read_result("countries"),eligible)
paired <- read_result("contrast")
check <- function(x,y) stopifnot(length(x)==length(y), max(abs(x-y))<1e-9)
for(i in seq_len(nrow(models))) {
  r <- models[i,]
  t <- r$start:r$end
  grab <- function(d,code) {
    z <- d[d$Item==r$crop & d$Element.Code==code,]
    stopifnot(!anyDuplicated(z$Area))
    a <- as.matrix(z[paste0("Y",t)])
    rownames(a) <- z$Area
    a
  }
  a <- grab(p,5312)
  b <- grab(v,57)
  cQ <- grab(p,5510)
  areas <- Reduce(intersect,list(rownames(a),rownames(b),rownames(cQ)))
  who <- areas[sapply(areas,function(k) isTRUE(all(is.finite(a[k,])) && mean(a[k,])>=1e4 &&
                all(b[k,]>0 & cQ[k,]>0)))]
  l <- subset(ledger,crop==r$crop & start==r$start)
  stopifnot(length(who)==r$N,setequal(who,l$country))
  l <- l[match(who,l$country),]
  prices <- sapply(who,function(k) b[k,]*mean(index(2014:2016))/(cQ[k,]*index(t)))
  mu <- colMeans(prices)
  s <- apply(prices,2,sd)
  ds <- apply(prices,2,function(z) sd(diff(z)))
  check(mu,l$mean_price)
  check(s,l$sd_level)
  check(ds,l$sd_change)
  x <- log(mu)-mean(log(mu))
  y <- if (r$measure=="levels") log(s) else log(ds)
  slope <- function(y) sum(y*x)/sum(x^2)
  ahat <- slope(y)
  e <- y-mean(y)-ahat*x
  h <- 1/r$N+x^2/sum(x^2)
  se <- sqrt(sum((x*e/(1-h))^2))/sum(x^2)
  check(c(ahat,2*ahat,cor(x,y)^2,ahat+qt(c(.025,.975),r$N-2)*se),
        c(r$a,r$b,r$R2,r$a_low,r$a_high))
  check(slope(log(ds))-slope(log(s)),subset(paired,crop==r$crop & start==r$start)$change_minus_level)
}
all_fits <- read_result("models")
check(all_fits$b,2*all_fits$a)
roll <- read_result("decades")
stopifnot(nrow(roll)==150,nrow(models)==18)
for(i in which(models$start!=1991)) {
  r <- models[i,]
  check(r$a,subset(roll,start==r$start & crop==r$crop & measure==r$measure)$a)
}
message("Verified country membership, means, both SDs, slopes, R-squared, HC3 intervals and paired slope differences for all 18 main rows.")
