# Data description: Dunkin' vs. Starbucks across neighborhood income

Study owner: Sairaj. Data files: `data/raw/sairaj/`. R code: `analysis/coffee_divide_analysis.R`.

## Research question

Does Dunkin' have a stronger presence relative to Starbucks in lower-income neighborhoods, and what does that say about each brand's segmentation and positioning?

- **H1:** Dunkin's share of coffee stores (Dunkin' vs. Starbucks) is higher in lower-income neighborhoods than in higher-income ones, within each city.
- **H2:** Dunkin' drive-thrus are more common in lower-income neighborhoods.

## Sources

| Source | What we use | Date / version | License | Link | File |
|---|---|---|---|---|---|
| All The Places, spider `dunkin_us` | Every U.S. Dunkin' store from the brand's store locator: name, address, ZIP, latitude/longitude, store ref, drive-thru tag (10,589 stores) | Weekly run of 2026-11-28 | CC0 | https://alltheplaces.xyz/ | `alltheplaces/dunkin_us.geojson` |
| All The Places, spider `starbucks_us` | Every U.S. Starbucks store: same fields plus ownership type, CO = company-operated, LS = licensed (16,704 stores) | Weekly run of 2026-11-28 | CC0 | https://alltheplaces.xyz/ | `alltheplaces/starbucks_us.geojson` |
| U.S. Census Bureau, American Community Survey 2020-2024 5-year estimates, by ZIP Code Tabulation Area (ZCTA) | B19013_001E median household income, B01003_001E total population, B08301_001E workers 16+, B08301_010E workers who commute by public transit | 2024 release (2020-2024) | Public domain | https://api.census.gov/data/2024/acs/acs5 | `census_acs/acs5_2024_zcta.json` |
| USPS ZIP list with county, from the Python package `zipcodes` | ZIP to county and place name, used only to decide which ZIPs belong to each city area | `zipcodes` 3.0.1, exported 2026-12-10 | MIT | https://github.com/seanpianka/zipcodes | `zip_lookup/zip_lookup.csv` |
| U.S. Census Bureau, 2024 Gazetteer file for ZCTAs | Land area in square miles, used for population density in the k-means segments | 2024 | Public domain | https://www.census.gov/geographies/reference-files/time-series/geo/gazetteer-files.html | `data/raw/patrick/census_gazetteer/2024_Gaz_zcta_national.txt` |

The Census file is the raw API response (a JSON table, first row = column names). It holds no API key.

## Study area

Five city areas, each defined by its core counties:

| City area | Counties | Neighborhoods (ZIPs) | Residents | Dunkin' stores | Starbucks stores |
|---|---|---:|---:|---:|---:|
| Boston | Suffolk, Middlesex, Norfolk (MA) | 151 | 3,151,123 | 465 | 171 |
| New York | The 5 boroughs | 180 | 8,474,690 | 629 | 281 |
| Chicago | Cook County | 164 | 5,172,997 | 401 | 325 |
| Miami | Miami-Dade County | 78 | 2,738,360 | 60 | 131 |
| Los Angeles | Los Angeles County | 273 | 9,786,406 | 45 | 732 |
| **Total** | | **846** | **29,323,576** | **1,600** | **1,640** |

The mix is on purpose: Boston and New York are Dunkin's home markets, Chicago is a market it grew into, and Miami and LA are growth markets where Starbucks leads.

### 10-city version (added 2026-12-13)

