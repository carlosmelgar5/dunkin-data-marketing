# Data description

The final dataset: every Dunkin' and Starbucks store in 10 U.S. city areas, matched to the Census profile of its ZIP code. Files: `data/cleaned/`. Built from `data/raw/` by `analysis/supplemental/coffee_divide_analysis.R`; analyzed by `analysis/simple_analysis.R`.

## Research question

Does Dunkin' have a stronger presence than Starbucks in lower-income neighborhoods, and what does that say about each brand's positioning?

- **H1:** Dunkin's share of the two brands' stores, Dunkin' ÷ (Dunkin' + Starbucks), is higher in lower-income ZIPs than in higher-income ZIPs of the same city.
- **H2:** A larger share of Dunkin' stores have a drive-thru in lower-income ZIPs than in higher-income ZIPs of the same city.

## Sources

| Source | What we use | Version | License | Link | File in `data/raw/` |
|---|---|---|---|---|---|
| All The Places, spider `dunkin_us` | Every U.S. Dunkin' store from the brand's store locator: name, address, ZIP, latitude/longitude, store ref, drive-thru tag (10,589 stores) | Weekly run of 2026-11-28 | CC0 | https://alltheplaces.xyz/ | `alltheplaces/dunkin_us.geojson` |
| All The Places, spider `starbucks_us` | Every U.S. Starbucks store: same fields plus ownership type, CO = company-operated, LS = licensed (16,704 stores) | Weekly run of 2026-11-28 | CC0 | https://alltheplaces.xyz/ | `alltheplaces/starbucks_us.geojson` |
| U.S. Census Bureau, American Community Survey 2020-2024 5-year estimates, by ZIP Code Tabulation Area (ZCTA) | B19013_001E median household income, B01003_001E population, B08301_001E workers 16+, B08301_010E workers who commute by public transit | 2024 release | Public domain | https://api.census.gov/data/2024/acs/acs5 | `census_acs/acs5_2024_zcta.json` |
| U.S. Census Bureau, 2024 Gazetteer file for ZCTAs | Land area in square miles, for population density | 2024 | Public domain | https://www.census.gov/geographies/reference-files/time-series/geo/gazetteer-files.html | `census_gazetteer/2024_Gaz_zcta_national.txt` |
| USPS ZIP list, from the Python package `zipcodes` | ZIP to county and place, used only to decide which ZIPs belong to each city area | 3.0.1, exported 2026-12-10 | MIT | https://github.com/seanpianka/zipcodes | `zip_lookup/zip_lookup.csv` |

**Coverage check:** Starbucks reported 16,933 U.S. stores at the end of Q3 fiscal 2026 (Q3 FY2026 earnings release, July 2026); the All The Places file has 16,704 (99%).

## Study area

Ten city areas, each defined by its core counties. The mix is deliberate: it runs from Dunkin' home markets in the Northeast, where Dunkin' has about three-quarters of the two brands' stores (Philadelphia, Boston), to growth markets where Starbucks dominates (Miami 69%, Los Angeles 94% Starbucks). DC and Detroit include inner suburbs because the core county alone has too few stores (District of Columbia: 21 Dunkin'; Wayne County: 30).

| City area | Counties | ZIPs | Residents | Dunkin' stores | Starbucks stores |
|---|---|---:|---:|---:|---:|
| Boston | Suffolk, Middlesex, Norfolk (MA) | 151 | 3,151,123 | 465 | 171 |
| New York | The 5 boroughs | 180 | 8,474,690 | 629 | 281 |
| Philadelphia | Philadelphia (PA) | 46 | 1,580,045 | 126 | 45 |
| Washington DC | District of Columbia; Arlington, Alexandria city (VA); Montgomery, Prince George's (MD) | 110 | 3,081,942 | 120 | 197 |
| Chicago | Cook (IL) | 164 | 5,172,997 | 401 | 325 |
| Detroit | Wayne, Oakland (MI) | 134 | 3,075,196 | 63 | 119 |
| Atlanta | Fulton, DeKalb (GA) | 61 | 1,957,653 | 60 | 100 |
| Tampa | Hillsborough, Pinellas (FL) | 98 | 2,518,952 | 118 | 119 |
| Miami | Miami-Dade (FL) | 78 | 2,738,360 | 60 | 131 |
| Los Angeles | Los Angeles (CA) | 273 | 9,786,406 | 45 | 732 |
| **Total** | | **1,295** | **41,537,364** | **2,087** | **2,220** |

## How the data was built

