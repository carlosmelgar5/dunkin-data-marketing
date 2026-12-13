# Raw data

Original downloaded files, unchanged. Do not edit these files. All cleaning happens in `analysis/` and writes to `data/cleaned/`.

Each teammate's raw data lives in their own folder. Record where each file came from in `docs/data_sources.md`.

| Folder | Owner | What it holds |
|---|---|---|
| `patrick/` | Patrick | Optional extra context: Drive Thru Index city/state price summaries, extra Census ACS tables (age, per capita income, rent, home value, poverty, education, employment) and Gazetteer land areas, BEA cost of living, minimum wages, OpenStreetMap locations of Tim Hortons, Krispy Kreme and Dutch Bros. Re-create with `analysis/00_download_sources.py`. |
| `sairaj/` | Sairaj | Dunkin' vs. Starbucks neighborhood study for Boston, New York, Chicago, Miami and Los Angeles: raw All The Places store files, Census ACS by ZIP and a ZIP lookup, plus the analysis workbook and CSV. The store and Census files cover the whole U.S., so `analysis/coffee_divide_analysis.R` can also run on 10 cities (adds Philadelphia, Washington DC, Atlanta, Tampa, Detroit). See `sairaj/README.md`. |
