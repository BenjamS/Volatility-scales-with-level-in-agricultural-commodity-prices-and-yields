# Run from the project root with Rscript --vanilla ARER_submission/make-supplement.R NEW_FILE.pdf
# Read the checked result tables. Output must be a new file.
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(TRUE)
if(length(args)!=1L || !grepl("[.]pdf$",args[1],ignore.case=TRUE) ||
   file.exists(args[1]) || !dir.exists(dirname(args[1]))) stop("Supply a new PDF filename.")
src <- dirname(normalizePath(sub("^--file=","",grep("^--file=",commandArgs(FALSE),value=TRUE)[1])))
read_result <- function(dir,file) fread(file.path(src,dir,paste0(file,".csv")),encoding="UTF-8")
cw <- function(n) read_result("stage3/country-windows/results",n)
ys <- function(n) read_result("stage3/yield-smoothness/results",n)
fg <- function(n) read_result("arer-figures/data",n)
allfits <- cw("crop-tables")
win <- cw("windows")[variable=="yield"]
replica <- cw("replication")
old_flags <- ys("by_flag")
old_quality <- fg("screen_summary")
world <- ys("world")
wf <- ys("world_flags")
nat <- ys("country")[start==2004 & end==2013]
price <- allfits[variable=="price" & start==1991 & end==2024 & measure=="changes"]
starts <- c(2004,1994,2015,2005,1991,1961)
ends <- c(2013,2013,2024,2024,2024,2024)
dated <- function(i) paste0(starts[i],"–",ends[i])
period <- function(i) allfits[variable=="yield" & start==starts[i] & end==ends[i]]
focus <- c(15,27,116,56,125,176)
methods <- c("levels","changes","linear")
# Manuscript checks use printed precision for all six national Table 2B rows.
targets <- rbind(c(51,2058,.816,.876,.801),c(52,2114,.763,.797,.756),
                 c(57,2347,1.240,1.268,1.238),c(56,2254,.925,.999,.938),
                 c(44,1718,.821,.850,.783),c(35,1435,.855,.769,.713))
