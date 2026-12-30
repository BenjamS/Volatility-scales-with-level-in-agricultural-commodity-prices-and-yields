# Robustness audit of agricultural price and yield scaling

This audit reproduces the archived Scientific Reports draft. Its 352-product baseline and editorial recommendations describe that draft. The [working ARER manuscript](../ARER_submission/README.md) uses 304 products for the main export fit and presents yields separately.

## Original verdict

**Lead with world export unit values.** Across 352 items, a 1% higher long-run real export unit value is associated with about a 0.98% higher SD of annual changes. The estimated exponent is close to one under alternative deflation, robust dispersion, spike removal and common-factor adjustment. The strictest official-data screen lowers the estimate and leaves only 107 items. Exact proportionality is compatible with the main interval, but the analysis sets no equivalence margin and cannot establish equality.

**Keep the two production-value measures separate.** The per-kg estimate supports a similar slope. The per-hectare measure combines price and yield and shows some evidence of subproportional scaling. Constant-dollar production values divided by output are nearly fixed in many country series. Calling these measures independent confirmation from observed producer prices would overstate the evidence. A stronger comparison uses current USD production values deflated directly over 1991–2024.

**Treat yield as a secondary, measure-dependent finding.** The sublinear relationship survives detrending. The value 0.76 is specific to differencing and close to the local trend estimate. Raw levels give nearly one. No regression estimates the income or stability effect of changing a farmer’s inputs, yields or market participation.

[Full regression table](results/models.csv) · [Item-level data](results/item_metrics.csv) · [Source and code discrepancies](manuscript-check.md) · [PDF and bibliography audit](literature.md)

## Reproduction

One unweighted OLS observation per FAO World item. The predictor is ln(arithmetic mean of 64 levels, 1961–2024). The response is ln(sample SD of 62 annual changes, 1963–2024). The code drops the 1961–62 change. Intercepts are included. Intervals below are two-sided 95% HC3 with t critical values on N−2 degrees of freedom unless specified. R² is unadjusted except in the last column of this first table.

| Figure 1 measure | N | SD exponent a | 95% CI | Variance exponent 2a | R² | Adj. R² |
|---|---:|---:|---:|---:|---:|---:|
| A · Export unit value, USD/kg | 352 | 0.979 | 0.923–1.036 | 1.958 | .805 | .805 |
| B · Gross production value/ha | 149 | 0.927 | 0.856–0.997 | 1.853 | .818 | .817 |
| C · Gross production value/kg | 164 | 1.010 | 0.904–1.115 | 2.019 | .664 | .662 |
| D · Yield, kg/ha | 149 | 0.764 | 0.695–0.832 | 1.527 | .756 | .754 |

Doubling the slope gives the variance-of-changes exponent against the mean **level**. The numerator and denominator refer to different transformations. The code reproduces adjusted R² rounded to two decimals as .80, .82, .66 and .75 directly from unrounded values.

## Currency and price construction

All manuscript price series use common 2014–16 USD. No national currencies are pooled in Figure 1. Multiplying all observations by the same constant adds the same offset to both log axes. It leaves the slope unchanged, verified at ×100. Item-specific scale factors can pull a pooled slope toward one when they add substantial independent spread to both axes. Time-varying conversion changes the annual differences themselves.

| Specification | N | a | 95% CI | R² |
|---|---:|---:|---:|---:|
| A · Nominal USD, full period | 352 | .980 | .923–1.037 | .821 |
| A · CPI-U real USD, full period | 352 | .983 | .934–1.033 | .834 |
| A · Current USD, 1991–2024 | 352 | .966 | .903–1.029 | .794 |
| A · Canadian currency proxy, same years | 352 | .971 | .908–1.034 | .799 |
| B · Current USD deflated by MUV, 1991–2024 | 149 | .942 | .891–.993 | .888 |
| C · Current USD deflated by MUV, 1991–2024 | 164 | 1.014 | .945–1.083 | .806 |
| B · Constant international dollars, full period | 149 | .893 | .816–.969 | .770 |
| C · Constant international dollars, full period | 164 | .935 | .489–1.380 | .117 |

No independent annual FX file was found. For a local sensitivity check I used Canada's annual median current SLC/current USD production value across available items, 1991–2024, to convert **nominal** world series. Area 33 provides closely agreeing ratios across items each year, with maximum within-year MAD below .000014. This is an implied conversion proxy for one currency and period, without Canadian inflation adjustment. See [annual ratios](results/canada_proxy.csv). International dollars use a different valuation basis. The weak per-kg international-dollar fit cautions against generalizing to every construction.

**National comparison.** I matched positive complete area–item series in both FAO currency columns and production, restricted to panel C item codes and areas with at least two usable items. Local SLC units differ across areas. The pooled SLC fits are diagnostic only. Area fixed effects absorb time-invariant area-specific shifts. Intervals use commodity-clustered HC1 with cluster correction and t(163). R² includes area effects.

