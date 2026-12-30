# Yield scaling across world crop items

Proposed separate table for the yield result, following the price analysis. Each regression compares 151 world yield series, one per item. The predictor is log mean yield over the indicated period. The response is log sample SD of the measure in the first column.

| Measure | Period | N | SD exponent a | 95% HC3 CI | R² |
|---|---|---:|---:|---:|---:|
| Annual changes | 1961–2024 | 151 | 0.774 | 0.701–0.846 | .748 |
| Raw levels | 1961–2024 | 151 | 0.988 | 0.928–1.048 | .857 |
| Linear trend residuals | 1961–2024 | 151 | 0.906 | 0.827–0.984 | .779 |
| Quadratic trend residuals | 1961–2024 | 151 | 0.852 | 0.779–0.925 | .781 |
| LOESS residuals | 1961–2024 | 151 | 0.798 | 0.725–0.870 | .761 |
| Raw levels | 2004–2013 | 151 | 0.830 | 0.749–0.910 | .768 |
| Linear trend residuals | 2004–2013 | 151 | 0.756 | 0.679–0.833 | .721 |
| Annual changes | 2004–2013 | 151 | 0.737 | 0.659–0.815 | .707 |

Fit trends separately by item. LOESS uses a local linear fit with span 0.35. The shorter window matches Döring et al.’s dates. They compared countries within individual crops, whereas these regressions compare crops worldwide. Across all 55 overlapping ten-year windows, raw-level point estimates range from 0.806 to 0.932. Some individual intervals include one.

**Reading the table.** Higher mean yields are associated with larger absolute fluctuations. The estimated SD exponent is below one after each full-period trend adjustment. For the raw 64-year series it is close to one. The estimated exponent therefore depends on the time scale and definition of fluctuations.

[Full-period results, yield_numeric rows](../../stage2/results/models.csv) · [Window results](windows.csv) · [Window code](windows.R)
