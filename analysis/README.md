# Analysis

| Script | What it is | Output |
|---|---|---|
| `simple_analysis.R` | **Start here.** The hands-on analysis, one section per teammate, base R only. Reads `data/cleaned/`. | `outputs/simple/` |
| `coffee_divide_analysis.R` | Sairaj's full study: builds the cleaned data from the raw files and runs every test, including the advanced models. | `outputs/coffee_divide_10cities/` or `outputs/coffee_divide/` |
| `00_download_sources.py` | Downloads Patrick's optional extra data into `data/raw/patrick/`. Not needed for the main analysis. | `data/raw/patrick/` |

Install R (https://cran.r-project.org) and RStudio (https://posit.co/download/rstudio-desktop/), then double-click `dunkin-data-marketing.Rproj` in the repo's top folder. This sets the working folder to the repo root, so the scripts find their files.

## Simple analysis (`simple_analysis.R`)

Open it and run it a few lines at a time (Ctrl + Enter) to read each result. Nothing to install. Five sections, each with an owner line to fill in:

1. Who leads in each city: Dunkin' vs. Starbucks share
2. H1: Dunkin' share by neighborhood income, chi-square test, overall and per city
3. Stores per 100,000 residents by income: which brand drives the change
4. H2: Dunkin' drive-thru share by income, chi-square test
5. Optional: correlation and a simple regression of Dunkin' share on ZIP income

Each section saves a table (CSV) and a chart (PNG) to `outputs/simple/` and ends with **YOUR TURN** questions to answer in your own words for the slides.

## Full study (`coffee_divide_analysis.R`)

Click **Source**. The first run installs 4 packages (`jsonlite`, `sandwich`, `lmtest`, `ggplot2`); a run takes about 1 minute. Data description: `docs/coffee_divide_data_description.md`.

**City set:** `CITY_SET` near the top of section 0.

- `10` (default): Boston, New York, Chicago, Miami, Los Angeles, Philadelphia, Washington DC, Atlanta, Tampa, Detroit. 4,307 stores in 1,295 ZIPs. Output: `outputs/coffee_divide_10cities/`. Its `data_*.csv` files are the ones copied to `data/cleaned/`.
- `5`: the original 5 cities, 3,240 stores in 846 ZIPs. Output: `outputs/coffee_divide/`. The log ends with **"19 of 19 checks match"**, which means the results equal the numbers in Sairaj's sample deck. To run it without editing the file: `CITY_SET <- 5; source("analysis/coffee_divide_analysis.R")`.

The added city areas and their counties are listed in `EXTRA_AREAS` in the script; `zip_lookup.csv` itself is unchanged.

What it does: matches stores to ZIP neighborhoods, then runs chi-square tests, logistic regressions with ZIP-clustered errors, robustness checks, stores per 100k residents, a positioning index, distance to the nearest Starbucks, a drive-thru model and a Poisson model of expected Dunkin' stores per ZIP. Output: `results_log.txt` (every table as printed), `fig1`-`fig5` charts, `table_*.csv` and the cleaned `data_*.csv` files.
