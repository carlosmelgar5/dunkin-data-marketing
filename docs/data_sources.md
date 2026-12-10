# Data sources

Research question (working): **Which local economic and competitive factors explain Dunkin's price differences between stores, and where is it priced above or below the local market?**

Raw data is split by teammate: Patrick's datasets (#1-13) are in `data/raw/patrick/`, Sairaj's (#14) in `data/raw/sairaj/`. Paths in the table are relative to the owner's folder. Sairaj's results are re-created in R with `analysis/coffee_divide_analysis.R` (see `analysis/README.md`). Re-create Patrick's with:

```
.venv/Scripts/python analysis/00_download_sources.py        # everything except store pages
.venv/Scripts/python analysis/00b_scrape_dunkin_stores.py   # store-level prices (~3-4 hours)
```

## Summary table

| # | Dataset | What it gives us | Level | File(s) in `data/raw/<owner>/` | Downloaded | Link for citation |
|---|---|---|---|---|---|---|
| 1 | Drive Thru Index: Dunkin' store pages | Price of a Medium Original Blend, 5-item basket price and % vs. typical Dunkin', full menu (~200 items), street address, ZIP, latitude/longitude | Store (~10,000) | `drivethruindex/dunkin_stores_2026-12-10.csv`, `drivethruindex/dunkin_menu_items_2026-12-10.csv.gz`, `drivethruindex/dunkin_store_urls.txt` | 2026-12-10 | https://drivethruindex.com/brands/dunkin |
| 2 | Drive Thru Index: city pages | Same store prices plus the site's "Possible deal" flag and basket index (100 = Dunkin' national median) | Store, in multi-store cities | `drivethruindex/dunkin_city_page_rows_2026-12-10.csv` | 2026-12-10 | https://drivethruindex.com/prices |
| 3 | Drive Thru Index: cities.csv | Each city's overall fast-food price index and the typical price of ~150 chains there (local market price level, competitor presence) | City (4,895) | `drivethruindex/cities.csv` | 2026-12-10 | https://drivethruindex.com/data/cities.csv |
| 4 | Drive Thru Index: states.csv | Same, by state | State | `drivethruindex/states.csv` | 2026-12-10 | https://drivethruindex.com/data/states.csv |
| 5 | Drive Thru Index: history.csv | Daily typical price and index by state and brand since 2026-09-30 | State x day | `drivethruindex/history.csv` | 2026-12-10 | https://drivethruindex.com/data/history.csv |
| 6 | U.S. Census Bureau, American Community Survey 2020-2024 5-year estimates | Population, median age, median household income, per capita income, median rent, median home value, poverty, education, commuting mode, employment | ZIP (ZCTA), city/place, town (county subdivision), county, state | `census_acs/acs5y2024_<table>.csv` | 2026-12-10 | https://www.census.gov/programs-surveys/acs/data/summary-file.html |
| 7 | U.S. Census Bureau, 2024 Gazetteer files | Land area (for population density) and centroid lat/long | ZIP, place, town, county | `census_gazetteer/2024_Gaz_*_national.txt` | 2026-12-10 | https://www.census.gov/geographies/reference-files/time-series/geo/gazetteer-files.html |
| 8 | U.S. Bureau of Economic Analysis, Regional Price Parities | Cost of living vs. U.S. average (100), all items, goods, housing, other services; 2008-2025 | State, metro area | `bea_rpp/SARPP_STATE_2008_2025.csv`, `bea_rpp/MARPP_MSA_2008_2025.csv` | 2026-12-10 | https://www.bea.gov/data/prices-inflation/regional-price-parities-state-and-metro-area |
| 9 | U.S. Department of Labor, State Minimum Wage Laws (updated 2026-11-05) | Current state minimum wage (labor cost) | State | `minimum_wage/dol_state_minimum_wage_2026-11-05.csv` | 2026-12-10 | https://www.dol.gov/agencies/whd/minimum-wage/state |
| 10 | California Dept. of Industrial Relations, Fast Food Minimum Wage FAQ | $20.00/hr for limited-service chains with 60+ U.S. locations since 2024-04-01 (AB 1228); airport, hotel and some other venues exempt | California | not a file; apply as a rule in cleaning | 2026-12-10 | https://www.dir.ca.gov/dlse/Fast-Food-Minimum-Wage-FAQ.htm |
| 11 | Vaghul & Zipperer, historical U.S. minimum wage data | State and city minimum wage history (through 2022-2023 only; use for history, not current rates) | State, city | `minimum_wage/*_Changes.xlsx` | 2026-12-10 | https://github.com/benzipperer/historicalminwage |
| 12 | OpenStreetMap via Overpass API | Locations of Starbucks, Tim Hortons, Krispy Kreme, Dutch Bros (competitor distance and density); Dunkin' for cross-checking | Point | `osm/osm_<brand>_us.csv` | 2026-12-10 | https://www.openstreetmap.org/copyright (data © OpenStreetMap contributors, ODbL) |
| 13 | Pilot file (ChatGPT-assembled from Drive Thru Index city pages) | 466 coffee prices in 5 cities; superseded by #1-2 | Store | not copied; kept outside the repo | 2026-12-08 | https://drivethruindex.com/prices/massachusetts/boston (and the other 4 city pages) |
| 14 | **Sairaj:** Dunkin' vs. Starbucks neighborhood study (All The Places store locations, weekly run of 2026-11-28, CC0; Census ACS 2020-2024 by ZIP) | 3,240 Dunkin' and Starbucks stores with drive-thru flag and Starbucks ownership, 846 ZIPs with income and transit use, plus his statistical tests. Variables and definitions: `docs/coffee_divide_data_description.md` | Store, ZIP; 5 metros (Boston, NYC, Chicago, Miami, LA) | `Dunkin vs Starbucks Data.xlsx`, `Dunkin vs Starbucks Neighborhoods.csv`; raw inputs `alltheplaces/*.geojson`, `census_acs/acs5_2024_zcta.json`, `zip_lookup/zip_lookup.csv` | 2026-12-10 (corrected version) | https://alltheplaces.xyz/ |

