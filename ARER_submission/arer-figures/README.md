# Figures and yield data quality

[Figures 1 and 2 with captions](plots/figures-with-captions-windows.pdf) · [Caption text](plots/captions-windows.md) · [Estimates](plots/panel-estimates-windows.csv) · [Figure 3](plots/figure-3-unit-values.pdf)

## Reading the figures

[Figure 1](plots/figure-1.pdf) labels maize and maize flour in panel A to show a raw crop and its processed product in the same export sample. The slope of 1.000 describes the pooled relationship across 304 products. Each point represents one product. The regression uses the arithmetic mean of real export unit values and the SD of annual changes over 1961–2024.

[Figure 2](plots/figure-2-windows.pdf) uses the five crop groups represented in the World sample (A). Panels B and C show median exponents and ranges across start dates for World and national comparisons. Panel C first takes the median across eligible crops for each window. The six national comparisons in D use the original input file `panel-2c.csv`. The top row of country plots in both figures follows the crop selection in Döring et al.’s FAOSTAT yield analysis. The second row broadens crop and geographic coverage. These six crops were selected for illustration rather than ranked by sample size.

| Crop | Figure 1D price N | Figure 2D yield N |
|---|---:|---:|
| Wheat | 38 | 88 |
| Rice | 52 | 81 |
| Potatoes | 42 | 89 |
| Maize | 64 | 116 |
| Cassava | 32 | 43 |
| Dry beans | 41 | 62 |
| **Country–crop pairs** | **269** | **479** |

- **Figure 1D** uses the SD of annual changes in real producer prices over 1991–2024. Shapes encode production quantity flags. Gross production values are flagged estimated throughout. The red World diamonds are excluded from the counts and fits.
- **Figure 2D** uses the SD of yield levels over 2004–2013. Shapes encode yield flags. For cassava, the slope is 1.295 across 43 national series and 0.717 across the 27 with official observations throughout. The change in coverage matters when comparing these fits.
- **Color** identifies custom geographic groups in the country panels. The shared [country mapping](../country-regions.csv) used by [figures.R](figures.R), the supplement and regional analysis groups North America, Europe, Australia and New Zealand together, separates East and Southeast Asia, and assigns Pakistan to South Asia. CWANA & Russia includes Central and West Asia, North Africa, Türkiye and Russia. Latin America and the Caribbean form one group. Sub-Saharan Africa forms another.
- **Figure 3** shows the SD of log levels against the mean of log levels. The order is export unit value, production value per hectare, producer price per kg and yield. The vertical axis is logarithmic. The four panels report slopes and 95% intervals with CPC clustering for exports and HC3 standard errors elsewhere.

## Yield data quality

The association between mean yield and the standard deviation of annual changes persists when I restrict the World data to official observations. Among 104 crops with at least ten consecutive-year pairs flagged official at both endpoints, the estimated exponent is 0.767 using all years and 0.752 using only official observations. National estimates are more sensitive to data quality over short periods. In 2015–2024, the standard deviation of annual changes was below 1% of mean yield in 218 of 439 fully estimated series and 4 of 1,101 fully official series. Excluding only fully estimated series meeting this criterion reduced the median exponent from 1.213 to 0.941 across the same 50 crops. This diagnostic also changes country coverage.

## What the screens establish

