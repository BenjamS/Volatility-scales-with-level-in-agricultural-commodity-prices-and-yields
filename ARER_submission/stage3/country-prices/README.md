# Taylor regressions for implied production prices

For the current six-crop illustration covering 1991–2024, see [Figure 1D](../../arer-figures/README.md). The three-crop comparison here follows the original FAOSTAT yield study period.

**The association extends to comparisons between countries growing the same crop.** Its strength depends on the crop and the definition of volatility. In 2004–2013, all three of Döring et al.’s crops have positive slopes for both measures. With annual changes, the proportional benchmark lies above the individual 95% intervals for wheat and potatoes. Rice stays near proportionality.

[Three-crop scatterplots](results/three-crops.pdf) · [All 42 estimates with intervals](results/all-crops.pdf) · [Three-crop table](results/three_crops.csv) · [All models](results/models.csv)

## Following Figure 3

The [local Döring et al. paper](../../../Literature/Doring%20et%20al%202015.pdf), pp. 295 and 297, compares national yield series for wheat, rice and potatoes. Here each observation is the mean and temporal sample variance of a country's **implied price** for one crop. Fit a separate unweighted OLS regression with intercept for each crop. The response is log10 variance and the predictor is log10 arithmetic mean price. The variance exponent is b and the SD exponent is a = b/2. Proportional SD scaling implies b = 2. For the second measure, use the variance of the nine annual first differences and keep the mean of all ten price levels. This matches the paper in preparation's volatility measure.

| Crop, 2004–2013 | N | Level b | Level a [95% CI] | R² | Change b | Change a [95% CI] | R² |
|---|---:|---:|---:|---:|---:|---:|---:|
| Wheat | 84 | 1.837 | 0.918 [0.579, 1.258] | .447 | 0.978 | 0.489 [0.169, 0.809] | .151 |
| Rice | 66 | 2.065 | 1.032 [0.768, 1.296] | .679 | 2.173 | 1.086 [0.782, 1.390] | .578 |
| Potatoes | 83 | 1.723 | 0.862 [0.589, 1.134] | .417 | 1.322 | 0.661 [0.417, 0.905] | .235 |

A [paired comparison](results/contrast.csv) regresses log(SD of changes / SD of levels) on log mean price. The slope equals the change in a. For wheat it is −0.430 [−0.589, −0.270]. The corresponding intervals for rice and potatoes include zero. Although the potato change slope is below one, its difference from the level slope is uncertain.

A quadratic in log mean reduces AIC by 4.45 for wheat levels and 7.39 for rice levels. For potatoes it raises AIC by 1.61. Treat the slopes as summaries. The data leave room for curvature. The model file gives quadratic minus linear AIC, leave-one-country-out estimates, usual OLS and HC3 standard errors of b, adjusted and unadjusted R², and two-sided tests against b = 0 and b = 2.

## Coverage and stability

I chose 20 qualifying countries or territories per crop and period as a descriptive reporting threshold. This is an additional choice for the wider screen. Each crop gets one vote in the medians. The set of crops and countries varies over time.

| Period | Crops | Median a, levels | Median a, changes | Positive slopes, levels / changes |
|---|---:|---:|---:|---:|
| 2004–2013 | 42 | 0.995 | 0.971 | 41 / 41 |
| 2015–2024 | 36 | 0.888 | 1.037 | 36 / 36 |
| 1991–2024 | 30 | 0.897 | 0.926 | 30 / 30 |

In 2004–2013 the middle half of level estimates spans 0.864–1.109. Triticale has the only negative estimate for either measure and both its intervals include zero. For annual changes, eight intervals lie below one and three lie above one. With CPI-U deflation the two medians are 1.001 and 0.961. See [overview](results/overview.csv).

The 1991–2024 annual-change estimates are 0.877 [0.582, 1.172] for wheat (38 countries), 1.026 [0.767, 1.285] for rice (52) and 0.921 [0.542, 1.301] for potatoes (42). Wheat's level estimate reaches 1.384 [1.029, 1.740] over this longer period. For the 37 wheat countries eligible in all three periods, the annual-change slope in 2004–2013 rises to 0.795 [0.169, 1.420]. Country composition matters.

Across [25 overlapping decades](results/decades.csv) the annual-change slopes range from 0.380 to 0.929 for wheat, 0.861 to 1.086 for rice and 0.620 to 1.092 for potatoes. These estimates share years and countries. The [sensitivity table](results/sensitivity.csv) also checks official production quantities throughout, exclusion of repeated nominal prices, omission of the area threshold and a fixed country sample for each crop.

## Inputs and limitations

- Match FAOSTAT by area code and item code. Keep national and territorial reporting units below 5000, excluding the overlapping China total (351). Use CPC codes beginning 01 with area harvested records. The [ledger](results/countries.csv) and [counts](results/coverage.csv) document screening. No imputation or interpolation was performed here.
- Use current gross production value (element 57 in thousands of USD) divided by production (5510 in tonnes), giving USD/kg. Multiply by the 2014–2016 mean World Bank MUV divided by the year's MUV, as in the export analysis. [Deflators](results/deflators.csv) include the CPI-U alternative. Current USD values begin in 1991. Deflating USD leaves exchange-rate effects in the series.
- FAOSTAT flags every positive numerator E (estimated). Restricting quantities to A cannot validate the numerator. The constant-dollar element 58 divided by tonnes is effectively fixed within countries for these crops. Median within-country CVs are about 0.000001 in 2004–2013, compared with 0.22–0.24 after deflating current values. See [diagnostics](results/diagnostics.csv). This matters for interpreting any earlier world production-value ratio, which can move with the mix of producing countries.
- Require positive prices and available harvested area in every year, mean harvested area ≥10,000 ha (5312), and positive dispersion for both measures. Döring et al.’s rounding rule is specific to yield units. I checked for two or more repeated adjacent nominal unit values before deflation (tolerance 10⁻¹² USD/kg). No focal series failed in the three periods. Rounded production values may obscure repeated prices.
- HC3 intervals use t critical values with N − 2 degrees of freedom. They describe cross-country fits conditional on the observed years. Shared shocks, short time series and error in estimated country means and variances limit inference. Intervals are individual, with no adjustment for multiple testing. Overlapping intervals with one do not establish proportionality.
- These are within-crop, across-country associations. The World export analysis instead compares different commodities. Neither comparison identifies a farmer's change in exposure after entering a new market.

## Reproduction

Run from the project root with R, data.table, readxl, sandwich and Cairo graphics. Choose an unused output directory. The independent check reads the source files through a second parser and recomputes the country samples, moments, slopes and HC3 intervals for all 18 focal regressions.

```sh
p=ARER_submission/stage3/country-prices
out="$p/recheck-01"
Rscript --vanilla "$p/estimate.R" "$out" &&
Rscript --vanilla "$p/verify.R" "$out" &&
Rscript --vanilla "$p/figure.R" "$out" "$out"
```
