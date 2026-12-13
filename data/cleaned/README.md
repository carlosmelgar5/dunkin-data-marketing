# Cleaned data

Cleaned, analysis-ready files. The final csv and Excel deliverables come from this folder.

| File | Built from | Changes made |
|---|---|---|
| `stores_10cities.csv` | `data/raw/sairaj/alltheplaces/*.geojson` (All The Places, run of 2026-11-28), matched to ZIPs | One row per Dunkin' or Starbucks store inside the 10 city areas (4,307 stores: 2,087 Dunkin', 2,220 Starbucks). Stores outside the city areas dropped. Each store placed in its listed ZIP, or the nearest neighborhood ZIP within 3 km if its own ZIP has no residents. Adds the ZIP's city area, income group and median income. |
| `neighborhoods_10cities.csv` | `data/raw/sairaj/census_acs/acs5_2024_zcta.json` (Census ACS 2020-2024) + `zip_lookup/zip_lookup.csv` | One row per ZIP code in the 10 city areas (1,295 ZIPs, 41.5M residents). ZIPs with under 500 residents or no income estimate dropped. Adds income group (thirds of ZIP income within each city), store counts, Dunkin' share, stores per 100k residents, and the white-space model's expected Dunkin' stores. |
| `Coffee Divide 10 Cities.xlsx` | The two CSVs above + Census Gazetteer land area + results of `analysis/simple_analysis.R` | **Main Excel deliverable.** Sheets: `README`, `Neighborhoods` (1,295 ZIPs with density and k-means segment), `Stores` (4,307), `Summary` (live formulas), `Class methods` (regression, Bonferroni, elasticity and k-means results as values), `Target ZIPs`, `Elasticity groups`. |

Both CSV files are written by `analysis/coffee_divide_analysis.R` with `CITY_SET <- 10` (`outputs/coffee_divide_10cities/data_*.csv`) and copied here. Read ZIPs as text so the leading zeros stay (R: `colClasses = c(zip = "character")`).

**City areas (counties):** Boston = Suffolk, Middlesex, Norfolk (MA) · New York = 5 boroughs · Philadelphia = Philadelphia Co. (PA) · Washington DC = DC + Arlington, Alexandria (VA) + Montgomery, Prince George's (MD) · Chicago = Cook (IL) · Detroit = Wayne + Oakland (MI) · Atlanta = Fulton + DeKalb (GA) · Tampa = Hillsborough + Pinellas (FL) · Miami = Miami-Dade (FL) · Los Angeles = LA County (CA).

Blank (`NA`) cells are expected: `drive_through` exists only for Dunkin', `ownership_type` only for Starbucks, and `dunkin_share` is blank for ZIPs with no coffee store.