## Citation lines for the last slide

- Source: Drive Thru Index (https://drivethruindex.com), prices checked 2026-12-10.
- U.S. Census Bureau, American Community Survey 2020-2024 5-Year Estimates, and 2024 Gazetteer Files.
- U.S. Bureau of Economic Analysis, Regional Price Parities by State and Metro Area.
- U.S. Department of Labor, Wage and Hour Division, State Minimum Wage Laws (updated November 5, 2026); California DIR, Fast Food Minimum Wage FAQ.
- © OpenStreetMap contributors, available under the Open Database License.
- All The Places (https://alltheplaces.xyz/), store locations run of 2026-11-28, CC0.

## Notes on each source

**Drive Thru Index.** Prices are each store's pickup price in Dunkin's own ordering app, checked daily. The 5-item basket is Medium Original Blend, Medium Original Blend Iced Coffee, Bacon Egg & Cheese, Classic Donut and Hash Browns. "Typical" means the median store. The site says figures may be quoted with the citation line above; robots.txt allows the pages we read, and the scraper waits one second between requests. Known quirks: page summaries sometimes disagree with the store tables (Boston: 53 vs. 49 stores; the "cheapest" store named in the summary was not the cheapest in the table). "Possible deal" prices are promotions and should be excluded or analyzed separately.

**Census ACS.** 5-year estimates are the only ACS product available for small areas such as ZIP codes. Files keep estimates only (margins of error dropped). Tables: B01003 population, B01002 median age, B19013 median household income, B19301 per capita income, B25064 median gross rent, B25077 median home value, B17001 poverty, B15003 education, B08301 commuting mode, B23025 employment. Match stores by ZIP (ZCTA); ZIPs and ZCTAs are close but not identical.

**Minimum wage.** The DOL table lists state rates only. Some cities and counties set higher local minimums (for example New York City, Seattle, Denver, Chicago, the Portland metro); see the DOL page notes for NY and OR. The Vaghul & Zipperer file has local minimums but ends in 2022-2023.

**Revenue.** Store-level sales are not public (Dunkin' is owned by Inspire Brands, a private company). The franchise disclosure document's Item 19 gives only a system-wide average, so revenue is a limitation, not a variable.

## Existing analysis at the source (academic integrity)

Drive Thru Index already publishes these Dunkin' findings, so we must not present them as our own results. We can cite them as background:

- Medium Original Blend ranges from $2.09 to $4.69 across 10,248 U.S. stores; typical $3.09.
- Wisconsin is the cheapest state and Hawaii the most expensive (5-item basket).
- Airport stores charge 20% more than the typical store.
- Hawaii is 33% pricier than the mainland.
- Philadelphia has the most bargain stores (117 of 122 in the cheapest fifth).
- City press notes on the cheapest vs. most expensive store in Detroit, Philadelphia, Las Vegas, Washington DC and Dallas-Fort Worth.

How our project differs: the site reports descriptive comparisons (rankings, min/max, one-variable premiums). We model store prices on local economic and competitive variables it does not use (income, rent, cost of living, minimum wage, density, education, commuting, competitor proximity) with multiple regression, and we measure Dunkin's position against each city's overall fast-food price level.
