# Options for the ARER scaling figure

These are earlier design alternatives. The [working figures](../../arer-figures/README.md) still use [the category mapping](results/groups.csv). The price panels use independent export and production samples.

These standalone previews leave the manuscript and its figures unchanged. The [diff](exhibit-edits.diff) records the previous integration of figures and tables, before these previews.

## Full samples

[Two-panel figure](figures/scaling-categories.pdf) uses the existing 1961–2024 World export and yield observations. Each point pairs the arithmetic mean of 64 levels with the SD of 63 changes. The lines fit log SD on log mean, with equal weight per item. The shared key and labels are illustrative. The six groups are editorial categories. [Item mapping](results/groups.csv) records the original keyword classification and the proposed display group. Neither grouping enters a regression.

## Same crops and years

[Four-panel figure](figures/matched-comparison.pdf) restricts both full samples to their intersection with positive, complete World data for all four measures during 1991–2024. The regression uses 34 levels and 33 changes per crop. The 107 crops are a comparison sample. These estimates do not replace the full-sample results.

Exports and production use current USD values converted to constant 2014–16 dollars using the same MUV multipliers. Gross production value is FAOSTAT element 57, flagged E throughout. The original fixed-price series (element 58) uses a different valuation basis. The production unit value is an implied price. Gross value per harvested hectare is the product of that unit value and physical output per harvested hectare. Its variation reflects both factors and their co-movement. The yield panel uses FAOSTAT reported yields in t/ha.

[Estimates](results/matched_models.csv) give ordinary R² and two sets of 95% intervals. HC3 uses 105 residual degrees of freedom. Clustered intervals use three-digit CPC groups, HC1 with a finite-cluster adjustment and eight degrees of freedom. With only nine clusters, interpret the intervals cautiously. No test of equality of slopes is implied. [Point data](results/matched_items.csv) give the levels and dispersion used in the plots.

## Reproduction

From the repository root with the existing R dependencies, sandwich, Cairo graphics and Fira Sans, choose new output directories for each run.

```sh
p=ARER_submission/stage3/figure-options
out=$(mktemp -d)
Rscript --vanilla "$p/compare.R" "$out/results"
Rscript --vanilla "$p/preview.R" "$out/results" "$out/figures"
```
