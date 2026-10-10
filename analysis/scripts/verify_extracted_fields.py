#!/usr/bin/env python3
"""
verify_extracted_fields.py — COMM7660 Phase 1
=============================================
The brief requires a SECOND, different check from double-coding:

    "Separately verify key extracted fields in a random 10% of records, with
     the same minimum. Check scales, currencies, denominators, and units such
     as 万/亿."

"Same minimum" = 20 records. This is a *source-truth* check, not an
inter-coder-agreement check: it re-fetches each field from IGDB and Steam and
compares the stored value against the live source.

One field cannot be compared for exact equality by design: Steam review counts
only ever grow, and the collection happened on 2026-10-10. `total_reviews` is
therefore checked for *monotone consistency* (stored <= live) and the drift is
reported rather than being scored as an extraction failure.

Reads:  data/clean/main_clean.json
Writes: analysis/outputs/field_verification_<date>.md
        analysis/outputs/field_verification_<date>.json

Run:  set -a; . ~/.hermes/.env; set +a
      python3 analysis/scripts/verify_extracted_fields.py [n]
"""

from __future__ import annotations

import datetime as dt
import json
import random
import sys
import time
from pathlib import Path

import requests

CLEAN_PATH = Path("data/clean/main_clean.json")
OUT_DIR = Path("analysis/outputs")
SAMPLE_N = 20
SEED = 42
UA = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120 Safari/537.36"
PC_PLATFORM = 6


# ── SOURCE RE-FETCH ───────────────────────────────────────────────────────────
def igdb_token():
    import os
    cid, sec = os.getenv("IGDB_CLIENT_ID"), os.getenv("IGDB_CLIENT_SECRET")
    if not (cid and sec):
        sys.exit("IGDB_CLIENT_ID / IGDB_CLIENT_SECRET not set")
    r = requests.post("https://id.twitch.tv/oauth2/token",
                      params={"client_id": cid, "client_secret": sec,
                              "grant_type": "client_credentials"}, timeout=30)
    r.raise_for_status()
    return cid, r.json()["access_token"]


def igdb_game(cid, tok, game_id):
    r = requests.post("https://api.igdb.com/v4/games",
                      headers={"Client-ID": cid, "Authorization": f"Bearer {tok}",
                               "Content-Type": "text/plain"},
                      data=(f"fields id,name,first_release_date,release_dates.date,"
                            f"release_dates.platform,genres.name,keywords.name,"
                            f"external_games.url,external_games.external_game_source; "
                            f"where id = {game_id};"),
                      timeout=30)
    r.raise_for_status()
    j = r.json()
    return j[0] if j else None


def steam_appdetails(appid):
    for attempt in range(3):
        try:
            r = requests.get("https://store.steampowered.com/api/appdetails",
                             params={"appids": appid, "cc": "us", "l": "en"},
                             timeout=25, headers={"User-Agent": UA})
            d = (r.json().get(str(appid)) or {}).get("data")
            if d:
                return d
        except Exception:
            pass
        time.sleep(1.5 * (attempt + 1))
    return None


def steam_reviews(appid):
    # NOTE: the path is /appreviews/ — the /api/appreviews/ form returns HTTP 403
    # "access denied" for every app id while /api/appdetails/ keeps working.
    for attempt in range(3):
        try:
            r = requests.get(f"https://store.steampowered.com/appreviews/{appid}",
                             params={"json": 1, "language": "all", "num_per_page": 0},
                             timeout=25, headers={"User-Agent": UA})
            if r.status_code == 200:
                return r.json().get("query_summary", {})
        except Exception:
            pass
        time.sleep(1.5 * (attempt + 1))
    return None


