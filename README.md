# Evidence of fluctuation scaling in agricultural commodity markets and yields

How does the size of annual changes vary with the long-run average level of an agricultural commodity price or yield? This study uses FAOSTAT World and national data to compare commodities and, separately, countries producing the same crop.

The regressions relate log SD of annual changes to log mean level. Each World series contributes one observation.

| World measure | Years | Series | SD exponent | 95% confidence interval |
|---|---|---:|---:|---:|
| Real export unit value per kg | 1961–2024 | 304 | 1.000 | 0.926–1.074 |
| Real producer price per kg | 1991–2024 | 151 | 0.962 | 0.814–1.109 |
| Real production value per hectare | 1991–2024 | 151 | 0.905 | 0.827–0.982 |
| Yield | 1961–2024 | 151 | 0.774 | 0.701–0.846 |

An exponent of one means proportional scaling. Both per-kg estimates are consistent with proportionality. Production value per hectare combines price and yield, and its interval falls below one. The two production measures use the same crops. The yield sample is selected separately and its result is sensitive to trend treatment. Using the SD of yield levels gives 0.988.

## Reproduce the current manuscript estimates

For the revised Table 1, follow the [instructions for using the archived inputs](ARER_submission/replication-check.md#current-table-1). If you already have the local `Data/` directory, run the [project script](ARER_submission/demo.R) from the repository root with R packages `data.table`, `readxl` and `sandwich`.

```sh
Rscript --vanilla ARER_submission/demo.R Data
```

Table 1A checks all three World price and production measures above. Table 1B summarizes separate producer price regressions across countries within each crop. For 1991–2024 the median exponent is 0.926 across 30 crops and 944 country–crop pairs.

## Reproduce the archived v1.3 results

The [v1.3 replication ZIP](fluctuation-scaling-v1.3.zip) contains the inputs, code, methods and reference estimates for the earlier draft with an export-only Table 1. For a numerical check from the repository root, use R with `data.table`, `readxl`, `sandwich` and `digest`, plus `unzip` and 7-Zip.

```sh
(
  set -e
  work=$(mktemp -d)
  unzip -q fluctuation-scaling-v1.3.zip -d "$work"
  cd "$work/fluctuation-scaling-v1.3"
  Rscript --vanilla demo.R estimates numbers
)
```

For figures and extended analyses, follow the README inside the ZIP. See the [release notes](ARER_submission/zenodo-v1.3.md) for version details and checks.

## Manuscript and analysis

- [ARER submission guide](ARER_submission/README.md) covers the working Quarto manuscript, title page, supplement and build commands.
- [Figure guide](ARER_submission/arer-figures/README.md) explains samples, reporting flags and plotting scripts.
- [Original robustness audit](robustness-audit/README.md) documents the earlier 352-product analysis. The current paper uses revised samples and all 63 annual changes.
