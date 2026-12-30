# Evidence of fluctuation scaling in agricultural commodity markets and yields

How does the size of annual changes vary with the long-run average level of an agricultural commodity price or yield? This study uses FAOSTAT World and national data to compare commodities and, separately, countries producing the same crop.

For 1961–2024 the regressions relate log SD of annual changes to log mean level. Each World series contributes one observation.

| Measure | Series | SD exponent | 95% confidence interval |
|---|---:|---:|---:|
| Real export unit value | 304 | 1.000 | 0.926–1.074 |
| Yield | 151 | 0.774 | 0.701–0.846 |

An exponent of one means proportional scaling. The yield result is sensitive to trend treatment. Using the SD of yield levels gives 0.988.

## Reproduce the estimates

The [v1.3 replication ZIP](fluctuation-scaling-v1.3.zip) contains the inputs, code, methods and reference estimates. For a numerical check from the repository root, use R with `data.table`, `readxl`, `sandwich` and `digest`, plus `unzip` and 7-Zip.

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
