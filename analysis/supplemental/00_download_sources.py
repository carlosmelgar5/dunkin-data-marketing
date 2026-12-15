"""SUPPLEMENTAL. Downloads the extra datasets from the team's first idea, a study of
Dunkin' store prices (dropped on 2026-12-11 in favor of the store-location study).
None of these files are used in the final analysis. Safe to re-run; skips files that exist.

Saves to data/supplemental/price_research/. Run from the repo root:
    .venv/Scripts/python analysis/supplemental/00_download_sources.py

Store locations and the ZIP-level Census data used in the final analysis are in data/raw/
and are not downloaded here. Sources and links are in docs/data_sources.md.
"""
import time
import zipfile
from pathlib import Path

import requests

RAW = Path(__file__).resolve().parents[2] / "data" / "supplemental" / "price_research"
UA = {"User-Agent": "MKTG6428-student-project (Northeastern University)"}


def get(url, dest, **kw):
    dest = Path(dest)
    if dest.exists():
        print("skip", dest.relative_to(RAW))
        return dest
    dest.parent.mkdir(parents=True, exist_ok=True)
    r = requests.get(url, headers=UA, timeout=600, **kw)
    r.raise_for_status()
    dest.write_bytes(r.content)
    print("got ", dest.relative_to(RAW), len(r.content) // 1024, "KB")
    return dest


def unzip(path):
    with zipfile.ZipFile(path) as z:
        names = [n for n in z.namelist() if not (Path(path).parent / n).exists()]
        z.extractall(Path(path).parent, members=names)


# 1. Drive Thru Index aggregate files (city, state, daily history)
for f in ["cities", "states", "history"]:
    get(f"https://drivethruindex.com/data/{f}.csv", RAW / "drivethruindex" / f"{f}.csv")

# 2. Census ACS 2020-2024 5-year estimates, table-based summary files.
#    Kept rows: places (160), county subdivisions (060, i.e. New England towns),
#    ZIP code tabulation areas (860, matched on each store's ZIP), counties (050) and states (040).
ACS = "https://www2.census.gov/programs-surveys/acs/summary_file/2024/table-based-SF/data/5YRData/acsdt5y2024-{}.dat"
TABLES = {
    # b01003 population, b19013 median household income and b08301 commuting are in
    # data/raw/census_acs/acs5_2024_zcta.json
    "b01002": "median age",
    "b19301": "per capita income",
    "b25064": "median gross rent",
    "b25077": "median home value",
    "b17001": "poverty status",
    "b15003": "educational attainment",
    "b23025": "employment status",
}
for t in TABLES:
    dest = RAW / "census_acs" / f"acs5y2024_{t}.csv"
    if dest.exists():
        print("skip", dest.relative_to(RAW))
        continue
    dest.parent.mkdir(parents=True, exist_ok=True)
    tmp = dest.with_suffix(".part")
    with requests.get(ACS.format(t), headers=UA, stream=True, timeout=600) as r, open(tmp, "w", encoding="utf-8") as out:
        r.raise_for_status()
        lines = (b.decode("utf-8") for b in r.iter_lines())
        header = next(lines).split("|")
        keep = [i for i, c in enumerate(header) if c == "GEO_ID" or "_E" in c]  # estimates only, drop margins
        out.write(",".join(header[i] for i in keep) + "\n")
        n = 0
        for line in lines:
            if line.startswith(("1600000US", "0600000US", "860Z200US", "0500000US", "0400000US")):
                f = line.split("|")
                out.write(",".join(f[i] for i in keep) + "\n")
                n += 1
    tmp.replace(dest)
    print("got ", dest.relative_to(RAW), n, "rows")

# 3. Census Gazetteer: land area and lat/long for places and county subdivisions
GAZ = "https://www2.census.gov/geo/docs/maps-data/data/gazetteer/2024_Gazetteer/2024_Gaz_{}_national.zip"
for g in ["place", "cousubs", "counties"]:  # the ZCTA file used by the final analysis is in data/raw/census_gazetteer/
    z = get(GAZ.format(g), RAW / "census_gazetteer" / f"2024_Gaz_{g}_national.zip")
    unzip(z)

# 4. BEA Regional Price Parities (cost of living) by state and by metro area
for f in ["SARPP", "MARPP"]:
    z = get(f"https://apps.bea.gov/regional/zip/{f}.zip", RAW / "bea_rpp" / f"{f}.zip")
    unzip(z)

# 5. Minimum wage change histories (state, and city/county) from Vaghul & Zipperer
MW = "https://raw.githubusercontent.com/benzipperer/historicalminwage/master/rawdata/{}"
for f in ["StateMinimumWage_Changes.xlsx", "SubstateMinimumWage_Changes.xlsx",
          "FederalMinimumWage_Changes.xlsx", "FIPS_crosswalk.xlsx"]:
    get(MW.format(f), RAW / "minimum_wage" / f)

# 6. Other coffee and donut competitors from OpenStreetMap via the Overpass API
#    Tim Hortons (Q175106), Krispy Kreme (Q1192805), Dutch Bros (Q5317253).
#    Dunkin' and Starbucks come from All The Places in data/raw/alltheplaces/.
#    One query per brand to stay under Overpass limits.
BRANDS = {"dutch_bros": "Q5317253", "tim_hortons": "Q175106", "krispy_kreme": "Q1192805"}
for name, qid in BRANDS.items():
    q = f"""[out:csv(::id,::lat,::lon,name,"addr:housenumber","addr:street","addr:city","addr:state","addr:postcode";true;",")][timeout:600];
area["ISO3166-1"="US"][admin_level=2]->.us;
nwr["brand:wikidata"="{qid}"](area.us);
out center;"""
    dest = RAW / "osm" / f"osm_{name}_us.csv"
    if dest.exists():
        print("skip", dest.relative_to(RAW))
        continue
    dest.parent.mkdir(parents=True, exist_ok=True)
    for attempt in range(6):
        server = ["https://overpass-api.de/api/interpreter",
                  "https://overpass.kumi.systems/api/interpreter"][attempt % 2]
        try:
            r = requests.post(server, data={"data": q}, headers=UA, timeout=900)
            if r.ok and r.text.startswith("@id") and r.text.count("\n") > 100:
                dest.write_text(r.text, encoding="utf-8")
                print("got ", dest.relative_to(RAW), r.text.count("\n") - 1, "rows")
                break
            print("retry", name, server, r.status_code)
        except requests.RequestException as e:
            print("retry", name, server, type(e).__name__)
        time.sleep(30)
    else:
        raise SystemExit(f"Overpass failed for {name}; re-run later")

print("done")
