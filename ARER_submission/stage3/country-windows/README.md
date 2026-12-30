# Price and yield scaling across countries within individual crops

[Figures 1D and 2C](../../arer-figures/README.md) illustrate six crops from the [individual regressions](results/anchor_models.csv). They use annual price changes in 1991–2024 and yield levels in 2004–2013. The summaries below include every qualifying crop for each window.

[Replication and window figures](results/figures.pdf) · [Supplementary tables S1–S13](results/crop-tables.pdf) · [Table data with linear trends](results/crop-tables.csv) · [All window summaries](results/windows.csv)

## Which window to use

The longest common period is **1991–2024**. Country-level current USD production values begin in 1991. Yields extend to 1961. There is no unique statistical cutoff for “more or less the same”. Report the full span and the window sensitivity together. A useful comparison is 1994–2013, which doubles Döring et al.’s series length while keeping their end date. Report their original decade separately for reproducibility.

Each entry below is the median SD exponent a from separate crop regressions, with equal weight for each qualifying crop. Counts of country–crop pairs can include a country repeatedly across crops.

| Years | Price crops | Price levels | Price changes | Yield crops | Yield levels | Yield changes | Yield linear residuals |
|---|---:|---:|---:|---:|---:|---:|---:|
| 2004–2013 | 42 | .995 | .971 | 51 | .816 | .876 | .801 |
| 1999–2013 | 42 | .937 | .939 | 51 | .791 | .904 | .852 |
| 1994–2013 | 40 | .986 | .961 | 52 | .763 | .797 | .756 |
| 1991–2013 | 36 | .981 | .968 | 42 | .805 | .855 | .776 |
| 2015–2024 | 36 | .888 | 1.037 | 57 | 1.240 | 1.268 | 1.238 |
| 2010–2024 | 37 | .890 | 1.014 | 56 | 1.080 | 1.100 | 1.077 |
| 2005–2024 | 35 | .935 | 1.013 | 56 | .925 | .999 | .938 |
| 2004–2024 | 35 | .925 | 1.026 | 56 | .939 | .996 | .923 |
| 1991–2024 | 30 | .897 | .926 | 44 | .821 | .850 | .783 |
| 1961–2024 | — | — | — | 35 | .855 | .769 | .713 |

- **Prices.** Across all 325 windows of 10–34 years, the cross-crop median ranges from .875 to 1.083 for levels and .873 to 1.072 for changes. The 34-year estimates cover 944 country–crop pairs. All 30 slopes are positive for both definitions. For annual changes, 29 individual intervals include one. Long-window estimates tend to be modestly below one.
- **Yields.** Across the 45 twenty-year windows, median slopes range from .687 to .939 for levels and .714 to .999 for changes. Across all 1,035 windows of at least 20 years, every level and linear-residual median is below one. For changes, 1,034 medians are below one. The exception is 2003–2023 at 1.002. These overlapping windows summarize sensitivity to dates, with no implication of independent replication. The 64-year window has 1,435 pairs. All 35 change slopes are positive, 24 fall below one and 15 have individual intervals entirely below one. Two have intervals entirely above one.
- **Same country–crop pairs for prices and yields.** For 1991–2024 the intersection retains 903 pairs and 29 crops after reapplying the 20-country rule. The medians are .922 and .858 for levels, .928 and .808 for changes, respectively. Price change slopes exceed yield change slopes for 19 of 29 crops. In 2005–2024 the matched change medians are 1.003 and .823 (34 crops, 1,187 pairs). These comparisons are descriptive. [Matched models](results/shared_models.csv) · [Summary](results/shared_summary.csv)
- **Same country–crop pairs across periods.** Comparing 2004–2013 with the longest spans, the annual-change median moves from .951 to .921 for prices (30 crops, 917 pairs) and from .710 to .717 for yields (32 crops, 1,183 pairs). The corresponding yield-level median rises from .671 to .809. This is one reason to report first differences alongside the raw-level analysis. [Paired estimates](results/paired.csv) · [Summary](results/paired_summary.csv)

## Reconstructing Döring et al. (2015)

The [local paper](../../../Literature/Doring%20et%20al%202015.pdf), p. 295 and Table 1 and Figure 3 on p. 297, used a November 2014 FAOSTAT download. The repo contains data through 2024. This replication applies the described methods to the current file. Exact reproduction of the historical point estimates would require the original extract and preferably the original country lists or code.

| Crop | Published N | Current N | Published b (OLS SE) | Current b (OLS SE) | Current a [95% HC3 CI] | Published / current adjusted R² |
|---|---:|---:|---:|---:|---:|---:|
| Wheat | 90 | 88 | .781 (.160) | .895 (.163) | .448 [.241, .654] | .204 / .251 |
| Rice | 73 | 81 | .728 (.311) | .570 (.215) | .285 [.027, .543] | .058 / .070 |
| Potatoes | 89 | 89 | 1.363 (.235) | .995 (.263) | .497 [.178, .817] | .271 / .131 |

