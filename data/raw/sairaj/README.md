# Sairaj's data

Dunkin' vs. Starbucks across neighborhood income in 5 city areas (Boston, New York, Chicago, Miami, Los Angeles). Full data description, variable list and definitions: [`docs/coffee_divide_data_description.md`](../../../docs/coffee_divide_data_description.md).

**For the deck, use the 10-city files:** `data/cleaned/Coffee Divide 10 Cities.xlsx` and the two `*_10cities.csv` files. The workbook here is the earlier 5-city version.

**Updated 2026-12-10:** the xlsx and csv were replaced with the corrected version (3,240 stores, was 3,330). The first version wrongly placed 90 stores whose ZIP is outside the 5 city areas into a nearby neighborhood. See the change log in the data description.

| File | Contents |
|---|---|
| `Dunkin vs Starbucks Data.xlsx` | Main file. Sheets: `README`, `Neighborhoods` (846 ZIPs), `Stores` (3,240 stores: 1,600 Dunkin', 1,640 Starbucks), `Summary`, `Statistical tests`, `Opportunities`. |
| `Dunkin vs Starbucks Neighborhoods.csv` | The `Neighborhoods` sheet as CSV, with formula columns as values. ZIPs are stored with leading zeros (`02121`); Excel drops them when it opens a CSV, so read the column as text (pandas `dtype={"zip": str}`, R `colClasses = c(zip = "character")`). |
| `alltheplaces/dunkin_us.geojson` | Raw. All The Places spider `dunkin_us`, weekly run of 2026-11-28 (10,589 U.S. stores). CC0. |
| `alltheplaces/starbucks_us.geojson` | Raw. All The Places spider `starbucks_us`, same run (16,704 U.S. stores). CC0. |
| `census_acs/acs5_2024_zcta.json` | Raw. Census ACS 2020-2024 5-year API response for all ZCTAs: B19013_001E, B01003_001E, B08301_001E, B08301_010E. |
| `zip_lookup/zip_lookup.csv` | ZIP to state, county, place and centroid, from the Python package `zipcodes` 3.0.1 (USPS list), with the city area each ZIP belongs to. |

**Reproduce in R:** open `dunkin-data-marketing.Rproj` in the repo's top folder, then source `analysis/coffee_divide_analysis.R`. It reads the four raw files above and writes results to `outputs/coffee_divide/`.

**Research question:** Does Dunkin' have a stronger presence relative to Starbucks in lower-income neighborhoods, and what does that say about each brand's segmentation and positioning?

**Sources:** All The Places, https://alltheplaces.xyz/ ; U.S. Census Bureau ACS 2020-2024 5-year estimates by ZCTA, https://api.census.gov/data/2024/acs/acs5 ; `zipcodes` package, https://github.com/seanpianka/zipcodes .

**Joining with Patrick's data:** the `Store ref` of a Dunkin' store is the same number as the store ID in Drive Thru Index (`.../dunkin-341685`), so the drive-thru flag can be joined onto store prices.
