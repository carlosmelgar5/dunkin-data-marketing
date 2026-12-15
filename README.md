# The Coffee Divide: Dunkin' vs. Starbucks, Neighborhood by Neighborhood

**Which coffee chain wins which neighborhood, and what should Dunkin' do about it?**

We matched 4,307 Dunkin' and Starbucks stores to the Census income profile of their ZIP code across 10 U.S. cities (1,295 neighborhoods, 41.5 million residents). Then we used regression, income elasticity and k-means segmentation to see how each brand's store footprint follows neighborhood income, and turned the results into a growth plan for Dunkin'.

MKTG 6428 Data-Driven Marketing · Northeastern University · Fall 2026 · Prof. Daniel Katz
**Team 7:** Patrick Medek, Carlos Melgar, Govind Alagappan, Sairaj V Khandare

---

## Research question

> Does Dunkin' have a stronger presence than Starbucks in lower-income neighborhoods, and what does that say about each brand's positioning?

- **H1 (share):** Dunkin's share of the two brands' stores is higher in lower-income ZIPs than in higher-income ZIPs of the same city.
- **H2 (format):** A larger share of Dunkin' stores have a drive-thru in lower-income ZIPs than in higher-income ZIPs of the same city.

## Key findings

| | Result |
|---|---|
| **H1 supported** | Dunkin' is 58% of stores in low-income ZIPs, 50% in middle and 39% in high. Within the same city, high-income ZIPs are **15.8 points** less Dunkin' (p < 0.001). The direction holds in all 10 cities. |
| **Starbucks follows income; Dunkin' doesn't** | From the lowest to the highest income fifth, Starbucks goes from 2.8 to 9.6 stores per 100k residents; Dunkin' only from 4.4 to 5.8. Income elasticity of store presence: **Dunkin' 0.26 (necessity), Starbucks 1.40 (luxury)**, difference p < 0.001. |
| **H2 supported** | 41% of Dunkin' stores in low-income ZIPs and 44% in middle have a drive-thru, against 28% in high. With transit use and city held fixed, high-income ZIPs are **24.3 points** lower (p < 0.001). |
| **Segmentation** | k-means on income and density finds four neighborhood types. **Middle-income suburbs** fit Dunkin' best: the largest segment (13.2M people), proven coffee demand (Starbucks 5.4 vs. Dunkin' 4.4 stores per 100k) and the highest drive-thru share (67%). |
| **Where to grow** | **100 target ZIPs** in that segment have a Starbucks but no Dunkin' (3.5M people, 70 in Los Angeles). In LA, Miami, Atlanta and Detroit, matching the density Dunkin' already reaches in the same segment in Tampa or Chicago would mean 365 to 657 stores, against 128 today. |

**Recommendation:** Own everyday convenience instead of chasing Starbucks upmarket. Make the drive-thru the default format outside transit-heavy cities, and open first in the 100 target ZIPs with geo-targeted app offers.

## Data

| Source | What we used |
|---|---|
| [All The Places](https://alltheplaces.xyz/) (run of 2026-11-28, CC0) | Every U.S. Dunkin' and Starbucks store: address, ZIP, location, drive-thru tag |
| [U.S. Census Bureau, ACS 2020-2024 5-year](https://api.census.gov/data/2024/acs/acs5), by ZIP (ZCTA) | Median household income, population, transit commuting |
| [U.S. Census Bureau, 2024 Gazetteer](https://www.census.gov/geographies/reference-files/time-series/geo/gazetteer-files.html) | ZIP land area, for population density |

City areas: Boston, New York, Philadelphia, Washington DC, Chicago, Detroit, Atlanta, Tampa, Miami and Los Angeles, each defined by its core counties. Income groups are thirds (and fifths) of ZIP income **within each city**, so every city is compared with itself. Full details: [`docs/data_description.md`](docs/data_description.md).

## Methods

Every test is an OLS regression, following the course's regression-first approach:

1. **H1:** `lm(is_dunkin ~ income_group + city_area)` with Bonferroni-adjusted pairwise comparisons, plus the same test inside each city.
2. **Driver:** stores per 100k residents, and a log-log regression of store density on income for each brand (income elasticity), with an income × brand interaction to test the difference.
3. **H2:** `lm(drive_thru ~ income_group + transit_share + city_area)` on Dunkin' stores.
4. **Segmentation:** k-means (k = 4) on standardized log income and log population density.
5. **Targeting and sizing:** segment attractiveness (size, competition, fit) and density benchmarks.

## Repository layout

```
analysis/
  simple_analysis.R          FINAL analysis (base R, class methods). Produces every result in the deck and report.
  supplemental/              Earlier work, kept for reference (see "Supplemental work" below)
data/
  raw/                       Original source files used by the final analysis (unchanged)
  cleaned/                   Analysis-ready data: two CSVs and the Excel workbook we submitted
  supplemental/              Data from earlier versions and a dropped research idea
outputs/
  simple/                    FINAL tables (CSV) and charts (PNG), one set per analysis section
  supplemental/              Outputs of the earlier, fuller study
docs/
  data_description.md        Sources, study area, how the data was built, variables, limits
  data_sources.md            Citation links for every dataset in the repo, final and supplemental
presentation/                Notes on the final deliverables (deck and report)
```

## How to reproduce

Requires R (tested on 4.6.1). The final analysis uses base R only.

1. Open `dunkin-data-marketing.Rproj` in RStudio. This sets the working folder to the repo root.
2. Open `analysis/simple_analysis.R` and click **Source**.
3. Tables and charts are written to `outputs/simple/`. The last line should read **"26 of 26 checks match"**, confirming the results match the numbers in the deck.

To rebuild the cleaned data from the raw files, run `analysis/supplemental/coffee_divide_analysis.R` (needs the R packages `jsonlite`, `sandwich`, `lmtest`, `ggplot2`; it installs any that are missing). Its `data_*.csv` outputs are identical to the files in `data/cleaned/`.

## Supplemental work

These are kept so the project's full history is visible. **None of it is in the final deck or report.**

| What | Where | Why it isn't in the final |
|---|---|---|
| First full study: chi-square tests, logistic regressions with clustered errors, Poisson "white space" model, positioning index, head-to-head distances | `analysis/supplemental/coffee_divide_analysis.R`, `outputs/supplemental/` | Same conclusions, but these methods are outside the course; the final uses class methods only. The script is still what builds the cleaned data. |
| Original 5-city version (Boston, New York, Chicago, Miami, LA; 3,240 stores) | `data/supplemental/coffee_divide_5cities/`, `outputs/supplemental/coffee_divide_5cities/` | Expanded to 10 cities for a broader, more robust sample |
| Store-price research (Drive Thru Index prices, cost of living, minimum wage, extra Census tables, other competitors) | `data/supplemental/price_research/`, `analysis/supplemental/00_download_sources.py` | The team's first idea, dropped on 2026-12-11 in favor of the store-location question |

## Limitations

Store locations stand in for demand (store-level sales aren't public); the data is one snapshot; ZIP codes can mix rich and poor blocks; city explains more of Dunkin's share than income does; k = 4 and the two basis variables are judgment calls; and a regression shows a pattern, not a cause. See [`docs/data_description.md`](docs/data_description.md#limits-of-the-data).

## AI use

AI tools helped write and debug the R code, prepare the data and format the deliverables. The research question, hypotheses, methods and interpretation are the team's own.
