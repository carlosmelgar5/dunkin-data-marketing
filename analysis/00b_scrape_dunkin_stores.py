"""Scrape every US Dunkin' store page on Drive Thru Index.

Step 1: the 44 Dunkin' state pages (/brands/dunkin/<state>) list a link to every store.
Step 2: each store page carries schema.org JSON-LD with the address, ZIP, coordinates and full menu.

Outputs (data/raw/patrick/drivethruindex/):
  dunkin_store_urls.txt                  every store page URL
  dunkin_stores_<date>.csv               one row per store: location, coffee price, 5-item basket
  dunkin_menu_items_<date>.csv.gz        one row per store x menu item (about 200 items a store)

robots.txt allows these pages. One request at a time with a pause; about 3 hours for ~10,000 stores.
Re-running resumes where it stopped. Pass a date to resume a run started on an earlier day:
  .venv/Scripts/python analysis/00b_scrape_dunkin_stores.py 2026-12-10
"""
import csv
import gzip
import json
import re
import sys
import time
from datetime import date
from pathlib import Path

import requests

RAW = Path(__file__).resolve().parents[1] / "data" / "raw" / "patrick" / "drivethruindex"
RAW.mkdir(parents=True, exist_ok=True)
RUN = sys.argv[1] if len(sys.argv) > 1 else date.today().isoformat()
URLS = RAW / "dunkin_store_urls.txt"
STORES = RAW / f"dunkin_stores_{RUN}.csv"
MENU = RAW / f"dunkin_menu_items_{RUN}.csv.gz"
BASE = "https://drivethruindex.com"
PAUSE = 1.0

s = requests.Session()
s.headers.update({"User-Agent": "MKTG6428-student-project (Northeastern University)"})


def fetch(url):
    for attempt in range(4):
        try:
            r = s.get(url, timeout=60)
            if r.status_code == 200:
                return r.text
            if r.status_code == 404:
                return None
        except requests.RequestException:
            pass
        time.sleep(10 * (attempt + 1))
    return None


# ---- Step 1: store URLs. A state page links each one-store city's store directly; for a city
#      with several stores it links one and then "all N in <city>", the city page, which lists them all.
#      City pages also flag "Possible deal" prices, which store pages do not; those rows are kept too.
STORE_LINK = r'href="(/restaurants/us/[a-z]{2}/[^"]+/dunkin-\d+)"'
CITY_ROW = re.compile(
    r'<tr><td><a href="/restaurants/us/[a-z]{2}/[^/]+/dunkin-(?P<id>\d+)">[^<]*</a></td>'
    r'<td class="num">(?P<price>.*?)</td><td class="num">(?P<index>[^<]*)</td>')
CITY_ROWS = RAW / f"dunkin_city_page_rows_{RUN}.csv"
if not URLS.exists():
    brand = fetch(f"{BASE}/brands/dunkin")
    states = sorted(set(re.findall(r'href="(/brands/dunkin/[a-z-]+)"', brand)))
    urls, cities = set(), set()
    for st in states:
        page = fetch(BASE + st) or ""
        urls |= set(re.findall(STORE_LINK, page))
        cities |= set(re.findall(r'href="(/prices/[a-z-]+/[a-z0-9-]+)#dunkin"', page))
        time.sleep(PAUSE)
    print(len(urls), "stores linked from state pages;", len(cities), "city pages to read")
    with open(CITY_ROWS, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["store_id", "city_page", "price_usd", "possible_deal", "basket_index"])
        for i, c in enumerate(sorted(cities), 1):
            page = fetch(BASE + c) or ""
            urls |= set(re.findall(STORE_LINK, page))
            seen = set()
            for m in CITY_ROW.finditer(page):
                if m["id"] in seen:
                    continue
                seen.add(m["id"])
                p = re.search(r"\$(\d+\.\d{2})", m["price"])
                w.writerow([m["id"], BASE + c, p[1] if p else "",
                            "yes" if "badge--deal" in m["price"] else "no",
                            m["index"].strip() if m["index"].strip().isdigit() else ""])
            if i % 100 == 0:
                print(f"city pages {i}/{len(cities)}, {len(urls)} stores", flush=True)
            time.sleep(PAUSE)
    URLS.write_text("\n".join(BASE + u for u in sorted(urls)) + "\n")
urls = URLS.read_text().split()
print(len(urls), "store URLs")

# ---- Step 2: store pages
SFIELDS = ["store_id", "url", "street", "city", "state", "zip", "lat", "lon",
           "medium_original_blend_usd", "basket_usd", "basket_vs_typical_pct",
           "n_menu_items", "prices_as_of"]
MFIELDS = ["store_id", "section", "item", "price_usd"]
DESC = re.compile(
    r"Medium Original Blend costs \$(?P<mob>[\d.]+).*?costs \$(?P<basket>[\d.]+), "
    r"(?:(?P<pct>\d+)% (?P<dir>below|above)|(?P<same>the same as|in line with))", re.S)

done = set()
if STORES.exists():
    with open(STORES, encoding="utf-8") as f:
        done = {r["url"] for r in csv.DictReader(f)}
new = not STORES.exists()
with open(STORES, "a", newline="", encoding="utf-8") as sf, gzip.open(MENU, "at", newline="", encoding="utf-8") as mf:
    sw, mw = csv.DictWriter(sf, SFIELDS), csv.DictWriter(mf, MFIELDS)
    if new:
        sw.writeheader()
        mw.writeheader()
    todo = [u for u in urls if u not in done]
    for i, url in enumerate(todo, 1):
        page = fetch(url)
        time.sleep(PAUSE)
        if not page:
            print("missing", url)
            continue
        blocks = [json.loads(j) for j in re.findall(
            r'<script type="application/ld\+json">(.*?)</script>', page, flags=re.S)]
        rest = next((b for b in blocks if b.get("@type") == "FastFoodRestaurant"), None)
        meta = next((b for b in blocks if b.get("@type") == "Dataset"), {})
        if not rest:
            print("no data", url)
            continue
        sid = url.rsplit("-", 1)[1]
        a, g = rest.get("address", {}), rest.get("geo", {})
        items = [(sec["name"], it["name"], it.get("offers", {}).get("price", ""))
                 for sec in rest.get("hasMenu", {}).get("hasMenuSection", [])
                 for it in sec.get("hasMenuItem", [])]
        m = DESC.search(meta.get("description", ""))
        pct = ""
        if m and m["pct"]:
            pct = int(m["pct"]) * (-1 if m["dir"] == "below" else 1)
        elif m and m["same"]:
            pct = 0
        sw.writerow({
            "store_id": sid, "url": url, "street": a.get("streetAddress", ""),
            "city": a.get("addressLocality", ""), "state": a.get("addressRegion", ""),
            "zip": a.get("postalCode", ""), "lat": g.get("latitude", ""), "lon": g.get("longitude", ""),
            "medium_original_blend_usd": m["mob"] if m else "",
            "basket_usd": m["basket"] if m else "", "basket_vs_typical_pct": pct,
            "n_menu_items": len(items), "prices_as_of": meta.get("dateModified", ""),
        })
        mw.writerows({"store_id": sid, "section": sec, "item": it, "price_usd": p} for sec, it, p in items)
        if i % 200 == 0:
            sf.flush()
            mf.flush()
            print(f"{i}/{len(todo)}", flush=True)
print("done", STORES)
