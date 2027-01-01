# Run from the project root with Rscript --vanilla ARER_submission/make-supplement.R NEW_FILE.pdf
# Read the checked result tables. Output must be a new file.
suppressPackageStartupMessages(library(data.table))
if(!nzchar(Sys.which("qpdf"))) stop("Install qpdf to combine landscape tables with portrait pages.")
args <- commandArgs(TRUE)
if(length(args)!=1L || !grepl("[.]pdf$",args[1],ignore.case=TRUE) ||
   file.exists(args[1]) || !dir.exists(dirname(args[1]))) stop("Supply a new PDF filename.")
src <- dirname(normalizePath(sub("^--file=","",grep("^--file=",commandArgs(FALSE),value=TRUE)[1])))
read_result <- function(dir,file) fread(file.path(src,dir,paste0(file,".csv")),encoding="UTF-8")
cw <- function(n) read_result("stage3/country-windows/results",n)
ys <- function(n) read_result("stage3/yield-smoothness/results",n)
fg <- function(n) read_result("arer-figures/data",n)
allfits <- cw("crop-tables")
win <- cw("windows")[variable=="yield" & measure %in% c("levels","changes")]
replica <- cw("replication")
world <- ys("world")
wf <- ys("world_flags")
nat <- ys("country")[start==2004 & end==2013]
price <- allfits[variable=="price" & start==1991 & end==2024 & measure=="changes"]
starts <- c(2004,1994,2015,2005,1991,1961)
ends <- c(2013,2013,2024,2024,2024,2024)
dated <- function(i) paste0(starts[i],"–",ends[i])
period <- function(i) allfits[variable=="yield" & start==starts[i] & end==ends[i]]
methods <- c("levels","changes")
# Manuscript checks use printed precision for all six national Table 2B rows.
targets <- rbind(c(51,2058,.816,.876),c(52,2114,.763,.797),
                 c(57,2347,1.240,1.268),c(56,2254,.925,.999),
                 c(44,1718,.821,.850),c(35,1435,.855,.769))
for(i in 1:6) {
 d <- period(i)
 for(k in seq_along(methods)) {
   u <- d[measure==methods[k]]
   stopifnot(!anyDuplicated(u$crop_id),nrow(u)==targets[i,1],sum(u$N)==targets[i,2],
             round(median(u$a),3)==targets[i,k+2],all(u$N>=20),all(abs(2*u$a-u$b)<1e-10))
 }
}
stopifnot(round(median(price$a),3)==.926,
          all(round(wf[match(c("same_items_10_pairs","A_only_10_pairs"),label),a],3)==c(.767,.752)),
          all(round(cw("quality_sensitivity")[start==1961 & end==2024 & measure=="changes" &
              rule%in%c("area_only","strict")][order(rule),median_a],3)==c(.883,.683)))
stopifnot(nrow(world)==151,nrow(nat)==2058,nrow(price)==30,sum(price$N)==944,
          sum(price$upper<1)==1,price[upper<1,crop]=="Barley",all(price$lower<1),
          !anyDuplicated(nat,by=c("country_id","crop_id")),nrow(win)==1540*2)
check_slope <- function(response,expected) {
 m <- lm(log(response)~log(mean_t_ha),world)
 stopifnot(round(unname(coef(m)[2]),3)==expected)
}
check_slope(world$sd_change,.774)
check_slope(world$sd_level,.988)
long <- win[years>=20]
exception <- long[median_a>=1]
stopifnot(nrow(long)==1035*2,nrow(exception)==1,exception$start==2003,
          exception$end==2023,exception$measure=="changes",round(exception$median_a,3)==1.002)
ledger <- as.data.table(read.csv(file.path(src,"stage3/country-windows/results/country_moments.csv.gz")))
field <- file.path(dirname(src),"Data","Production_Crops_Livestock_E_All_Data.csv")
pr <- ledger[variable=="price" & start==1991 & end==2024 & kept & crop_id %in% price$crop_id]
rm(ledger)
qty <- fread(field,check.names=TRUE,select=c("Area Code","Item Code","Element Code",
    paste0("Y",1991:2024,"F")))[Element.Code==5510]
rows <- qty[pr,on=.(Area.Code=country_id,Item.Code=crop_id),which=TRUE]
stopifnot(nrow(pr)==944,!anyNA(rows),!anyDuplicated(rows))
flags <- as.matrix(qty[rows,paste0("Y",1991:2024,"F"),with=FALSE])
pr[,status:=ifelse(rowSums(flags=="A")==34,1L,ifelse(rowSums(flags=="E")==34,3L,2L))]
kg <- fg("kg")
stopifnot(!anyNA(pr$status),all(price$crop_id %in% kg$id))
for(id in price$crop_id) {
 m <- lm(log(changes)~log(mean),pr[crop_id==id])
 d <- price[crop_id==id]
 stopifnot(nobs(m)==d$N,abs(coef(m)[2]-d$a)<1e-8,
           abs(summary(m)$adj.r.squared-d$adj_R2)<1e-8)
}
source(file.path(src,"geography.R"))
geography <- read_geography(src)
regions <- geography$countries
region_ids <- unlist(regions,use.names=FALSE)
region_cols <- c("#1469C5","#8C4ABF","#008263","#E0620B","#374151","#CD489B","#C09504","#875329")

