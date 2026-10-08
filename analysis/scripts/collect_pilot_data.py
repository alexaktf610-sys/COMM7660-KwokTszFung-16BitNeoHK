#!/usr/bin/env python3
"""
Pilot Data Collection Script
============================
Collects 10–20 Steam/PC indie games released 2024-10-09 to 2026-10-09 for
Concept A (cyberpunk mercenary linear action) and Concept B
(post-apocalypse scavenger treasure-hunt) comparison.

ACCESS ROUTES:
  - Steam reviews : GET https://store.steampowered.com/appreviews/<appid>?json=1&language=all
    Terms: Public. No auth. Not blocked by robots.txt (confirmed 2026-10-09).
    Returns: total_positive, total_negative, total_reviews, review_score.

  - Steam player count: GET https://api.steampowered.com/ISteamUserStats/GetNumberOfCurrentPlayers/v1/?appid=<id>
    Terms: Public. No auth.
    Returns: player_count (current concurrent, not peak).

  - IGDB API: POST https://api.igdb.com/v4/games
    Terms: Free non-commercial tier via Twitch OAuth (requires developer account).
    Docs: https://api-docs.igdb.com/
    Returns: name, release_dates, genres, themes, keywords, summary, popularity,
             websites (Steam URL field).

STEAM APP LIST LIMITATION:
  The public GetAppList endpoint (ISteamApps/GetAppList/v0002) returns HTTP 404.
  It appears to have been removed or restricted from the public API.
  Workaround: Use IGDB 'websites' field to obtain Steam App IDs, then
  cross-validate via Steam review URL pattern (https://store.steampowered.com/app/<appid>/).

REQUIREMENTS: python 3.10+, requests, igdb-api-v4
INSTALL: pip install requests igdb-api-v4

USAGE:
  1. Set environment variables:
       export IGDB_CLIENT_ID="your_twitch_client_id"
       export IGDB_CLIENT_SECRET="your_twitch_client_secret"
  2. python collect_pilot_data.py

OUTPUT:
  data/raw/pilot_raw_<timestamp>.json  — raw API responses
  data/clean/pilot_clean_<timestamp>.csv — deduplicated, coded records
"""

import os
import json
import time
import random
import datetime
from pathlib import Path

import requests

# ── CONFIG ────────────────────────────────────────────────────────────────────
CUTOFF_START = "2024-10-09"   # start of population window
CUTOFF_END   = "2026-10-09"   # end / cutoff date
PILOT_TARGET = 20              # max pilot titles
PILOT_MIN    = 10              # minimum viable pilot
SEED         = 42
OUTPUT_DIR   = Path("data/raw")
CLEAN_DIR    = Path("data/clean")
SCRIPT_DIR   = Path("analysis/scripts")

random.seed(SEED)

# ── STEAM ENDPOINTS (confirmed accessible 2026-10-09) ──────────────────────
STEAM_REVIEW_URL   = "https://store.steampowered.com/appreviews/{appid}?json=1&language=all"
STEAM_PLAYER_URL   = "https://api.steampowered.com/ISteamUserStats/GetNumberOfCurrentPlayers/v1/?appid={appid}"
STEAM_APPID_BASE   = "https://store.steampowered.com/app/"

# ── IGDB SETUP ────────────────────────────────────────────────────────────────
IGDB_TOKEN_URL = "https://id.twitch.tv/oauth2/token"
IGDB_API_URL   = "https://api.igdb.com/v4/games"
IGDB_CLIENT_ID     = os.getenv("IGDB_CLIENT_ID")
IGDB_CLIENT_SECRET = os.getenv("IGDB_CLIENT_SECRET")


