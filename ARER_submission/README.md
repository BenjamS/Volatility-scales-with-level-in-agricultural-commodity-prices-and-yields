# ARER working manuscript

**30 December 2026 · Research Insight in preparation.** The [working manuscript](arer.qmd) contains the article text, tables, captions and appendix. It uses a local review layout. For the research question and a standalone numerical check, see the [repository overview](../README.md).

## Current files

| Audience | Source | Latest local PDF |
|---|---|---|
| Anonymous reviewers | [arer.qmd](arer.qmd) and [title.tex](title.tex), the Quarto layout partial | `arer-anonymous-v10.pdf` · 10 pages |
| Handling editor | [title-page.tex](title-page.tex), a standalone document | `title-page-final.pdf` · 1 page |
| Supplementary material | [make-supplement.R](make-supplement.R) | `supplementary-material-v10.pdf` · 12 pages |

The anonymous proof is Git-ignored. Earlier local proofs include `arer.pdf` with the disclosures, `title-page.pdf` with placeholders and `supplementary-material.pdf` without the theory page. Use the source files to rebuild missing PDFs.

The separate title page contains the author details, acknowledgment, data availability statement, declaration of no competing interests and statement of no specific grant. The article retains the methods disclosure about analytical assistance. Keep the title page and the identifying Zenodo link out of the anonymous files.

## Build fresh proofs

Run from the repository root. The commands below use a new temporary directory. Each build can also run independently with a fresh destination. The article renderer stages the manuscript, layout, bibliography, citation style and saved figures. It does not recalculate results.

The article requires R, Quarto and pdfLaTeX with the packages specified in the manuscript. Automatic TeX package installation is disabled. The R renderer checks RStudio and TinyTeX paths on Linux. The separate title command needs `pdflatex` on the shell path. On this workstation use `export PATH="$HOME/.TinyTeX/bin/x86_64-linux:$PATH"`.

The national plots and regional estimates share [geography.R](geography.R) and [country-regions.csv](country-regions.csv). Include both files in the next replication release. The supplement reads saved results in `stage3/regions/six/`. Recomputing regional exports requires the full trade CSV, which the World-only replication extract cannot supply. The supplement uses the qpdf command-line tool to insert the two landscape tables, plus R with Cairo PDF support, `data.table`, Fira Sans and Fira Sans Condensed. It reads saved tables under `stage3/` and `arer-figures/data/` plus the local `Data/Production_Crops_Livestock_E_All_Data.csv`. On a fresh checkout the CSV can be extracted from the production archive inside the [v1.3 ZIP](../fluctuation-scaling-v1.3.zip). Preserve any existing local copy.

```sh
(
  set -e
  work=$(mktemp -d)
  printf 'Proof directory %s\n' "$work"
  Rscript --vanilla ARER_submission/stage3/render.R "$work/arer-anonymous-v10.pdf"
  pdflatex -halt-on-error -jobname=title-page-final -output-directory="$work" ARER_submission/title-page.tex
  Rscript --vanilla ARER_submission/make-supplement.R "$work/supplementary-material-v10.pdf"
)
```

## Inside the supplement

| Pages | Contents |
|---|---|
| 1–2 | Selection and estimation, Döring et al. comparison, World yield statistics for 151 crops |
| 3–5 | Figure A extends Figure 2D to all 51 qualifying crops in 2004–2013 |
| 6–7 | Tables B1–B2 compare yield levels and annual changes across six windows, three per landscape page |
| 8–9 | Figure B extends Figure 1D to all 30 qualifying crops in 1991–2024 |
| 10–11 | Figure C and Table C compare six [regional fits](stage3/regions/README.md) for all eligible items and common samples |
| 12 | Homogeneity, directional curvature and proportional input shocks |

The v1.3 archive retains all 30 producer price estimates and intervals in `reference/countries/crop-tables.csv` (price, 1991–2024, changes).