| National gross value/kg | N | a | 95% CI | R² |
|---|---:|---:|---:|---:|
| Current USD, 1991–2024, pooled | 4,612 | .971 | .946–.995 | .807 |
| Current SLC, pooled | 4,612 | 1.002 | .995–1.009 | .944 |
| Current USD, area effects | 4,612 | .994 | .964–1.024 | .861 |
| Current SLC, area effects | 4,612 | 1.022 | .981–1.063 | .963 |
| Constant USD, 1961–2024, area effects | 4,273 | .847 | .578–1.116 | .387 |
| Constant SLC, area effects | 4,273 | .881 | .530–1.232 | .407 |

The current-value comparison spans 89 areas, the full constant-value comparison 103. Both include 164 commodity clusters. The near-unit pooled SLC slope with high R² illustrates the units concern. The within-area estimates for current values also remain close to one. The samples differ between current and constant panels. In 1991–2024 the median SD of changes divided by the mean for national constant USD/kg is .000034 versus .192 for current USD/kg on their respective matched samples. This is consistent with fixed valuation and changes in production composition at world level. The data alone do not establish the exact FAO valuation algorithm. See [national distributions](results/national_dispersion.csv).

## Relative dispersion

For the manuscript, the exact slope identity a−1 uses SD(ΔX)/mean(X). The conventional level CV uses SD(X)/mean(X). Each row regresses the log ratio on log mean level. The two-sided null is zero. Percentiles are across commodities. A flat slope allows large differences between individual commodities.

| Ratio | N | Median [Q1, Q3] | Slope | 95% CI | p | R² |
|---|---:|---|---:|---:|---:|---:|
| A · Change SD/mean | 352 | .147 [.106, .211] | −.021 | −.077 to .036 | .470 | .0019 |
| B · Change SD/mean | 149 | .088 [.057, .129] | −.073 | −.144 to −.003 | .041 | .0274 |
| C · Change SD/mean | 164 | .040 [.025, .066] | .010 | −.096 to .115 | .856 | .0002 |
| D · Change SD/mean | 149 | .070 [.045, .110] | −.236 | −.305 to −.168 | <.0001 | .2288 |
| A · Level CV | 352 | .270 [.202, .345] | .011 | −.041 to .062 | .686 | .0006 |
| B · Level CV | 149 | .264 [.187, .359] | −.008 | −.074 to .057 | .796 | .0005 |
| C · Level CV | 164 | .127 [.073, .208] | −.017 | −.127 to .094 | .768 | .0006 |
| D · Level CV | 149 | .227 [.158, .309] | −.012 | −.070 to .046 | .692 | .0009 |

Export means span $0.070–$61.58/kg. Export change SD/mean ranges from .047 to 1.303. An R² of .805 on the absolute scale coexists with almost no predictive power for relative variability. See [distribution including tails](results/dispersion.csv).

## Alternative volatility measures and dependence

Each cell gives slope [95% CI] and R². Sample sizes are constant within columns. The log-change row uses ln SD(Δ ln X), a relative measure with a benchmark of zero. The full table also gives SD(Δ ln X) without logging the response.

| Specification | A · N=352 | B · N=149 | C · N=164 |
|---|---|---|---|
| All 63 changes | .973 [.915, 1.030] · .799 | .928 [.858, .999] · .812 | 1.011 [.906, 1.117] · .665 |
| Log-change dispersion | −.008 [−.060, .044] · .0004 | −.071 [−.142, −.001] · .027 | .008 [−.101, .117] · .0001 |
| MAD | .963 [.922, 1.003] · .862 | .879 [.819, .938] · .838 | 1.081 [.981, 1.180] · .681 |
| Trimmed SD | .974 [.933, 1.016] · .866 | .885 [.829, .942] · .844 | 1.064 [.965, 1.163] · .693 |
| Exclude spikes | .996 [.938, 1.055] · .801 | .926 [.855, .996] · .816 | 1.007 [.902, 1.112] · .663 |
| Remove PC1 | 1.009 [.951, 1.067] · .809 | .910 [.837, .983] · .799 | 1.037 [.929, 1.145] · .672 |

MAD uses the R default median and 1.4826 factor. Trimming drops six changes from each tail per item. Spike omission excludes 1973–74 and 2007–08 from means and all changes touching those years, retaining 60 levels and 56 one-year changes. No gap is bridged.

The world regressions already have one observation per item. Clustering by item cannot account for correlation **between** items. HC3 addresses heteroskedasticity. For a common-factor check I computed pairwise Pearson correlations of annual changes, standardized each series, took the first temporal principal component separately for each panel, and projected centered changes in their original units onto it. The regression uses residual SD and the original level means. The procedure also runs separately for log changes.

