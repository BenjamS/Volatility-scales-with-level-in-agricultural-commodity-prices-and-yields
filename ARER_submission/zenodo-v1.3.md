# Zenodo release candidate v1.3

[Replication ZIP](../fluctuation-scaling-v1.3.zip) · [Manuscript](arer.qmd) · [Earlier audit](replication-check.md)

Prepared locally for review. The ZIP contains 37 files and totals 37,810,321 bytes. No upload, new DOI, tag, manuscript edit or license selection has been made.

## Suggested record metadata

**Title**  
Replication data and R code for “Evidence of fluctuation scaling in agricultural commodity markets and yields”

**Creator**  
Benjamin Schiek, Alliance of Bioversity International and CIAT

**Version**  
v1.3

**Description**  
This package reproduces estimates of fluctuation scaling across agricultural commodity prices and yields. The data cover world export unit values and yields from 1961 to 2024 and producer prices and production value per hectare from 1991 to 2024. The R workflow reconstructs three figures, two robustness tables, crop-specific estimates, and tests of sensitivity to the observation period, secular trends and FAOSTAT reporting flags. It includes the FAOSTAT archives, a full-precision World export extract, the World Bank Manufactures Unit Value index and the U.S. Bureau of Labor Statistics CPI-U series. The README describes how to run the analysis and verify the results. The reference folder includes Tables S1–S13 and machine-readable results.

**Keywords**  
Agricultural risk, commodity price volatility, FAOSTAT, fluctuation scaling, Taylor’s law, yield stability

## Local verification

- The supplied v1.2 Zenodo download matched all five files at Git tag `v1.2`, commit `0a36959`. The new ZIP retains those three FAOSTAT archives unchanged.
- A clean extraction of the candidate passed all 36 file hashes and ran offline on Linux with R 4.6.2 in about 78 seconds. From inside the extracted folder, run `Rscript --vanilla demo.R results`. The package entry point is distinct from the earlier numerical-only [project demo](demo.R).
- The 20 figure regressions, ten World yield window summaries and 27 manuscript table rows matched the draft at the checked precision. Figures 1–3 matched the working PDFs pixel for pixel at 144 dpi.
- The regenerated all-models archive, 5,270 window summary rows, 1,493 supplementary table rows and country quality models matched the existing project files byte for byte. An independent project check refitted 1,731 country regressions and verified the three Döring comparisons and 216 earlier price fits.
- Both the shorter numerical mode and refusal to overwrite a pre-existing output directory were tested.

**Candidate SHA-256**

```text
ceacc35f705f1f3fca2b9f887032ff4b4d50caa64c002a98bd1bf8381568d9f5  fluctuation-scaling-v1.3.zip
```

## Publication decisions

Confirm the release route for the [existing record](https://doi.org/10.5281/zenodo.19615498) and whether its DOI is version-specific. The supplied ZIP does not establish the live DOI history. Keep v1.2 available. If using GitHub integration, check that the release contains the replication package alone. The working main branch includes earlier drafts and internal project files.

Review the code license, third-party data redistribution terms and timing of any identifying public link during anonymous review. After publication, verify the downloaded ZIP and cite the version-specific DOI. Suggested data availability wording follows.

> The data and R code used to generate the figures, tables and supplementary analyses are available on Zenodo (version 1.3, [insert verified version DOI]). The package includes FAOSTAT data, the World Bank Manufactures Unit Value index and the U.S. Bureau of Labor Statistics Consumer Price Index for All Urban Consumers (CPI-U).