stopifnot(!anyDuplicated(region_ids),all(nat$country_id%in%region_ids))
nat[,reg:=rep(seq_along(regions),lengths(regions))[match(country_id,region_ids)]]
pr[,reg:=rep(seq_along(regions),lengths(regions))[match(country_id,region_ids)]]
stopifnot(!anyNA(pr$reg))
nat[,status:=ifelse(official==10,1L,ifelse(estimated==10,3L,2L))]
# Compact labels retain the commodity distinction. Tables follow the printed names.
short <- function(x) {
 labels <- c("Beans, dry"="Dry beans","Broad beans and horse beans, dry"="Broad & horse beans, dry",
 "Broad beans and horse beans, green"="Broad & horse beans, green",
 "Cantaloupes and other melons"="Cantaloupes & other melons","Cassava, fresh"="Cassava",
 "Chillies and peppers, green (Capsicum spp. and Pimenta spp.)"="Chillies & peppers, green",
 "Chillies and peppers, dry (Capsicum spp., Pimenta spp.), raw"="Chillies & peppers, dry",
 "Cinnamon and cinnamon-tree flowers, raw"="Cinnamon & flowers",
 "Coffee, green"="Green coffee","Other nuts (excluding wild edible nuts and groundnuts), in shell, n.e.c."="Other nuts in shell, n.e.c.",
 "Edible roots and tubers with high starch or inulin content, n.e.c., fresh"="Other starchy roots & tubers",
 "Anise, badian, coriander, cumin, caraway, fennel and juniper berries, raw"="Anise, coriander & related",
 "Kenaf, and other textile bast fibres, raw or retted"="Kenaf & other bast fibers",
 "Leeks and other alliaceous vegetables"="Leeks & related vegetables",
 "Groundnuts, excluding shelled"="Groundnuts in shell","Maize (corn)"="Maize",
 "Mangoes, guavas and mangosteens"="Mangoes, guavas & mangosteens",
 "Natural rubber in primary forms"="Natural rubber",
 "Nutmeg, mace, cardamoms, raw"="Nutmeg, mace & cardamoms",
 "Onions and shallots, dry (excluding dehydrated)"="Onions & shallots, dry",
 "Other berries and fruits of the genus vaccinium n.e.c."="Other Vaccinium fruits",
 "Other stimulant, spice and aromatic crops, n.e.c."="Other stimulants & spices",
 "Other vegetables, fresh n.e.c."="Other fresh vegetables",
 "Plantains and cooking bananas"="Plantains & cooking bananas",
 "Pumpkins, squash and gourds"="Pumpkins, squash & gourds",
 "Tangerines, mandarins, clementines"="Tangerines & related citrus",
 "Agave fibres, raw, n.e.c."="Agave fibers, raw, n.e.c.","Other fibre crops, raw, n.e.c."="Other fiber crops, raw",
 "Seed cotton, unginned"="Seed cotton","Unmanufactured tobacco"="Tobacco, unmanufactured")
 a <- labels[x]
 a[is.na(a)] <- x[is.na(a)]
 unname(a)
}
world[,nm:=short(item)]
price[,nm:=short(crop)]
allfits[,nm:=short(crop)]
setorder(world,nm)
setorder(price,a)
first <- period(1)[measure=="levels"][order(nm)]
stopifnot(!anyDuplicated(world$nm),sum(first$a>0)==50,sum(first$a<1)==35,
          sum(first$upper<1)==14,sum(first$lower>1)==2)