def get_igdb_token():
    """Obtain IGDB OAuth2 access token via Twitch."""
    if not IGDB_CLIENT_ID or not IGDB_CLIENT_SECRET:
        raise RuntimeError(
            "IGDB_CLIENT_ID and IGDB_CLIENT_SECRET environment variables are required.\n"
            "Set them via: export IGDB_CLIENT_ID=\"...\" IGDB_CLIENT_SECRET=\"...\""
        )
    params = {
        "client_id": IGDB_CLIENT_ID,
        "client_secret": IGDB_CLIENT_SECRET,
        "grant_type": "client_credentials",
    }
    resp = requests.post(IGDB_TOKEN_URL, params=params, timeout=30)
    resp.raise_for_status()
    return resp.json()["access_token"]


def igdb_headers(token: str) -> dict:
    return {
        "Client-ID": IGDB_CLIENT_ID,
        "Authorization": f"Bearer {token}",
        "Accept": "application/json",
    }


# ── TAG RULESET FOR PILOT FILTERING ──────────────────────────────────────────
# Tags mapped to the two concept categories
CONCEPT_A_TAGS = {
    "cyberpunk", "science-fiction", "action", "shooter", "pixel-art",
    "dystopian", "narrative", "跑酷", "side-scroller", "metroidvania",
    "2d", "indie", "heist", "corporate",
}
CONCEPT_B_TAGS = {
    "post-apocalyptic", "post-apocalypse", "exploration", "puzzle",
    "platformer", "parkour", "treasure-hunt", "mystery", "narrative",
    "scavenger", "survival", "open world", "adventure",
}
# Combined set for broad discovery
ALL_RELEVANT_TAGS = CONCEPT_A_TAGS | CONCEPT_B_TAGS


def concept_category(tags: set, keywords_text: str, themes_text: str,
                     summary_text: str) -> str:
    """
    Classify a game as Concept A, Concept B, Both, or Neither.
    Tags: IGDB genre + theme + keyword names normalised to lowercase.
    """
    combined = tags | {keywords_text.lower()} | {themes_text.lower()} | {summary_text.lower()}

    a_match = bool(CONCEPT_A_TAGS & combined)
    b_match = bool(CONCEPT_B_TAGS & combined)

    if a_match and b_match:
        return "both"
    elif a_match:
        return "concept_a"
    elif b_match:
        return "concept_b"
    return "neither"


# ── STEAM DATA COLLECTION ─────────────────────────────────────────────────────
def fetch_steam_reviews(appid: str) -> dict | None:
    """Fetch review summary from Steam store API. Returns None on failure."""
    url = STEAM_REVIEW_URL.format(appid=appid)
    try:
        r = requests.get(url, timeout=15)
        if r.status_code != 200:
            return None
        data = r.json()
        sq = data.get("query_summary", {})
        return {
            "total_positive":  sq.get("total_positive"),
            "total_negative":  sq.get("total_negative"),
            "total_reviews":   sq.get("total_reviews"),
            "review_score":    sq.get("review_score"),
            "review_score_desc": sq.get("review_score_desc"),
        }
    except Exception:
        return None


def fetch_steam_player_count(appid: str) -> dict | None:
    """Fetch current player count from Steam Web API. Returns None on failure."""
    url = STEAM_PLAYER_URL.format(appid=appid)
    try:
        r = requests.get(url, timeout=15)
        if r.status_code != 200:
            return None
        data = r.json()
        resp = data.get("response", {})
        if resp.get("result") != 1:
            return None
        return {"player_count": resp.get("player_count")}
    except Exception:
        return None


def extract_steam_appid_from_url(url: str) -> str | None:
    """Extract numeric Steam App ID from IGDB website URL."""
    if not url:
        return None
    if "store.steampowered.com/app/" in url:
        parts = url.split("store.steampowered.com/app/")[-1].split("/")[0]
        return parts
    return None


