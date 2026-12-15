# Supplemental: store-price research data

**Not used in the final analysis.** These files were gathered for the team's first research question: which local economic and competitive factors explain differences in Dunkin' store prices? The team switched to the store-location question on 2026-12-11. Store-level prices were never collected, so this data was not analyzed.

Re-create with `analysis/supplemental/00_download_sources.py` (it skips files that already exist). Downloaded `.zip` archives are not committed; their extracted files are.

| Folder | Contents |
|---|---|
| `drivethruindex/` | Drive Thru Index fast-food price summaries: by city (`cities.csv`), state (`states.csv`) and daily history (`history.csv`) |
| `census_acs/` | Extra Census ACS 2020-2024 tables by geography: median age (B01002), education (B15003), poverty (B17001), per capita income (B19301), employment (B23025), median rent (B25064), median home value (B25077) |
| `census_gazetteer/` | 2024 Gazetteer land areas for counties, county subdivisions and places. (The ZIP file used by the final analysis is in `data/raw/census_gazetteer/`.) |
| `bea_rpp/` | BEA Regional Price Parities (cost of living) by state and metro area, 2008-2025 |
| `minimum_wage/` | U.S. Department of Labor state minimum wages (2026-11-05) and Vaghul & Zipperer historical minimum wage files |
| `osm/` | OpenStreetMap locations of other coffee and donut competitors: Tim Hortons, Krispy Kreme, Dutch Bros |

Sources and citation links: [`docs/data_sources.md`](../../../docs/data_sources.md).
