# Independent HC3 calculation on the output pairs and integrity checks
path <- commandArgs(TRUE)[1]
d <- function(x) read.csv(file.path(path,paste0(x,".csv")))
m <- d("models")
i <- d("item_metrics")
stopifnot(all(m$lower<m$slope & m$slope<m$upper),all(m$R2>=0&m$R2<=1),
          all(is.finite(m$p)),!anyDuplicated(m[c("panel","spec")]))
for(k in LETTERS[1:4]) {
  z <- i[i$panel==k,]
  a <- m[m$panel==k & m$spec=="manuscript",]
  x <- log(z$mean)
  y <- log(z$sd_change)
  x <- x-mean(x); y <- y-mean(y)
  n <- length(x); ss <- sum(x*x)
  b <- sum(x*y)/ss
  h <- 1/n+x*x/ss
  se <- sqrt(sum(((y-b*x)*x/(1-h))^2))/ss
  stopifnot(a$N==n,abs(a$slope-b)<1e-10,abs(a$se-se)<1e-10,
            abs(a$R2-cor(x,y)^2)<1e-10,abs(a$upper-b-qt(.975,n-2)*se)<1e-10)
  r <- m[m$panel==k & m$spec=="change SD / level mean",]
  stopifnot(abs(r$slope-b+1)<1e-10,abs(a$p-r$p)<1e-10)
  print(c(panel=k,N=n,a=b,SE=se))
}
stopifnot(sum(d("world_official")$official_years==64)==107,
          all(d("time_bootstrap")$valid==d("time_bootstrap")$reps),
          sum(d("official_coverage")$included)==333)
cat(nrow(m),"specifications passed checks\n")