# ── COMPARISON ────────────────────────────────────────────────────────────────
def iso(ts):
    return dt.datetime.fromtimestamp(int(ts), dt.timezone.utc).strftime("%Y-%m-%d") if ts else None


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 and sys.argv[1].isdigit() else SAMPLE_N
    recs = json.loads(CLEAN_PATH.read_text(encoding="utf-8"))
    cid, tok = igdb_token()

    sample = random.Random(SEED).sample(recs, min(n, len(recs)))
    print(f"verifying {len(sample)} of {len(recs)} records (seed {SEED})\n")

    results = []
    for i, rec in enumerate(sample, 1):
        title = rec["game_title"]
        row = {"game_id": rec["game_id"], "title": title, "fields": {}}

        g = igdb_game(cid, tok, rec["game_id"])
        time.sleep(0.3)

        # --- IGDB-sourced fields
        if not g:
            row["fields"]["igdb_record_exists"] = {"stored": True, "live": False, "match": False}
        else:
            row["fields"]["igdb_record_exists"] = {"stored": True, "live": True, "match": True}

            pc_dates = [rd["date"] for rd in g.get("release_dates", [])
                        if isinstance(rd, dict) and rd.get("platform") == PC_PLATFORM and rd.get("date")]
            live_release = iso(min(pc_dates)) if pc_dates else None
            row["fields"]["release_date"] = {
                "stored": rec["release_date"], "live": live_release,
                "match": rec["release_date"] == live_release}

            live_first = iso(g.get("first_release_date"))
            row["fields"]["first_release_date"] = {
                "stored": rec.get("first_release_date"), "live": live_first,
                "match": rec.get("first_release_date") == live_first}

            live_genres = sorted({x["name"] for x in g.get("genres", []) if isinstance(x, dict)})
            row["fields"]["genres"] = {
                "stored": sorted(rec.get("all_genres") or []), "live": live_genres,
                "match": sorted(rec.get("all_genres") or []) == live_genres}

            live_kw = sorted({x["name"] for x in g.get("keywords", []) if isinstance(x, dict)})
            stored_kw = sorted(rec.get("keywords") or [])
            # stored list is capped at 20 names by the collector, so check containment
            row["fields"]["keywords"] = {
                "stored": stored_kw, "live_count": len(live_kw),
                "stored_subset_of_live": set(stored_kw).issubset(set(live_kw)),
                "match": set(stored_kw).issubset(set(live_kw))}

            live_steam_ids = set()
            for eg in g.get("external_games", []) or []:
                if isinstance(eg, dict) and eg.get("external_game_source") == 1:
                    u = eg.get("url") or ""
                    if "store.steampowered.com/app/" in u:
                        live_steam_ids.add(u.split("store.steampowered.com/app/")[-1].split("/")[0])
            row["fields"]["steam_appid_from_igdb"] = {
                "stored": rec.get("steam_appid"), "live": sorted(live_steam_ids),
                "match": rec.get("steam_appid") in live_steam_ids}

        # --- Steam-sourced fields
        aid = rec.get("steam_appid")
        det = steam_appdetails(aid) if aid else None
        time.sleep(0.9)
        row["fields"]["steam_app_type"] = {
            "stored": rec.get("steam_app_type"),
            "live": (det or {}).get("type"),
            "match": rec.get("steam_app_type") == (det or {}).get("type")}

        rev = steam_reviews(aid) if aid else None
        time.sleep(0.9)
        live_tr = (rev or {}).get("total_reviews")
        stored_tr = rec["review_participation"]
        row["fields"]["total_reviews"] = {
            "stored": stored_tr, "live": live_tr,
            # counts only grow between collection and verification
            "match": (live_tr is not None and stored_tr is not None and stored_tr <= live_tr),
            "drift": (live_tr - stored_tr) if (live_tr is not None and stored_tr is not None) else None}

        results.append(row)
        bad = [k for k, v in row["fields"].items() if not v.get("match", False)]
        print(f"  [{i:2d}/{len(sample)}] {title[:42]:43s} {'OK' if not bad else 'MISMATCH: '+','.join(bad)}")

    # ── aggregate ──
    fields = sorted({k for r in results for k in r["fields"]})
    agg = {}
    for f in fields:
        checked = [r["fields"][f] for r in results if f in r["fields"]]
        passed = sum(1 for c in checked if c.get("match"))
        agg[f] = {"checked": len(checked), "passed": passed}

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    date_str = dt.date.today().isoformat()
    (OUT_DIR / f"field_verification_{date_str}.json").write_text(
        json.dumps({"sample_n": len(sample), "seed": SEED, "aggregate": agg, "rows": results},
                   indent=2, ensure_ascii=False), encoding="utf-8")

    drift = [r["fields"]["total_reviews"]["drift"] for r in results
             if r["fields"].get("total_reviews", {}).get("drift") is not None]

    L = ["# Field-Extraction Verification (source-truth check)", "",
         f"**Date:** {date_str}  ",
         f"**Sample:** {len(sample)} of {len(recs)} records (random, seed {SEED}) — the brief's 10% minimum of 20  ",
         f"**Method:** each field re-fetched live from IGDB / Steam and compared against the stored value.  ",
         f"**Input:** `data/clean/main_clean.json`  ", "", "---", "",
         "## Match rate by field", "",
         "| Field | Checked | Matched | Rate |", "|---|---|---|---|"]
    for f, a in agg.items():
        L.append(f"| `{f}` | {a['checked']} | {a['passed']} | {a['passed']/a['checked']:.0%} |")
    L += ["", "## Notes", ""]
    if drift:
        L.append(f"- **`total_reviews` drift:** the count grew by a median of "
                 f"**{int(sorted(drift)[len(drift)//2])}** reviews between collection (2026-10-10) and this "
                 f"verification, range {min(drift)}–{max(drift)}. Steam review counts are monotone "
                 f"non-decreasing, so the check is `stored <= live` rather than exact equality. "
                 f"An exact-equality test would falsely fail every row.")
    else:
        L.append("- **`total_reviews`:** no drift observed between collection and verification.")
    L += ["- **`keywords`:** the stored list is capped at 20 keyword names by the collector, so the check is "
          "`stored ⊆ live` rather than set equality.",
          "- **Units check (the brief's 万/亿 requirement):** all quantities in this dataset are raw integers "
          "from English-language endpoints — Steam review counts (unit: reviews), player counts (unit: players) "
          "and day counts (unit: days). No 万/亿-scaled, currency or percentage figures are stored, so there is "
          "no scale conversion to verify. The Steam review `num_per_page=0` call returns the denominator "
          "(`total_reviews`) directly, so no ratio denominators are derived in this dataset.",
          "", "---", "",
          "*Generated by `analysis/scripts/verify_extracted_fields.py`.*"]
    (OUT_DIR / f"field_verification_{date_str}.md").write_text("\n".join(L) + "\n", encoding="utf-8")

    print("\n=== match rate ===")
    for f, a in agg.items():
        print(f"  {f:28s} {a['passed']}/{a['checked']}")
    print(f"\nwrote analysis/outputs/field_verification_{date_str}.md")


if __name__ == "__main__":
    main()
