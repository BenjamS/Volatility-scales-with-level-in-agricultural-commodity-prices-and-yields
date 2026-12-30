# From repository root run Rscript --vanilla flags.R NEW_DIRECTORY
args <- commandArgs(TRUE)
stopifnot(length(args)==1L,!file.exists(args[1]),dir.create(args[1]))
library(data.table)
setDTthreads(2)
base <- "ARER_submission/stage3"
out <- function(name) file.path(args[1],paste0(name,".csv"))
pr <- as.data.table(read.csv(file.path(base,"country-windows/results/country_moments.csv.gz")))[
 variable=="price" & start==1991 & end==2024 & kept & crop_id%in%c(15,27,116,56,44,176)]
getflag <- function(name,code){
 d <- fread(paste0("Data/",name,"_E_All_Data.csv"),check.names=TRUE,
  select=c("Area Code","Item Code","Element Code",paste0("Y",1991:2024,"F")))
 d <- d[Element.Code==code]
 key <- paste(d$Area.Code,d$Item.Code)
 idx <- match(paste(pr$country_id,pr$crop_id),key)
 stopifnot(!anyNA(idx),!anyDuplicated(key))
 as.matrix(d[idx,paste0("Y",1991:2024,"F"),with=FALSE])
}
val <- getflag("Value_of_Production",57)
qty <- getflag("Production_Crops_Livestock",5510)
print(table(val)); print(table(qty))
stopifnot(all(val=="E"),nrow(pr)==271)
pr[, `:=`(value_E=rowSums(val=="E"),quantity_E=rowSums(qty=="E"),quantity_A=rowSums(qty=="A"))]
pr[,flag:=ifelse(quantity_A==34,"A",ifelse(quantity_E==34,"E","Other"))]
print(table(pr$crop_id,pr$flag))
fwrite(pr,out("national_prices"))
nat <- fread("ARER_submission/arer-figures/data/illustrated.csv")
nat[,studentized:=rstudent(lm(log(sd_level)~log(mean_t_ha))),by=crop_id]
print(nat[,.(n=.N,low2=sum(studentized< -2),high2=sum(studentized>2),low3=sum(studentized< -3),high3=sum(studentized>3)),by=flag])
print(nat[order(studentized)][1:10,.(crop,country,flag,studentized)])
fwrite(nat[order(studentized)],out("yield_residuals"))
