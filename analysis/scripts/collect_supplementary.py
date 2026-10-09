#!/usr/bin/env python3
"""
collect_supplementary.py — COMM7660 Phase 1
===========================================
Collect the SUPPLEMENTARY sample (Decision-log Entry 008):
16 titles spanning 1990-2026 across indie / AA / AAA tiers.

Key differences from collect_pilot_data.py (which stays frozen for the main sample):
  - population window 1990-01-01 .. 2026-10-09  (36 years, historical context)
  - NO Indie genre filter (deliberately includes AA and AAA)
  - records a production_tier variable (indie / aa / aaa)
  - the result is a SEPARATE artefact: data/raw/supplementary_raw_<ts>.json
    It is NOT merged into the main pilot / analysis sample.

Discovery uses IGDB theme IDs 39 (Cyberpunk) and 40 (Post-Apocalyptic) — the exact
world settings behind Concept A and Concept B — so the supplementary titles stay
concept-relevant across eras. A genre-based fallback runs if themes return too few.

Requires: IGDB_CLIENT_ID, IGDB_CLIENT_SECRET environment variables (free Twitch app).

Run:  python analysis/scripts/collect_supplementary.py
"""

from __future__ import annotations
import datetime as dt
import json
import os
import re
import sys
import time
from pathlib import Path

import requests

# ── CONFIG ────────────────────────────────────────────────────────────────────
WINDOW_START = "1990-01-01"
WINDOW_END   = "2026-10-09"
TARGET       = 16          # Decision 008
POOL_TARGET  = 60          # collect a pool, then select 16 balancing tier + era
OUTPUT_DIR   = Path("data/raw")
STEAM_SLEEP  = 0.25

# Tier quotas for the 16-title selection (sums to TARGET)
TIER_QUOTA = {"indie": 6, "aa": 5, "aaa": 5}

IGDB_TOKEN_URL   = "https://id.twitch.tv/oauth2/token"
IGDB_API_URL     = "https://api.igdb.com/v4/games"
IGDB_PLATFORM_PC = 6
IGDB_GENRE_INDIE = 32
# Cyberpunk / post-apocalyptic are IGDB KEYWORDS, not themes (verified 2026-10-09).
# IGDB theme IDs 39/40 are Warfare/Party.
KW_CYBERPUNK = 103   # keyword: cyberpunk
KW_POST_APOC = 69    # keyword: post-apocalyptic
WORLD_CYBERPUNK_KW = {"cyberpunk", "cyberpunk rpg", "cybernetics", "cyberspace", "digital dystopia"}
WORLD_POSTAPO_KW   = {"post-apocalyptic", "postapocalyptic", "apocalyptic", "apocalypse", "zombie apocalypse"}

IGDB_CLIENT_ID     = os.getenv("IGDB_CLIENT_ID")
IGDB_CLIENT_SECRET = os.getenv("IGDB_CLIENT_SECRET")

# ── TAG RULESETS (must match data/codebook.md) ────────────────────────────────
CONCEPT_A_TAGS = {
    "cyberpunk", "cyberpunk 2077", "neon", "neon city", "corporate espionage",
    "heist", "corporate", "augmentation", "body horror", "transformation",
    "mercenary", "dystopian", "science-fiction", "futuristic city",
    "corporate war", "uplink", "netrunner", "blade runner",
    "science fiction", "sci-fi", "action", "shooter", "fps", "top-down shooter",
    "pixel art", "pixel-art", "2d action", "side-scroller", "跑酷",
}
CONCEPT_B_TAGS = {
    "post-apocalyptic", "postapocalyptic", "post-apocalypse", "post apocalypse",
    "post-apoc", "废墟", "scavenger", "survival", "survival horror",
    "treasure hunt", "treasure-hunt", "artifact", "relic", "bloodline",
    "mystery", "exploration", "open world", "open-world",
    "puzzle", "platformer", "parkour", "traversal", "adventure",
    "historical", "archaeology", "archaeological", "secrets", "easter egg",
    "city ruins", "ruins", "dystopian",
}