for(j in 1:nrow(first)) {
 u <- nat[crop_id==first$crop_id[j]]
 m <- lm(log(sd_level)~log(mean_t_ha),u)
 stopifnot(nrow(u)==first$N[j],abs(coef(m)[2]-first$a[j])<1e-8,
           abs(summary(m)$adj.r.squared-first$adj_R2[j])<1e-8)
}
# All dimensions are in typographic points from the top left of a US letter page.
ink <- "#173149"
muted <- "#425D72"
teal <- "#006C68"
rust <- "#A24120"
pale <- "#EEF4F6"
line <- "#C5D3DA"
red <- "#B53845"
thin <- "Fira Sans Condensed"
fmt <- function(z) sub("^-","−",sprintf("%.3f",z))
ci <- function(d) paste0("[",fmt(d$lower),", ",fmt(d$upper),"]")
count <- function(n) format(n,trim=TRUE,big.mark=",",scientific=FALSE)
pdf_out <- tempfile(fileext=".pdf")
cairo_pdf(pdf_out,width=8.5,height=11,pointsize=10,family="Fira Sans",onefile=TRUE)
label <- function(x,y,s,size=10,color=ink,bold=FALSE,align=0,face="Fira Sans",angle=0) {
 text(x,y,s,cex=size/10,col=color,font=if(bold)2 else 1,family=face,
      adj=c(align,.5),srt=angle)
}
rule <- function(y,x=31,to=581,color=line,width=.85) segments(x,y,to,y,col=color,lwd=width)
widthof <- function(s,size,bold=FALSE,face="Fira Sans") {
 old <- par(family=face)
 on.exit(par(old))
 strwidth(s,cex=size/10,font=if(bold)2 else 1)
}
fitlabel <- function(x,y,s,width,size=9,col=ink,bold=FALSE,face=thin) {
 sizes <- floor(2*pmin(size,width*size/widthof(s,size,bold,face)))/2
 if(min(sizes)<7) message("Small label: ",s[which.min(sizes)],"  ",min(sizes))
 for(i in seq_along(s)) label(x,y[i],s[i],sizes[i],col,bold,face=face)
}
para <- function(y,words,size=10.5,step=14,x=31,w=550,col=ink) {
 parts <- strsplit(words," +")[[1]]
 row <- ""
 for(s in parts) {
   test <- trimws(paste(row,s))
   if(widthof(test,size)>w-3) {
     label(x,y,row,size,col)
     y <- y+step
     row <- s
   } else row <- test
 }
 label(x,y,row,size,col)
 invisible(y+step)
}
page <- function(n,tag) {
 par(mar=rep(0,4),xaxs="i",yaxs="i",fg=ink,col=ink,lend="butt",family="Fira Sans")
 plot.new()
 plot.window(c(0,612),c(792,0))
 label(31,23,"SUPPLEMENTARY MATERIAL",9,teal,TRUE)
 label(581,23,tag,9,muted,TRUE,1)
 rule(36,color=teal,width=1.3)
 rule(752)
 label(31,768,"Fluctuation scaling in agricultural commodity markets and yields",9,muted)
 label(581,768,sprintf("%02d   /   12",n),9,teal,TRUE,1)
}
stripe <- function(y,h) rect(31,y-h/2,581,y+h/2,border=NA,col=rep(c(pale,"white"),length.out=length(y)))
headtext <- function(y,s) label(31,y,s,14,teal,TRUE)
right <- function(x,y,s,size=9,col=ink,bold=FALSE) label(x,y,s,size,col,bold,1,thin)
center <- function(x,y,s,size=9,col=ink,bold=FALSE) label(x,y,s,size,col,bold,.5,thin)

# 1. Guide to the comparisons.
page(1,"SAMPLES AND ESTIMATION")
label(31,68,"Evidence of fluctuation scaling in agricultural",22,ink,TRUE)
label(31,95,"commodity markets and yields",22,ink,TRUE)
para(128,"The World regressions compare commodities. The national regressions compare countries and territories growing the same crop. Each observation pairs a time average with a standard deviation (SD). Neither comparison measures the effect of a change on an individual farm.",11,15)
headtext(194,"Guide to the results")
idx <- c("Mean yields and annual variability for 151 World crops",
         "National yield plots for all 51 qualifying crops, 2004–2013",
         "Crop estimates for all six periods in Table 2B",
         "National producer price plots for all 30 qualifying crops, 1991–2024",
         "Regional scaling and sensitivity to commodity coverage","Homogeneity and yield variability")
y0 <- 212+(0:5)*16
stripe(y0,16)
label(39,y0,c("Table A","Figure A","Tables B1–B2","Figure B","Figure C and Table C","Theory"),9,teal,TRUE)
label(161,y0,idx,9.5)
right(573,y0,c("2","3–5","6–7","8–9","10–11","12"),10,ink,TRUE)
headtext(334,"How to read the estimates")
para(357,"The ordinary least squares (OLS) regression of log SD on log mean uses an intercept and equal weights. The SD exponent a is half the variance exponent b. At a = 1, SD is proportional to the mean. With a positive slope below one, absolute variability rises with the mean while relative variability falls.",10.5,14)
para(410,"National samples require complete records for the outcome and harvested area, at least 10,000 ha harvested on average and at least 20 reporting units per crop. The overlapping China aggregate is excluded. For yields, a series is excluded if either the count of values divisible by 100 kg/ha or the count of identical adjacent pairs reaches 20% of the years. In ten years, each count must be below two.",10.5,14)
para(477,"The 95% confidence intervals for national regressions use heteroskedasticity-robust HC3 standard errors and a t critical value with N − 2 degrees of freedom. N counts reporting units. Intervals are pointwise. Shared shocks and uncertainty in the estimated means and SDs may affect inference.",10.5,14)
headtext(538,"Replicating the 2004–2013 comparison")
para(561,"Döring et al. (2015, Table 1) used FAOSTAT data downloaded in 2014. Applying the same decade and screening rules to the 2026 extract gives the following estimates. Both b estimates are on the variance scale.",10,13)
lab <- c("Crop","Published N","Current N","Published b","Current b","Current a","95% CI for a")
xp <- c(38,173,240,323,397,465,574)
label(38,606,lab[1],9,muted,TRUE)
for(j in 2:7) right(xp[j],606,lab[j],9,muted,TRUE)
y0 <- 624+(0:2)*16
stripe(y0,16)
label(38,y0,replica$crop,9.5,ink,TRUE)
columns <- list(replica$N_paper,replica$N,fmt(replica$b_paper),fmt(replica$b),fmt(replica$a),ci(replica))
for(j in 1:6) right(xp[j+1],y0,columns[[j]],10,if(j==5)teal else ink,j==5)
rule(678)
label(31,690,"Sources",9.5,teal,TRUE)
para(704,"FAOSTAT, Crops and livestock products and Value of agricultural production. World Bank, Pink Sheet, Manufactures Unit Value index. Data accessed February 13, 2026.",9,11,col=muted)
para(728,"Döring, T. F., S. Knapp and J. E. Cohen (2015). Taylor’s power law and the stability of crop yields. Field Crops Research 183, 294–302.",8.5,10,col=muted)
label(31,741,"R generated the figures from the study data using code developed with assistance from OpenAI Codex.",8.5,muted)

