# Data sources

Citation links for every dataset in the repo. Variable definitions and how the final data was built: [`data_description.md`](data_description.md).

## Used in the final analysis

| Dataset | What it gives us | Level | File | Link |
|---|---|---|---|---|
| All The Places, spiders `dunkin_us` and `starbucks_us` (weekly run of 2026-11-28, CC0) | Every U.S. Dunkin' and Starbucks store: address, ZIP, location, drive-thru tag, Starbucks ownership | Store | `data/raw/alltheplaces/` | https://alltheplaces.xyz/ |
| U.S. Census Bureau, American Community Survey 2020-2024 5-year estimates | Median household income, population, transit commuting | ZIP (ZCTA) | `data/raw/census_acs/` | https://api.census.gov/data/2024/acs/acs5 |
| U.S. Census Bureau, 2024 Gazetteer files | Land area, for population density | ZIP (ZCTA) | `data/raw/census_gazetteer/` | https://www.census.gov/geographies/reference-files/time-series/geo/gazetteer-files.html |
| `zipcodes` Python package 3.0.1 (USPS ZIP list) | ZIP to county, to define the city areas | ZIP | `data/raw/zip_lookup/` | https://github.com/seanpianka/zipcodes |
| Starbucks, Q3 fiscal 2026 earnings release (July 2026) | U.S. store count (16,933), to check our data's coverage | Company | not a file | https://investor.starbucks.com/news/financial-releases/news-details/2026/Starbucks-Reports-Q3-Fiscal-Year-2026-Results/default.aspx |

**Citations as they appear in the deck:**

- All The Places, store locations, weekly run of Nov 28, 2026 (CC0). alltheplaces.xyz
- U.S. Census Bureau, American Community Survey 2020-2024 5-year estimates, by ZIP Code Tabulation Area. api.census.gov/data/2024/acs/acs5
- U.S. Census Bureau, 2024 Gazetteer files. census.gov/geographies/reference-files

**Existing analysis at the source (academic integrity):** All The Places and the Census publish raw data only, with no analysis of this question, so all analysis in this project is our own.

## Supplemental: store-price research (not used in the final analysis)

Gathered for the team's first research question, which local economic and competitive factors explain Dunkin' store price differences. Dropped on 2026-12-11. Files are in `data/supplemental/price_research/`; re-create them with `analysis/supplemental/00_download_sources.py`.

| Dataset | What it gives | Level | Folder | Link |
|---|---|---|---|---|
| Drive Thru Index: city, state and daily history files | Fast-food price index and typical prices of about 150 chains | City, state, state × day | `drivethruindex/` | https://drivethruindex.com/data/cities.csv (also `states.csv`, `history.csv`) |
| U.S. Census Bureau, ACS 2020-2024 5-year summary file tables | Median age, per capita income, rent, home value, poverty, education, employment | ZIP, place, county subdivision, county, state | `census_acs/` | https://www.census.gov/programs-surveys/acs/data/summary-file.html |
| U.S. Census Bureau, 2024 Gazetteer files | Land area and centroids for places, county subdivisions and counties | Place, county | `census_gazetteer/` | https://www.census.gov/geographies/reference-files/time-series/geo/gazetteer-files.html |
| U.S. Bureau of Economic Analysis, Regional Price Parities | Cost of living vs. U.S. average, 2008-2025 | State, metro area | `bea_rpp/` | https://www.bea.gov/data/prices-inflation/regional-price-parities-state-and-metro-area |
| U.S. Department of Labor, State Minimum Wage Laws (updated 2026-11-05) | Current state minimum wage | State | `minimum_wage/` | https://www.dol.gov/agencies/whd/minimum-wage/state |
| Vaghul & Zipperer, historical U.S. minimum wage data | State and local minimum wage history (through 2022-2023) | State, city | `minimum_wage/` | https://github.com/benzipperer/historicalminwage |
| OpenStreetMap via Overpass API | Locations of Tim Hortons, Krispy Kreme and Dutch Bros | Point | `osm/` | https://www.openstreetmap.org/copyright (© OpenStreetMap contributors, ODbL) |

Two other items from that phase are not in the repo: a scrape of Drive Thru Index store price pages, stopped unfinished when the idea was dropped, and a ChatGPT-assembled pilot file of 466 coffee prices, set aside because it could not be verified.

**Note on Drive Thru Index:** the site publishes its own Dunkin' price findings (for example, a typical medium coffee at $3.09 across 10,248 stores, and airport stores charging about 20% more). Any use of its data would need to cite those as background and run different analyses.