# ── PRODUCTION-TIER HEURISTIC (Decision 008; PM-reviewable, override in TIER_OVERRIDES)
# AAA = major global publisher (typically >$100M budgets)
AAA_PUBLISHERS = {
    "electronic arts", "ea", "ea sports", "activision", "activision blizzard", "ubisoft",
    "take-two interactive", "2k", "2k games", "rockstar games", "square enix", "capcom",
    "bandai namco entertainment", "bandai namco", "sega", "sony interactive entertainment",
    "sony computer entertainment", "microsoft", "xbox game studios", "nintendo",
    "warner bros. games", "warner bros. interactive entertainment", "bethesda softworks",
    "konami", "cd projekt", "epic games", "valve", "koei tecmo", "nexon", "tencent",
    "netease", "vivendi", "atari", "infogrames", "eidos interactive", "acclaim",
    "midway games", "gathering of developers", "crytek", "thq", "lucasarts",
    "ncsoft", "arenanet", "bioware", "blizzard entertainment", "interplay entertainment",
}
# AA = mid-size publisher with notable production values
AA_PUBLISHERS = {
    "focus home interactive", "focus entertainment", "team17", "505 games",
    "paradox interactive", "nacon", "bigben interactive", "maximum games",
    "private division", "prime matter", "curve digital", "kalypso media",
    "modus games", "skybound games", "playstack", "koch media", "thq nordic",
    "deep silver", "saber interactive", "gsc game world", "warhorse studios",
    # historical mid-size publishers (added for the 1990-2026 supplementary window)
    "sierra on-line", "sierra", "virgin interactive entertainment", "virgin interactive",
    "westwood studios", "looking glass studios", "new world computing", "gt interactive",
    "3do", "microprose", "domark", "psygnosis", "flying wild hog", "sir-tech",
    "codemasters", "triumph studios", "team17 software",
}
# Manual overrides keyed by IGDB game_id. Applied AFTER the heuristic; use where the
# publisher heuristic mis-reports (common for pre-2000 titles with sparse IGDB company
# data). Criteria: aaa = major global publisher / blockbuster budget for its era;
# aa = established mid-size publisher/studio; indie = self-published / small studio.
# PM-reviewable (Decision 008).
TIER_OVERRIDES: dict[int, str] = {
    31:  "aa",    # Space Quest IV — Sierra On-Line (major 1990s publisher)
    218: "aa",    # MDK2 — Interplay Entertainment (major 1990s publisher)
    612: "aa",    # Beneath a Steel Sky — Virgin Interactive (established publisher)
    249: "indie", # Superhero League of Hoboken — Legend Entertainment (small studio)
    33:  "aa",    # Space Quest 6 — Sierra
    629: "indie", # Chaos Overlords — New World Computing (small studio)
    536: "aa",    # Dead Island — Deep Silver
    532: "aa",    # Hard Reset — Flying Wild Hog / Kalypso Media
    539: "aaa",   # Metro: Last Light — 4A Games / Deep Silver (big-budget FPS)
    312: "aaa",   # Doom II — id / GT Interactive (blockbuster)
    1:   "aa",    # Thief II — Looking Glass / Eidos (mid-size)
    21:  "aaa",   # BioShock 2 — 2K Games / Take-Two
    52:  "aa",    # The Elder Scrolls: Arena — Bethesda (small studio in 1994)
    13:  "aaa",   # Fallout — Interplay / Black Isle (major)
    62:  "aaa",   # The Curse of Monkey Island — LucasArts
    322: "aa",    # Blade Runner — Westwood Studios / Virgin
}


def _alias_in(name: str, aliases) -> bool:
    """Whole-token match so short aliases ('ea','2k') can't match inside words ('team17')."""
    for a in aliases:
        if re.search(r"(?<![a-z0-9])" + re.escape(a) + r"(?![a-z0-9])", name):
            return True
    return False


