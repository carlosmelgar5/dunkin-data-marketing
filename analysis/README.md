# Analysis

Scripts and notebooks, numbered in the order they run:

- `01_cleaning` reads `data/raw/` and writes `data/cleaned/`.
- `02_descriptives` covers summary statistics and charts for the data description slide.
- `03_analysis` covers the main tests or models.

Save every chart to `outputs/figures/` and every table to `outputs/tables/`.

## Dunkin' vs. Starbucks by neighborhood income (R)

`coffee_divide_analysis.R` runs Sairaj's whole study in R, from the raw files in `data/raw/sairaj/` to the final results. Data description: `docs/coffee_divide_data_description.md`.

How to run:

1. Install R (https://cran.r-project.org) and RStudio (https://posit.co/download/rstudio-desktop/).
2. Double-click `dunkin-data-marketing.Rproj` in the repo's top folder. This sets the working folder to the repo root.
3. Open `analysis/coffee_divide_analysis.R` and click **Source**.
4. The first run installs 4 packages: `jsonlite`, `sandwich`, `lmtest`, `ggplot2`. The run takes about 1 minute.

What it does: matches 3,240 stores to 846 ZIP neighborhoods, then runs chi-square tests, logistic regressions with ZIP-clustered errors, robustness checks, stores per 100k residents, a positioning index, distance to the nearest Starbucks, a drive-thru model and a Poisson model of expected Dunkin' stores per ZIP.

Output goes to `outputs/coffee_divide/`: `results_log.txt` (every table as printed), `fig1`-`fig5` charts, `table_*.csv`, the cleaned `data_*.csv` files, and `check_vs_slides.csv`. The log should end with **"19 of 19 checks match"**, which means the R results equal the numbers on the slides.
