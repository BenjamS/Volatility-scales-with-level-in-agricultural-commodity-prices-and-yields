# Regional fluctuation scaling

[Plots](six/regional-scaling.pdf) · [Estimates and intervals](six/estimates.csv) · [Item statistics](six/items.csv) · [Area codes](six/membership.csv)

Supplementary Figure C and Table C use the paper windows in the six directory. Each point represents a regional product or crop over time. The World estimates reproduce the four manuscript slopes. The product sets for exports and production are independent.

## Geographic assignments

The national figures and regional analysis use [country-regions.csv](../../country-regions.csv) and [geography.R](../../geography.R). Each FAOSTAT country or territory code has one display region. The component column identifies the FAOSTAT input used for regional aggregation. A blank component means the group is outside the six-region analysis. The pilot_sample column preserves the narrower country selection of the earlier three-region exercise.

Armenia, Azerbaijan, Georgia and Türkiye enter CWANA & Russia through Western Asia. Iran, Afghanistan and Russia enter separately wherever data permit. Ukraine, Eastern European countries other than Russia, and the Balkans other than Türkiye are in N Amer/Eur/Aus/NZ. This group appears in national plots only. Historical European reporting units follow the same grouping. The USSR is excluded because it spans multiple regions.

Country screening affects which points appear in each plot. Published FAOSTAT area totals may differ from sums of available country records. The mapping documents the intended geography. It cannot establish which underlying observations FAOSTAT used in each aggregate.

## Construction

The submission uses FAOSTAT area totals (`FAO areas`). Southeast Asia is area 5304. Latin America and the Caribbean combines Central America (5204), Caribbean (5206) and South America (5207). CWANA & Russia combines Central Asia (5301), Western Asia (5305), Northern Africa (5103), Iran (102), Afghanistan (2) and Russia (185). Afghanistan has no gross production values in this extract. The USSR total is excluded. These reporting areas cover more economies than the country samples used for the national scatterplots.

East Asia is Eastern Asia (5302). South Asia combines Bangladesh, Bhutan, India, Maldives, Nepal, Pakistan and Sri Lanka. Afghanistan and Iran enter CWANA & Russia only. Sub-Saharan Africa combines Eastern, Middle, Southern and Western Africa (5101, 5102, 5104, 5105). The six groups are disjoint and cover part of the world. World is a separate benchmark. The standalone PDF shows all eligible items on pages 1–2 and matched items on pages 3–4.

East Asian walnuts have an unusually high reported yield in early years. In 1961 FAOSTAT lists 40,050 t, 25 ha and 1,602,000 kg/ha. Retaining the series under the completeness rule gives a slope of 0.928. The supplement generator verifies 0.864 without that crop.

Figure C plots each region’s full eligible sample. Table C compares the same item codes in the six regions and the World within each measure. These intersections contain 31 exports, 54 crops for each production measure and 52 yield series. The estimated Latin American and Caribbean producer price exponent falls from 1.104 to 1.039. The latter interval includes one. Both intervals are pointwise.

Sum matched components within each item and year before division. Include exports to other countries within the region. A reporting unit contributes only if all required components are observed that year. A missing observation is never interpolated. For each regional series require positive finite ratios in every year. Coverage can vary even within a complete series. The item file gives the minimum and maximum counts of reporting units with observed components, including reported zeros.

- 1A uses export value divided by quantity, in USD/kg, for 1961–2024. Retain digit-leading CPC codes.
- 1B and 1C use the same CPC 01 crop sample for 1991–2024. Require positive regional totals for gross production value, production and harvested area. Divide value by production for USD/kg and by harvested area for USD/ha.
- 2A uses total output divided by total harvested area in t/ha for 1961–2024. World benchmarks use the reported FAOSTAT yield series.

Use the World Bank MUV to express monetary values in 2014–2016 USD. Regress log sample SD of annual first differences on log arithmetic mean level with an intercept. Each item has equal weight. The 95% intervals use three-digit CPC clusters and cluster-count minus one degrees of freedom for exports, and HC3 with N minus two degrees of freedom otherwise. Intervals are pointwise. They do not test differences between regions.

## Sensitivity checks

- `1993-2024` reapplies the completeness screen over a common recent period. Earlier years lack separate observations for several successor states of the Soviet Union. The USSR total is excluded throughout. Changes from the main estimates can reflect sample composition as well as timing.
- `country sums` uses the narrower national plot membership for the original three groups. Differences may reflect coverage and the level at which missing components are screened.
- `shared` requires common product IDs across the World and the six regions. It does not hold the contributing countries fixed. The matched results are based on fewer items and have wider intervals for many slopes.

To reproduce, use R with data.table, readxl, sandwich and Cairo PDF support. Run from the repository root with the full local FAOSTAT trade, production and production value CSVs and World Bank annual workbook under Data/. The World-only trade file in v1.3 cannot supply regional exports.

```sh
Rscript --vanilla ARER_submission/stage3/regions/regions.R "$(mktemp -d)/regional-results"
```

The earlier [pilot results](results/regional-scaling.pdf) used national plot membership and excluded Russia from the displayed CWANA group. To reproduce the pilot, append `pilot` to the command above with a new destination.

The [intermediate three-region analysis](submission/regional-scaling.pdf) uses broader FAOSTAT groups including Russia. Append `three` to reproduce it. Its common samples differ from those for the six regions.
