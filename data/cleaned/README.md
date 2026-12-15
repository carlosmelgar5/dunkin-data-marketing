# Cleaned data

The analysis-ready data. The final analysis (`analysis/simple_analysis.R`) reads the two CSVs; the Excel workbook is the data file we submitted.

| File | Rows | Contents |
|---|---:|---|
| `stores_10cities.csv` | 4,307 | One row per Dunkin' or Starbucks store in the 10 city areas (2,087 Dunkin', 2,220 Starbucks), with its matched ZIP, city area, income group and neighborhood median income |
| `neighborhoods_10cities.csv` | 1,295 | One row per ZIP in the 10 city areas (41.5M residents): population, income, transit share, income group, store counts, Dunkin' share and stores per 100k |
| `Coffee Divide 10 Cities.xlsx` | | **Submitted data file.** Sheets: `README`, `Neighborhoods` (adds land area, density and k-means segment), `Stores`, `Summary` (live formulas), `Class methods` (results of `simple_analysis.R` as values), `Target ZIPs`, `Elasticity groups` |

**How the CSVs were made:** `analysis/supplemental/coffee_divide_analysis.R` (with `CITY_SET <- 10`) builds them from the files in `data/raw/`. Rerunning it writes identical copies to `outputs/supplemental/coffee_divide_10cities/data_*.csv`. Every step and variable is described in [`docs/data_description.md`](../../docs/data_description.md).

**Reading the files:** read ZIPs as text so leading zeros stay (R: `colClasses = c(zip = "character")`; pandas: `dtype={"zip": str}`).

**Blank (`NA`) cells are expected:** `drive_through` exists only for Dunkin', `ownership_type` only for Starbucks, and `dunkin_share` is blank for the 188 ZIPs with no coffee store. `dunkin_expected` and `dunkin_gap` come from the supplemental Poisson model and are not used in the final analysis.