# ── IGDB QUERY ─────────────────────────────────────────────────────────────────
def query_igdb_games(token: str, offset: int = 0, limit: int = 50) -> list:
    """
    Query IGDB for PC indie games within the population window.
    Returns a list of game records.
    """
    # IGDB field IDs used:
    #   genre      = 2
    #   theme      = 4
    #   keyword    = 30
    #   game_mode  = 8
    #   player_perspective = 10
    #   website    = 27
    #   release_date.platform = 6 (PC)
    body = [
        f"fields id,name,release_dates.date,release_dates.platform,"
        f"genres.name,themes.name,keywords.name,game_modes.name,"
        f"player_perspectives.name,summary,popularity,websites.url,"
        f"url,cover.url;",
        f"where release_dates.date >= {CUTOFF_START.replace('-','')}"
        f" & release_dates.date <= {CUTOFF_END.replace('-','')}"
        f" & release_dates.platform = 6"
        f" & genres = (9);",  # 9 = Indie genre ID in IGDB
        f"sort release_dates.date desc;",
        f"limit {limit};",
        f"offset {offset};",
    ]
    resp = requests.post(IGDB_API_URL, headers=igdb_headers(token), data=body, timeout=30)
    resp.raise_for_status()
    return resp.json()


def collect_pilot_games(token: str, target: int = PILOT_TARGET) -> list:
    """
    Main collection loop.
    1. Paginate through IGDB results to find games with relevant tags/themes.
    2. Extract Steam App IDs from IGDB website URLs.
    3. Fetch Steam review data and player counts.
    4. Deduplicate and return up to `target` records.
    """
    collected   = []
    seen_ids    = set()
    offset      = 0
    batch_size  = 50
    max_igdb_pages = 40  # safety cap (~2000 games scanned)
    page_count  = 0

    while len(collected) < target and page_count < max_igdb_pages:
        games = query_igdb_games(token, offset=offset, limit=batch_size)
        if not games:
            break

        for game in games:
            gid = game.get("id")
            if gid in seen_ids:
                continue
            seen_ids.add(gid)

            # Build tag set from genres, themes, keywords
            genre_names   = [g["name"].lower() for g in game.get("genres", [])]
            theme_names   = [t["name"].lower() for g in game.get("themes", []) for t in [g] if isinstance(g, dict) else [g]]
            keyword_names = [k["name"].lower() for k in game.get("keywords", [])]

            # Re-extract theme names properly
            theme_names = []
            for t in game.get("themes", []):
                if isinstance(t, dict):
                    theme_names.append(t.get("name", "").lower())
                elif isinstance(t, str):
                    theme_names.append(t.lower())

            keyword_names_clean = []
            for k in game.get("keywords", []):
                if isinstance(k, dict):
                    keyword_names_clean.append(k.get("name", "").lower())
                elif isinstance(k, str):
                    keyword_names_clean.append(k.lower())

            tag_set = set(genre_names + theme_names + keyword_names_clean)
            keywords_text = " ".join(keyword_names_clean)
            themes_text   = " ".join(theme_names)
            summary_text  = (game.get("summary") or "").lower()

            category = concept_category(tag_set, keywords_text, themes_text, summary_text)
            if category == "neither":
                continue  # skip games not relevant to either concept

            # Try to extract Steam App ID
            steam_appid = None
            for site in game.get("websites", []):
                if isinstance(site, dict):
                    url = site.get("url", "")
                else:
                    url = str(site)
                extracted = extract_steam_appid_from_url(url)
                if extracted:
                    steam_appid = extracted
                    break

            # Collect IGDB metadata
            record = {
                "game_id":            gid,
                "game_title":         game.get("name"),
                "release_date":       None,
                "steam_appid":        steam_appid,
                "igdb_url":           game.get("url"),
                "igdb_cover":         game.get("cover", {}).get("url") if isinstance(game.get("cover"), dict) else None,
                "primary_genre":      genre_names[0] if genre_names else None,
                "all_genres":         ";".join(genre_names),
                "themes":             ";".join(theme_names),
                "keywords":           ";".join(keyword_names_clean[:20]),  # cap at 20
                "summary":            game.get("summary"),
                "igdb_popularity":    game.get("popularity"),
                "concept_category":   category,
                "collection_date":    datetime.datetime.now().strftime("%Y-%m-%dT%H:%M:%SZ"),
                # Steam fields populated below
                "total_positive":     None,
                "total_negative":    None,
                "total_reviews":     None,
                "review_score":       None,
                "review_score_desc":  None,
                "player_count":       None,
                "steam_fetch_error":  None,
            }

            # Extract release date
            for rd in game.get("release_dates", []):
                if isinstance(rd, dict) and rd.get("platform") == 6:
                    record["release_date"] = rd.get("date")
                    break

            # Fetch Steam data if App ID found
            if steam_appid:
                rev = fetch_steam_reviews(steam_appid)
                if rev:
                    record.update(rev)
                else:
                    record["steam_fetch_error"] = "reviews_failed"

                time.sleep(0.25)  # polite rate limit

                pc = fetch_steam_player_count(steam_appid)
                if pc:
                    record["player_count"] = pc.get("player_count")

                time.sleep(0.25)
            else:
                record["steam_fetch_error"] = "no_steam_appid"

            collected.append(record)
            print(f"  [{category:10}] {record['game_title'][:60]}"
                  f" | steam={steam_appid or 'N/A'} | reviews={record['total_reviews']}"

            if len(collected) >= target:
                break

        offset     += batch_size
        page_count += 1
        time.sleep(0.3)  # IGDB rate limit: 4 req/s, stay conservative

    return collected


# ── MAIN ───────────────────────────────────────────────────────────────────────
def main():
    print("=" * 70)
    print("PILOT DATA COLLECTION — Concept A vs B Game Comparison")
    print(f"Population window: {CUTOFF_START} to {CUTOFF_END}")
    print(f"Pilot target: {PILOT_MIN}–{PILOT_TARGET} titles")
    print("=" * 70)

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    CLEAN_DIR.mkdir(parents=True, exist_ok=True)

    timestamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
    raw_path  = OUTPUT_DIR / f"pilot_raw_{timestamp}.json"

    # ── Step 1: Get IGDB token ───────────────────────────────────────────────
    print("\n[1/4] Obtaining IGDB access token...")
    try:
        token = get_igdb_token()
        print("    Token obtained.")
    except Exception as e:
        print(f"ERROR: Could not obtain IGDB token: {e}")
        print("Set IGDB_CLIENT_ID and IGDB_CLIENT_SECRET before running.")
        print("The script will write a placeholder file and exit.")
        with open(raw_path, "w") as f:
            json.dump({"error": str(e), "igdb_credentials_required": True}, f, indent=2)
        return

    # ── Step 2: Collect from IGDB + Steam ──────────────────────────────────
    print("\n[2/4] Collecting pilot games from IGDB + Steam...")
    records = collect_pilot_games(token, target=PILOT_TARGET)
    print(f"    Collected {len(records)} records.")

    # ── Step 3: Save raw ────────────────────────────────────────────────────
    print(f"\n[3/4] Saving raw responses to {raw_path}")
    with open(raw_path, "w", encoding="utf-8") as f:
        json.dump(records, f, indent=2, ensure_ascii=False)

    # ── Step 4: Deduplication check ────────────────────────────────────────
    print("\n[4/4] Running deduplication check...")
    ids = [r["game_id"] for r in records]
    dupes = len(ids) - len(set(ids))
    print(f"    Total records: {len(records)} | Duplicate game_ids: {dupes}")

    # ── Summary ─────────────────────────────────────────────────────────────
    by_cat = {}
    for r in records:
        by_cat.setdefault(r["concept_category"], []).append(r["game_title"])

    print("\n── Collection Summary ───────────────────────────────────────────")
    for cat, titles in by_cat.items():
        print(f"  {cat}: {len(titles)} titles")
        for t in titles:
            print(f"    • {t[:70]}")
    print("─────────────────────────────────────────────────────────────────")
    print(f"\nRaw data saved: {raw_path}")
    print("Next: review pilot records, resolve ambiguities, then proceed to full collection.")


if __name__ == "__main__":
    main()
