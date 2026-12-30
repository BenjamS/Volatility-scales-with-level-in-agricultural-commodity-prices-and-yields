# Stage 2 · Choosing the empirical specification

**Historical proposal.** The [working manuscript](../README.md) retains the 304-product export specification. The current exhibits include separate price and yield results and a four-panel mean–dispersion figure.

**Recommendation for review.** Use all 63 annual changes and the 304 complete FAOSTAT World export items whose CPC field starts with a digit. Lead with the near-proportional relationship across products. At twice the long-run unit value per kg, the fitted annual change SD is about twice as large. Mean unit value explains almost none of the variation in the ratio of change SD to mean. Individual products differ considerably in this ratio.

Use [one two-panel price figure](results/price-scaling.pdf) and [one robustness table](results/candidate_table.csv). Keep yields to a short qualification and omit both production-value measures from the headline. These are proposals. The Stage 1 manuscript and its baseline have not changed.

## What changed from the draft

Each observation is a world item with 64 positive export values and quantities in 1961–2024. Value in thousands of USD divided by tonnes gives USD/kg. Multiply each year's ratio by mean 2014–2016 MUV divided by that year's MUV. Fit unweighted OLS with an intercept to log sample SD of year-to-year changes against log arithmetic mean level. The slope is an SD exponent. A variance exponent for those changes would be twice as large.

The first change, 1962 minus 1961, is valid. The old expression dropped it after differencing. Restoring it gives the second row. The following comparisons use HC3 intervals with t critical values and N−2 degrees of freedom so the sample effects can be compared on the same basis.

| Export items | N | Slope | 95% CI | R² |
|---|---:|---:|---:|---:|
| Draft, 62 changes | 352 | 0.979 | 0.923–1.036 | .805 |
| Draft, 63 changes | 352 | 0.973 | 0.915–1.030 | .799 |
| All complete items | 356 | 0.977 | 0.922–1.032 | .810 |
| Item codes below 1700 | 322 | 0.983 | 0.924–1.041 | .812 |
| Draft restricted to numeric CPC | 303 | 1.001 | 0.944–1.058 | .831 |
| All complete numeric CPC | 304 | 1.000 | 0.943–1.057 | .831 |

The [item ledger](results/export_items.csv) shows every inclusion. The draft excludes four complete series by name or failure to match a plotting category. The proposed rule restores Infant food and removes the 49 F-coded entries in the draft. Of 356 complete series, 52 are F-coded. Of those, 34 have item codes at least 1700. The other 18 include specific products such as bread and pastry. The low-code row is a sensitivity check only. Neither code rule guarantees independent markets or establishes an official aggregate classification. The numeric rule avoids the arbitrary name filter and supplies comparable codes for grouping. The alternative samples should be disclosed because this choice followed inspection of the results.

**Evidence of overlap.** The draft includes Natural Rubber and both natural rubber in primary forms and in other forms. [Summing those two series](results/rubber.csv) reproduces the broader quantity and value exactly in 29 of 64 years. Each total is within 0.4% of the two-item sum in every year. The number of pairs with annual-change correlation above .95 falls from 16 in the draft to zero in the proposed sample. Related products still co-move. See [draft pairs](results/pairs_baseline.csv) and [numeric pairs](results/pairs_numeric.csv) above .90. High correlation alone cannot identify duplicate data.

## Proposed price table

Report the wider product-group interval for the headline. With one observation per item, group observations by the first three digits of the CPC field. Clustered HC1 uses G/(G−1) and (N−1)/(N−2) corrections with t critical values on G−1 degrees of freedom. G is 41 except in the all-years official subset, where it is 25. This allows dependence within groups. Common shocks and links between raw and processed goods can still cross groups.

| Specification | N | Slope | 95% clustered CI | R² |
|---|---:|---:|---:|---:|
| Annual change SD | 304 | 1.000 | 0.926–1.074 | .831 |
| CPI-U deflator | 304 | 0.998 | 0.934–1.062 | .849 |
| Median absolute deviation | 304 | 0.979 | 0.923–1.035 | .887 |
| Trimmed SD | 304 | 0.992 | 0.938–1.046 | .892 |
| Omit spike years | 304 | 1.016 | 0.945–1.087 | .827 |
| Official observations only | 304 | 0.993 | 0.923–1.063 | .831 |
| Official every year | 91 | 0.923 | 0.799–1.047 | .775 |
| First component removed | 304 | 1.028 | 0.954–1.101 | .836 |
| Change SD / mean level | 304 | −0.0001 | −0.074–0.074 | <.001 |
| SD of log changes | 304 | 0.017 | −0.042–0.075 | .002 |

All rows log both axes. The last two slopes concern relative dispersion and have a benchmark of zero. The first eight have a benchmark of one. Report the unrounded pooled slope of 0.9999 when explaining the rounding. The data are compatible with approximate proportionality. They do not establish exact equality or a universal law.

