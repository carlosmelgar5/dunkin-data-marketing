# Outputs

Every table and chart the code produces. Rerunning a script overwrites its folder.

## Final: `simple/`

Made by `analysis/simple_analysis.R`. These are the results in the deck and report (10 cities, class methods only).

| Files | Section |
|---|---|
| `s1_share_by_city.png`, `s1_stores_by_city.csv` | 1. Brand share in each city |
| `s2_dunkin_share_by_income.png/.csv`, `s2_h1_regression_full.csv`, `s2_h1_regression_pairs.csv`, `s2_h1_by_city.csv` | 2. H1: Dunkin' share by income (regression, Bonferroni pairs, each city) |
| `s3_stores_per_100k.png/.csv` | 3. Stores per 100k residents by income group |
| `s4_drive_thru_share.png`, `s4_drive_thru_by_income.csv`, `s4_h2_regression_full.csv`, `s4_h2_regression_pairs.csv` | 4. H2: Dunkin' drive-thrus by income |
| `s5_income_elasticity.png/.csv`, `s5_stores_per_100k_by_fifth.csv`, `s5_elasticity_groups.csv` | 5. Income elasticity (log-log regression) |
| `s6_segments_map.png`, `s6_segments.csv`, `s6_zip_segments.csv`, `s6_segment3_by_city.csv`, `s6_target_zips.csv`, `s6_sizing.csv` | 6. k-means segments, target ZIPs and sizing |
| `s7_check_vs_slides.csv` | 7. 26 results checked against the deck (all match) |
| `R_console_output.txt` | Full console output of a run |

## Supplemental: `supplemental/`

Made by `analysis/supplemental/coffee_divide_analysis.R`. The team's earlier, fuller study. **Not used in the final deck or report.**

| Folder | Contents |
|---|---|
| `coffee_divide_10cities/` | 10 cities: `results_log.txt` (every test), charts `fig1`-`fig5`, `table_*.csv` (chi-square, logistic models, positioning, head-to-head, drive-thru, Poisson growth gaps, LA sizing), and the cleaned data `data_*.csv` (identical to `data/cleaned/`) |
| `coffee_divide_5cities/` | The original 5-city version (Boston, New York, Chicago, Miami, LA; 3,240 stores), plus `check_vs_slides.csv` (19 of 19 match the first draft deck) |
