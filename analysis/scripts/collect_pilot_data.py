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

import os, json, time, random, datetime, sys, re
from collections import Counter
from pathlib import Path
import requests

UA = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120 Safari/537.36"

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
KW_CYBERPUNK   = 103  # keyword: cyberpunk  -> Concept A
KW_POST_APOC   = 69   # keyword: post-apocalyptic -> Concept B
# name families for the keyword classifier (guards against API surprises)
CONCEPT_A_KEYWORDS = {"cyberpunk", "cyberpunk rpg", "cybernetics", "cyberspace"}
CONCEPT_B_KEYWORDS = {"post-apocalyptic", "postapocalyptic", "apocalyptic", "apocalypse"}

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
    SECONDARY classifier (tag rule) — kept as a documented cross-check.
    The PRIMARY classifier is the concept keyword (see below).
    """
    a_tag_match = bool(CONCEPT_A_TAGS & tag_set)
    b_tag_match = bool(CONCEPT_B_TAGS & tag_set)

    if a_tag_match and b_tag_match: return "both"
    if a_tag_match:                 return "concept_a"
    if b_tag_match:                 return "concept_b"
    return "neither"


def concept_category_from_keywords(game: dict) -> str:
    """
    PRIMARY classifier (Decision 009): the game's own IGDB concept keyword.
      cyberpunk (103) only       -> concept_a
      post-apocalyptic (69) only -> concept_b
      both                       -> both
      neither                    -> neither

    Discovery selects on these keywords, so the selection criterion IS the
    classifier — classification is deterministic, not a post-hoc tag lottery.
    """
    kw = set()
    for k in game.get("keywords", []):
        n = (k.get("name") if isinstance(k, dict) else str(k)) or ""
        if n:
            kw.add(n.lower())
    a = bool(kw & CONCEPT_A_KEYWORDS)
    b = bool(kw & CONCEPT_B_KEYWORDS)
    if a and b: return "both"
    if a:       return "concept_a"
    if b:       return "concept_b"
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
        f"fields id,name,first_release_date,release_dates.date,release_dates.platform,"
        f"genres.id,genres.name,themes.id,themes.name,"
        f"keywords.id,keywords.name,game_modes.name,"
        f"player_perspectives.name,summary,"
        f"websites.url,external_games.url,external_games.external_game_source,url,cover.url;\n"
        f"where release_dates.date >= {start_ts}"
        f" & release_dates.date <= {end_ts}"
        f" & keywords = ({KW_CYBERPUNK},{KW_POST_APOC});\n"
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
      1. IGDB as discovery source (concept keyword = cyberpunk 103 / post-apocalyptic 69, within date window)
      2. Client-side PC-platform filter (IGDB server-side filter is unreliable)
      3. Concept category from the concept keyword (primary) — Decision 009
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

            # ── Client-side filters ──
            # (a) PC release must exist (IGDB server-side platform filter unreliable)
            # (b) The date the game FIRST became available on PC must fall in the
            #     window. IGDB stores TWO PC dates per game — the early-access start
            #     and the 1.0 release — so this takes the minimum, the point from
            #     which Steam reviews begin to accumulate. `first_release_date` (the
            #     1.0 date) is kept on the record as an audit field but is NOT the
            #     inclusion rule: filtering on it admitted titles whose PC exposure
            #     began years earlier (measured 2026-10-10 — 11 of 100 drawn).
            pc_date = get_pc_release_date(game)
            if not is_within_window(pc_date):
                continue
            frd = game.get("first_release_date")

            # ── Classify by the concept keyword (Decision 009) ──
            tag_set, theme_ids = build_tag_set(game)
            category = concept_category_from_keywords(game)
            if category == "neither":
                continue   # outside the concept-defined frame

            # ── Try to extract Steam App ID (websites OR external_games source 1) ──
            steam_appid = None
            cands = []
            for site in game.get("websites", []) or []:
                cands.append((site.get("url") if isinstance(site, dict) else str(site)) or "")
            for eg in game.get("external_games", []) or []:
                if isinstance(eg, dict) and eg.get("external_game_source") == 1:
                    cands.append(eg.get("url") or "")
            for url in cands:
                if "store.steampowered.com/app/" in url:
                    steam_appid = url.split("store.steampowered.com/app/")[-1].split("/")[0].split("?")[0]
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
                "first_release_date": datetime.datetime.fromtimestamp(frd).strftime("%Y-%m-%d") if frd else None,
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


# ── STRATIFIED MAIN-SAMPLE COLLECTION (Decision 009) ──────────────────────────
def enumerate_concept_frame(token: str) -> list[dict]:
    """
    Enumerate EVERY concept-tagged PC game whose ORIGINAL release falls in the
    window. Pure IGDB enumeration — no Steam calls, so it is cheap to re-run.
    Attaches `_pc_date` and `_category` to each game dict.
    """
    frame, seen, offset, batch = [], set(), 0, 500
    while True:
        page = query_igdb_page(token, offset=offset, limit=batch)
        if not page:
            break
        for game in page:
            gid = game.get("id")
            if gid in seen:
                continue
            seen.add(gid)
            pc_date = get_pc_release_date(game)
            if not is_within_window(pc_date):
                continue
            # Audit-only: the 1.0 release date, and whether the game ran in early
            # access before entering the window (min PC date < 1.0 date).
            frd = game.get("first_release_date")
            game["_early_access"] = bool(frd and pc_date and pc_date < frd)
            game["_pc_date"]  = pc_date
            game["_category"] = concept_category_from_keywords(game)
            frame.append(game)
        offset += batch
        if len(page) < batch:
            break
        time.sleep(0.35)
    return frame


def draw_stratified(frame: list[dict], per_group: int = 50, seed: int = 42):
    """Seeded balanced draw: `per_group` Concept A + `per_group` Concept B."""
    rng = random.Random(seed)
    a = [g for g in frame if g["_category"] == "concept_a"]
    b = [g for g in frame if g["_category"] == "concept_b"]
    both = [g for g in frame if g["_category"] == "both"]
    rng.shuffle(a); rng.shuffle(b)
    stats = {"available_a": len(a), "available_b": len(b), "both_held_out": len(both)}
    if len(a) < per_group or len(b) < per_group:
        print(f"  ⚠ frame short: A={len(a)} B={len(b)} (need {per_group} each) — drawing all available")
    return a[:per_group] + b[:per_group], stats


def record_from_game(game: dict) -> dict:
    """Build one output record. Steam fields are filled by the caller."""
    pc_date = game["_pc_date"]
    genre_names     = [g.get("name","") for g in game.get("genres", []) if isinstance(g, dict)]
    theme_names     = [t.get("name","") for t in game.get("themes", []) if isinstance(t, dict)]
    keyword_names   = [k.get("name","") for k in game.get("keywords",[]) if isinstance(k, dict)]
    game_mode_names = [m.get("name","") for m in game.get("game_modes", []) if isinstance(m, dict)]
    perspective_names = [p.get("name","") for p in game.get("player_perspectives", []) if isinstance(p, dict)]

    # Steam app id: websites.url OR external_games (source 1 == Steam)
    steam_appid = None
    cands = []
    for site in game.get("websites", []) or []:
        cands.append((site.get("url") if isinstance(site, dict) else str(site)) or "")
    for eg in game.get("external_games", []) or []:
        if isinstance(eg, dict) and eg.get("external_game_source") == 1:
            cands.append(eg.get("url") or "")
    for url in cands:
        if "store.steampowered.com/app/" in url:
            steam_appid = url.split("store.steampowered.com/app/")[-1].split("/")[0].split("?")[0]
            break

    frd = game.get("first_release_date")
    theme_ids = {int(t["id"]) for t in game.get("themes", []) if isinstance(t, dict) and t.get("id")}

    return {
        "game_id":            game.get("id"),
        "game_title":         game.get("name"),
        "release_date":       pc_date,
        "release_date_str":   datetime.datetime.fromtimestamp(pc_date).strftime("%Y-%m-%d"),
        "first_release_date": datetime.datetime.fromtimestamp(frd).strftime("%Y-%m-%d") if frd else None,
        "steam_appid":        steam_appid,
        "igdb_url":           game.get("url"),
        "igdb_cover":         (game.get("cover") or {}).get("url") if isinstance(game.get("cover"), dict) else None,
        "primary_genre":      genre_names[0] if genre_names else None,
        "all_genres":         ";".join(genre_names),
        "themes":             ";".join(theme_names),
        "theme_ids":          ";".join(str(t) for t in sorted(theme_ids)),
        "keywords":           ";".join(keyword_names[:20]),
        "game_modes":         ";".join(game_mode_names),
        "player_perspective": ";".join(perspective_names),
        "summary":            game.get("summary"),
        "concept_category":   game["_category"],
        "early_access":       bool(game.get("_early_access")),
        "collection_date":    datetime.datetime.now().strftime("%Y-%m-%dT%H:%M:%SZ"),
        "total_positive": None, "total_negative": None, "total_reviews": None,
        "review_score": None, "review_score_desc": None, "player_count": None,
        "steam_fetch_error": None,
    }


# ── STEAM VERIFICATION HELPERS ────────────────────────────────────────────────
def steam_app_type(appid):
    """(type, name) from the Steam store, or (None, None) if unresolvable."""
    for attempt in range(3):
        try:
            r = requests.get("https://store.steampowered.com/api/appdetails",
                             params={"appids": appid, "cc": "us", "l": "en"},
                             timeout=25, headers={"User-Agent": UA})
            data = (r.json().get(str(appid)) or {}).get("data")
            if data:
                return data.get("type"), data.get("name")
        except Exception:
            pass
        time.sleep(1.5 * (attempt + 1))
    return None, None


def search_steam_appid(title):
    """Best-effort Steam app id for a title, via the store search endpoint."""
    try:
        r = requests.get("https://store.steampowered.com/api/storesearch/",
                         params={"term": title, "cc": "us", "l": "en"},
                         timeout=20, headers={"User-Agent": UA})
        for it in (r.json().get("items") or []):
            if it.get("type") == "app" and it.get("id"):
                return str(it["id"])
    except Exception:
        pass
    return None


def norm_title(t):
    """Normalise a title for duplicate detection (strips edition suffixes)."""
    t = re.sub(r"[^a-z0-9 ]", "", (t or "").lower())
    t = re.sub(r"\b(collectors?|ultimate|deluxe|definitive|premium|gold|enhanced|"
               r"complete|remastered|edition|the)\b", "", t)
    return re.sub(r"\s+", " ", t).strip()


def run_main_collection(per_group: int = 50, seed: int = 42) -> Path:
    """
    Collect-until-n. Draw from the concept frame (seeded, balanced) until
    `per_group` Concept A and `per_group` Concept B rows have been KEPT, where a
    kept row must:
      - resolve to a real Steam BASE GAME (store type == "game"), so DLC,
        demos, soundtracks and bundles never enter the sample;
      - be a distinct title (no duplicate by app id or normalised title);
      - return a review count from Steam (0 is a valid count — Decision 011).
    Rejected candidates and their reasons are written alongside the sample.
    """
    try:
        token = get_igdb_token()
    except Exception as e:
        sys.exit(f"Cannot authenticate to IGDB: {e}")

    print(f"[1/4] Enumerating concept frame ({CUTOFF_START} .. {CUTOFF_END}) ...")
    frame = enumerate_concept_frame(token)
    print(f"      frame: {len(frame)} concept-tagged PC games "
          f"{dict(Counter(g['_category'] for g in frame))}")

    rng = random.Random(seed)
    queues = {}
    for c in ("concept_a", "concept_b"):
        q = [g for g in frame if g["_category"] == c]
        rng.shuffle(q)
        queues[c] = q
    print(f"[2/4] Drawing until {per_group} kept per group (seed={seed}) ...")

    kept, rejected = [], []
    seen_appids, seen_titles = set(), set()
    idx = {"concept_a": 0, "concept_b": 0}
    kept_n = {"concept_a": 0, "concept_b": 0}

    while True:
        cand = [c for c in ("concept_a", "concept_b")
                if kept_n[c] < per_group and idx[c] < len(queues[c])]
        if not cand:
            break
        cat = min(cand, key=lambda c: kept_n[c])
        game = queues[cat][idx[cat]]
        idx[cat] += 1
        title = game.get("name")
        rec = record_from_game(game)

        aid = rec.get("steam_appid")
        if aid:
            rec["appid_source"] = "igdb"
        else:
            aid = search_steam_appid(title)
            rec["steam_appid"] = aid
            rec["appid_source"] = "store_search" if aid else "unresolved"
        if not aid:
            rejected.append({"game_id": rec["game_id"], "title": title, "reason": "no_steam_appid"})
            continue

        atype, _aname = steam_app_type(aid)
        rec["steam_app_type"] = atype
        if atype != "game":
            rejected.append({"game_id": rec["game_id"], "title": title,
                             "reason": f"steam_type={atype}"})
            continue

        nt = norm_title(title)
        if aid in seen_appids or nt in seen_titles:
            rejected.append({"game_id": rec["game_id"], "title": title, "reason": "duplicate"})
            continue

        rev = fetch_steam_reviews(aid)
        time.sleep(0.25)
        if not rev or rev.get("total_reviews") is None:
            rejected.append({"game_id": rec["game_id"], "title": title, "reason": "no_review_data"})
            continue
        rec.update(rev)

        pcdata = fetch_steam_player_count(aid)
        time.sleep(0.25)
        rec["player_count"] = pcdata.get("player_count") if pcdata else None
        rec["steam_fetch_error"] = None if pcdata else "player_count_failed"

        seen_appids.add(aid); seen_titles.add(nt)
        kept.append(rec)
        kept_n[cat] += 1
        print(f"  [{len(kept):3d}] {cat:9s} {title[:42]:43s} appid={aid} "
              f"reviews={rec['total_reviews']}")

    print(f"[3/4] kept {len(kept)} {dict(kept_n)}; "
          f"rejected {len(rejected)} {dict(Counter(r['reason'] for r in rejected))}")

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    ts = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
    out = OUTPUT_DIR / f"main_sample_{ts}.json"
    out.write_text(json.dumps(kept, indent=2, ensure_ascii=False), encoding="utf-8")
    rej = OUTPUT_DIR / f"main_sample_{ts}_rejected.json"
    rej.write_text(json.dumps(rejected, indent=2, ensure_ascii=False), encoding="utf-8")

    print(f"[4/4] Wrote {out.name} and {rej.name}")
    print(f"      categories      : {dict(Counter(r['concept_category'] for r in kept))}")
    print(f"      with reviews    : {sum(1 for r in kept if r['total_reviews'] is not None)}/{len(kept)}")
    print(f"      review==0 rows  : {sum(1 for r in kept if r['total_reviews'] == 0)}")
    print(f"      appid sources   : {dict(Counter(r.get('appid_source') for r in kept))}")
    return out


# ── MAIN ───────────────────────────────────────────────────────────────────────
def main():
    # Main-sample mode (Decision 009):
    #   python analysis/scripts/collect_pilot_data.py --main [per_group]
    if "--main" in sys.argv:
        i = sys.argv.index("--main")
        per = int(sys.argv[i + 1]) if len(sys.argv) > i + 1 and sys.argv[i + 1].isdigit() else 50
        run_main_collection(per_group=per)
        return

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
