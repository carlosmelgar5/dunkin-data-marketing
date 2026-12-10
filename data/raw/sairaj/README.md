# Sairaj's data

Received 2026-12-10, unchanged from what Sairaj sent. The workbook's own `README` sheet documents sources and definitions.

| File | Contents |
|---|---|
| `Dunkin vs Starbucks Data.xlsx` | Main file. Sheets: `README`, `Neighborhoods` (846 ZIPs), `Stores` (3,330 Dunkin' and Starbucks stores), `Summary`, `Statistical tests`, `Opportunities`. |
| `Dunkin vs Starbucks Neighborhoods.csv` | The `Neighborhoods` sheet as CSV, with formula columns as values. ZIP codes lost their leading zeros (`2121` = `02121`); use the xlsx for ZIPs. |

**Research question:** Does Dunkin' have a stronger presence relative to Starbucks in lower-income neighborhoods, and what does that say about each brand's segmentation and positioning?

**Sources:** All The Places, weekly run of 2026-11-28, spiders `dunkin_us` and `starbucks_us` (CC0), https://alltheplaces.xyz/ ; U.S. Census Bureau ACS 2020-2024 5-year estimates by ZCTA; Python package `zipcodes` for ZIP-to-county lookup.

**Joining with Patrick's data:** the `Store ref` of a Dunkin' store is the same number as the store ID in Drive Thru Index (`.../dunkin-341685`), so the drive-thru flag can be joined onto store prices.