# 2. The 151 World observations.
page(2,"TABLE A     /     FIGURE 2A AND TABLE 2A")
label(31,63,"World yield levels and annual changes",19,ink,TRUE)
label(31,87,"1961–2024     ·     151 crops     ·     64 levels and 63 changes per crop",11,teal,TRUE)
para(109,"Each crop contributes one point to Figure 2A. Both columns are in tonnes per hectare. SD is the sample standard deviation of annual yield changes. The horizontal axis uses the mean of the original levels.",10,13)
for(i in 1:3) {
 d <- world[((i-1)*51+1):min(51*i,nrow(world))]
 x <- 31+185*(i-1)
 y <- 159+(seq_len(nrow(d))-1)*10.52
 rect(x,y-5.26,x+180,y+5.26,col=rep(c(pale,"white"),length.out=nrow(d)),border=NA)
 label(x+3,142,"Crop",9,teal,TRUE)
 right(x+141,142,"Mean",9,teal,TRUE)
 right(x+177,142,"SD",9,teal,TRUE)
 rule(151,x,x+180)
 fitlabel(x+3,y,d$nm,102,8.5)
 right(x+141,y,fmt(d$mean_t_ha),8.5)
 right(x+177,y,fmt(d$sd_change),8.5,teal)
}
rule(697)
para(713,"The slope across the 151 crops is 0.774. Among the 104 with at least ten adjacent pairs of official observations, the slope is 0.767 using their full histories and 0.752 using only official levels and adjacent official pairs. Long commodity names are abbreviated.",9.5,12,col=muted)

# 3–5. Full extension of Figure 2D. Every eligible country point is drawn.
ticks <- function(r,m=3) {
 values <- sort(as.vector(outer(c(1,2,5),10^(-6:5))))
 v <- values[values>=r[1] & values<=r[2]]
 if(length(v)<2) v <- signif(exp(log(r[1])+c(.15,.8)*diff(log(r))),2)
 v[unique(round(seq(1,length(v),length.out=min(m,length(v)))))]
}
ticktext <- function(x) vapply(x,function(k)format(k,scientific=FALSE,trim=TRUE),"")
panel <- function(j,l,top,is_price=FALSE) {
 d <- if(is_price) price[order(nm)][j] else first[j]
 v <- if(is_price) pr[crop_id==d$crop_id] else nat[crop_id==d$crop_id]
 stopifnot(nrow(v)==d$N)
 fitlabel(l,top,d$nm,145,10,ink,TRUE)
 right(l+172,top,paste0("N = ",d$N),8.5,muted)
 label(l,top+12,paste0("a = ",fmt(d$a),"     Adj. R² = ",fmt(d$adj_R2)),8.5,teal,TRUE,face=thin)
 x <- log(if(is_price) v$mean else v$mean_t_ha)
 y <- log(if(is_price) v$changes else v$sd_level)
 ref <- if(is_price) kg[id==d$crop_id]
 xr <- range(x,if(is_price) log(ref$mu))
 yr <- range(y,if(is_price) log(ref$sd))
 xr <- xr+c(-1,1)*diff(xr)*.07
 yr <- yr+c(-1,1)*diff(yr)*.1
 X <- function(z) l+26+144*(z-xr[1])/diff(xr)
 Y <- function(z) top+77-56*(z-yr[1])/diff(yr)
 xt <- ticks(exp(xr))
 yt <- ticks(exp(yr))
 rect(l+26,top+21,l+170,top+77,col="#F3F7F9",border=NA)
 segments(X(log(xt)),top+21,X(log(xt)),top+77,col="#D7E2E8",lwd=.7)
 segments(l+26,Y(log(yt)),l+170,Y(log(yt)),col="#D7E2E8",lwd=.7)
 center(X(log(xt)),top+84,ticktext(xt),7.5,muted)
 right(l+23,Y(log(yt)),ticktext(yt),7.5,muted)
 draw <- function(slope,col,lty,wd) {
   z <- xr
   if(abs(slope)>1e-9) {
     cross <- sort(mean(x)+(yr-mean(y))/slope)
     z <- c(max(z[1],cross[1]),min(z[2],cross[2]))
   }
   lines(X(z),Y(mean(y)+(z-mean(x))*slope),col=col,lty=lty,lwd=wd)
 }
 draw(1,red,"22",1.15)
 draw(d$a,ink,1,1.45)
 for(k in 1:3) {
   keep <- v$status==k
   if(!any(keep)) next
   xx <- X(x[keep])
   yy <- Y(y[keep])
   colors <- region_cols[v$reg[keep]]
   if(k==3) {
      points(xx,yy,pch=4,col="white",cex=.76,lwd=2.15)
      points(xx,yy,pch=4,col=colors,cex=.76,lwd=1.25)
   } else {
      points(xx,yy,pch=c(21,24)[k],bg=colors,col="white",cex=c(.68,.72)[k],lwd=.5)
   }
 }
 if(is_price) points(X(log(ref$mu)),Y(log(ref$sd)),pch=23,bg=red,col="white",cex=1.05,lwd=.7)
}
region_key <- function() {
 for(j in 1:8) {
   left <- c(36,167,324,452)[1+(j-1)%%4]
   y <- 102+14*((j-1)%/%4)
   points(left,y,pch=16,col=region_cols[j],cex=.88)
   label(left+7,y,names(regions)[j],8.5,ink)
 }
 rule(129)
}
for(s in 1:3) {
 page(s+2,paste0("FIGURE A     /     PART ",s," OF 3     /     FIGURE 2D"))
 label(31,61,"National yield variability within crops",18,ink,TRUE)
 label(31,82,"2004–2013     ·     Mean yield on the horizontal axis and SD of yield levels on the vertical axis, both in t/ha",10,teal,TRUE)
 region_key()
 for(k in 1:17) panel((s-1)*17+k,31+187*((k-1)%%3),144+97*((k-1)%/%3))
 l <- 406
 label(l,630,"Reading the points and lines",9,teal,TRUE)
 for(i in 1:3) {
   points(l+4,633+13*i,pch=c(21,24,4)[i],bg=ink,col=ink,cex=.78,lwd=1)
   label(l+16,633+13*i,c("Official every year","Mixed or other flags","Estimated every year")[i],8.5,ink)
 }
 segments(l,686,l+22,686,col=ink,lwd=1.5)
 label(l+28,686,"OLS fit",8.5)
 segments(l,699,l+22,699,col=red,lwd=1.2,lty="22")
 label(l+28,699,"Slope of one",8.5)
 rule(716)
 para(728,"Each point is a country or territory. Both axes are logarithmic with crop-specific limits. The dashed line passes through the log–log centroid. Table B1 reports intervals. CWANA denotes Central and West Asia and North Africa.",8.5,11,col=muted)
}

