# Stage 3 · Proposed opening and organization

Historical proposal. The [working draft](../README.md) leads with fluctuation scaling. See the [current figures](../arer-figures/README.md) for the adopted presentation.

## Fluctuation scaling in agricultural export unit values

### Abstract (135 words)

How does price volatility vary across agricultural products that differ widely in value per kilogram? I use FAOSTAT data for 304 products to calculate annual world export unit values from 1961 to 2024. Across products, the standard deviation of annual changes in real export unit value scales almost proportionately with the long-run mean. The estimated exponent is 1.000 (95% confidence interval 0.926–1.074, clustered by product group). On logarithmic scales, the mean explains 83% of the variation in absolute volatility and virtually none of the variation in volatility relative to the mean. The pooled estimate remains close to one under alternative measures of dispersion and after removing a common component of annual changes. An exploratory comparison suggests that the exponent varies across product groups. I consider how proportional price shocks might account for the pooled pattern.

**Keywords**  Agricultural exports, commodity price volatility, export unit values, fluctuation scaling, relative volatility

### Introduction (298 words)

From 1961 to 2024, world export unit values averaged $3.16 per kilogram for green coffee and $3.37 for tea leaves, in constant 2014–2016 US dollars. Despite these similar averages, the standard deviation of annual changes was more than twice as large for coffee as for tea ($0.93 versus $0.41 per kilogram). Across the full range of agricultural exports, how much does a product’s average price tell us about its volatility?

Consider two export shipments. If both weigh one tonne, a price change of ten cents per kilogram changes the value of either shipment by $100. If both are worth $1,000, a 10% price change has the same dollar effect regardless of weight. The first comparison calls for a measure of volatility in dollars per kilogram. The second calls for a measure of volatility relative to price.

I examine these comparisons through fluctuation scaling, a power-law relationship between the size of fluctuations and the mean level of a variable. The usual formulation of Taylor’s law relates the variance of a variable to its mean. Here I relate the standard deviation of annual changes to the mean of the levels. An exponent of one would imply that a doubling of the mean across products corresponds to a doubling of fitted volatility in dollars per kilogram. Relative volatility, measured by dividing the standard deviation of changes by the mean level, would then show no systematic log–log trend.

I calculate annual world export unit values from FAOSTAT (FAO 2026) by dividing each product’s total export value by the quantity exported. Each product contributes one long-run mean and one measure of volatility to the comparison. This design asks how volatility varies across products with different average prices. Whether a particular product becomes more volatile when its own price rises is a separate question.

### Proposed limitations paragraph for the discussion

World export unit values can change with the mix of exporting countries and product qualities. Expressing all products in constant US dollars per kilogram gives them a common basis for comparison, although the choice of physical unit matters. The wide range of means can make the log–log fit look strong even when relative volatility varies substantially. Clustering allows for dependence within product groups, but common shocks can cross group boundaries. The estimates describe products with complete trade histories. They cannot establish how changing a farm’s inputs would affect its output or income risk.

## Proposed exhibits

[Figure 1. Absolute and relative volatility](../stage2/results/price-scaling.pdf)

### Table 1. How the estimated slope changes with the sample and volatility measure

| Specification | N | Slope | 95% CI | R² |
|---|---:|---:|---:|---:|
| Annual change SD | 304 | 1.000 | [0.926, 1.074] | 0.831 |
| All complete items\* | 356 | 0.977 | [0.922, 1.032] | 0.810 |
| Original 352 items, all 63 changes\* | 352 | 0.973 | [0.915, 1.030] | 0.799 |
| CPI-U deflator | 304 | 0.998 | [0.934, 1.062] | 0.849 |
| Median absolute deviation | 304 | 0.979 | [0.923, 1.035] | 0.887 |
| Trimmed SD | 304 | 0.992 | [0.938, 1.046] | 0.892 |
| Exclude spike years | 304 | 1.016 | [0.945, 1.087] | 0.827 |
| Official observations only | 304 | 0.993 | [0.923, 1.063] | 0.831 |
| Official throughout 1961–2024 | 91 | 0.923 | [0.799, 1.047] | 0.775 |
| Remove the first principal component | 304 | 1.028 | [0.954, 1.101] | 0.836 |
| Change SD / mean level | 304 | −0.0001 | [−0.074, 0.074] | <0.001 |
| SD of annual log changes | 304 | 0.017 | [−0.042, 0.075] | 0.002 |

