# What the yield SD measures

For each series, SD of annual changes measures dispersion around the average increment. A constant linear trend cancels. A changing growth rate, survey changes or measurement noise can still contribute. A series with independent deviations around trend can have negatively correlated first differences simply because consecutive changes share a level with opposite signs. In the World sample 133 of 151 lag-one correlations of changes are negative (median −.289). These data alone cannot identify innovations or farm-level risk.

[Illustration](results/yield-variation.pdf) · [World series](results/world.csv) · [World regressions](results/world_models.csv) · [World flag checks](results/world_flags.csv)

## World sample, 1961–2024

The median SD of changes divided by mean yield is 7.25%. The smallest ratio is 1.68% for rice. The median number of reversals in the sign of nonzero changes is 35 and the minimum is 18. Only eight of the 9,513 annual changes are exactly zero. Smoothness over a decade is more common. Fourteen series have at least one ten-year stretch with a ratio under 1%.

The estimated log SD versus log mean slope is .774 [.701, .846]. Excluding 16 series with a linear time trend explaining at least 95% of level variance gives .796 [.718, .874]. Removing a separate local linear LOESS trend (span .35) and taking the SD of residual levels gives .798 [.725, .870]. Taking the SD of annual changes in those residuals gives .766 [.693, .840]. The latter checks sensitivity to changing trend slopes. Using the median absolute deviation of changes with R's default scaling gives .755 [.687, .823].

Cutoffs on SD of changes divided by the mean are diagnostic only. They select on the response and predictor jointly. Removing observations below 3% gives .835 [.761, .908] and below 5% gives .935 [.851, 1.020]. The latter drops 42 series including wheat, rice and potatoes. Treating smoother crops as errors on that basis could mask real scale dependence.

Of 151 series, 104 have at least ten adjacent annual pairs with both yields flagged A. For those 104, using full histories gives .767 [.677, .857]. Calculating means from A years and changes only from adjacent A pairs gives .752 [.663, .842]. The dates then vary by item. Only nine series are A throughout. Requiring at least half the years to be A and retaining all years for those 63 crops gives .865 [.721, 1.010]. All intervals are individual 95% HC3 intervals with t critical values.

## Country sample

Use the [existing country screens](../country-windows/README.md). Among 2,347 qualifying country–crop series for 2015–2024, the SD of changes is below 1% of mean yield for 218 of 439 fully estimated records and 4 of 1,101 fully official records. Dropping these low-variation series and reapplying the 20-country minimum reduces coverage from 57 crops to 49. For the same 49 crops, the median slope falls from 1.205 to .883. Differences in countries and crops preclude attributing the contrast solely to estimation.

Among the 1,435 series in 1961–2024 none falls below 1% over the full period. However, 248 have at least one such decade. Excluding those series and reapplying the country minimum gives .661 across 29 crops, compared with .757 for those same crops before exclusion and .769 for all 35 crops.

[Per-series values](results/country.csv) · [Counts](results/country_diagnostics.csv) · [By flag](results/by_flag.csv) · [Sensitivity](results/country_sensitivity.csv) · [Individual crop fits](results/country_models.csv)

## Reproduction

Run from the repository root with a new directory. The scripts verify the original World estimates and baseline country regressions against the existing files. The first script needs data.table, sandwich and readxl. The second uses Cairo graphics.

```sh
p=ARER_submission/stage3/yield-smoothness
out="$p/recheck-01"
Rscript --vanilla "$p/check.R" "$out" &&
Rscript --vanilla "$p/flags.R" "$out"
```