# 6–7. Landscape tables preserve the same rows across both sets of windows.
# Insert the two pages after Figure A once the portrait PDF is complete.
portrait <- dev.cur()
wide <- tempfile(fileext=".pdf")
cairo_pdf(wide,width=11,height=8.5,pointsize=10,family="Fira Sans",onefile=TRUE)
crop_rows <- unique(rbindlist(lapply(1:6,function(i) period(i)[,.(crop_id,nm)])))[order(nm)]
stopifnot(!anyDuplicated(crop_rows$crop_id),!anyDuplicated(crop_rows$nm),nrow(crop_rows)==59)
for(block in 1:2) {
 par(mar=rep(0,4),xaxs="i",yaxs="i",fg=ink,col=ink,lend="butt",family="Fira Sans")
 plot.new()
 plot.window(c(0,792),c(612,0))
 label(24,16,"SUPPLEMENTARY MATERIAL",9,teal,TRUE)
 right(768,16,paste0("TABLE B",block,"     /     TABLE 2B"),9,muted,TRUE)
 rule(26,24,768,teal,1.2)
 label(24,43,"Yield scaling across countries within crops",15,ink,TRUE)
 right(768,44,"SD exponent a     ·     95% confidence interval     ·     R²",9,muted)
 h <- 7.8
 y <- 101+(0:58)*h
 rect(24,y-h/2,768,y+h/2,col=rep(c(pale,"white"),length.out=length(y)),border=NA)
 label(27,89,"Crop",8,ink,TRUE)
 fitlabel(27,y,crop_rows$nm,106,7.5)
 rule(96,24,768)
 rule(559,24,768)
 label(27,567,"Median across crops",8,teal,TRUE)
 for(j in 1:3) {
   i <- 3*(block-1)+j
   d <- period(i)
   left <- 135+(j-1)*211
   label(left+4,61,dated(i),10,ink,TRUE)
   right(left+207,61,sprintf("%d crops   ·   %s country–crop pairs",targets[i,1],count(targets[i,2])),8,muted)
   rule(69,left+3,left+208,teal,1.1)
   right(left+15,89,"N",8,muted,TRUE)
   v <- d[measure=="levels"][match(crop_rows$crop_id,crop_id)]
   ok <- !is.na(v$N)
   stopifnot(sum(ok)==targets[i,1],sum(v$N[ok])==targets[i,2])
   right(left+15,y[ok],v$N[ok],7.5,muted)
   if(any(!ok)) right(left+15,y[!ok],"—",7.5,muted)
   segments(left,55,left,573,col=line,lwd=.8)
   for(k in 1:2) {
     u <- d[measure==methods[k]][match(crop_rows$crop_id[ok],crop_id)]
     stopifnot(all(u$N==v$N[ok]),all(is.finite(u$a)))
     x <- left+18+(k-1)*96
     color <- c(ink,teal)[k]
     center(x+48,78,c("Yield levels","Annual changes")[k],8.5,color,TRUE)
     right(x+21,89,"a",7.5,color,TRUE)
     center(x+49,89,"95% CI",7.5,muted,TRUE)
     right(x+93,89,"R²",7.5,muted,TRUE)
     right(x+21,y[ok],fmt(u$a),7.5,color,TRUE)
     center(x+49,y[ok],ci(u),7.5,ink)
     right(x+93,y[ok],fmt(u$R2),7.5,muted)
     right(x+21,567,fmt(median(u$a)),8.5,teal,TRUE)
     segments(x-1,73,x-1,555,col=line,lwd=.6)
   }
 }
 rule(575,24,768)
 label(24,584,"N counts countries and territories. A dash indicates that the crop did not qualify for that window. Intervals use HC3 standard errors. Medians give each eligible crop equal weight.",8.5,muted)
 rule(593,24,768)
 label(24,602,"Fluctuation scaling in agricultural commodity markets and yields",8.5,muted)
 right(768,602,sprintf("%02d   /   12",5+block),9,teal,TRUE)
}
invisible(dev.off())
stopifnot(dev.cur()==portrait)

