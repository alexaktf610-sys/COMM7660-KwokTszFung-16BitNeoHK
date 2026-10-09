#!/usr/bin/env python3
"""
Pilot Data Collection Script — v2
================================
Collects 10–20 Steam/PC indie games released 2024-10-09 to 2026-10-09 for
Concept A (cyberpunk mercenary linear action) and Concept B
(post-apocalypse scavenger treasure-hunt) comparison.

CHANGES FROM v1:
  - Fixed: Genre ID 32 = Indie (v1 incorrectly used 9 = Puzzle)
  - Fixed: PC-platform filter applied client-side (IGDB server-side filter is unreliable)
  - Fixed: Removed igdb_popularity (not a valid IGDB v4 field)
  - Expanded: Concept A keywords (was returning 0 games)
  - New: world_setting derived from IGDB theme IDs as primary classifier

ACCESS ROUTES:
  - Steam reviews : GET https://store.steampowered.com/appreviews/<appid>?json=1&language=all
  - Steam player count: GET https://api.steampowered.com/ISteamUserStats/GetNumberOfCurrentPlayers/v1/?appid=<id>
  - IGDB API: POST https://api.igdb.com/v4/games (OAuth2 via Twitch, free non-commercial tier)

REQUIREMENTS: python 3.10+, requests
USAGE:
  export IGDB_CLIENT_ID="..." IGDB_CLIENT_SECRET="..."
  python3 analysis/scripts/collect_pilot_data.py
"""

import os, json, time, random, datetime, sys
from pathlib import Path
import requests

# ── CONFIG ────────────────────────────────────────────────────────────────────
CUTOFF_START    = "2024-10-09"
CUTOFF_END      = "2026-10-09"
PILOT_TARGET    = 20
PILOT_MIN       = 10
SEED            = 42
OUTPUT_DIR      = Path("data/raw")
CLEAN_DIR       = Path("data/clean")
IGDB_GENRE_INDY = 32   # IGDB genre ID for "Indie" (confirmed 2026-10-09)
IGDB_PLATFORM_PC = 6   # IGDB platform ID for "PC"
SEEN_WINDOW_DAYS = 30  # Flag games released within this many days of collection as potentially incomplete

random.seed(SEED)

# ── IGDB KEYWORD IDs (verified via the /keywords endpoint 2026-10-09) ─────────
# NOTE: cyberpunk / post-apocalyptic are KEYWORDS, not themes. IGDB has no such
# theme; theme IDs 39/40 are Warfare/Party. The earlier theme-based mapping was
# wrong and is removed.
KW_CYBERPUNK   = 103  # keyword: cyberpunk
KW_POST_APOC   = 69   # keyword: post-apocalyptic

# ── TAG RULESETS ──────────────────────────────────────────────────────────────
# Expanded Concept A tags — cyberpunk mercenary / corporate heist / augmentation
CONCEPT_A_TAGS = {
    "cyberpunk", "cyberpunk 2077", "neon", "neon city", "corporate espionage",
    "heist", "corporate", "augmentation", "body horror", "transformation",
    "mercenary", "dystopian", "science-fiction", "futuristic city",
    "corporate war", "uplink", "netrunner", "blade runner",
    "science fiction", "sci-fi", "action", "shooter", "fps", "top-down shooter",
    "pixel art", "pixel-art", "2d action", "side-scroller", "跑酷",
}
# Concept B tags — post-apocalypse scavenger / treasure hunt / mystery
CONCEPT_B_TAGS = {
    "post-apocalyptic", "postapocalyptic", "post-apocalypse", "post apocalypse",
    "post-apoc", "废墟", "scavenger", "survival", "survival horror",
    "treasure hunt", "treasure-hunt", "artifact", "relic", "bloodline",
    "mystery", "exploration", "open world", "open-world",
    "puzzle", "platformer", "parkour", "traversal", "adventure",
    "historical", "archaeology", "archaeological", "secrets", "easter egg",
    "city ruins", "ruins", "dystopian",
}

def has_theme_id(game: dict, theme_id: int) -> bool:
    """Return True if game has the given IGDB theme ID."""
    for t in game.get("themes", []):
        if isinstance(t, dict) and t.get("id") == theme_id:
            return True
    return False

def get_pc_release_date(game: dict) -> int | None:
    """Return Unix timestamp of earliest PC release, or None."""
    pc_dates = []
    for rd in game.get("release_dates", []):
        if isinstance(rd, dict) and rd.get("platform") == IGDB_PLATFORM_PC:
            d = rd.get("date")
            if d:
                pc_dates.append(d)
    return min(pc_dates) if pc_dates else None