def classify_tier(companies: list[dict]) -> str:
    """Return indie/aa/aaa from IGDB involved_companies, else 'unknown'."""
    publishers = []
    for c in companies:
        comp = c.get("company") or {}
        name = (comp.get("name") or "").strip().lower()
        if not name:
            continue
        # treat whoever holds the publisher or developer flag as a signal
        if c.get("publisher") or c.get("developer"):
            publishers.append(name)
    if not publishers:
        return "unknown"
    for p in publishers:
        if _alias_in(p, AAA_PUBLISHERS):
            return "aaa"
    for p in publishers:
        if _alias_in(p, AA_PUBLISHERS):
            return "aa"
    return "indie"


# ── HELPERS ───────────────────────────────────────────────────────────────────
def split_list(field) -> list[str]:
    if not field:
        return []
    return [p.strip() for p in str(field).split(";") if p.strip()]


def build_tag_set(game: dict) -> set[str]:
    tags = set()
    for k in game.get("keywords", []):
        if isinstance(k, dict) and k.get("name"): tags.add(k["name"].lower())
    for g in game.get("genres", []):
        if isinstance(g, dict) and g.get("name"): tags.add(g["name"].lower())
    for t in game.get("themes", []):
        if isinstance(t, dict) and t.get("name"): tags.add(t["name"].lower())
    for w in (game.get("summary") or "").lower().split():
        if len(w) > 3: tags.add(w)
    return tags


def concept_category(game: dict) -> str:
    tags = build_tag_set(game)
    a = bool(CONCEPT_A_TAGS & tags)
    b = bool(CONCEPT_B_TAGS & tags)
    if a and b: return "both"
    if a:       return "concept_a"
    if b:       return "concept_b"
    return "neither"


def world_setting(keywords: set[str]) -> str:
    """World setting from IGDB keywords (not themes)."""
    kw = {k.lower() for k in keywords}
    cyber = bool(kw & WORLD_CYBERPUNK_KW)
    pa    = bool(kw & WORLD_POSTAPO_KW)
    if cyber and pa: return "dystopian"
    if cyber:        return "cyberpunk_urban"
    if pa:           return "post_apocalypse"
    return "other"


def get_pc_release_date(game: dict):
    dates = [rd["date"] for rd in game.get("release_dates", [])
             if isinstance(rd, dict) and rd.get("platform") == IGDB_PLATFORM_PC and rd.get("date")]
    return min(dates) if dates else None


# ── IGDB ──────────────────────────────────────────────────────────────────────
def get_igdb_token() -> str:
    if not IGDB_CLIENT_ID or not IGDB_CLIENT_SECRET:
        sys.exit("Set IGDB_CLIENT_ID and IGDB_CLIENT_SECRET (free Twitch developer app), "
                 "then re-run. Do NOT paste credentials into chat.")
    r = requests.post(IGDB_TOKEN_URL, params={
        "client_id": IGDB_CLIENT_ID, "client_secret": IGDB_CLIENT_SECRET,
        "grant_type": "client_credentials"}, timeout=30)
    r.raise_for_status()
    return r.json()["access_token"]


def igdb_headers(token: str) -> dict:
    return {"Client-ID": IGDB_CLIENT_ID, "Authorization": f"Bearer {token}", "Content-Type": "text/plain"}


FIELDS = ("fields id,name,first_release_date,release_dates.date,release_dates.platform,"
          "genres.id,genres.name,"
          "themes.id,themes.name,keywords.name,game_modes.name,player_perspectives.name,"
          "summary,websites.url,external_games.url,external_games.external_game_source,url,cover.url,"
          "involved_companies.company.name,involved_companies.developer,involved_companies.publisher;")


