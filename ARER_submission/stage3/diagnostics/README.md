# Editorial check · Fluctuation scaling and the lognormal interpretation

The three-panel plot below is exploratory. [Manuscript Figure 3](../../arer-figures/plots/figure-3-unit-values.pdf) shows log-level dispersion for exports, production value per hectare, producer prices per kg and yields. Table 1 reports relative volatility in export unit values.

[Three-panel figure for discussion](scaling.pdf) · [Fits](results/fits.csv) · [Distributions](results/distribution.csv) · [Product diagnostics](results/items.csv)

## Proposed opening

**Fluctuation scaling in agricultural commodity prices**

I report evidence of fluctuation scaling in agricultural commodity prices. Across 304 products traded internationally over 1961–2024, the standard deviation of annual changes in real world export unit values scales almost proportionately with their long-run mean. The estimated exponent is 1.000 (95% confidence interval 0.926–1.074).

Fluctuation scaling describes a power-law relationship between the magnitude of fluctuations and the mean level of a variable. In the familiar formulation of Taylor’s law, the variance and the mean refer to the same variable. Here I compare fluctuations from one year to the next with the average level of each price series. This distinction matters for interpreting the observed exponent and for assessing what might give rise to it.

I use annual FAOSTAT world export values and quantities to construct a common measure of price in constant US dollars per kilogram. Each product contributes one point to the comparison. I first document the scaling relationship and examine its sensitivity to the choice of products and measure of volatility. I then consider whether the distribution of prices and the way shocks propagate from one year to the next could account for the observed regularity.

## Optional sentence after the main result

Considerable variation remains around the fitted relationship. For example, green coffee and tea leaves had similar long-run mean unit values ($3.16 and $3.37 per kilogram), yet the standard deviation of annual changes amounted to 29.5% of the mean for coffee and 12.0% for tea.

These are similar averages over time. They say nothing about whether the two price series moved closer together. The comparison illustrates scatter around the fit. It cannot establish the cross-product slope.

## What the plots contribute

Panel A leads. Panel B shows the variation in relative volatility. It reuses the same data transformation as A with log mean subtracted from the response. Its slope is exactly the slope in A minus one. Panel C restores the export panel of the original Figure 2 for the approved sample. It bears directly on the lognormal argument. If space is tight, keep A and C and move B to the table.

| Panel | Response on log scale | Predictor | Slope | Clustered 95% CI |
|---|---|---|---:|---:|
| A | SD of annual changes | Log arithmetic mean price | 0.9999 | 0.926 to 1.074 |
| B | SD of annual changes divided by mean price | Log arithmetic mean price | −0.0001 | −0.074 to 0.074 |
| C | SD of log price levels | Mean log price | 0.028 | −0.038 to 0.093 |

Panel C uses the mean of log prices, equivalent to the log geometric mean. The three slopes use 304 items, with HC1 standard errors clustered on 41 three-digit CPC groups and t critical values on 40 degrees of freedom. The SD of log levels varies across products, with an interquartile range of 0.208–0.350. Its weak relationship with the mean does not establish a common dispersion or a particular distribution.

## Proposed explanation for the discussion

One candidate explanation starts with the distribution of prices. If a price level is lognormal with mean $\mu$ and log standard deviation $s$, its standard deviation is $\mu\sqrt{\exp(s^2)-1}$. Hence differences in mean price can translate into proportional differences in the dispersion of price levels even when products differ considerably in other respects.

The fluctuations measured here are annual changes. Their dispersion also depends on how strongly prices persist from one year to the next. As a benchmark, suppose consecutive price levels have the same lognormal marginal distribution and let $\rho_1$ denote their correlation in levels. Then

$$
\frac{\mathrm{SD}(P_t-P_{t-1})}{\mu}
= \sqrt{2(1-\rho_1)\{\exp(s^2)-1\}}.
$$

A near-unit scaling exponent is therefore consistent with a combination of log dispersion and persistence that varies little *systematically* with mean price. Both can still differ across products. Multiplicative price movements offer a possible source of this behavior. The cross-product regressions alone cannot identify the shock process or establish lognormality.

## Technical notes for the author

- The formula follows from the variance of a difference. With equal marginal variances the change variance is twice the level variance times one minus the correlation. The marginal lognormal assumption supplies the expression for the level variance. Joint lognormality is unnecessary. Equal marginal moments are a simplifying benchmark for these long histories, especially if there are regime shifts.
- The original proportional-shock argument can also stand on its own. For $\Delta P_t=P_{t-1}\varepsilon_t$ with conditional mean zero and conditional shock variance $\tau^2$, $\mathrm{SD}(\Delta P)=\tau\sqrt{E[P_{t-1}^2]}$. For lognormal lagged prices the ratio to the mean lagged price is $\tau\exp(s^2/2)$. This is a separate model for a transition. A nondegenerate mean-zero proportional innovation increases the second moment, so do not impose this equation and unchanged marginal moments simultaneously.
- As an exploratory check, the sample level CV and the CV calculated from the sample log SD under lognormality differ by a median of 3.7% of the observed CV. The corresponding median discrepancy for change SD divided by mean, using the sample correlation in price levels, is 4.1%. These are in-sample moment comparisons using the same observations on both sides. A good match of moments cannot validate an entire distribution.
- Under the standard independent-observation reference distribution, 155 of 304 Shapiro–Wilk tests of full-period log prices give nominal p below .05. Median lag-one price correlation is .807. Serial dependence and possible shifts in the distribution limit these tests. No within-regime fit has been established.
- An exact descriptive decomposition needs no distributional model. Change SD divided by mean equals level CV times the ratio of change SD to level SD. With log arithmetic mean as the common predictor, the two log slopes are +0.03615 and −0.03624. Their sum is −0.00008 before rounding the components. The nearly flat relative slope can arise from offsetting associations.
- The historical priority claim remains outside the proposal. The original bibliography and the unresolved primary-source checks in the [literature audit](../../../robustness-audit/literature.md) are unchanged.

## Reproduce

Run from the repository root with fresh destinations. The script reads the original trade CSV, the World Bank workbook and the approved Stage 2 item ledger. It verifies the item moments and four previously reported fits and independently checks the clustered standard errors against sandwich.

```sh
p=ARER_submission/stage3/diagnostics
Rscript --vanilla "$p/check.R" "$p/recheck-01"
Rscript --vanilla "$p/figure.R" "$p/recheck-01" "$p/recheck-01/scaling.pdf"
```
