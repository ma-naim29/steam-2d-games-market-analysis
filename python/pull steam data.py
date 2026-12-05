import requests
import pandas as pd
import time
import csv
import os
import random

# -- CONFIG --
INPUT_FILE = "appid.csv"                   #filtered CSV
OUTPUT_FILE = "steam_games_full.csv"
APPID_COLUMN = "app_id"                    # change if your column name differs
DELAY_BASE = 2.0                           # base wait
DELAY_JITTER = 2.0                         # adds 0–2s randomly → actual 2–4s
BATCH_SAVE_EVERY = 50                      # flush to disk every N games

# -- LOAD APP IDS --
df = pd.read_csv(INPUT_FILE)
APP_IDS = df[APPID_COLUMN].tolist()
print(f"Total App IDs: {len(APP_IDS)}")

# -- FETCH FUNCTION --
def fetch_game(appid, retries=3):
    url = f"https://store.steampowered.com/api/appdetails?appids={appid}"
    for attempt in range(retries):
        try:
            r = requests.get(url, timeout=15)

            if r.status_code == 429:
                print(f"  [{appid}] Rate limited. Sleeping 90s...")
                time.sleep(90)
                continue

            data = r.json()
            if not data or not data.get(str(appid), {}).get("success"):
                return None

            d = data[str(appid)]["data"]
            return {
                "appid": appid,
                "name": d.get("name"),
                "release_date": d.get("release_date", {}).get("date"),
                "coming_soon": d.get("release_date", {}).get("coming_soon"),
                "price": d.get("price_overview", {}).get("final_formatted", "Free"),
                "is_free": d.get("is_free"),
                "genres": ", ".join([g["description"] for g in d.get("genres", [])]),
                "categories": ", ".join([c["description"] for c in d.get("categories", [])]),
                "developers": ", ".join(d.get("developers", [])),
                "publishers": ", ".join(d.get("publishers", [])),
                "metacritic": d.get("metacritic", {}).get("score"),
                "recommendations": d.get("recommendations", {}).get("total"),
                "achievements": d.get("achievements", {}).get("total"),
                "dlc_count": len(d.get("dlc", [])),
                "required_age": d.get("required_age"),
                "supported_languages": d.get("supported_languages"),
                "detailed_description_length": len(d.get("detailed_description", "")),
                "short_description": d.get("short_description"),
                "windows": d.get("platforms", {}).get("windows"),
                "mac": d.get("platforms", {}).get("mac"),
                "linux": d.get("platforms", {}).get("linux"),
            }
        except Exception as e:
            print(f"  [{appid}] Attempt {attempt+1} failed: {e}")
            time.sleep(5)
    return None

# -- RESUME SUPPORT --
done_ids = set()
if os.path.exists(OUTPUT_FILE):
    existing = pd.read_csv(OUTPUT_FILE)
    done_ids = set(existing["appid"].tolist())
    print(f"Resuming — {len(done_ids)} already fetched")
    APP_IDS = [a for a in APP_IDS if a not in done_ids]
    print(f"Remaining: {len(APP_IDS)}")

# -- MAIN LOOP --
FIELDNAMES = [
    "appid", "name", "release_date", "coming_soon",
    "price", "is_free",
    "genres", "categories", "developers", "publishers",
    "metacritic", "recommendations", "achievements", "dlc_count",
    "required_age", "supported_languages",
    "detailed_description_length", "short_description",
    "windows", "mac", "linux"
]

file_exists = os.path.exists(OUTPUT_FILE)
f = open(OUTPUT_FILE, "a", newline="", encoding="utf-8")
writer = csv.DictWriter(f, fieldnames=FIELDNAMES)
if not file_exists:
    writer.writeheader()

success, failed = 0, 0
start_time = time.time()

for i, appid in enumerate(APP_IDS, 1):
    print(f"[{i}/{len(APP_IDS)}] {appid}")
    row = fetch_game(appid)
    if row:
        writer.writerow(row)
        success += 1
    else:
        failed += 1

    if i % BATCH_SAVE_EVERY == 0:
        f.flush()
        os.fsync(f.fileno())
        elapsed = (time.time() - start_time) / 60
        print(f"  Ok Saved. Success: {success} | Failed: {failed} | {elapsed:.1f} min elapsed")

    time.sleep(DELAY_BASE + random.uniform(0, DELAY_JITTER))

f.close()
print(f"\nDONE. Success: {success} | Failed: {failed} | File: {OUTPUT_FILE}")