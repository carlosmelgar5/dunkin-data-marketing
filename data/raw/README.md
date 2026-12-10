# Raw data

Original downloaded files, unchanged. Do not edit these files. All cleaning happens in `analysis/` and writes to `data/cleaned/`.

Each teammate's raw data lives in their own folder. Record where each file came from in `docs/data_sources.md`.

| Folder | Owner | What it holds |
|---|---|---|
| `patrick/` | Patrick | Dunkin' store prices and menus (Drive Thru Index), Census ACS and Gazetteer, BEA cost of living, minimum wages, OpenStreetMap competitor locations. Re-create with `analysis/00_download_sources.py` and `analysis/00b_scrape_dunkin_stores.py`. |
| `sairaj/` | Sairaj | Dunkin' vs. Starbucks neighborhood study for Boston, New York, Chicago, Miami and Los Angeles (All The Places store locations + Census ACS by ZIP), with his analysis. See `sairaj/README.md`. |