def query_igdb(token: str, offset: int, limit: int, mode: str) -> list[dict]:
    start_ts = int(dt.datetime.fromisoformat(WINDOW_START).timestamp())
    end_ts   = int(dt.datetime.fromisoformat(WINDOW_END).timestamp())
    if mode == "keywords":
        where = (f"where release_dates.date >= {start_ts} & release_dates.date <= {end_ts} "
                 f"& keywords = ({KW_CYBERPUNK},{KW_POST_APOC});")
    elif mode == "genres":
        # fallback: broad gameplay genres, filtered client-side by concept tags
        where = (f"where release_dates.date >= {start_ts} & release_dates.date <= {end_ts} "
                 f"& genres = (5,8,9,12,31);")
    else:
        raise ValueError(mode)
    body = f"{FIELDS}\n{where}\nsort release_dates.date desc;\nlimit {limit};\noffset {offset};"
    r = requests.post(IGDB_API_URL, headers=igdb_headers(token), data=body, timeout=30)
    r.raise_for_status()
    return r.json()


# ── STEAM ─────────────────────────────────────────────────────────────────────
def steam_app_type(appid: str):
    """Return Steam's app 'type' (game/dlc/demo/advertising/...) or None."""
    try:
        r = requests.get("https://store.steampowered.com/api/appdetails",
                         params={"appids": appid, "filters": "basic"}, timeout=20)
        d = r.json().get(str(appid), {})
        if d.get("success"):
            return (d.get("data") or {}).get("type")
    except Exception:
        pass
    return None


def resolve_steam_appid(candidates: list[str]):
    """First candidate whose Steam type is exactly 'game' (rejects dlc/demo/advertising)."""
    for aid in candidates or []:
        t = steam_app_type(aid)
        if t == "game":
            return aid
        time.sleep(0.15)
    return None


def fetch_steam_reviews(appid: str):
    try:
        r = requests.get(f"https://store.steampowered.com/appreviews/{appid}",
                         params={"json": 1, "language": "all"}, timeout=20)
        r.raise_for_status()
        q = r.json().get("query_summary", {})
        if not q:
            return None
        return {"total_positive": q.get("total_positive"), "total_negative": q.get("total_negative"),
                "total_reviews": q.get("total_reviews"), "review_score": q.get("review_score"),
                "review_score_desc": q.get("review_score_desc")}
    except Exception:
        return None


def fetch_player_count(appid: str):
    try:
        r = requests.get("https://api.steampowered.com/ISteamUserStats/GetNumberOfCurrentPlayers/v1/",
                         params={"appid": appid}, timeout=20)
        r.raise_for_status()
        d = r.json().get("response", {})
        return d.get("player_count") if d.get("result") == 1 else None
    except Exception:
        return None