- [World](data/world.csv). Official-only means use A years and changes use adjacent A–A years. Only nine crops are official throughout 1961–2024. [Original HC3 intervals](../stage3/yield-smoothness/results/world_flags.csv).
- [Window check](data/flag_window_summary.csv). For an additional diagnostic, require at least half of possible adjacent pairs to be A–A within each window. Compare the same eligible crops before and after filtering. The crop set varies across windows. Median official-only change exponents are 0.770, 0.773, 0.770, 0.765 and 0.801 for 10, 15, 20, 32 and 64 years. The level estimates are 0.848, 0.864, 0.863, 0.870 and 0.980. The intermediate increase in the level exponent is weaker under this screen. Figure 2B retains all 151 crops. Bars describe variation across dates, not confidence intervals.
- [National screens](data/screen_summary.csv). Start with the existing area and Döring-style rounding and repetition screens. Retain at least 20 qualifying reporting units per crop after each exclusion. Before and after medians give equal weight to each surviving crop. Coverage within crops can change. “Smooth” denotes SD of annual changes below 1% of the mean. This threshold uses the outcome and is diagnostic only. An E flag alone does not establish smoothing. Other flags include mixed histories. [Counts](data/flags.csv) · [Per-crop fits](data/screen_fits.csv).
- For Figure 2D the 2004–2013 regressions use SD of levels. Four of the 479 illustrated records meet the smoothness threshold. Removing them changes the dry bean slope from 0.849 to 0.853 and the cassava slope from 1.295 to 0.906. Among all qualifying crops, the 27 retaining at least 20 fully official series have a median level slope of 0.661 before that restriction and 0.672 after. Using all 51 crops gives 0.816. This is a large composition effect. In 1961–2024 the official-throughout screen retains only seven crops. Omitting fully estimated series leaves 34 crops with a median change slope of 0.766 compared with 0.768 on those crops beforehand.
- Figures 1 and 2 use adjusted R² for each OLS regression with intercept. Figure 3 reports sample sizes, slopes and 95% confidence intervals. Figure 2B summarizes multiple regressions. [Window estimates](data/flag_windows.csv) include individual adjusted R². R² in earlier tables remains unadjusted.

## Sample definitions

Figure 1A uses 304 complete world export products. B and C use world CPC 01 crops with complete positive output, harvested area and current USD gross production value in 1991–2024. All gross production values are flagged E. No export availability screen enters B or C. They cover 151 items, including kiwi fruit and triticale in place of peppermint/spearmint and hempseed in the 151-crop world yield sample. The earlier 107-crop robustness checks do not apply to these panels. Figure 1D uses the existing national producer price screen. The current inputs are [panel-1d.csv](data/panel-1d.csv) and [panel-2c.csv](data/panel-2c.csv). The earlier `data/illustrated.csv` and `plots/plot-estimates.csv` preserve the barley selection. The [barley and cassava comparison](plots/barley-cassava.pdf) documents the change.

## Reproduction

The repository's top-level `Data/` holds source data. Here `data/` contains summaries and screening results from `prepare.R`. It uses the source files, the classification function in `analysis.R` and saved results in `stage3/`. The plots use those saved results too. Figure 3 rereads the source series and checks them against the saved summaries. The manuscript captions live in [arer.qmd](../arer.qmd). The script for Figures 1 and 2 reads those captions for the standalone proof. The Figure 3 caption appears in the manuscript only.

From the repository root, run the following check in a temporary directory. It regenerates the panel inputs and compares the resulting estimates and captions with the working files. The Figure 3 script reads the saved summaries in `arer-figures/data/` even when writing previews elsewhere.

```sh
(
  set -e
  p=ARER_submission/arer-figures
  work=$(mktemp -d)
  Rscript --vanilla "$p/prepare.R" "$work/data"
  Rscript --vanilla "$p/figures.R" "$work/data" "$work/plots"
  Rscript --vanilla "$p/dispersion.R" "$work/plots"
  cmp "$work/plots/panel-estimates-windows.csv" "$p/plots/panel-estimates-windows.csv"
  cmp "$work/plots/captions-windows.md" "$p/plots/captions-windows.md"
)
```

With no arguments, `figures.R` refreshes the working PDFs and captions for Figures 1 and 2. It checks any existing `panel-estimates-windows.csv` against the fitted results. If the sample changes, generate fresh outputs in a temporary directory first and preserve previous results. With no arguments, `dispersion.R` updates only Figure 3. The eight-panel alternative is generated for preview runs. Follow the [render instructions](../README.md) to make a new manuscript proof.