Both axes are logarithmic. The last two rows measure relative dispersion and have a benchmark slope of zero. The other rows have a benchmark of one. The main estimate is 0.9999 before rounding to three decimals.

Intervals allow for clustering by three-digit CPC group (41 groups, or 25 in the 91-item sample). The two starred rows use HC3 because the broader samples include entries without numeric CPC codes.

Trimming removes six changes from each tail. The spike check omits 1973–74 and 2007–08 and every change touching those years. The official-observation check requires official value and quantity at both endpoints of each change.

## Proposed article structure

About 2,000 words including the opening, leaving room for captions, notes and references. The lengths below are targets for the remaining sections.

### Abstract and introduction · 433 words

Open with the coffee and tea comparison. Explain why comparisons at a fixed weight and at a fixed value can differ. Define the cross-product question and the change-based version of fluctuation scaling. Leave yields out of the title and abstract.

### Data and methods · 350 words

Move the data definitions ahead of the results. Describe FAOSTAT World exports, the World Bank MUV deflator, USD per kg, 64 levels and 63 changes. Explain the choice of 304 numeric-coded items from 356 complete series and the overlap in broader totals. Disclose that the sample rule followed inspection. Give the log–log OLS equation, equal product weights and uncertainty clustered by 41 three-digit CPC groups.

### Results · 300 words

Place Figure 1 here. Interpret the exponent as a cross-product elasticity. Report relative volatility at the median (15.7%) and between the quartiles (11.5–22.0%). Dividing change SD by mean shifts the slope by exactly one. Treat the SD of log changes as the separate check. Explain why the ratio differs from the conventional coefficient of variation.

### Robustness and scope · 350 words

Use Table 1 for the broader samples, deflation, outliers, data flags and common shocks. Explain why the 91-item official-only sample changes product composition. Report the exploratory slopes of 1.049 and 0.896 for CPC prefixes 01 and 2. They cover 119 and 158 items, respectively, leaving 27 outside the comparison. Avoid inferring a processing effect.

### A possible mechanism · 230 words

Suppose shocks move prices by a fraction of their lagged value. If that fraction has conditional mean zero and constant conditional variance within a product, the SD of price changes equals the shock SD times the root mean square lagged price. Explain the additional condition for near-proportionality. Neither shock size nor the ratio of root mean square to mean should vary systematically with price level, unless their effects offset. Omit the lognormality claim.

### Yields as a secondary comparison · 100 words

Keep one paragraph in the discussion. For 151 yield series the exponent is 0.774 (95% HC3 interval 0.701–0.846) for first differences, 0.798 after local linear detrending and 0.906 after linear detrending. Raw levels give 0.988. Briefly distinguish plot-area scaling and input-dependent production risk from comparisons across crops. Omit the production appendix and both gross production value measures.

### Limitations and conclusion · 250 words

Use the limitations paragraph on page 1. Close with the distinction between comparisons for equal weights and for equal values. A product’s mean unit value provides a useful benchmark for dollar volatility, while its relative volatility requires product-specific information. Omit the proposed smallholder income tradeoff.

### Citation checks

The FAO citation uses the existing FAOSTAT2026 key. Before submission, verify the sources for Taylor’s law and within-market price volatility. The local collection lacks the requested primary texts on storage and inventories. The proposal makes no historical priority claim and adds no bibliography entries.

[Stage 2 estimates](../stage2/results/models.csv) · [Data construction](../stage2/README.md) · [Local literature audit](../../robustness-audit/literature.md)