def is_within_window(ts: int | None) -> bool:
    """Return True if Unix timestamp is within the population window."""
    if ts is None:
        return False
    start_ts = int(datetime.datetime.fromisoformat(CUTOFF_START).timestamp())
    end_ts   = int(datetime.datetime.fromisoformat(CUTOFF_END  ).timestamp())
    return start_ts <= ts <= end_ts

def concept_category_from_tags(tag_set: set, theme_ids: set | None = None) -> str:
    """
    Classify game as concept_a, concept_b, both, or neither.
    PURE TAG RULE (Decision 005) — the tag set already contains genre, theme,
    and keyword NAMES, so cyberpunk/post-apocalyptic keywords are matched directly.
    `theme_ids` is accepted for signature compatibility but no longer used.
    """
    a_tag_match = bool(CONCEPT_A_TAGS & tag_set)
    b_tag_match = bool(CONCEPT_B_TAGS & tag_set)

    if a_tag_match and b_tag_match: return "both"
    if a_tag_match:                 return "concept_a"
    if b_tag_match:                 return "concept_b"
    return "neither"

def build_tag_set(game: dict) -> tuple[set, set]:
    """
    Build: (keyword tag set, theme ID set) from IGDB game record.
    Returns (lowercase keyword tags, theme ID integers).
    """
    kw_tags = set()
    for k in game.get("keywords", []):
        name = (k.get("name") if isinstance(k, dict) else str(k)).lower()
        kw_tags.add(name)

    # Also add genres, themes, and summary words to tag set for broader matching
    for g in game.get("genres", []):
        name = (g.get("name") if isinstance(g, dict) else str(g)).lower()
        kw_tags.add(name)
    for t in game.get("themes", []):
        name = (t.get("name") if isinstance(t, dict) else str(t)).lower()
        kw_tags.add(name)

    summary = (game.get("summary") or "").lower()
    for word in summary.split():
        if len(word) > 3:
            kw_tags.add(word)

    theme_ids = set()
    for t in game.get("themes", []):
        if isinstance(t, dict):
            tid = t.get("id")
            if tid:
                theme_ids.add(tid)
        elif isinstance(t, int):
            theme_ids.add(t)

    return kw_tags, theme_ids


# ── STEAM ENDPOINTS (confirmed accessible 2026-10-09) ──────────────────────
STEAM_REVIEW_URL = "https://store.steampowered.com/appreviews/{appid}?json=1&language=all"
STEAM_PLAYER_URL = "https://api.steampowered.com/ISteamUserStats/GetNumberOfCurrentPlayers/v1/?appid={appid}"


# ── IGDB SETUP ────────────────────────────────────────────────────────────────
IGDB_TOKEN_URL = "https://id.twitch.tv/oauth2/token"
IGDB_API_URL   = "https://api.igdb.com/v4/games"
IGDB_CLIENT_ID     = os.getenv("IGDB_CLIENT_ID")
IGDB_CLIENT_SECRET = os.getenv("IGDB_CLIENT_SECRET")

def get_igdb_token():
    if not IGDB_CLIENT_ID or not IGDB_CLIENT_SECRET:
        raise RuntimeError(
            "Set IGDB_CLIENT_ID and IGDB_CLIENT_SECRET environment variables.\n"
            "  export IGDB_CLIENT_ID=\"...\" IGDB_CLIENT_SECRET=\"...\""
        )
    resp = requests.post(IGDB_TOKEN_URL, params={
        "client_id": IGDB_CLIENT_ID,
        "client_secret": IGDB_CLIENT_SECRET,
        "grant_type": "client_credentials",
    }, timeout=30)
    resp.raise_for_status()
    return resp.json()["access_token"]

def igdb_headers(token: str) -> dict:
    return {
        "Client-ID": IGDB_CLIENT_ID,
        "Authorization": f"Bearer {token}",
        "Content-Type": "text/plain",
    }


