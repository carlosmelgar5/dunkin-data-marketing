# Supplemental: original 5-city study data

**Not used in the final analysis.** The final data is the 10-city version in `data/cleaned/`.

Sairaj's first version of the study covered 5 city areas (Boston, New York, Chicago, Miami, Los Angeles). The team later expanded it to 10 cities. The raw store and Census files it was built from are now in `data/raw/`, shared with the final analysis.

| File | Contents |
|---|---|
| `Dunkin vs Starbucks Data.xlsx` | Sheets: `README`, `Neighborhoods` (846 ZIPs), `Stores` (3,240 stores: 1,600 Dunkin', 1,640 Starbucks), `Summary`, `Statistical tests`, `Opportunities` |
| `Dunkin vs Starbucks Neighborhoods.csv` | The `Neighborhoods` sheet as CSV. Read ZIPs as text to keep leading zeros |

**Version note (2026-12-10):** these are the corrected files. The very first version had 3,330 stores because a bug placed 90 stores whose ZIP is outside the 5 city areas into a nearby neighborhood.

**Reproduce:** `CITY_SET <- 5; source("analysis/supplemental/coffee_divide_analysis.R")` rebuilds this version and writes to `outputs/supplemental/coffee_divide_5cities/` (the log ends with "19 of 19 checks match").