| Panel | Mean pair correlation | Median | PC1 variance share | Residual mean correlation | 5-year block interval for original a |
|---|---:|---:|---:|---:|---:|
| A | .077 | .063 | 11.4% | .020 | .957–1.004 |
| B | .039 | .029 | 9.1% | .003 | .891–.957 |
| C | .037 | .023 | 12.4% | .005 | .977–1.063 |
| D | .024 | .019 | 7.9% | −.002 | .741–.783 |

The [circular block bootstrap](results/time_bootstrap.csv) resamples whole year vectors of changes jointly in 3-, 5- and 8-year blocks, 1,999 draws per setting, holding means and items fixed. These percentile intervals describe sensitivity to the realized change history conditional on observed means. They do not capture item sampling, instability across regimes or uncertainty in both axes. Some pairs are almost duplicates. Restricting A to 303 numeric CPC entries, excluding F-coded groups, yields 1.008 [.953, 1.063], R² .838. Related processed products can still overlap. [Pair summaries](results/correlations.csv) include full ranges.

## Flags and selection

| Export specification | N | a | 95% CI | R² |
|---|---:|---:|---:|---:|
| World official endpoints only | 352 | .971 | .914–1.027 | .798 |
| Same, at least 30 usable changes | 339 | .980 | .924–1.035 | .812 |
| World official all 64 years | 107 | .896 | .7924–1.0006 | .715 |
| Rebuilt from paired positive national records | 333 | .985 | .929–1.041 | .824 |
| Same items, official national records only | 333 | .999 | .940–1.057 | .815 |

FAO codes in the local dictionaries are A official, E estimated, I imputed by a receiving agency, X external and M missing. For A, 20,729 of 22,528 world item-years have A on both components. The others have E on one or both. No I appears in the retained world components. Only adjacent official pairs enter filtered SDs, with at least 20 available per export item. The all-years screen changes commodity composition.

The national rebuild takes sums of values divided by sums of tonnes, excluding regional totals and aggregate China, using separately reported areas. Positive pairs fall from 1,309,802 to 1,091,354 when both flags must be A. The median official share of paired value across retained item-years is 97.8%, but coverage can be very low. Rebuilding changes coverage and is a sensitivity check. [Coverage](results/official_coverage.csv) and [world flags](results/flags.csv) document the denominators.

**No official-only estimate exists for B or C.** All 9,536 and 10,496 respective production-value cells carry E. Excluding estimates eliminates both samples. Official-only yield changes give .771 [.685, .857], N=118, R² .701, with at least two eligible changes.

## Yield trend check

The predictor remains log arithmetic mean yield. Each trend is fitted separately to all 64 years per item. Log residuals are relative deviations, so their slope is compared with zero. LOESS uses local linear fits, span .35.

| Dispersion | N | Slope | 95% CI | R² |
|---|---:|---:|---:|---:|
| Raw level SD | 149 | .988 | .930–1.046 | .861 |
| Manuscript change SD | 149 | .764 | .695–.832 | .756 |
| All annual changes | 149 | .760 | .691–.829 | .744 |
| Linear trend residual SD | 149 | .887 | .808–.967 | .761 |
| Quadratic trend residual SD | 149 | .836 | .764–.908 | .768 |
| LOESS residual SD | 149 | .784 | .715–.853 | .757 |
| Linear log trend residual SD | 149 | −.117 | −.194 to −.041 | .061 |
| Quadratic log trend residual SD | 149 | −.156 | −.229 to −.082 | .104 |
| LOESS log trend residual SD | 149 | −.204 | −.273 to −.135 | .185 |

Trend removal changes the time scale of variability. All three detrended absolute slopes remain positive and below one. Relative short-run volatility falls with mean yield. That conclusion does not extend to the raw level CV or to household welfare.

## Reproduce without overwriting

Run from the project root in a UTF-8 Linux environment with R, GNU grep and packages listed in [session information](results/session.txt). The analysis reads selected functions and blocks by line number from the unmodified Scientific Reports draft. It omits all graphics and file-writing chunks. The original input manifest and script expect the pre-reorganization paths. These commands recreate that layout using symbolic links inside a fresh temporary directory. The subshell writes the new results under `recheck/` there and compares them with the archived estimates.

```sh
(
  set -e
  work=$(mktemp -d)
  ln -s "$PWD"/Data "$PWD"/robustness-audit "$PWD"/previous-drafts-and-submissions/* "$PWD"/Literature/* "$work/"
  cd "$work"
  sha256sum --check robustness-audit/inputs.sha256
  Rscript --vanilla robustness-audit/audit.R recheck
  Rscript --vanilla robustness-audit/verify.R recheck
  cmp recheck/models.csv robustness-audit/results/models.csv
)
```

[Run log](run.log) · [Reconstruction](pipeline.R) · [Specifications](audit.R) · [National comparisons](supplement.R) · [Independent slope and HC3 checks](verify.R)

The full table includes unrounded estimates, both R² measures and two-sided tests against the indicated null. The intervals are descriptive, unadjusted for multiple checks. They do not account for selection into a complete 64-year history. The duplication of some matched baseline rows is deliberate.