All three estimates are positive and sublinear in SD units. Each published b lies inside the corresponding current HC3 interval. The low R² for rice warrants caution. Of 51 qualifying crop items in this decade, 50 have positive raw-level slopes and 35 have point estimates below one. Triticale is the lone negative estimate, with an interval spanning zero.

The series differ observably from the paper. For example, the minimum retained mean rice yield is 0.487 t/ha in the new calculation versus 1.17 in Table 1. Even with the same N for potatoes, the mean range is 3.24–47.12 versus 2.84–46.79 t/ha. Omission of any single country leaves the potato variance slope between .822 and 1.138. Canada's reported potato yield jumps from 12.75 to 39.08 t/ha in 2010 as reported harvested area falls from 359,700 to 139,214 ha. Both yields have flag A. I retained the series. Omitting Canada gives b = .962. The cause of the break is unresolved. A quadratic slightly reduces AIC for rice (−.68) and raises it for wheat and potatoes.

[Published comparison](results/replication.csv) · [Country screening decisions](results/replication_screen.csv) · [Influence and curvature](results/influence.csv) · [Canada data](results/canada_potatoes.csv)

## Decisions and checks

1. Retain FAOSTAT reporting units below 5000 except the overlapping China aggregate (351). Use crop items with CPC codes starting 01. Require complete annual data and harvested area (5312), average area at least 10,000 ha, positive arithmetic mean and nonzero dispersion for the fitted measure. Only series reaching 10,000 ha at least once can pass. Require at least 20 qualifying reporting units per fit, an additional screen for the extension. No subsampling by estimated slope.
2. Price is current gross production value (element 57, thousand USD) divided by production (5510, tonnes). Require both positive. Deflate to 2014–2016 USD/kg using the World Bank MUV. All positive values of the numerator have flag E. Exchange rates and FAO estimation can affect this proxy. Constant-price output values cannot recover the required year-to-year price movement.
3. Use reported yield (5412) converted from kg/ha to t/ha. In 2004–2013 exclude a series with two or more annual values divisible by 100 kg/ha (1,000 hg/ha) or two or more identical consecutive pairs. Before these two exclusions, 95 wheat, 86 rice and 94 potato countries qualify. For longer periods I applied the same 20% threshold separately to each count, dividing by years. This is an extrapolation. I also held the count cutoff at two for every period and removed both quality screens in separate checks.
4. Fit a separate unweighted OLS model with intercept for each crop. Regress log10 temporal sample variance on log10 arithmetic mean level. The variance slope b equals twice the SD slope a. The annual-change response uses every adjacent first difference. The linear-residual response uses a separate least-squares trend for each national series. Both retain the original mean. Exclude numerically zero dispersion (SD ≤ 10⁻¹³ times the mean). Per-crop 95% intervals use HC3 and t critical values with N−2 degrees of freedom. They are conditional on the observed history and do not account for shared shocks, measurement error, or multiple comparisons. The cross-crop median is a descriptive statistic.
5. With the strict two-event cutoff, the 64-year yield-change median is .683 across 16 crops. With the 20% screen it is .769 across 35 crops. Omitting both quality screens gives .883 across 40 crops. In 2015–2024 the level median is 1.240 across 57 crops. Keeping only the 22 crops with enough fully official series gives .874 with all eligible countries for those crops, then .629 with only countries reporting flag A every year. Both crop composition and country selection matter. This does not isolate the effect of estimation. [Quality summaries](results/quality_sensitivity.csv) · [Fixed crop list](results/same_crops_as_official.csv) · [Quality regressions](results/quality_models.csv)

The comparison here holds the crop fixed and varies the country. The World analysis holds geography fixed and varies the crop. The .769 median of national yield-change slopes and the .774 World cross-crop slope describe different comparisons. Neither design estimates what happens to one farmer after an intervention.

## Files and reproduction

[By length](results/lengths.csv) gives the range and median of window medians across start dates. [Selected dates](results/anchors.csv) and [their crop regressions](results/anchor_models.csv) cover windows ending in 2013 or 2024 or beginning in 2004. [Every crop fit](results/all_models.csv.gz) and [country moments for selected dates](results/country_moments.csv.gz) are compressed CSV. The country file records countries passing the base screens before the additional yield filters. The kept field indicates passing those filters before checking crop size. The replication ledger includes potential exclusions for the three crops.

Run from the project root with R, data.table, readxl, sandwich and Cairo graphics. Figures use Fira Sans. Supply a fresh output path for each run.

```sh
p=ARER_submission/stage3/country-windows
out="$p/recheck-01"
Rscript --vanilla "$p/run.R" "$out" &&
Rscript --vanilla "$p/verify.R" "$out" &&
Rscript --vanilla "$p/diagnostics.R" "$out" &&
Rscript --vanilla "$p/figures.R" "$out" "$out"
```

Verification covers 216 prior price results, a second parsing of the original three crops, and independent least-squares fits and HC3 intervals for 1,731 selected regressions.
