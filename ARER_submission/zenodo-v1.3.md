# Zenodo replication package v1.3

[Replication ZIP](../fluctuation-scaling-v1.3.zip) · [Data availability statement](title-page.tex) · [Earlier audit](replication-check.md)

The author reports uploading v1.3 to Zenodo. The separate title page cites [10.5281/zenodo.25776077](https://doi.org/10.5281/zenodo.25776077). The live record, its version history and the deposited bytes remain unverified. The local ZIP contains 37 files and totals 37,810,321 bytes. Commit `ec969e4` added the ZIP and `926a204` recorded the updated DOI. The link later moved out of the anonymous manuscript.

The [repository overview](../README.md) gives the numerical check. For the full run, use `Rscript --vanilla demo.R results` inside a fresh extraction with the dependencies listed in the enclosed README. The later [ARER supplement](README.md#inside-the-supplement) has its own generator, page layout and theory section.

**Current draft.** The revised two-panel Table 1 postdates v1.3. The ZIP's script and reference CSV cover the earlier export-only Table 1. Its inputs work with the [current project script](replication-check.md#current-table-1). Figure 3 now labels exports as unit values.

## Local package description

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
- A clean extraction passed all 36 file hashes and ran offline on Linux with R 4.6.2 in about 78 seconds. The package entry point is distinct from the numerical-only [project demo](demo.R), which takes a data directory as its argument.
- At release, the 20 figure regressions, ten World yield window summaries and 27 manuscript table rows matched the draft at the checked precision. Figures 1–3 matched the working PDFs of that draft pixel for pixel at 144 dpi.
- The regenerated all-models archive, 5,270 window summary rows, 1,493 supplementary table rows and country quality models matched the existing project files byte for byte. An independent project check refitted 1,731 country regressions and verified the three Döring comparisons and 216 earlier price fits.
- Both the shorter numerical mode and refusal to overwrite a pre-existing output directory were tested.

**Local ZIP SHA-256**

```text
ceacc35f705f1f3fca2b9f887032ff4b4d50caa64c002a98bd1bf8381568d9f5  fluctuation-scaling-v1.3.zip
```

## Remaining checks

Include the expanded Table 1 checks, refreshed reference outputs and revised Figure 3 label in the next release. Compare the results from a fresh extraction with the submission draft.

1. Verify the current DOI's version, public access and relationship to the [earlier record](https://doi.org/10.5281/zenodo.19615498). Compare a fresh download against the local ZIP hash above.
2. Check the published license, third-party data terms and any access restrictions against the title page statement. Preserve v1.2 for older analyses.
3. Keep the standalone replication package separate from the Git working tree and the anonymous article source archive. The replication README identifies the author.