# ── IGDB QUERY ────────────────────────────────────────────────────────────────
def query_igdb_page(token: str, offset: int, limit: int = 50) -> list:
    """Query one page of IGDB Indie games within the date window."""
    start_ts = int(datetime.datetime.fromisoformat(CUTOFF_START).timestamp())
    end_ts   = int(datetime.datetime.fromisoformat(CUTOFF_END  ).timestamp())

    body = (
        f"fields id,name,release_dates.date,release_dates.platform,"
        f"genres.id,genres.name,themes.id,themes.name,"
        f"keywords.id,keywords.name,game_modes.name,"
        f"player_perspectives.name,summary,"
        f"websites.url,url,cover.url;\n"
        f"where release_dates.date >= {start_ts}"
        f" & release_dates.date <= {end_ts}"
        f" & genres = ({IGDB_GENRE_INDY});\n"
        f"sort release_dates.date desc;\n"
        f"limit {limit};\n"
        f"offset {offset};\n"
    )
    resp = requests.post(IGDB_API_URL, headers=igdb_headers(token), data=body, timeout=30)
    resp.raise_for_status()
    return resp.json()


def collect_pilot_games(token: str, target: int = PILOT_TARGET) -> list:
    """
    Collect up to `target` games using:
      1. IGDB as discovery source (genre=Indie, within date window)
      2. Client-side PC-platform filter (IGDB server-side filter is unreliable)
      3. Concept-category classification via theme IDs + tag matching
      4. Steam review + player count fetching
    """
    collected  = []
    seen_ids   = set()
    offset     = 0
    batch_size = 50
    max_pages  = 40   # safety cap (~2000 games)
    page_count = 0

    while len(collected) < target and page_count < max_pages:
        games = query_igdb_page(token, offset=offset, limit=batch_size)
        if not games:
            break

        for game in games:
            gid = game.get("id")
            if gid in seen_ids:
                continue
            seen_ids.add(gid)

            # ── Client-side PC-platform + window filter ──
            pc_date = get_pc_release_date(game)
            if not is_within_window(pc_date):
                continue  # not PC, or not within window

            # ── Build tag set and classify ──
            tag_set, theme_ids = build_tag_set(game)
            category = concept_category_from_tags(tag_set, theme_ids)

            # ── Try to extract Steam App ID from IGDB websites ──
            steam_appid = None
            for site in game.get("websites", []):
                url = (site.get("url") if isinstance(site, dict) else str(site)) or ""
                if "store.steampowered.com/app/" in url:
                    steam_appid = url.split("store.steampowered.com/app/")[-1].split("/")[0]
                    break

            # ── Build record ──
            genre_names  = [g.get("name","") for g in game.get("genres", []) if isinstance(g, dict)]
            theme_names  = [t.get("name","") for t in game.get("themes", []) if isinstance(t, dict)]
            keyword_names= [k.get("name","") for k in game.get("keywords",[]) if isinstance(k, dict)]
            game_mode_names    = [m.get("name","") for m in game.get("game_modes", []) if isinstance(m, dict)]
            perspective_names  = [p.get("name","") for p in game.get("player_perspectives", []) if isinstance(p, dict)]

            record = {
                "game_id":           gid,
                "game_title":        game.get("name"),
                "release_date":      pc_date,
                "release_date_str":  datetime.datetime.fromtimestamp(pc_date).strftime("%Y-%m-%d") if pc_date else None,
                "steam_appid":       steam_appid,
                "igdb_url":          game.get("url"),
                "igdb_cover":        (game.get("cover") or {}).get("url") if isinstance(game.get("cover"), dict) else None,
                "primary_genre":     genre_names[0] if genre_names else None,
                "all_genres":        ";".join(genre_names),
                "themes":            ";".join(theme_names),
                "theme_ids":         ";".join(str(t) for t in sorted(theme_ids)),
                "keywords":          ";".join(keyword_names[:20]),
                "game_modes":        ";".join(game_mode_names),
                "player_perspective": ";".join(perspective_names),
                "summary":           game.get("summary"),
                "concept_category":  category,
                "collection_date":   datetime.datetime.now().strftime("%Y-%m-%dT%H:%M:%SZ"),
                # Steam fields (populated below)
                "total_positive":    None,
                "total_negative":    None,
                "total_reviews":     None,
                "review_score":      None,
                "review_score_desc": None,
                "player_count":      None,
                "steam_fetch_error": None,
            }

            # ── Fetch Steam data ──
            if steam_appid:
                rev = fetch_steam_reviews(steam_appid)
                if rev:
                    record.update(rev)
                else:
                    record["steam_fetch_error"] = "reviews_failed"
                time.sleep(0.25)

                pc = fetch_steam_player_count(steam_appid)
                if pc:
                    record["player_count"] = pc.get("player_count")
                time.sleep(0.25)
            else:
                record["steam_fetch_error"] = (record["steam_fetch_error"] or "no_steam_appid")

            collected.append(record)
            bar = {"concept_a":"A","concept_b":"B","both":"AB","neither":"--"}[category]
            rv   = record["total_reviews"]
            print(f"  [{bar}] {record['game_title'][:55]:<55} | {record['release_date_str']} | reviews={str(rv) or 'N/A'}")

            if len(collected) >= target:
                break

        offset     += batch_size
        page_count += 1
        time.sleep(0.35)   # IGDB rate limit: 4 req/s

    return collected


