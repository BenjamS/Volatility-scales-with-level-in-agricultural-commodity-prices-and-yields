# Reproduction checks for Table 1 and the three Figure 3 crops.
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(TRUE)
stopifnot(length(args)==1L)
d <- fread(file.path(args[1],"replication_screen.csv"))
write_new <- function(tab,name) {
  file <- file.path(args[1],paste0(name,".csv"))
  stopifnot(!file.exists(file))
  fwrite(tab,file)
}
r <- d[eligible==TRUE,{
  x <- log10(mean)
  y <- log10(levels^2)
  mod <- lm(y~x)
  b <- coef(mod)[2]
  loo <- b-dfbeta(mod)[,2]
  .(N=.N,b=unname(b),min_t_ha=min(mean),max_t_ha=max(mean),
    lo_b=min(loo),lo_omitted=country[which.min(loo)],
    hi_b=max(loo),hi_omitted=country[which.max(loo)],
    b_without_Canada=if("Canada"%in%country) loo[country=="Canada"] else NA_real_,
    delta_AIC_quadratic=AIC(lm(y~x+I(x^2)))-AIC(mod),
    delta_AIC_cubic_vs_quadratic=AIC(lm(y~x+I(x^2)+I(x^3)))-AIC(lm(y~x+I(x^2))),
    spearman=cor(x,y,method="spearman"),shapiro_p=shapiro.test(resid(mod))$p.value)
},by=crop]
write_new(r,"influence")
print(r)
a <- fread("Data/Production_Crops_Livestock_E_All_Data.csv",check.names=TRUE,nThread=2)
can <- a[Area.Code==33 & Item.Code==116]
series <- function(code,flag="") as.vector(t(as.matrix(can[Element.Code==code,paste0("Y",2004:2013,flag),with=FALSE])))
t <- data.table(year=2004:2013,area_ha=series(5312),tonnes=series(5510),
               yield_kg_ha=series(5412),yield_flag=series(5412,"F"))
stopifnot(max(abs(t$yield_kg_ha-1000*t$tonnes/t$area_ha))<.051)
write_new(t,"canada_potatoes")