# 8–9. Full extension of Figure 1D.
for(s in 1:2) {
 page(7+s,paste0("FIGURE B     /     PART ",s," OF 2     /     FIGURE 1D"))
 label(31,61,"National producer price variability within crops",18,ink,TRUE)
 label(31,82,"1991–2024     ·     Mean real price on the horizontal axis and SD of annual changes on the vertical axis, both in USD/kg",10,teal,TRUE)
 region_key()
 for(k in 1:15) panel((s-1)*15+k,31+187*((k-1)%%3),144+101*((k-1)%/%3),TRUE)
 rule(641)
 label(31,657,"FAOSTAT production quantity flags",9,teal,TRUE)
 for(i in sort(unique(pr$status))) {
   points(36,660+13*i,pch=c(21,24,4)[i],bg=ink,col=ink,cex=.8)
   label(47,660+13*i,c("Official every year","Mixed or other flags","Estimated every year")[i],9)
 }
 label(253,657,"Fit and references",9,teal,TRUE)
 segments(253,673,278,673,col=ink,lwd=1.5)
 label(284,673,"OLS fit",9)
 segments(253,686,278,686,col=red,lwd=1.3,lty="22")
 label(284,686,"Slope of one",9)
 points(420,673,pch=23,bg=red,col=red,cex=.9)
 label(432,673,"World (excluded from fit)",9)
 para(706,sprintf("Each circle or triangle represents a country or territory. Both axes are logarithmic with crop-specific limits. Prices are in 2014–2016 USD. For 29 of 30 crops, the 95%% confidence interval for a includes unity. The sole exception is barley (a = %s, 95%% CI %s).",fmt(price[crop=="Barley",a]),ci(price[crop=="Barley"])),9,12,col=muted)
}
# 10–11. Regional fits with all eligible items, then a common-item check.
regdata <- function(n) read_result("stage3/regions/six",n)[
  design %in% c("World","FAO areas") & window=="paper"]
parts <- read_result("stage3/regions/six","membership")[design=="FAO areas"]
stopifnot(setequal(parts$region,names(geography$areas)))
for(key in names(geography$areas)) stopifnot(setequal(parts[region==key,area],geography$areas[[key]]))
obs <- regdata("items")
fits <- regdata("estimates")
# Match Figure 1A–C. The production panels also classify kiwi fruit and triticale.
categories <- c("Animal products","Cereals & roots","Fruit & vegetables",
                "Industrial, feed & other","Pulses, nuts & oils","Sugar, spices & beverages")
fills <- c("#2584BB","#F4B739","#2A9978","#737291","#B6549A","#C64A22")
symbols_d <- c(21,24,22,23,25,4)
groups <- unique(rbind(read_result("stage3/figure-options/results","groups")[,.(id,group)],
                       kg[,.(id,group)],fg("ha")[,.(id,group)]))