1. **Neighborhoods.** One neighborhood = one ZIP (Census ZCTA) in a city area. ZIPs with fewer than 500 residents or no income estimate are dropped (airports, parks, office-only ZIPs). 1,295 ZIPs remain; 188 of them have no Dunkin' or Starbucks store.
2. **Store matching.** Each store goes to the ZIP listed in its address.
   - Listed ZIP is a neighborhood: the store stays there (4,230 stores).
   - Listed ZIP is inside a city area but is not a neighborhood (business-only, under 500 residents or no income): the store goes to the nearest neighborhood center within 3 km, by straight-line distance (77 stores: 25 Dunkin', 52 Starbucks).
   - Listed ZIP is outside the city areas: the store is left out.
   - Result: 4,307 stores (2,087 Dunkin', 2,220 Starbucks).
3. **Income groups.** Inside each city, ZIPs are split into thirds (Low, Middle, High) by median household income, so each city is compared with itself. Income fifths, used for the elasticity regression, are made the same way.
4. **Density and segments** (in the workbook and the final analysis). Land area from the Gazetteer gives people per square mile. k-means (k = 4) on standardized log income and log density assigns each ZIP to a segment.

Income cut points (median household income):

| City area | Low: up to | Middle: up to | High: above |
|---|---:|---:|---:|
| Boston | $116,167 | $153,520 | $153,520 |
| New York | $75,061 | $102,880 | $102,880 |
| Philadelphia | $54,000 | $77,708 | $77,708 |
| Washington DC | $107,706 | $143,732 | $143,732 |
| Chicago | $73,676 | $98,989 | $98,989 |
| Detroit | $64,860 | $103,872 | $103,872 |
| Atlanta | $76,579 | $107,955 | $107,955 |
| Tampa | $72,172 | $90,910 | $90,910 |
| Miami | $63,275 | $85,200 | $85,200 |
| Los Angeles | $80,143 | $106,903 | $106,903 |

## Variables

Column names are given as in the CSVs, with the workbook's label where it differs.

### `neighborhoods_10cities.csv` (one row per ZIP)

| Column | Meaning | Source |
|---|---|---|
| `zip` | 5-digit ZIP, stored as text with leading zeros (`02121`) | ACS / USPS |
| `city_area` | One of the 10 city areas | Built from county |
| `zip_county`, `zip_city` | County and main place name | USPS list |
| `population` | Total residents | ACS B01003 |
| `median_income` | Median household income ($). Above $250,000 is reported as 250,001 (Census top-code) | ACS B19013 |
| `transit_share` | Workers who commute by public transit ÷ all workers | ACS B08301 |
| `income_group` | Low / Middle / High third of income within the city | Built |
| `n_dunkin`, `n_starbucks` | Store counts after matching | All The Places |
| `dunkin_share` | Dunkin' ÷ (Dunkin' + Starbucks). Blank if the ZIP has no store | Built |
| `dunkin_per_100k`, `starbucks_per_100k` | Stores ÷ population × 100,000 | Built |
| `dunkin_expected`, `dunkin_gap` | Supplemental Poisson model's expected Dunkin' stores and expected minus actual. Not used in the final analysis | Built |

The workbook's `Neighborhoods` sheet adds income fifth, land area, people per square mile and k-means segment.

### `stores_10cities.csv` (one row per store)

| Column | Meaning |
|---|---|
| `brand` | Dunkin' or Starbucks |
| `store_ref` | The brand's store ID |
| `name`, `street`, `city_raw`, `state_raw`, `postcode_raw` | As listed by the brand |
| `lat`, `lon` | Store location |
| `drive_through` | Dunkin' only: `yes` (793) / `no` (1,294). Starbucks has no drive-thru field in this data |
| `ownership_type` | Starbucks only: CO = company-operated (1,449), LS = licensed, for example inside a Target or airport (771) |
| `zip_assigned`, `zip_match` | The ZIP used in the analysis, and whether it is the listed ZIP or the nearest neighborhood |
| `city_area`, `income_group`, `median_income` | Taken from the matched ZIP |

The workbook's `Stores` sheet adds the ZIP's k-means segment and an "Is Dunkin' (1/0)" column.

## How the data answers the question

`analysis/simple_analysis.R` uses class methods only:

- **H1:** OLS on a 0/1 outcome, is the store a Dunkin'? on income group + city. Each coefficient is a difference in Dunkin's share. Bonferroni post-hoc tests, and the same test inside each city.
- **Driver:** stores per 100k residents by income, and a log-log regression of store density on income for each brand (income elasticity: 0 to 1 = necessity, above 1 = luxury), with an income × brand interaction.
- **H2:** OLS on a 0/1 outcome, does the Dunkin' have a drive-thru? on income group + transit share + city.
- **Segmentation and targeting:** k-means segments, a target segment for Dunkin' growth, target ZIPs and density benchmarks.

## Limits of the data

- **Locations, not sales.** We see where stores are, not who buys there or how much they sell. Dunkin' store sales are not public.
- **One snapshot.** Stores that opened or closed after 2026-11-28 are missed.
- **ZIPs are large.** Some mix rich and poor blocks. ZIPs and ZCTAs are close but not identical; Census tracts would be finer.
- **ACS estimates have margins of error,** larger for small ZIPs. We use estimates only. Income above $250,000 is capped.
- **One competitor.** Only Starbucks. The All The Places McDonald's U.S. file was broken (171 stores, mostly Florida), so it was not used.
- **Commuter areas.** Downtown stores serve workers as well as residents. The supplemental study checked this by dropping the busiest business-district ZIPs and Manhattan; the result held.
- **No prices.** We can't test whether lower-income areas are more price-sensitive.

## Change log

- **2026-12-10:** Corrected store matching in the original 5-city version (3,330 → 3,240 stores). A bug had placed 90 stores whose listed ZIP is outside the city areas into the nearest neighborhood.
- **2026-12-13:** Expanded from 5 to 10 city areas (adds Philadelphia, Washington DC, Atlanta, Tampa, Detroit): 4,307 stores in 1,295 ZIPs.
- **2026-12-14:** Final analysis switched to class methods only (`analysis/simple_analysis.R`); the earlier tests moved to supplemental.
- **2026-12-14:** Repo reorganized: final work at the top level, earlier work in `supplemental/` folders.
