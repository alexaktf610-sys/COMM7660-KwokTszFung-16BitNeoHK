#!/usr/bin/env python3
"""
check_steam_app_types.py — validate that every resolved Steam app id in a raw
sample is a base GAME (not a DLC, demo, soundtrack, bundle or tool).

Why: IGDB lists store "editions" as separate game entries, and some of those
resolve to an app id that is a DLC or to the base game's id. Either way the row
is not an independent title and must not be counted as one.

Usage:
    python3 analysis/scripts/check_steam_app_types.py [path/to/raw.json]
Writes: data/raw/../analysis/outputs/steam_apptype_check_<date>.json
"""
import datetime as dt
import json
import sys
import time
from pathlib import Path

import requests

ROOT = Path(__file__).resolve().parents[2]
SESSION = requests.Session()
SESSION.headers.update({"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7)"})


def app_type(appid, tries=3):
    """Return (type, name) from the Steam store, or (None, None)."""
    for attempt in range(tries):
        try:
            r = SESSION.get(
                "https://store.steampowered.com/api/appdetails",
                params={"appids": appid, "cc": "us", "l": "en"}, timeout=25)
            data = (r.json().get(str(appid)) or {}).get("data")
            if data:
                return data.get("type"), data.get("name")
        except Exception:
            pass
        time.sleep(1.5 * (attempt + 1))
    return None, None


def main():
    if len(sys.argv) > 1:
        raw = Path(sys.argv[1])
    else:
        cands = sorted((ROOT / "data" / "raw").glob("main_sample_*.json"))
        if not cands:
            sys.exit("no main_sample_*.json found")
        raw = cands[-1]

    records = json.loads(raw.read_text())
    todo = [(r["game_title"], r["steam_appid"]) for r in records if r.get("steam_appid")]
    print(f"{raw.name}: {len(records)} records, {len(todo)} with a Steam app id")

    types, non_game, unresolved = {}, [], []
    for i, (title, appid) in enumerate(todo, 1):
        t, name = app_type(appid)
        types[str(appid)] = t
        if t is None:
            unresolved.append(appid)
        elif t != "game":
            non_game.append({"title": title, "appid": appid, "type": t, "steam_name": name})
        time.sleep(0.9)
        if i % 10 == 0:
            print(f"  ...{i}/{len(todo)}")

    out_dir = ROOT / "analysis" / "outputs"
    out_dir.mkdir(parents=True, exist_ok=True)
    out = out_dir / f"steam_apptype_check_{dt.date.today().isoformat()}.json"
    out.write_text(json.dumps({
        "source_file": raw.name,
        "checked": len(todo),
        "app_types": types,
        "non_game": non_game,
        "unresolved": unresolved,
    }, indent=2))

    counts = {}
    for v in types.values():
        counts[v] = counts.get(v, 0) + 1
    print(f"\napp types      : {counts}")
    print(f"NOT a game     : {len(non_game)}")
    for row in non_game:
        print(f"   {row['title'][:46]:47s} appid={row['appid']} type={row['type']} steam='{row['steam_name']}'")
    print(f"unresolved     : {len(unresolved)} {unresolved[:8]}")
    print(f"wrote {out.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