Tables B1–B2 use a fixed alphabetical list of 59 crops. The [full crop estimates](stage3/country-windows/results/crop-tables.csv) also include linear trend residuals. Figure 2B–C compares World and national estimates on a shared scale for five window lengths. The [smoothness checks](arer-figures/README.md#yield-data-quality) remain available separately.

The [v1.3 replication package](zenodo-v1.3.md) reproduces the underlying empirical analyses and has its own supplementary tables. The journal supplement was assembled later. Its numbering, layout and theory page are specific to this submission.

## Before submission

1. Check the [ARER instructions](https://www.cambridge.org/core/journals/agricultural-and-resource-economics-review/information/author-instructions/preparing-your-materials). Confirm the 3,000-word limit, including how the appendix is counted. The three figures and two tables use all five exhibits. The journal allows short online appendices at editorial discretion. Confirm whether the 12-page supplement is acceptable.
2. Obtain the author's JEL codes and set the comma-separated `jel` field in the article YAML. The abstract and alphabetized keywords are already there. Review the software citation, AI disclosures and figure accessibility descriptions.
3. Discuss the overlap between the article appendix and supplement page 12 before moving any text. The main Discussion links to the appendix. The Hessian identity concerns proportional input changes. Under the supplement's constant relative shock assumption the predicted SD exponent is one. Decreasing returns alone do not explain the annual-change estimate of 0.774.
4. Verify the [Zenodo record and downloaded ZIP](zenodo-v1.3.md). Align the replication code and reference tables with the expanded Table 1 before submission. Confirm institutional coverage or an APC waiver before incurring any fees.
5. Prepare the anonymous LaTeX source ZIP separately. The proof renderer creates a PDF only. Export the article's generated TeX, check its actual dependencies, and test a clean build with the three figure PDFs. Follow the local `AuthorLatexFileUploadGuideApril2025_SC.pdf` for ScholarOne file naming and check the portal's file designations. Inspect the compiled proof, metadata, links and source files for identifiers.

Quarto uses [arer.csl](arer.csl) and [references.bib](references.bib) to list references in order of first citation. The [title partial](title.tex) supplies the running headers, footer, headings, title, abstract, keywords and optional JEL line.

## Figures and results

| Exhibit | Scope | Files |
|---|---|---|
| [Figure 1](arer-figures/plots/figure-1.pdf) | World exports, producer prices, production value per hectare and country comparisons | [Panel estimates](arer-figures/plots/panel-estimates-windows.csv) · [Country prices](arer-figures/data/panel-1d.csv) |
| [Figure 2](arer-figures/plots/figure-2-windows.pdf) | World yields, window sensitivity and country comparisons | [Window summaries](stage3/world-windows/summary.csv) · [Country yields](arer-figures/data/panel-2c.csv) |
| [Figure 3](arer-figures/plots/figure-3-unit-values.pdf) | Dispersion of log levels across four measures | [Plotting script](arer-figures/dispersion.R) |
| Table 1 | World export unit values, producer prices and value per hectare, plus producer prices across countries | [Current numerical demo](demo.R) · [Replication instructions](replication-check.md#current-table-1) · [Earlier export checks](stage2/results/models.csv) |
| Table 2 | World and national yield robustness | [World estimates and flags](stage3/yield-smoothness/results/) · [Windows](stage3/world-windows/windows.csv) · [Country summaries](stage3/country-windows/results/anchors.csv) |

See the [figure guide](arer-figures/README.md) for reproduction commands and [country analysis](stage3/country-windows/README.md) for the full crop comparisons. The six crops in the figures are illustrative. The tables retain their own sample definitions.

Keep [analysis.R](analysis.R) for commodity classification, [baseline items](figures/items.csv) for the Stage 2 checks and the [original audit](../robustness-audit/README.md) for its saved comparison results. The active plotting scripts use intermediate results in both analysis stages.

## Historical notes on the Stage 1 conversion

The [baseline PDF](arer-baseline.pdf) records the original conversion. [build.R](build.R) stages the figures linked by the current manuscript. Its optional `--recompute` flag separately regenerates the two **Stage 1** plots and estimates with [figures.R](figures.R). Use the figure guide above to regenerate the current plots.

- The baseline was built with Quarto 1.10.19, pdfTeX from TeX Live 2026 and [R 4.6.2](figures/session.txt). The [early design proof](stage3/review.pdf) and [cassava proof](arer-cassava.pdf) document earlier layouts.

### Checks at conversion

The [Scientific Reports source](../previous-drafts-and-submissions/Scientific_reports_sub/Volatility%20is%20proportionate%20to%20level%20in%20ag%20commodity%20prices_SR.Rmd) has no corresponding PDF in this project. Its SHA-256 is `15aab6f580ca73027b4dd7dc75c19b26cdb924bb3ac982306007cd631abc1b88`.

- The abstract, active prose, captions and seven equations were compared with that source. Quarto handles figure and equation numbering and the appendix link. The two descriptions are preserved as figure alt text in the source and no longer printed as paragraphs. Tagged PDF accessibility was not verified. Inactive drafts, exploratory code and the Elsevier graphical abstract export stay in the original file.
- [references.bib](references.bib) began as a byte-for-byte copy of the bibliography beside the Scientific Reports draft. All 18 original keys resolved, including the four absent from the root bibliography. Resolution does not verify a reference's factual accuracy. See the [literature audit](../robustness-audit/literature.md).
- Both baseline figures retained the four original panels. A fixed palette, explicit label positions for all 11 named exports, revised legend and compact statistics replace the randomized presentation. Figure 1 plots log SD of changes against log mean level. Figure 2 plots log SD of log levels against mean log level.
- All 814 item-by-panel means and change SDs matched the earlier audit within relative tolerance 1e-10. Sample sizes matched exactly for all eight regressions. Slopes, R² and adjusted R² matched within absolute tolerance 1e-10. The baseline omitted the first valid change, leaving 62 changes for 64 annual levels. The working analysis uses all 63 changes. See the [source audit](../robustness-audit/manuscript-check.md) for the original discrepancy.
- The [11-page Elsevier PDF](../previous-drafts-and-submissions/Elsevier_submission/Volatility-is-proportionate-to-level-in-ag-commodity-prices_Elsevier.pdf) and [four-page PNAS Nexus PDF](../previous-drafts-and-submissions/oup-template/Fluctuation-scaling-in-ag-markets_v2.pdf) use earlier titles and abstracts. Their journal-specific layouts differ from this single-column article. The four Figure 1 sample sizes and rounded slopes agree with the Elsevier version. The baseline PDF has figures on pages 3 and 4, references on page 7 and the appendix on page 8.
- Full and saved-figure builds produced identical extracted text. A repeat build into an existing directory was refused. Checksums verified all 208 pre-existing project files after conversion.
