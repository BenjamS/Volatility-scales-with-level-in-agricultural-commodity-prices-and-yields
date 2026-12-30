# ARER working manuscript

Edit [arer.qmd](arer.qmd). The default PDF uses the local ARER Research Insight author review layout based on the [early design proof](stage3/review.pdf). The [cassava proof](arer-cassava.pdf) shows the preceding layout with the same three figures. The file `arer-current.pdf` predates the cassava revision.

## Render the working draft

Run from the repository root. Choose an unused PDF filename each time. The script stages the source and its dependencies in a temporary directory and refuses to replace an existing output.

```sh
Rscript --vanilla ARER_submission/stage3/render.R ARER_submission/new-proof.pdf
```

Rendering requires R, Quarto, pdfLaTeX and the LaTeX packages specified in the manuscript. Automatic TeX package installation is disabled. The script checks the RStudio and TinyTeX paths on Linux.

Quarto reads [title.tex](title.tex), [arer.csl](arer.csl), [references.bib](references.bib) and the three PDFs linked in the manuscript. The captions and both tables are embedded in the source. Rendering alone does not recalculate results or redraw plots.

### Author review layout

The LaTeX title partial supplies the running headers, footer, headings, title, abstract and keywords. It uses `fancyhdr` and `lastpage`. Edit the keyword list once in the YAML header, in alphabetical order. An optional `jel` field accepts a comma-separated string of author-selected classification codes. The local citation style follows Cambridge A conventions and lists references in order of first citation.

This is a local proof layout. See the [ARER instructions](https://www.cambridge.org/core/journals/agricultural-and-resource-economics-review/information/author-instructions/preparing-your-materials) before submission. Author details remain in the Quarto source but are suppressed on the PDF title and in its author metadata. Check for identifying links and disclosures before anonymous review. The separate title page, declarations, JEL codes and final word count still need author review.

## Figures and results

| Exhibit | Scope | Files |
|---|---|---|
| [Figure 1](arer-figures/plots/figure-1.pdf) | World exports, producer prices, production value per hectare and country comparisons | [Panel estimates](arer-figures/plots/panel-estimates.csv) · [Country prices](arer-figures/data/panel-1d.csv) |
| [Figure 2](arer-figures/plots/figure-2.pdf) | World yields, window sensitivity and country comparisons | [Window summaries](stage3/world-windows/summary.csv) · [Country yields](arer-figures/data/panel-2c.csv) |
| [Figure 3](arer-figures/plots/figure-3.pdf) | Dispersion of log levels across four measures | [Plotting script](arer-figures/dispersion.R) |
| Table 1 | Export price robustness, including broader samples | [Price estimates](stage2/results/models.csv) · [Selected checks](stage2/results/candidate_table.csv) |
| Table 2 | World and national yield robustness | [World estimates and flags](stage3/yield-smoothness/results/) · [Windows](stage3/world-windows/windows.csv) · [Country summaries](stage3/country-windows/results/anchors.csv) |

See the [figure guide](arer-figures/README.md) for reproduction commands and [country analysis](stage3/country-windows/README.md) for the full crop comparisons. The six crops in the figures are illustrative. The tables retain their own sample definitions.

Keep [analysis.R](analysis.R) for commodity classification, [baseline items](figures/items.csv) for the Stage 2 checks and the [original audit](../robustness-audit/README.md) for its saved comparison results. The active plotting scripts use intermediate results in both analysis stages.

## Historical notes on the Stage 1 conversion

The [baseline PDF](arer-baseline.pdf) records the original conversion. [build.R](build.R) stages the figures linked by the current manuscript. Its optional `--recompute` flag separately regenerates the two **Stage 1** plots and estimates with [figures.R](figures.R). Use the figure guide above to regenerate the current plots.

- The baseline was built with Quarto 1.10.19, pdfTeX from TeX Live 2026 and [R 4.6.2](figures/session.txt). The R 4.2.1 statement in the article belongs to the original draft. Revisit that statement and the AI disclosure before submission.

### Checks at conversion

The [Scientific Reports source](../previous-drafts-and-submissions/Scientific_reports_sub/Volatility%20is%20proportionate%20to%20level%20in%20ag%20commodity%20prices_SR.Rmd) has no corresponding PDF in this project. Its SHA-256 is `15aab6f580ca73027b4dd7dc75c19b26cdb924bb3ac982306007cd631abc1b88`.

- The abstract, active prose, captions and seven equations were compared with that source. Quarto handles figure and equation numbering and the appendix link. The two descriptions are preserved as figure alt text in the source and no longer printed as paragraphs. Tagged PDF accessibility was not verified. Inactive drafts, exploratory code and the Elsevier graphical abstract export stay in the original file.
- [references.bib](references.bib) began as a byte-for-byte copy of the bibliography beside the Scientific Reports draft. All 18 original keys resolved, including the four absent from the root bibliography. Resolution does not verify a reference's factual accuracy. See the [literature audit](../robustness-audit/literature.md).
- Both baseline figures retained the four original panels. A fixed palette, explicit label positions for all 11 named exports, revised legend and compact statistics replace the randomized presentation. Figure 1 plots log SD of changes against log mean level. Figure 2 plots log SD of log levels against mean log level.
- All 814 item-by-panel means and change SDs matched the earlier audit within relative tolerance 1e-10. Sample sizes matched exactly for all eight regressions. Slopes, R² and adjusted R² matched within absolute tolerance 1e-10. The baseline omitted the first valid change, leaving 62 changes for 64 annual levels. The working analysis uses all 63 changes. See the [source audit](../robustness-audit/manuscript-check.md) for the original discrepancy.
- The [11-page Elsevier PDF](../previous-drafts-and-submissions/Elsevier_submission/Volatility-is-proportionate-to-level-in-ag-commodity-prices_Elsevier.pdf) and [four-page PNAS Nexus PDF](../previous-drafts-and-submissions/oup-template/Fluctuation-scaling-in-ag-markets_v2.pdf) use earlier titles and abstracts. Their journal-specific layouts differ from this single-column article. The four Figure 1 sample sizes and rounded slopes agree with the Elsevier version. The baseline PDF has figures on pages 3 and 4, references on page 7 and the appendix on page 8.
- Full and saved-figure builds produced identical extracted text. A repeat build into an existing directory was refused. Checksums verified all 208 pre-existing project files after conversion.
