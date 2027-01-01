# FAOSTAT country codes, separate from the codes used for regional totals.
# The list order also fixes the figure colors. The seventh color is the
# last one used in the main article. Pacific islands appear in the supplement.
read_geography <- function(src) {
  x <- read.csv(file.path(src,"country-regions.csv"),fileEncoding="UTF-8")
  labels <- c("East Asia","N Amer/Eur/Aus/NZ","Latin Am & Carib",
              "CWANA & Russia","SE Asia","South Asia","Sub-Saharan Africa","Pacific islands")
  stopifnot(!anyDuplicated(x$id), !anyNA(x$id), setequal(labels,x$region),
            !any(x$id %in% c(228,351)), !anyNA(x$pilot_sample))
  countries <- split(x$id,factor(x$region,levels=labels))
  stopifnot(all(c(102,2,73,52,1,223,185) %in% countries[["CWANA & Russia"]]),
            all(c(230,57,27,167,97,173,146,183,199,51,3,80,98,84,273,154,272,186,198,248)
                %in% countries[["N Amer/Eur/Aus/NZ"]]))
  region_names <- labels[c(5,4,3,1,6,7)]
  stopifnot(all(is.na(x$component)==(!x$region %in% region_names)))
  areas <- lapply(split(x$component,factor(x$region,levels=region_names)),unique)
  stopifnot(!anyDuplicated(unlist(areas)), all(lengths(areas)>0))
  # Do not split published FAOSTAT totals between the two geographic schemes.
  stopifnot(all(x$component[match(c(1,52,73,223),x$id)]==5305),
            all(x$component[match(c(102,2,185),x$id)]==c(102,2,185)))
  pilot <- split(x$id[x$pilot_sample],factor(x$region[x$pilot_sample],levels=region_names[1:3]))
  list(countries=countries,areas=areas,pilot=pilot)
}
