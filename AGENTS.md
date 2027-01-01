# Handoff for future agents

## Purpose and history

This repository supports *Evidence of fluctuation scaling in agricultural commodity markets and yields*. Earlier submissions went to PNAS Nexus and Sustainable Futures. The Scientific Reports draft became the basis for a Quarto **Agricultural and Resource Economics Review (ARER) Research Insight**. See [earlier drafts](previous-drafts-and-submissions/), the [original audit](robustness-audit/README.md) and [journal planning notes](journal-shortlist.md) for history. The original audit used 352 export products and dropped the first annual change.

## Current work

Start with [the submission guide](ARER_submission/README.md). `ARER_submission/arer.qmd` is authoritative for prose, captions and tables. The price result leads. Yields are a second contribution extending Döring et al. For 1961–2024 the SD of 63 annual changes scales with mean level at **1.000** across 304 World export products and **0.774** across 151 World yield series. These are SD exponents. Country comparisons fit separate regressions within crops. Neither design identifies effects on individual farms.

The latest local anonymous proof is `ARER_submission/arer-anonymous-v10.pdf` (10 pages, Git-ignored). Each robustness table follows its figure. [Table 1A](ARER_submission/replication-check.md#current-table-1) covers Figure 1A–C with 95% confidence intervals. Table 1B extends Figure 1D to all eligible crops and reports medians and quartiles. Figure 3 uses `figure-3-unit-values.pdf`. The separate editor title page and 12-page supplement have been built locally.

The author reports uploading [replication package v1.3](ARER_submission/zenodo-v1.3.md) to Zenodo. Its script and reference outputs predate the expanded Table 1. Use `Rscript --vanilla ARER_submission/demo.R Data` from the repository root for the current estimates.

## Working rules

- Never change, move or resave an original `.Rmd` without explicit permission. Edit `arer.qmd` only for requested manuscript, graphics or formatting changes. Check the working diff first. The author edits in RStudio.
- Preserve raw data, existing PDFs and saved results. Render to unused paths. Ask before overwrites, deletion or Git history changes. Use temporary directories for tests.
- Use American English. Preserve citation keys and read full texts before adding citations. Local `Data/` and `Literature/` are Git-ignored. [Figure scripts](ARER_submission/arer-figures/README.md) use derived inputs under `ARER_submission/arer-figures/data/`.

## Next steps

1. Review the [submission checklist](ARER_submission/README.md#before-submission) with the author. The main appendix overlaps supplement page 12. Leave the agreed theory unchanged unless asked.
2. Confirm JEL codes, length, supplement scope, Zenodo access and the publication fee waiver or coverage. The institution will not pay fees.
3. Prepare and test a new replication release with the revised Table 1 and Figure 3 label. Preserve v1.3 and verify the version cited on the title page.
4. Build fresh proofs and check the anonymous source archive separately from the identifying title page. Keep the replication ZIP separate from the journal files.
