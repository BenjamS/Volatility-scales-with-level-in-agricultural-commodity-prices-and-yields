# Earlier replication check and local numerical demo

For the uploaded package see the [v1.3 release notes](zenodo-v1.3.md). This audit covers the earlier two-figure workflow and the separate [project demo](demo.R). The current data availability statement is in [title-page.tex](title-page.tex).

## Scope

The draft at the time of this check cited [10.5281/zenodo.19615498](https://doi.org/10.5281/zenodo.19615498). The live record and its version history were inaccessible during this check. The local Git snapshot of `origin/reproduction-package` at `bc81b42` names that DOI. Its three archives and `reproductionCode.R` are byte-identical to tag `v1.2` at `0a36959`. Only the README differs. The README still describes the earlier PNAS Nexus brief report and two figures.

The original script results below apply to those Git files.

## Original script

I extracted the three archives in isolation. Their CSVs match the corresponding project CSVs, including the export-only extract. Running `Rscript --vanilla reproductionCode.R` failed at the first import. Line 29 overrides the configurable path on line 28 with a personal Windows path. Correcting the path in a temporary copy exposed a second failure at line 128. The required World Bank workbook is absent from the package.

With the project workbook supplied, I ran the numerical sections of the [original script](../previous-drafts-and-submissions/oup-template/reproductionCode.R). The old plotting code was not run. The local R installation lacks `ggrepel`. The README lists tidyverse and patchwork, while the code also calls `randomcoloR`, `ggrepel`, `readxl` and `broom` directly. The commented save examples reuse a filename and the second misspells `dpi`.

| World regression | Earlier N | Earlier slope | ARER N | ARER slope |
|---|---:|---:|---:|---:|
| Export unit value | 352 | 0.979 | 304 | 1.000 |
| Producer price per kg | 164 | 1.010 | 151 | 0.962 |
| Production value per hectare | 149 | 0.927 | 151 | 0.905 |
| Yield | 149 | 0.764 | 151 | 0.774 |

The original script drops the first valid change at line 82, leaving 62 changes from 64 levels. ARER uses all 63 and selects exports by CPC code. The earlier producer series use FAO constant-dollar values over 1961–2024. The draft uses current-dollar values deflated by MUV over 1991–2024 and a common crop sample for both denominators. It selects yields independently of production value coverage. The original demo also predates the country panels, yield windows and robustness tables.

## Running the updated numerical demo

From the project root, run

```sh
Rscript --vanilla ARER_submission/demo.R Data
```

The [demo](demo.R) reads raw files and prints results to the console. It requires no other project code or existing results. It was tested with R 4.6.2, data.table 1.18.4, readxl 1.5.0 and sandwich 3.1.3. For a standalone run, pass the directory containing the following files as the sole argument.

- `Production_Crops_Livestock_E_All_Data.csv`
- `Value_of_Production_E_All_Data.csv`
- `Trade_CropsLivestock_E_All_Data.csv`, `Trade_World_exports.csv` from v1.3 or the archived `Trade_CropsLivestock_E_All_Data_exportOnly.csv`, in that order of preference.
- `CMO-Historical-Data-Annual.xlsx` from the February 3, 2026 Pink Sheet. The demo uses the MUV index on the Annual Indices (Real) sheet.
- `historical-cpi-u-202512.xlsx` in the same directory or its `Other stuff` subdirectory. The demo warns and omits the CPI-U checks if this file is absent.

## Current Table 1

The project [demo.R](demo.R) prints the revised table. The script inside v1.3 reproduces the earlier export-only table. To reproduce the revised results from the archived inputs, run these commands from the repository root with 7-Zip and the R dependencies above.

```sh
(
  set -e
  work=$(mktemp -d)
  unzip -q fluctuation-scaling-v1.3.zip '*/data/*' -d "$work"
  inputs="$work/fluctuation-scaling-v1.3/data"
  for archive in "$inputs"/Production_Crops*.7z "$inputs"/Value_of_Production*.7z
  do
    7z x -o"$inputs" "$archive"
  done
  Rscript --vanilla ARER_submission/demo.R "$inputs"
)
```

- Panel A fixes the Figure 1 samples within columns. The 2005–2024 row recomputes means and SDs from the shorter series. The two production columns share the same 151 crops. Exports retain their own 304 products.
- Panel B applies the country and crop screens anew for each period. The same country–crop pairs enter all checks within that period. The bracketed numbers are quartiles of the baseline crop slopes. The log-change check in both panels still uses log arithmetic mean level as the predictor.
- The two input sources gave identical printed results. All 143 baseline and 108 previously calculated CPI-U country slopes matched the archived results within 1e-10. The export-only flag check is reported in the text. All gross production values are flagged estimated, so an equivalent restriction is unavailable for the other measures.

## Checks on the earlier export-only Table 1

I tested the project data and also the three unpacked Git archives with both workbooks added. Both runs passed the following comparisons.

- All 16 fitted panels in Figures 1 and 2 matched the sample sizes, slopes, R² and adjusted R² in [panel-estimates.csv](arer-figures/plots/panel-estimates.csv) within 0.0000001.
- Figure 2B matched all ten [window summaries](stage3/world-windows/summary.csv), including window counts and the minimum, median and maximum slopes for each measure and length.
- All four Figure 3 slopes and confidence intervals matched the [displayed figure](arer-figures/plots/figure-3.pdf) at its printed precision.
- All 12 price rows, nine world yield rows and six country yield rows matched the manuscript at the time of the v1.3 check.

The archived export extract contains rounding differences in 11,264 annual values or quantities across the World records. The headline slope changes from 0.9999169135 to 0.9999169174. No reported figure estimate or table result changed at the precision checked.

## Historical recommendations for preparing v1.3

1. Compare the actual Zenodo download with the reference hashes below. Check whether the draft DOI identifies a particular release or all versions.
2. Prepare an ARER version with updated title, instructions, software versions, data provenance and both deflator series. For exact export replication, preserve full precision in the World rows. The demo can read a World-only extract using the full trade filename and original header.
3. Include the plotting code, its labeling and region inputs, and the supplementary analyses if claiming complete replication. This demo reproduces main exhibit estimates only. It does not draw the figures or rerun the full 1,035-window country analysis.
4. Test the packaged download in a clean directory before citing the verified version. Mention the CPI-U source alongside FAOSTAT and the World Bank.

### SHA-256 reference hashes

The first four files come from the Git snapshot. The last two are the project workbooks added for testing.

```text
69d4a0fd2f3689fe1a034d81d051e001f9ac8b71181182d0cf142d537390abae  Production_Crops_Livestock_E_All_Data.7z
094fb9f6f19cf8210337d8783d8fbe1e9d6ff053f108e1442d9d26b4bddc8533  Trade_CropsLivestock_E_All_Data_exportOnly.7z
d0a8abb90f86c3dc3f2b0a30dc4a531d79da043bbdf85a30f33e9012a0e3d209  Value_of_Production_E_All_Data.7z
094111212da22d3f9da394c202d8aecc127b9b581cafb4a920c40456d66b4440  reproductionCode.R
59b04dacaaf84af1aa3ee2057749519fbff9e5feb76cbed2b734d4ad8ea069e7  CMO-Historical-Data-Annual.xlsx
1010f74a32661f1fc70aba1871efc202ae8e7865e4776e7f894384128a12e954  historical-cpi-u-202512.xlsx
```