# ── BUILD ─────────────────────────────────────────────────────────────────────
def build_record(game: dict) -> dict | None:
    pc_date = get_pc_release_date(game)
    if not pc_date:
        return None
    theme_ids = {t["id"] for t in game.get("themes", []) if isinstance(t, dict) and t.get("id")}
    kw_names = {k["name"].lower() for k in game.get("keywords", []) if isinstance(k, dict) and k.get("name")}
    # Collect candidate Steam app ids from BOTH external_games (source 1 == Steam)
    # and websites.url. They are VALIDATED against Steam later (DLC/edition rejection),
    # so a bare candidate list is stored here and resolved during enrichment.
    raw_candidates = []
    for eg in game.get("external_games", []) or []:
        if isinstance(eg, dict) and eg.get("external_game_source") == 1:
            url = eg.get("url") or ""
            if url:
                raw_candidates.append(url)
            elif str(eg.get("uid") or "").isdigit():
                raw_candidates.append("https://store.steampowered.com/app/" + str(eg["uid"]))
    for site in game.get("websites", []) or []:
        raw_candidates.append((site.get("url") if isinstance(site, dict) else str(site)) or "")
    steam_candidates = []
    for url in raw_candidates:
        if "store.steampowered.com/app/" in url:
            aid = url.split("store.steampowered.com/app/")[-1].split("/")[0].split("?")[0]
            if aid.isdigit() and aid not in steam_candidates:
                steam_candidates.append(aid)

    companies = game.get("involved_companies", []) or []
    publisher_names = [ (c.get("company") or {}).get("name","") for c in companies
                        if isinstance(c, dict) and c.get("publisher") ]
    gid = game.get("id")

    # first_release_date = ORIGINAL release; release_date = PC-platform release.
    # A large gap flags a re-release/port artefact (like Happy Wheels).
    frd = game.get("first_release_date")
    frd_str = dt.datetime.fromtimestamp(frd).strftime("%Y-%m-%d") if frd else None
    pc_str = dt.datetime.fromtimestamp(pc_date).strftime("%Y-%m-%d")

    rec = {
        "game_id": gid,
        "game_title": game.get("name"),
        "release_date": pc_date,
        "release_date_str": pc_str,
        "first_release_date": frd_str,
        "steam_appid": None,
        "steam_appid_candidates": steam_candidates,
        "igdb_url": game.get("url"),
        "igdb_cover": (game.get("cover") or {}).get("url") if isinstance(game.get("cover"), dict) else None,
        "primary_genre": ([g["name"] for g in game.get("genres", []) if isinstance(g, dict) and g.get("name")] or [None])[0],
        "all_genres": ";".join(g["name"] for g in game.get("genres", []) if isinstance(g, dict) and g.get("name")),
        "themes": ";".join(t["name"] for t in game.get("themes", []) if isinstance(t, dict) and t.get("name")),
        "theme_ids": ";".join(str(t) for t in sorted(theme_ids)),
        "keywords": ";".join(k["name"] for k in game.get("keywords", []) if isinstance(k, dict) and k.get("name"))[:1000],
        "game_modes": ";".join(m["name"] for m in game.get("game_modes", []) if isinstance(m, dict) and m.get("name")),
        "player_perspective": ";".join(p["name"] for p in game.get("player_perspectives", []) if isinstance(p, dict) and p.get("name")),
        "summary": game.get("summary"),
        "publisher": ";".join(p for p in publisher_names if p),
        "production_tier": TIER_OVERRIDES.get(gid) if gid in TIER_OVERRIDES else classify_tier(companies),
        "concept_category": concept_category(game),
        "world_setting": world_setting(kw_names),
        "collection_date": dt.datetime.now().strftime("%Y-%m-%dT%H:%M:%SZ"),
        # Steam
        "total_positive": None, "total_negative": None, "total_reviews": None,
        "review_score": None, "review_score_desc": None, "player_count": None,
        "steam_fetch_error": None,
    }
    # Flag a re-release/port artefact: PC date materially later than the original release.
    rec["legacy_port"] = False
    if frd_str:
        try:
            if abs(int(pc_str[:4]) - int(frd_str[:4])) >= 1:
                rec["legacy_port"] = True
        except ValueError:
            pass
    return rec


def collect_pool(token: str, pool_target: int = POOL_TARGET) -> list[dict]:
    pool, seen = [], set()
    for mode in ("keywords", "genres"):    # fallback pass if keywords under-deliver
        offset = 0
        while len(pool) < pool_target and offset < 1200:
            try:
                games = query_igdb(token, offset=offset, limit=50, mode=mode)
            except Exception as e:
                print(f"  [warn] IGDB query failed ({mode}, offset={offset}): {e}")
                break
            if not games:
                break
            for g in games:
                gid = g.get("id")
                if gid in seen:
                    continue
                seen.add(gid)
                rec = build_record(g)
                if not rec:
                    continue
                if rec["concept_category"] == "neither":
                    continue          # keep only concept-relevant titles
                pool.append(rec)
            offset += 50
            time.sleep(0.3)
            if mode == "keywords" and len(pool) >= TARGET * 2:
                break            # enough from the precise pass
        if len(pool) >= TARGET * 3:
            break
    return pool