- **Relative volatility.** Subtracting log mean from the response shifts the slope by exactly −1. Its p-value of .998 tests the same restriction as the test of a unit slope. The separate log-change measure provides an additional check. Change SD as a percentage of the mean has median 15.7%, interquartile range 11.5–22.0%, and range 4.9–129.2%. Green coffee and tea leaves have similar mean unit values ($3.16 and $3.37/kg) but ratios of 29.5% and 12.0%. The conventional level CV has median 27.5% and slope 0.036 [−0.036, 0.109]. See [distributions](results/distribution.csv).
- **Units.** All world export prices share the same USD/kg basis. For 1991–2024 the nominal USD slope is 0.993 [0.910, 1.076] versus 0.999 [0.917, 1.081] with the [earlier implied Canadian conversion proxy](../../robustness-audit/results/canada_proxy.csv). The latter is derived from production-value ratios. It is a sensitivity exercise, with no independent exchange-rate series or Canadian inflation correction. Product-specific unit choices can mechanically push the slope toward one. Changing trade composition can also move unit values.
- **Outliers.** MAD uses R's 1.4826 factor. Trim six changes from each tail for the trimmed SD. Omitting 1973–74 and 2007–08 removes those levels and every adjacent change, retaining 60 levels and 57 one-year changes.
- **Flags and selection.** Both components have flag A in 18,250 of 19,456 item-years. The remainder have E on at least one component. The official-observation check recomputes the mean from A/A years and includes changes only between adjacent A/A years. The minimum is 24 valid changes. Requiring official data for all 64 years changes the product mix. In the original 352-item sample the strict subset gives 0.894 [0.790, 0.998], N = 107, HC3. This is a real qualification to the headline.
- **Dependence.** The [mean pairwise correlation](results/dependence.csv) is .067. Projecting centered changes in original units off the first temporal component of standardized changes (10.7% of variance) lowers it to .027. [Omitting one group at a time](results/omit_prefix.csv) gives slopes from 0.979 to 1.017. Regressing 41 group mean log dispersions on group mean log unit values yields 1.007 [0.857, 1.158], HC3. [Joint circular resampling](results/year_blocks.csv) of year vectors in five-year blocks gives a 0.975–1.027 percentile interval over 1,999 draws, conditional on fixed means and items. This tests sensitivity to the observed change history.
- **Time windows.** Slopes for 1961–1992 and 1993–2024 are 0.979 and 0.995. Pairing earlier means with later change SD gives 0.961 [0.886, 1.037], and reversing the windows gives 0.927 [0.851, 1.003]. The reverse comparison excludes one under HC3. The pooled result should not be interpreted as a forecast.
- **Heterogeneity.** In an exploratory comparison, codes beginning 01 (including wheat and apples) give 1.049 [0.968, 1.130] across 119 products in nine clusters. Codes beginning 2 (including flour, juice and oils) give 0.896 [0.810, 0.981] across 158 products in 24 clusters. The [interaction estimate](results/prefix_contrast.csv) is −0.153 [−0.262, −0.044]. The other 27 products are outside this comparison. The small number of clusters in the first subset, exploratory choice of groups and multiple checks limit inference. The split does not identify a causal effect of processing. Include this caveat in the discussion.

## Secondary evidence

For the same samples as the draft, all 63 changes give gross production value per kg 1.011 [0.906, 1.117], N = 164, R² = .665, and per hectare 0.928 [0.858, 0.999], N = 149, R² = .812. Both use estimated constant-dollar values throughout. Per hectare also reflects yield. Keep them in supporting results only.

**Yields merit a brief mention.** On the 149 draft items the slope changes from 0.764 to 0.760 with the restored difference. For a parallel sample rule, use the 151 complete numeric-coded kg/ha series directly, without the production-value join or plotting filter. This drops five F-coded totals and admits seven products. See [yield ledger](results/yield_items.csv). The following intervals use HC3.

| Yield dispersion | N | Slope | 95% CI | R² |
|---|---:|---:|---:|---:|
| Raw levels | 151 | 0.988 | 0.928–1.048 | .857 |
| All changes | 151 | 0.774 | 0.701–0.846 | .748 |
| Linear residuals | 151 | 0.906 | 0.827–0.984 | .779 |
| Quadratic residuals | 151 | 0.852 | 0.778–0.925 | .781 |
| Local linear LOESS residuals, span .35 | 151 | 0.798 | 0.725–0.870 | .760 |
| LOESS residuals in log yield | 151 | −0.190 | −0.262 to −0.118 | .164 |

Each trend is fitted per item. The predictor remains log arithmetic mean yield. Log deviations measure relative dispersion. Sublinear scaling persists after detrending, but its size depends on the trend model. No farm income or intervention effect is estimated.

## Reproduction

Run from the repository root with R, dplyr, readxl, sandwich, ggplot2, patchwork and Cairo support. Use a new output path every time. The analysis reads original FAO and World Bank files, CPI-U, the earlier Canadian proxy and Stage 1 summaries for baseline checks. Verification also reads the original audit results. The proposed numeric sample is selected directly from the raw trade data.

```sh
p=ARER_submission/stage2
Rscript --vanilla "$p/estimate.R" "$p/recheck-01"
Rscript --vanilla "$p/verify.R" "$p/recheck-01"
Rscript --vanilla "$p/figure.R" "$p/recheck-01" "$p/recheck-01/price-scaling.pdf"
```

[All models](results/models.csv) · [Estimation](estimate.R) · [Checks](verify.R) · [Plot code](figure.R) · [Session](results/session.txt)

In the full table, A–D replicate the four draft panels. The baseline sample is A in raw file order. Numeric means the CPC field begins with a digit. Low and high codes split at FAO item code 1700. Cluster rows include group count G. Matched rows restore unfiltered observations for the same selected items. The linear log-change response leaves the SD unlogged. Prefix-within includes group fixed effects and reports overall R². Tests are two-sided against the indicated null, with no multiplicity adjustment.