`analysis/coffee_divide_analysis.R` with `CITY_SET <- 10` (the default) adds five more city areas. The first five are unchanged. DC and Detroit include inner suburbs because the core county alone has too few stores (District of Columbia: 21 Dunkin'; Wayne County: 30).

| City area | Counties | Neighborhoods (ZIPs) | Residents | Dunkin' stores | Starbucks stores |
|---|---|---:|---:|---:|---:|
| Philadelphia | Philadelphia County (PA) | 46 | 1,580,045 | 126 | 45 |
| Washington DC | District of Columbia; Arlington, Alexandria (VA); Montgomery, Prince George's (MD) | 110 | 3,081,942 | 120 | 197 |
| Atlanta | Fulton, DeKalb (GA) | 61 | 1,957,653 | 60 | 100 |
| Tampa | Hillsborough, Pinellas (FL) | 98 | 2,518,952 | 118 | 119 |
| Detroit | Wayne, Oakland (MI) | 134 | 3,075,196 | 63 | 119 |
| **Total, all 10** | | **1,295** | **41,537,364** | **2,087** | **2,220** |

The cleaned 10-city files are in `data/cleaned/` (`stores_10cities.csv`, `neighborhoods_10cities.csv`). The workbook in `data/raw/sairaj/` stays the 5-city version; the 10-city workbook with the class-method results is `data/cleaned/Coffee Divide 10 Cities.xlsx`.

## How the data was built

1. **Neighborhoods.** One neighborhood = one ZIP (Census ZCTA) in a city area. ZIPs with fewer than 500 residents or no income estimate are dropped (airports, parks, office-only ZIPs). 846 ZIPs remain. 77 of them have no Dunkin' or Starbucks store.
2. **Store matching.** Each store goes to the ZIP listed in its address.
   - Listed ZIP is a neighborhood: the store stays there (3,180 stores).
   - Listed ZIP is inside a city area but is not a neighborhood (business-only, under 500 residents or no income): the store goes to the nearest neighborhood center within 3 km, by straight-line distance (60 stores: 19 Dunkin', 41 Starbucks).
   - Listed ZIP is outside the 5 city areas: the store is left out.
   - Result: 3,240 stores (1,600 Dunkin', 1,640 Starbucks).
3. **Income groups.** Inside each city, ZIPs are split into thirds (Low, Middle, High) by median household income, so each city is compared with itself. Cut points:

| City area | Low: up to | Middle: up to | High: above |
|---|---:|---:|---:|
| Boston | $116,167 | $153,520 | $153,520 |
| New York | $75,061 | $102,880 | $102,880 |
| Chicago | $73,676 | $98,989 | $98,989 |
| Miami | $63,275 | $85,200 | $85,200 |
| Los Angeles | $80,143 | $106,903 | $106,903 |

Income quintiles (1 = lowest fifth) are made the same way, within each city.

## Files

| File | Rows | What it is |
|---|---:|---|
| `Dunkin vs Starbucks Data.xlsx` | | Main file. Sheets: `README`, `Neighborhoods`, `Stores`, `Summary` (live formulas), `Statistical tests`, `Opportunities` |
| `Dunkin vs Starbucks Neighborhoods.csv` | 846 | The `Neighborhoods` sheet as plain values |
| `alltheplaces/*.geojson`, `census_acs/*.json`, `zip_lookup/*.csv` | | Raw inputs, unchanged. The R script starts from these |

## Variables

### Neighborhoods (one row per ZIP)

| Column | Meaning | Source |
|---|---|---|
| ZIP | 5-digit ZIP, stored as text with leading zeros (`02121`) | ACS / USPS |
| City area | Boston, New York, Chicago, Miami or Los Angeles (10-city version adds Philadelphia, Washington DC, Atlanta, Tampa, Detroit) | Built from county |
| County, Place name | County and main place name of the ZIP | USPS list |
| Population | Total residents | ACS B01003 |
| Median household income ($) | Median household income. Above $250,000 is reported as 250,001 (Census top-code) | ACS B19013 |
| Transit commute share | Workers who commute by public transit ÷ all workers | ACS B08301 |
| Income group (within city) | Low / Middle / High third of income inside the city | Built |
| Income quintile (1=lowest) | Fifth of income inside the city | Built |
| Dunkin' stores, Starbucks stores, Total stores | Store counts after matching | All The Places |
| Dunkin' share | Dunkin' ÷ (Dunkin' + Starbucks). 50% = equal. Blank if no stores | Built |
| Dunkin' per 100k, Starbucks per 100k residents | Stores ÷ population × 100,000 | Built |
| Expected Dunkin' stores (model) | Stores predicted by a Poisson model from income, transit use, Starbucks presence, city and population | Built |
| Gap: expected minus actual | Above 0 = fewer Dunkin' stores than expected (possible white space) | Built |

### Stores (one row per store)

| Column | Meaning |
|---|---|
| Brand | Dunkin' or Starbucks |
| Store ref | The brand's store ID. A Dunkin' ref is the same number as the store ID in Drive Thru Index (`.../dunkin-341685`), so it joins to Patrick's price data |
| Store name, Street address, City (as listed), State, ZIP (as listed) | As listed by the brand |
| Latitude, Longitude | Store location |
| Drive-thru (Dunkin' only) | `yes` / `no` from the store locator (497 yes, 1,103 no). Starbucks has no drive-thru field in this data |
| Starbucks ownership | CO = company-operated (1,104), LS = licensed, for example inside a Target or airport (536) |
| Matched neighborhood ZIP, How matched | The ZIP used in the analysis, and whether it is the listed ZIP or the nearest neighborhood |
| City area, Income group, Neighborhood median income ($) | Taken from the matched ZIP |
| Distance to nearest Starbucks, miles (Dunkin' only) | Straight-line distance to the closest Starbucks |
| Starbucks within ¼ mile? (Dunkin' only) | `yes` if that distance is ¼ mile or less (about a five-minute walk) |

## How the data answers the question

The deck uses class methods only (`analysis/simple_analysis.R`, 10 cities):

- **H1, regression with a 0/1 outcome:** is the store a Dunkin'? on income group + city. Each coefficient is a difference in Dunkin's share, with Bonferroni post-hoc tests and the same test in each city.
- **H2, regression with a 0/1 outcome:** does the Dunkin' have a drive-thru? on income group + transit use + city.
- **Income elasticity, log-log regression:** stores per 100k residents on income, by income fifth within each city. It shows whether each brand acts like a necessity (0 to 1) or a luxury (above 1).
- **k-means segments:** neighborhoods grouped by income and population density (land area from the Census Gazetteer), then a target segment for Dunkin' growth.

## Limits of the data

- **Locations, not sales.** We see where stores are, not who buys there or how much they sell.
- **One snapshot.** Stores that opened or closed after 2026-11-28 are missed.
- **ZIPs are large.** Some ZIPs mix rich and poor blocks. ZIPs and ZCTAs are close but not identical. Census tracts would be finer.
- **ACS estimates have margins of error,** larger for small ZIPs. We use estimates only. Income above $250,000 is capped.
- **One competitor.** Only Starbucks. The All The Places McDonald's U.S. file was broken (171 stores, mostly Florida), so it was not used.
- **Commuter areas.** Stores in downtowns serve workers as well as residents. The analysis tests this by dropping the busiest business-district ZIPs and Manhattan.

## Change log

- **2026-12-10:** Corrected store matching. The first version had 3,330 stores. A bug also placed 90 stores whose listed ZIP is outside the 5 city areas (53 Dunkin', 37 Starbucks, most near the New York border) into the nearest neighborhood. These are now left out: 3,240 stores. Results keep the same direction. The files in `data/raw/sairaj/` are the corrected version.
- **2026-12-13:** Added a 10-city setting (`CITY_SET`) with Philadelphia, Washington DC, Atlanta, Tampa and Detroit: 4,307 stores in 1,295 ZIPs. The 5-city setting still reproduces the original results (19 of 19 checks match).