def select_supplementary(pool: list[dict], target: int = TARGET) -> list[dict]:
    """Pick `target` records balancing tier quotas and spreading release decades."""
    def decade(r):
        y = int(r["release_date_str"][:4])
        return (y // 10) * 10

    selected, used = [], set()
    # 1) fill tier quotas, preferring distinct decades
    for tier, quota in TIER_QUOTA.items():
        cands = [r for r in pool if r["production_tier"] == tier and r["game_id"] not in used]
        cands.sort(key=lambda r: (r["release_date_str"]))
        by_decade = {}
        for r in cands:
            by_decade.setdefault(decade(r), []).append(r)
        picked = 0
        for dec in sorted(by_decade):
            if picked >= quota: break
            r = by_decade[dec].pop(0)
            selected.append(r); used.add(r["game_id"]); picked += 1
        # top up from any decade if quota unmet
        for r in cands:
            if picked >= quota: break
            if r["game_id"] in used: continue
            selected.append(r); used.add(r["game_id"]); picked += 1
    # 2) fill remainder with next-best concept-relevant titles (spread by decade)
    if len(selected) < target:
        rest = [r for r in pool if r["game_id"] not in used]
        rest.sort(key=lambda r: r["release_date_str"])
        dec_seen = {}
        for r in rest:
            if len(selected) >= target: break
            d = decade(r)
            if dec_seen.get(d, 0) >= 2:   # cap 2 per decade in the top-up
                continue
            dec_seen[d] = dec_seen.get(d, 0) + 1
            selected.append(r); used.add(r["game_id"])
    return selected[:target]


def enrich_steam(records: list[dict]) -> None:
    for i, r in enumerate(records, 1):
        cands = r.get("steam_appid_candidates") or []
        aid = resolve_steam_appid(cands)
        r["steam_appid"] = aid
        if not aid:
            r["steam_fetch_error"] = "no_steam_appid"
            print(f"  [{i:2d}/{len(records)}] {r['game_title'][:40]:40s} tier={r['production_tier']:7s} "
                  f"cat={r['concept_category']:9s} NO STEAM APP (candidates={len(cands)})")
            continue
        rev = fetch_steam_reviews(aid)
        if rev:
            r.update(rev)
        else:
            r["steam_fetch_error"] = "reviews_failed"
        time.sleep(STEAM_SLEEP)
        pc = fetch_player_count(aid)
        if pc is None and not r["steam_fetch_error"]:
            r["steam_fetch_error"] = "player_count_failed"
        r["player_count"] = pc
        lp = " [legacy_port]" if r.get("legacy_port") else ""
        print(f"  [{i:2d}/{len(records)}] {r['game_title'][:40]:40s} tier={r['production_tier']:7s} "
              f"cat={r['concept_category']:9s} appid={aid:8s} reviews={r['total_reviews']}{lp}")


def main():
    token = get_igdb_token()
    print(f"Collecting supplementary pool (window {WINDOW_START}..{WINDOW_END}) ...")
    pool = collect_pool(token)
    print(f"  pool size: {len(pool)} concept-relevant titles")
    if len(pool) < TARGET:
        print(f"  [warn] pool smaller than target ({len(pool)} < {TARGET}); collecting all available")

    selected = select_supplementary(pool)
    print(f"Selected {len(selected)} titles; enriching with Steam data ...")
    enrich_steam(selected)

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    ts = dt.datetime.now().strftime("%Y%m%d_%H%M%S")
    out = OUTPUT_DIR / f"supplementary_raw_{ts}.json"
    out.write_text(json.dumps(selected, indent=2, ensure_ascii=False), encoding="utf-8")

    from collections import Counter
    print(f"\nwrote {out}")
    print("  tier :", dict(Counter(r["production_tier"] for r in selected)))
    print("  cat  :", dict(Counter(r["concept_category"] for r in selected)))
    print("  years:", min(r['release_date_str'] for r in selected), "..", max(r['release_date_str'] for r in selected))


if __name__ == "__main__":
    main()