stopifnot(!anyDuplicated(groups$id))
obs[,category:=match(groups$group[match(id,groups$id)],categories)]
stopifnot(!anyNA(obs$category))
commodity_points <- function(x,y,k,size) {
 points(x,y,pch=symbols_d[k],bg=adjustcolor(fills,.82)[k],cex=size,
        col=ifelse(k==6,fills[6],adjustcolor("#132F44",.8)),
        lwd=ifelse(k==6,.95,.45))
}
allareas <- c("SE Asia","CWANA & Russia","Latin Am & Carib","East Asia","South Asia","Sub-Saharan Africa")
for(block in 1:2) {
areas <- allareas[(block-1)*3+1:3]
titles <- if(block==2) areas else c("Southeast Asia","CWANA & Russia","Latin America & Caribbean")
codes <- c("1A","1B","1C","2A")
metrics <- c("Export unit value","Producer price","Value per hectare","Yield")
periods <- c("1961–2024","1991–2024","1991–2024","1961–2024")
stopifnot(nrow(fits)==56,all(obs[,all(shared==(.N==7)),by=.(panel,id)]$V1))
stopifnot(all(fits[sample=="shared" & panel %in% c("1A","1B") & region!="World",lower<1 & upper>1]),
          all(fits[region=="Latin Am & Carib" & panel=="1B"][order(sample),round(a,3)]==c(1.104,1.039)))
page(9+block,paste0("FIGURE C AND TABLE C     /     PART ",block," OF 2"))
label(31,58,"Fluctuation scaling across commodities by region",17,ink,TRUE)
para(75,"Each point pairs the mean level (horizontal) with the SD of annual changes (vertical) on logarithmic axes. Solid lines show OLS fits. Dashed lines have slope one. Brackets give pointwise 95% intervals for the slope a.",9.5,11)
key_width <- widthof(categories,8.5,FALSE,thin)+11
gap <- (550-sum(key_width))/5
stopifnot(gap>2)
key_x <- 31+c(0,cumsum(key_width[-6]+gap))
commodity_points(key_x+4,rep(101,6),1:6,.86)
label(key_x+11,101,categories,8.5,ink,face=thin)
for(j in 1:3) center(123+185*(j-1),117,titles[j],10.5,ink,TRUE)
for(i in 1:4) {
  top <- 131+(i-1)*99
  dd <- obs[panel==codes[i] & region %in% allareas]
  label(31,top,paste0(codes[i],"    ",metrics[i],"   ·   ",periods[i],"   ·   ",
    c("2014–16 USD/kg","2014–16 USD/kg","2014–16 USD/ha","t/ha")[i]),9,ink,TRUE)
  xr <- range(log(dd$mu)); yr <- range(log(dd$sd))
  xr <- xr+c(-1,1)*.045*diff(xr); yr <- yr+c(-1,1)*.06*diff(yr)
  for(j in 1:3) {
    l <- 31+185*(j-1)
    d <- dd[region==areas[j]]
    u <- fits[region==areas[j] & panel==codes[i] & sample=="all"]
    x <- log(d$mu); y <- log(d$sd)
    stopifnot(nrow(d)==u$N,abs(coef(lm(y~x))[2]-u$a)<1e-9)
    label(l,top+12,sprintf("a = %.3f  [%.3f, %.3f]",u$a,u$lower,u$upper),8.5,teal,TRUE,face=thin)
    right(l+177,top+12,paste0("N = ",u$N),8,muted)
    X <- function(z) l+28+149*(z-xr[1])/diff(xr)
    Y <- function(z) top+77-58*(z-yr[1])/diff(yr)
    xt <- ticks(exp(xr)); yt <- ticks(exp(yr))
    rect(l+28,top+19,l+177,top+77,col=pale,border=NA)
    segments(X(log(xt)),top+19,X(log(xt)),top+77,col="white")
    segments(l+28,Y(log(yt)),l+177,Y(log(yt)),col="white")
    center(X(log(xt)),top+84,ticktext(xt),7.5,muted)
    right(l+25,Y(log(yt)),ticktext(yt),7.5,muted)
    for(slope in c(1,u$a)) {
      z <- mean(x)+(yr-mean(y))/slope
      z <- c(max(z[1],xr[1]),min(z[2],xr[2]))
      lines(X(z),Y(mean(y)+slope*(z-mean(x))),lwd=1.25,
            col=if(slope==1)red else ink,lty=if(slope==1)"32" else "solid")
    }
    commodity_points(X(x),Y(y),d$category,.58)
  }
}
headtext(536,"Table C    Exponents for the same items across regions")
cols <- c(193,252,343,444,574)
label(36,556,"Measure",9,muted,TRUE)
for(j in 1:5) right(cols[j],556,c("Common N","World",areas)[j],9,muted,TRUE)
rule(564)
stripe(574+15*(0:3),15)
for(i in 1:4) {
  y <- 574+15*(i-1)
  u <- fits[panel==codes[i] & sample=="shared" & region%in%c("World",areas)]
  stopifnot(uniqueN(u$N)==1,nrow(u)==4)
  label(36,y,metrics[i],9.5)
  right(cols[1],y,u$N[1],9.5)
  for(j in 1:4) right(cols[j+1],y,fmt(u[region==c("World",areas)[j],a]),9.5)
}
rule(628)
para(640,"For each measure, Table C retains only items with complete positive series in all six regions and the World sample. All 12 regional 95% intervals for export unit values and producer prices then include one. Export intervals use three-digit CPC clusters. Other intervals use HC3.",9,11.5)
if(block==1) para(681,"I use FAOSTAT South-eastern Asia and combine Central America, South America and the Caribbean. CWANA & Russia combines Central Asia, Western Asia, Northern Africa, Iran, Afghanistan and Russia. Afghanistan lacks gross production values and enters only the export and yield analyses.",9,11.5)
if(block==2) para(681,"East Asia uses FAOSTAT Eastern Asia. South Asia includes Bangladesh, Bhutan, India, Maldives, Nepal, Pakistan and Sri Lanka. Iran and Afghanistan are assigned to CWANA & Russia. Sub-Saharan Africa combines Eastern, Middle, Southern and Western Africa.",9,11.5)
if(block==2) {
 east <- obs[region=="East Asia" & panel=="2A" & item!="Walnuts, in shell"]
 stopifnot(nrow(east)==96,round(coef(lm(log(sd)~log(mu),east))[2],3)==.864)
 para(721,"An unusually high early yield series affects the East Asian fit. FAOSTAT reports 40,050 tonnes of walnuts in shell on 25 ha in 1961. Omitting walnuts lowers the yield exponent from 0.928 to 0.864.",9,11.5)
} else para(721,"I sum available matched components before forming ratios, including trade within regions. Regional yield is output divided by harvested area. Coverage varies over time, especially before separate records for former Soviet republics became available.",9,11.5)
}
# 12. Directional curvature and the proportional shock model.
page(12,"THEORY     /     YIELD SCALING")
label(31,63,"Homogeneity and yield variability",19,ink,TRUE)
eq <- function(y,math) label(306,y,math,13,ink,FALSE,.5)
para(92,"Let x denote effective inputs per hectare and y(x) the resulting yield. Assume that y is positive, twice differentiable and homogeneous of degree h, with 0 < h < 1. Let λ > 0 scale all inputs together.")
headtext(137,"How does yield respond when all inputs change together?")
para(161,"Differentiating the homogeneity relation with respect to λ at λ = 1 gives Euler’s identity.")
eq(189,expression(italic(y)*"("*lambda*bold(x)*")" == lambda^italic(h)*italic(y)*"("*bold(x)*")"~~~~symbol("\336")~~~~bold(x)^plain(T)*nabla*italic(y)*"("*bold(x)*")" == italic(h)*italic(y)*"("*bold(x)*")"))
para(216,"Differentiate Euler’s identity with respect to x. The product rule gives the first equality below, where H is the Hessian of y. Rearranging gives the second.")
eq(256,expression(nabla*italic(y) + italic(H)*"("*bold(x)*")"*bold(x) == italic(h)*nabla*italic(y)*","~~~~italic(H)*"("*bold(x)*")"*bold(x) == (italic(h)-1)*nabla*italic(y)))
para(282,"Premultiply by the transpose of x and apply Euler’s identity again. For a fractional change u in all inputs, write g(u) = y((1 + u)x). Its curvature at the baseline is")
eq(323,expression(italic(g)*minute*minute*(0) == bold(x)^plain(T)*italic(H)*"("*bold(x)*")"*bold(x)~"="~(italic(h)-1)*bold(x)^plain(T)*nabla*italic(y)~"="~italic(h)*(italic(h)-1)*italic(y)*"("*bold(x)*")"))
para(350,"The slope g′(0) = h y(x) and the magnitude of this negative curvature both scale with baseline yield. This calculation does not determine the response to a change in rainfall alone. A claim about volatility also requires assumptions about how inputs fluctuate.")
headtext(411,"What does a proportional input shock predict?")
para(435,"Hold the baseline x fixed over time. In year t, suppose the same fractional shock εₜ > −1 applies to every input within a system. Homogeneity then gives an exact expression for realized yield.")
eq(477,expression(italic(Y)[italic(t)] == italic(y)*"("*(1+epsilon[italic(t)])*bold(x)*")"~"="~italic(y)*"("*bold(x)*")"*italic(Z)[italic(t)]*","~~~~italic(Z)[italic(t)] == (1+epsilon[italic(t)])^italic(h)))
para(505,"The positive constant y(x) factors out of the time average and the SD. First differences also satisfy ΔYₜ = y(x) ΔZₜ. With bars denoting time averages, the resulting identities are")
eq(551,expression(bar(italic(Y)) == italic(y)*"("*bold(x)*")"*bar(italic(Z))*","~~~~SD(italic(Y)) == italic(y)*"("*bold(x)*")"*SD(italic(Z))*","~~~~frac(SD(Delta*italic(Y)),bar(italic(Y))) == frac(SD(Delta*italic(Z)),bar(italic(Z)))))
para(594,"If the ratio on the right is constant and positive across systems, the SD of annual changes is proportional to mean yield (a = 1), even when h < 1. A common h and the same distribution of successive shock pairs across systems suffice for this prediction in the population, given finite second moments.")
rule(644)
headtext(665,"Comparison with the World estimates")
para(689,"Across 151 crops in 1961–2024, the SD of yield levels gives a = 0.988 (95% CI 0.928–1.048). Trends can contribute to this SD. For annual changes, a = 0.774 (0.701–0.846). Relative variability thus falls with mean yield (log–log slope −0.226). The model with a constant ratio leaves that decline unexplained.")
invisible(dev.off())
combined <- tempfile(fileext=".pdf")
status <- system2("qpdf",c("--empty","--pages",shQuote(pdf_out),"1-5",shQuote(wide),"1-2",
                           shQuote(pdf_out),"6-z","--",shQuote(combined)))
stopifnot(status==0L,file.copy(combined,args[1],overwrite=FALSE))
message("Wrote ",args[1])