for(i in 1:6) {
 d <- period(i)
 for(k in 1:3) {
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
          !anyDuplicated(nat,by=c("country_id","crop_id")),nrow(win)==1540*3)
check_slope <- function(response,expected) {
 m <- lm(log(response)~log(mean_t_ha),world)
 stopifnot(round(unname(coef(m)[2]),3)==expected)
}
check_slope(world$sd_change,.774)
check_slope(world$sd_level,.988)
long <- win[years>=20]
exception <- long[median_a>=1]
stopifnot(nrow(long)==1035*3,nrow(exception)==1,exception$start==2003,
          exception$end==2023,exception$measure=="changes",round(exception$median_a,3)==1.002)
# Compute Table D for all six windows. The original smoothness summaries
# cover five windows. The 1994–2013 row uses the same rule and FAOSTAT flags.
ledger <- as.data.table(read.csv(file.path(src,"stage3/country-windows/results/country_moments.csv.gz")))
field <- file.path(dirname(src),"Data","Production_Crops_Livestock_E_All_Data.csv")
raw <- fread(field,check.names=TRUE,select=c("Area Code","Item Code","Element Code",
    paste0("Y",1961:2024),paste0("Y",1961:2024,"F")))[Element.Code==5412]
setkey(raw,Area.Code,Item.Code)
summaries <- lapply(1:6,function(i) {
 yrs <- starts[i]:ends[i]
 dat <- ledger[variable=="yield" & start==starts[i] & end==ends[i] & kept==TRUE]
 dat <- dat[,if(.N>=20) .SD,by=crop_id]
 rows <- raw[dat,on=.(Area.Code=country_id,Item.Code=crop_id),which=TRUE]
 stopifnot(!anyNA(rows),length(rows)==targets[i,2])
 vals <- as.matrix(raw[rows,paste0("Y",yrs),with=FALSE])/1000
 status <- as.matrix(raw[rows,paste0("Y",yrs,"F"),with=FALSE])
 dif <- vals[,-1]-vals[,-length(yrs)]
 stopifnot(max(abs(rowMeans(vals)-dat$mean))<1e-9,
    max(abs(apply(dif,1,sd)-dat$changes))<1e-9,!anyNA(status))
 dat[,flag:=ifelse(rowSums(status=="A")==length(yrs),"official",
             ifelse(rowSums(status=="E")==length(yrs),"estimated","other"))]
 dat[,smooth:=changes/mean<.01]
 f <- dat[,.(N=.N,small=sum(smooth)),by=.(status=flag)]
 ref <- period(i)[measure=="changes"]
 calculate <- function(d) d[,if(.N>=20) list(N=.N,a=unname(coef(lm(log(changes)~log(mean)))[2])),by=crop_id]
 full <- calculate(dat)[match(ref$crop_id,crop_id)]
 stopifnot(all(full$N==ref$N),max(abs(full$a-ref$a))<1e-8)
 sub <- calculate(dat[!(smooth & flag=="estimated")])
 z <- data.table(crops=nrow(sub),before=median(ref[crop_id%in%sub$crop_id,a]),after=median(sub$a))
 if(i!=2) {
   of <- old_flags[start==starts[i] & end==ends[i]][match(f$status,status)]
   oz <- old_quality[start==starts[i] & end==ends[i] & measure=="changes" & screen=="omit_smooth_E"]
   stopifnot(all(of$N==f$N),all(of$small==f$small),z$crops==oz$crops,
       abs(z$before-oz$before)<1e-8,abs(z$after-oz$after)<1e-8)
 }
 list(counts=f,estimates=z)
})
rm(ledger,raw)
# Same area codes as the main figure. The full sample adds eleven areas.
regions <- list(
  "East Asia" = c(41,110,116,117,141,214),
  "N Amer/Eur/Aus/NZ" = c(33,231,10,156,162,211,229,11,57,255,80,27,98,167,54,63,67,68,79,84,97,104,106,119,126,150,154,173,174,146,183,199,198,203,210,230,3,256),
  "Latin Am & Carib" = c(9,23,19,21,40,44,48,56,58,60,95,138,166,169,170,207,234,49,89,93,157,236,91),
  "CWANA & Russia" = c(4,59,102,105,112,121,143,194,222,249,2,103,212,299,124,223,185,1,52,50,73,108,113,208,235,213),
  "SE Asia" = c(28,101,115,120,131,171,176,216,237),
  "South Asia" = c(16,18,100,149,38,165),
  "Sub-Saharan Africa" = c(61,250,53,20,233,29,35,32,46,107,75,81,90,114,129,133,144,147,158,159,184,195,202,217,215,178,238,7,39,209,74,175,122,130,136,197,201,226,251,181,123)
)
regions[["Sub-Saharan Africa"]] <- c(regions[["Sub-Saharan Africa"]],37,45,137,193)
regions[["Latin Am & Carib"]] <- c(regions[["Latin Am & Carib"]],109,177)
regions[["Pacific islands"]] <- c(168,66,70,244,25)
region_ids <- unlist(regions,use.names=FALSE)
region_cols <- c("#1469C5","#8C4ABF","#008263","#E0620B","#374151","#CD489B","#C09504","#875329")

stopifnot(!anyDuplicated(region_ids),all(nat$country_id%in%region_ids))
nat[,reg:=rep(seq_along(regions),lengths(regions))[match(country_id,region_ids)]]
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
 label(581,768,sprintf("%02d   /   14",n),9,teal,TRUE,1)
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
idx <- c("Producer prices across countries, 1991–2024","Mean yields and annual variability for 151 World crops",
         "National yield plots for all 51 qualifying crops, 2004–2013",
         "Crop estimates for all six periods in Table 2B","Window length, reporting flags and unusually smooth series",
         "Homogeneity and yield variability")
y0 <- 218+(0:5)*17
stripe(y0,17)
label(39,y0,c("Table A","Table B","Figure A","Tables C1–C6","Figure B and Table D","Theory"),9,teal,TRUE)
label(161,y0,idx,9.5)
right(573,y0,c("2","3","4–6","7–12","13","14"),10,ink,TRUE)
headtext(334,"How to read the estimates")
para(357,"The ordinary least squares (OLS) regression of log SD on log mean uses an intercept and equal weights. The SD exponent a is half the variance exponent b. At a = 1, SD is proportional to the mean. With a positive slope below one, absolute variability rises with the mean while relative variability falls.",10.5,14)
para(410,"National samples require complete records for the outcome and harvested area, at least 10,000 ha harvested on average and at least 20 reporting units per crop. The overlapping China aggregate is excluded. For yields, a series is excluded if either the count of values divisible by 100 kg/ha or the count of identical adjacent pairs reaches 20% of the years. In ten years, each count must be below two.",10.5,14)
para(477,"The 95% confidence intervals use heteroskedasticity-robust HC3 standard errors and a t critical value with N − 2 degrees of freedom. N counts reporting units. Intervals are pointwise. Shared shocks and uncertainty in the estimated means and SDs may affect inference.",10.5,14)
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

# 2. Price extension.
page(2,"TABLE A     /     FIGURE 1D")
label(31,63,"Producer price scaling across countries",19,ink,TRUE)
label(31,89,"1991–2024     ·     30 crops     ·     944 country–crop pairs     ·     Median a = 0.926",11,teal,TRUE)
para(113,"Each row relates the SD of annual changes in real producer price to the mean price. The red line marks a = 1. The 95% interval includes one for 29 crops. Only barley has an interval wholly below one.",10.5,14)
X <- function(z) 209+(z-.25)*142
yy <- 178+(0:29)*16.55
stripe(yy,16.55)
label(37,154,"Crop",9,muted,TRUE)
right(190,154,"N",9,muted,TRUE)
for(i in c(.5,1,1.5)) {
 center(X(i),154,as.character(i),9,if(i==1)red else muted,TRUE)
 segments(X(i),yy[1]-9,X(i),tail(yy,1)+9,col=if(i==1)red else line,lty=if(i==1)2 else 1,lwd=1)
}
for(i in 1:3) right(c(425,521,573)[i],154,c("a","95% CI","R²")[i],9,muted,TRUE)
rule(165)
fitlabel(37,yy,price$nm,127,10)
right(190,yy,price$N,9.5)
segments(X(price$lower),yy,X(price$upper),yy,col=muted,lwd=1.2)
points(X(price$a),yy,pch=ifelse(price$crop_id%in%focus,23,21),
       bg=ifelse(price$crop_id%in%focus,rust,teal),col="white",cex=1.05,lwd=.65)
right(425,yy,fmt(price$a),10,teal,TRUE)
right(521,yy,ci(price),9.5)
right(573,yy,fmt(price$R2),9.5)
rule(669)
points(37,684,pch=23,cex=1.1,bg=rust,col="white")
label(48,684,"Six crops in Figure 1D",9,ink,TRUE)
points(178,684,pch=21,cex=1.05,bg=teal,col="white")
label(189,684,"Other qualifying crops",9,ink,TRUE)
para(706,"Producer price is gross production value per kg, deflated to 2014–2016 USD with the World Bank MUV index. FAOSTAT classifies the production values as estimated. The World reference points in Figure 1D are excluded. The yield rounding and repetition screens do not apply to prices.",9.5,12,col=muted)

# 3. The 151 World observations.
page(3,"TABLE B     /     FIGURE 2A AND TABLE 2A")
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

# 4–6. Full extension of Figure 2C. Every eligible country point is drawn.
ticks <- function(r,m=3) {
 values <- sort(as.vector(outer(c(1,2,5),10^(-6:5))))
 v <- values[values>=r[1] & values<=r[2]]
 if(length(v)<2) v <- signif(exp(log(r[1])+c(.15,.8)*diff(log(r))),2)
 v[unique(round(seq(1,length(v),length.out=min(m,length(v)))))]
}
ticktext <- function(x) vapply(x,function(k)format(k,scientific=FALSE,trim=TRUE),"")
panel <- function(j,l,top) {
 d <- first[j]
 v <- nat[crop_id==d$crop_id]
 stopifnot(nrow(v)==d$N)
 fitlabel(l,top,d$nm,145,10,ink,TRUE)
 right(l+172,top,paste0("N = ",d$N),8.5,muted)
 label(l,top+12,paste0("a = ",fmt(d$a),"     Adj. R² = ",fmt(d$adj_R2)),8.5,teal,TRUE,face=thin)
 x <- log(v$mean_t_ha)
 y <- log(v$sd_level)
 xr <- range(x)+c(-1,1)*diff(range(x))*.07
 yr <- range(y)+c(-1,1)*diff(range(y))*.1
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
}
for(s in 1:3) {
 page(s+3,paste0("FIGURE A     /     PART ",s," OF 3     /     FIGURE 2C"))
 label(31,61,"National yield variability within crops",18,ink,TRUE)
 label(31,82,"2004–2013     ·     Mean yield on the horizontal axis and SD of yield levels on the vertical axis, both in t/ha",10,teal,TRUE)
 for(j in 1:8) {
   left <- c(36,167,324,452)[1+(j-1)%%4]
   y <- 102+14*((j-1)%/%4)
   points(left,y,pch=16,col=region_cols[j],cex=.88)
   label(left+7,y,names(regions)[j],8.5,ink)
 }
 rule(129)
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
 para(728,"Each point is a country or territory. Both axes are logarithmic with crop-specific limits. The dashed line passes through the log–log centroid. Table C1 reports intervals. CWANA denotes Central and West Asia and North Africa.",8.5,11,col=muted)
}

# 7–12. One crop table per period with all three measures from Table 2B.
for(i in 1:6) {
 d <- period(i)
 page(6+i,paste0("TABLE C",i,"     /     TABLE 2B"))
 label(31,63,paste("Yield scaling across countries,",dated(i)),18,ink,TRUE)
 label(31,87,sprintf("%d crops     ·     %s country–crop pairs     ·     %d annual observations per series",
        targets[i,1],count(targets[i,2]),ends[i]-starts[i]+1),10.5,teal,TRUE)
 v <- d[measure=="levels"][order(nm)]
 n <- nrow(v)
 h <- min(12.5,515/n)
 y <- 155+seq_len(n)*h
 sz <- if(n>=50)8 else 9
 stripe(y,h)
 label(36,138,"Crop",9,ink,TRUE)
 right(167,138,"N",9,ink,TRUE)
 rule(152)
 fitlabel(36,y,v$nm,107,sz)
 right(167,y,v$N,sz,muted)
 for(j in 1:3) {
   u <- d[measure==methods[j]][match(v$crop_id,crop_id)]
   stopifnot(all(u$N==v$N))
   left <- 174+136*(j-1)
   color <- c(ink,teal,ink)[j]
   center(left+67,113,c("Yield levels","Annual changes","Linear trend residuals")[j],10.5,color,TRUE)
   rule(124,left+3,left+132,color,1.1)
   right(left+29,138,"a",9,color,TRUE)
   center(left+71,138,"95% CI",9,color,TRUE)
   right(left+131,138,"R²",9,color,TRUE)
   right(left+29,y,fmt(u$a),sz,color,TRUE)
   center(left+71,y,ci(u),sz,ink)
   right(left+131,y,fmt(u$R2),sz,muted)
   if(j>1) segments(left,128,left,tail(y,1)+h/2,col=line,lwd=.75)
 }
 last <- tail(y,1)+h/2
 rule(last)
 label(36,last+14,"Median across crops",9,teal,TRUE)
 for(j in 1:3) right(203+136*(j-1),last+14,fmt(median(d[measure==methods[j],a])),10,teal,TRUE)
 rule(last+27)
 para(last+41,"All slopes relate log SD to log mean yield. Linear trends are fitted separately to each series. N counts reporting units. Intervals use HC3. R² is unadjusted. Medians give equal weight to each crop.",9,11,col=muted)
 if(i==1) {
   label(31,last+65,"Among the 51 level slopes in Figure A, 50 are positive and 35 are below one. Fourteen intervals lie wholly below one.",9,teal,TRUE)
 } else if(last<630) {
   u <- d[measure=="changes"]
   label(31,last+78,"Annual changes",10,teal,TRUE)
   para(last+98,sprintf("Of the %d crop-specific intervals, %d lie below one, %d include one and %d lie above one. The median is descriptive and does not impose a common exponent across crops.",n,sum(u$upper<1),sum(u$lower<=1 & u$upper>=1),sum(u$lower>1)),9.5,12,col=muted)
 }
}

# 13. National windows and data quality.
page(13,"FIGURE B AND TABLE D     /     SENSITIVITY")
label(31,63,"How stable are the national yield estimates?",18,ink,TRUE)
headtext(95,"Figure B. Median crop slopes by window length")
para(116,"Each window gives a median exponent across crops. For each length, the solid line shows the median of those estimates across start dates. Shading shows their range. The dashed line marks proportional scaling.",10,13)
for(j in 1:3) {
 v <- win[measure==methods[j],.(lo=min(median_a),mid=median(median_a),hi=max(median_a)),by=years][order(years)]
 stopifnot(nrow(v)==55,min(v$lo)>.50,max(v$hi)<1.35)
 l <- 55+184*(j-1)
 X <- function(k) l+150*(k-10)/54
 Y <- function(a) 289-134*(a-.5)/.85
 center(l+75,156,c("Yield levels","Annual changes","Linear trend residuals")[j],11,ink,TRUE)
 ys0 <- c(.6,.8,1,1.2)
 segments(l,Y(ys0),l+150,Y(ys0),col=line,lwd=.8)
 right(l-5,Y(ys0),sprintf("%.1f",ys0),8.5,muted)
 xt <- c(10,20,30,40,50,64)
 center(X(xt),295,xt,8.5,muted)
 polygon(c(X(v$years),rev(X(v$years))),c(Y(v$lo),rev(Y(v$hi))),border=NA,col="#C8E5DF")
 segments(l,Y(1),l+150,Y(1),col=red,lty="32",lwd=1.25)
 lines(X(v$years),Y(v$mid),lwd=2,col=teal)
}
center(306,313,"Years per window",10,ink,TRUE)
para(334,"Each measure uses 1,540 overlapping windows. Among the 1,035 windows of at least 20 years, only the median for annual changes in 2003–2023 exceeds one (1.002). The range reflects date sensitivity. It narrows in part because fewer start dates are possible as windows lengthen.",10,13)
headtext(393,"Table D. Estimated series with small annual changes")
para(414,"A series is smooth here if the SD of annual changes is below 1% of mean yield. Each count gives smooth series divided by all series in that category. The last columns give median annual-change slopes before and after excluding smooth series estimated every year.",10,13)
label(37,469,"Period",9,ink,TRUE)
for(j in 1:6) right(c(186,277,366,438,505,573)[j],469,
   c("Official","Mixed / other","Estimated","Crops kept","Before","After")[j],9,ink,TRUE)
rule(480)
yy <- 491+(0:5)*15.5
stripe(yy,15.5)
for(j in 1:6) {
 i <- j
 f <- summaries[[i]]$counts[match(c("official","other","estimated"),status)]
 z <- summaries[[i]]$estimates
 stopifnot(sum(f$N)==targets[i,2],nrow(z)==1)
 label(37,yy[j],dated(i),9.5,ink,TRUE)
 for(k in 1:3) right(c(186,277,366)[k],yy[j],paste(f$small[k],"/",count(f$N[k])),10,if(k==3)rust else ink)
 right(438,yy[j],z$crops,10)
 right(505,yy[j],fmt(z$before),10)
 right(573,yy[j],fmt(z$after),10,teal,TRUE)
}
rule(579)
para(594,"Official and estimated require the same flag every year. Before and after medians use the same crops, each retaining at least 20 countries or territories after exclusion. Country coverage can change.",9,12,col=muted)
headtext(642,"What changes with the screen?")
para(663,"In 2015–2024, 218 of 439 fully estimated series met the smoothness criterion, compared with 4 of 1,101 fully official series. Across the same 50 crops, excluding smooth estimated series reduced the median from 1.213 to 0.941. Because the exclusion depends on variability itself, the comparison cannot isolate the effect of FAO estimation.",10,13)
para(717,"Over 1961–2024 the rounding and repetition rules also matter. A cutoff of two events throughout gives a median change slope of 0.683 (16 crops), the 20% rule gives 0.769 (35), and dropping both tests gives 0.883 (40).",9.5,12,col=muted)

# 14. Directional curvature and the proportional shock model.
page(14,"THEORY     /     YIELD SCALING")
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
stopifnot(file.copy(pdf_out,args[1],overwrite=FALSE))
message("Wrote ",args[1])
