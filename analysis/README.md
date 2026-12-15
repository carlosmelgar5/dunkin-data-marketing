# Analysis

All paths in the scripts are relative to the repo root. Open `dunkin-data-marketing.Rproj` in RStudio first (it sets the working folder), or run `setwd()` to the repo's top folder.

| Script | Status | What it does | Reads | Writes |
|---|---|---|---|---|
| `simple_analysis.R` | **Final** | Every result in the deck and report, using class methods only. Base R, nothing to install. | `data/cleaned/*_10cities.csv`, `data/raw/census_gazetteer/` | `outputs/simple/` |
| `supplemental/coffee_divide_analysis.R` | Supplemental | Builds the cleaned data from the raw files, then runs the earlier, fuller study (chi-square, logistic, Poisson). | `data/raw/` | `outputs/supplemental/` |
| `supplemental/00_download_sources.py` | Supplemental | Downloads the datasets for the dropped store-price idea. Not used in the final analysis. | the web | `data/supplemental/price_research/` |

## Final analysis: `simple_analysis.R`

One section per question, each ending with a table (CSV) and a chart (PNG) in `outputs/simple/`:

| Section | Question | Method |
|---|---|---|
| 1 | Who leads in each city? | Store counts and shares |
| 2 | **H1:** Is Dunkin's share higher in lower-income ZIPs? | OLS on a 0/1 outcome (`is_dunkin ~ income_group + city_area`), Bonferroni pairwise tests, the same test in each city |
| 3 | Which brand drives the change? | Stores per 100,000 residents by income group |
| 4 | **H2:** Are Dunkin' drive-thrus more common in lower-income ZIPs? | OLS on a 0/1 outcome (`drive_thru ~ income_group + transit_share + city_area`) |
| 5 | Income elasticity of store presence | Log-log regression on 50 groups (10 cities × income fifths), income × brand interaction |
| 6 | Segmentation, targeting and sizing | k-means (k = 4) on standardized log income and log density; target ZIPs; density benchmarks |
| 7 | Check | Compares 26 results with the numbers in the deck. Should print **"26 of 26 checks match"** |

Each section ends with "YOUR TURN" prompts. The team used these to write the interpretation for the slides and report in their own words.

A full run's console output is saved in `outputs/simple/R_console_output.txt`.

## Supplemental: `supplemental/coffee_divide_analysis.R`

The team's first study. It is still the script that **builds the cleaned data**: it reads the raw store and Census files, matches every store to a ZIP, assigns income groups and writes `data_stores.csv` and `data_neighborhoods.csv`, which are identical to `data/cleaned/stores_10cities.csv` and `neighborhoods_10cities.csv`.

Its tests (chi-square, logistic regression with ZIP-clustered errors, Poisson "white space" model, positioning index, head-to-head distances) reach the same conclusions as the final analysis but use methods outside the course, so they are not in the deck or report.

Set `CITY_SET` before sourcing it to choose the cities:

```r
CITY_SET <- 10; source("analysis/supplemental/coffee_divide_analysis.R")  # default: 4,307 stores, 1,295 ZIPs
CITY_SET <- 5;  source("analysis/supplemental/coffee_divide_analysis.R")  # original 5 cities: 3,240 stores, 846 ZIPs
```

Outputs go to `outputs/supplemental/coffee_divide_10cities/` or `coffee_divide_5cities/`. In 5-city mode the log ends with "19 of 19 checks match" (against the first draft deck). Needs `jsonlite`, `sandwich`, `lmtest` and `ggplot2` (installed automatically if missing).

## Supplemental: `supplemental/00_download_sources.py`

Downloads the datasets for the dropped store-price question (Drive Thru Index, BEA cost of living, minimum wage, extra Census tables, OpenStreetMap competitors). Uses `requirements.txt`:

```
python -m venv .venv
.venv/Scripts/pip install -r requirements.txt
.venv/Scripts/python analysis/supplemental/00_download_sources.py
```