def fetch_steam_reviews(appid: str) -> dict | None:
    url = STEAM_REVIEW_URL.format(appid=appid)
    try:
        r = requests.get(url, timeout=15)
        if r.status_code != 200:
            return None
        sq = r.json().get("query_summary", {})
        return {
            "total_positive":     sq.get("total_positive"),
            "total_negative":     sq.get("total_negative"),
            "total_reviews":      sq.get("total_reviews"),
            "review_score":       sq.get("review_score"),
            "review_score_desc":  sq.get("review_score_desc"),
        }
    except Exception:
        return None

def fetch_steam_player_count(appid: str) -> dict | None:
    url = STEAM_PLAYER_URL.format(appid=appid)
    try:
        r = requests.get(url, timeout=15)
        if r.status_code != 200:
            return None
        resp = r.json().get("response", {})
        if resp.get("result") != 1:
            return None
        return {"player_count": resp.get("player_count")}
    except Exception:
        return None


# ── MAIN ───────────────────────────────────────────────────────────────────────
def main():
    print("=" * 70)
    print("PILOT DATA COLLECTION v2 — Concept A vs B")
    print(f"Population: {CUTOFF_START} to {CUTOFF_END}")
    print(f"Genre filter: Indie (ID 32)")
    print(f"Platform filter: PC (ID 6) — applied client-side")
    print(f"Target: {PILOT_MIN}–{PILOT_TARGET} titles")
    print("=" * 70)

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    CLEAN_DIR.mkdir(parents=True, exist_ok=True)

    # ── Auth ──
    print("\n[1/4] Obtaining IGDB token... ", end="", flush=True)
    try:
        token = get_igdb_token()
        print("OK")
    except Exception as e:
        print(f"FAILED: {e}")
        sys.exit(1)

    # ── Collect ──
    print("\n[2/4] Collecting from IGDB + Steam...")
    records = collect_pilot_games(token, target=PILOT_TARGET)
    print(f"\n    Collected {len(records)} records.")

    # ── Save ──
    timestamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
    raw_path  = OUTPUT_DIR / f"pilot_raw_v2_{timestamp}.json"
    print(f"\n[3/4] Saving to {raw_path}")
    with open(raw_path, "w", encoding="utf-8") as f:
        json.dump(records, f, indent=2, ensure_ascii=False)

    # ── Dedupe check ──
    print("\n[4/4] Deduplication check...")
    ids   = [r["game_id"] for r in records]
    dupes = len(ids) - len(set(ids))
    print(f"    Total: {len(records)} | Duplicate IDs: {dupes}")

    # ── Summary ──
    by_cat = {}
    for r in records:
        by_cat.setdefault(r["concept_category"], []).append(r["game_title"])

    print("\n── Category Summary ──────────────────────────────────────────────")
    for cat in ["concept_a", "concept_b", "both", "neither"]:
        titles = by_cat.get(cat, [])
        bar    = {"concept_a":"A","concept_b":"B","both":"AB","neither":"--"}[cat]
        print(f"  [{bar}] {cat:<12}: {len(titles)} titles")
        for t in titles:
            print(f"           • {t[:65]}")
    print("───────────────────────────────────────────────────────────────────")

    # ── Data quality ──
    no_steam  = sum(1 for r in records if not r["steam_appid"])
    no_reviews= sum(1 for r in records if not r["total_reviews"])
    zero_rev  = sum(1 for r in records if r["total_reviews"] == 0)
    print(f"\n  No Steam AppID:     {no_steam}")
    print(f"  No reviews:         {no_reviews}")
    print(f"  Zero reviews (new): {zero_rev}")
    print(f"\n  Raw data: {raw_path}")
    print("\n  Next: review records, resolve ambiguities, update pilot-review.md")


if __name__ == "__main__":
    main()
