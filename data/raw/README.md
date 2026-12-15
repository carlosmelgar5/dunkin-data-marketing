# Raw data

Original files used by the final analysis, unchanged. All cleaning happens in code (`analysis/supplemental/coffee_divide_analysis.R`) and writes to `data/cleaned/`. Citation links are in [`docs/data_sources.md`](../../docs/data_sources.md).

| File | Source | Contents |
|---|---|---|
| `alltheplaces/dunkin_us.geojson` | All The Places, spider `dunkin_us`, weekly run of 2026-11-28 (CC0) | Every U.S. Dunkin' store (10,589): name, address, ZIP, location, store ref, drive-thru tag |
| `alltheplaces/starbucks_us.geojson` | All The Places, spider `starbucks_us`, same run (CC0) | Every U.S. Starbucks store (16,704): same fields plus ownership (company-operated or licensed) |
| `census_acs/acs5_2024_zcta.json` | U.S. Census Bureau, ACS 2020-2024 5-year, API response for all ZCTAs | B19013 median household income, B01003 population, B08301 workers and public-transit commuters |
| `census_gazetteer/2024_Gaz_zcta_national.txt` | U.S. Census Bureau, 2024 Gazetteer files | Land area of each ZCTA, for population density in the k-means segments |
| `zip_lookup/zip_lookup.csv` | Python package `zipcodes` 3.0.1 (USPS ZIP list) | ZIP to state, county, place and centroid; used to decide which ZIPs belong to each city area |

The store files and the Census file cover the whole U.S., so the city areas can be changed in the code without new downloads. The Census file is the raw API response (a JSON table, first row = column names) and holds no API key.
