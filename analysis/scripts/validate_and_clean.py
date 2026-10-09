#!/usr/bin/env python3
"""
validate_and_clean.py — COMM7660 Phase 1
========================================
Build the clean analysis dataset from the read-only pilot raw data.

Implements the PM decisions frozen in docs/decision-log.md:
  - Entry 001: population window 2024-10-09 .. 2026-10-09
  - Entry 004: total_reviews == 0  ->  review_participation = null
  - Entry 005: concept_category via the TAG rule (primary);
               world_setting via the THEME rule (sensitivity only)
  - Entry 007: Happy Wheels included with legacy_port flag

Reads:  data/raw/pilot_raw_v2_20261009_011815.json   (read-only, never modified)
Writes: data/clean/pilot_clean_<timestamp>.json      (canonical, full fidelity)
        data/clean/pilot_clean_<timestamp>.csv       (flat, analysis-ready)
        analysis/outputs/validation_report_<date>.md (audit report)

Run:  python analysis/scripts/validate_and_clean.py
"""

from __future__ import annotations
import csv
import datetime as dt
import json
import sys
from collections import Counter
from pathlib import Path

# ── CONFIG ────────────────────────────────────────────────────────────────────
RAW_PATH = Path("data/raw/pilot_raw_v2_20261009_011815.json")
CLEAN_DIR = Path("data/clean")
REPORT_DIR = Path("analysis/outputs")

WINDOW_START = dt.date(2024, 10, 9)
WINDOW_END = dt.date(2026, 10, 9)
RECENT_DAYS = 30  # releases within this many days of collection are flagged

# Titles whose IGDB/Steam date is a re-release/port artefact, not a first release.
# Decision-log Entry 007. Keyed by IGDB game_id with a documented reason.
LEGACY_PORT_IDS = {
    28227: "Happy Wheels: original release 2010; IGDB/Steam date 2026-09-21 is a re-release/port artefact",
}

# ── CODEBOOK RULESETS (must match data/codebook.md) ───────────────────────────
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
# World-setting classifier inputs — IGDB KEYWORDS (not themes; IGDB has no
# Cyberpunk/Post-Apocalyptic theme). IDs verified via the IGDB /themes and
# /keywords endpoints on 2026-10-09: cyberpunk=103, post-apocalyptic=69.
WORLD_CYBERPUNK_KW = {"cyberpunk", "cyberpunk rpg", "cybernetics", "cyberspace", "digital dystopia"}
WORLD_POSTAPO_KW   = {"post-apocalyptic", "postapocalyptic", "apocalyptic", "apocalypse", "zombie apocalypse"}

# game_structure text cues (codebook rule, reduced: game_modes not collected)
LINEAR_CUES = {"heist", "chase", "escape", "shootout", "linear", "on the run",
               "time limit", "escort", "pursuit"}
SEMILINEAR_CUES = {"explore", "exploration", "discover", "discovery", "optional",
                   "backtrack", "secrets", "open world", "roam"}


# ── HELPERS ───────────────────────────────────────────────────────────────────
def split_list(field) -> list[str]:
    """Semicolon-string -> list of non-empty strings."""
    if not field:
        return []
    return [p.strip() for p in str(field).split(";") if p.strip()]


def epoch_to_iso(ts) -> str | None:
    """Unix epoch seconds (UTC) -> 'YYYY-MM-DD'."""
    if ts is None:
        return None
    return dt.datetime.fromtimestamp(int(ts), dt.timezone.utc).strftime("%Y-%m-%d")


def parse_iso(s) -> dt.date | None:
    try:
        return dt.date.fromisoformat(s)
    except (TypeError, ValueError):
        return None


def build_tag_set(rec: dict) -> set[str]:
    """Keyword tag set from keywords + genres + themes + summary words (tag rule input)."""
    tags = set()
    for part in split_list(rec.get("keywords")):       tags.add(part.lower())
    for part in split_list(rec.get("all_genres")):     tags.add(part.lower())
    for part in split_list(rec.get("themes")):         tags.add(part.lower())
    for w in (rec.get("summary") or "").lower().split():
        if len(w) > 3:
            tags.add(w)
    return tags


# ── DERIVED VARIABLES ─────────────────────────────────────────────────────────
def derive_concept_category(rec: dict) -> str:
    """Primary classifier (Decision 005): pure TAG rule."""
    tags = build_tag_set(rec)
    a = bool(CONCEPT_A_TAGS & tags)
    b = bool(CONCEPT_B_TAGS & tags)
    if a and b:  return "both"
    if a:        return "concept_a"
    if b:        return "concept_b"
    return "neither"


def derive_world_setting(rec: dict) -> str:
    """
    Sensitivity-only WORLD-SETTING rule (Decision 005).
    Uses IGDB keywords, NOT theme IDs — IGDB has no Cyberpunk/Post-Apocalyptic
    theme (themes 39/40 are Warfare/Party). Corrected 2026-10-09.
    """
    kws = {k.strip().lower() for k in split_list(rec.get("keywords"))}
    cyber = bool(kws & WORLD_CYBERPUNK_KW)
    pa    = bool(kws & WORLD_POSTAPO_KW)
    if cyber and pa: return "dystopian"
    if cyber:        return "cyberpunk_urban"
    if pa:           return "post_apocalypse"
    return "other"


def derive_game_structure(rec: dict) -> str:
    """
    Full rule when `game_modes` is available (single-player precondition + text cues).
    Reduced text-only rule when `game_modes` was not collected (current pilot raw).
    See analysis/outputs/validation_report_<date>.md.
    """
    modes = {m.lower() for m in split_list(rec.get("game_modes"))}
    single_player = any("single" in m for m in modes)
    if modes and not single_player:
        return "unclear"  # codebook rule requires the single-player precondition

    text = " ".join([
        " ".join(split_list(rec.get("keywords"))),
        rec.get("summary") or "",
    ]).lower()
    has_linear = any(c in text for c in LINEAR_CUES)
    has_semi   = any(c in text for c in SEMILINEAR_CUES)
    if has_linear and not has_semi: return "linear"
    if has_semi and not has_linear: return "semi_linear"
    if has_linear and has_semi:     return "mixed"
    return "unclear"


def derive_main_gameplay(rec: dict) -> str:
    """From primary_genre + keywords (codebook rule)."""
    genres = [g.lower() for g in split_list(rec.get("all_genres"))]
    kws    = [k.lower() for k in split_list(rec.get("keywords"))]
    pg     = (rec.get("primary_genre") or "").lower()
    hay    = " ".join(genres + kws + [pg])

    signals = set()
    if any(x in hay for x in ["shooter", "fps", "first-person shooter"]): signals.add("shooter")
    if any(x in hay for x in ["platform", "platformer"]):                 signals.add("platformer")
    if "puzzle" in hay:                                                   signals.add("puzzle")
    if any(x in hay for x in ["explore", "exploration", "open world"]):   signals.add("exploration")
    if any(x in hay for x in ["fighting", "hack and slash", "beat 'em up", "combat", "action"]):
        signals.add("action_combat")
    if any(x in hay for x in ["narrative", "story", "visual novel", "rpg", "role-playing"]):
        signals.add("narrative")

    if not signals:
        return "mixed"
    if len(signals) > 2:
        return "mixed"
    # single dominant
    if len(signals) == 1:
        return next(iter(signals))
    # two signals: prefer the more specific
    for pref in ["shooter", "platformer", "puzzle", "exploration", "action_combat", "narrative"]:
        if pref in signals:
            return pref
    return "mixed"


# ── TRANSFORM ─────────────────────────────────────────────────────────────────
def transform(rec: dict, collection_date: str) -> dict:
    out = dict(rec)  # copy; raw file untouched

    game_id = rec.get("game_id")

    # C1: canonical ISO release date; keep epoch for provenance
    out["release_date_epoch"] = rec.get("release_date")
    out["release_date"] = epoch_to_iso(rec.get("release_date")) or rec.get("release_date_str")

    # theme_ids: semicolon-string -> list[int]
    out["theme_ids"] = [int(x) for x in split_list(rec.get("theme_ids")) if x.isdigit()]
    out["all_genres"]  = split_list(rec.get("all_genres"))
    out["themes"]      = split_list(rec.get("themes"))
    out["keywords"]    = split_list(rec.get("keywords"))
    out["game_modes"]  = split_list(rec.get("game_modes"))
    out["player_perspective"] = split_list(rec.get("player_perspective"))

    # derived variables
    out["concept_category"] = derive_concept_category(rec)   # Decision 005 (tag rule, primary)
    out["world_setting"]    = derive_world_setting(rec)      # Decision 005 (theme rule, sensitivity)
    out["game_structure"]   = derive_game_structure(rec)
    out["main_gameplay"]    = derive_main_gameplay(rec)

    # Decision 004: total_reviews == 0 -> null for the outcome
    tr = rec.get("total_reviews")
    out["review_participation"] = tr if (isinstance(tr, int) and tr > 0) else None

    # flags
    rd = parse_iso(out["release_date"])
    cd = parse_iso(collection_date[:10])
    out["release_within_30d_of_collection"] = bool(rd and cd and (cd - rd).days <= RECENT_DAYS)
    out["legacy_port"] = bool(game_id in LEGACY_PORT_IDS)

    # provenance fields (codebook)
    appid = rec.get("steam_appid")
    if appid:
        out["steam_review_url"] = f"https://store.steampowered.com/appreviews/{appid}?json=1&language=all"
        out["steam_player_url"] = f"https://api.steampowered.com/ISteamUserStats/GetNumberOfCurrentPlayers/v1/?appid={appid}"
    else:
        out["steam_review_url"] = None
        out["steam_player_url"] = None
    out["access_condition"] = "public_api (Steam); igdb_twitch_oauth_noncommercial (IGDB)"

    # manual-entry fields not collected in the pilot -> null, documented
    for f in ["platforms_confirmed", "platform_pc", "playstation_release", "xbox_release",
              "nintendo_release", "age_rating", "price"]:
        out[f] = None

    # per-record limitation note
    notes = []
    if not appid:
        notes.append("no Steam App ID")
    if out["steam_fetch_error"]:
        notes.append(f"steam_fetch_error={out['steam_fetch_error']}")
    if tr == 0:
        notes.append("zero Steam reviews; outcome set null (Decision 004)")
    if out["release_within_30d_of_collection"]:
        notes.append(f"released within {RECENT_DAYS}d of collection; review count may be incomplete")
    if out["legacy_port"]:
        notes.append(LEGACY_PORT_IDS.get(game_id, "legacy port"))
    out["data_limitation_note"] = "; ".join(notes) if notes else "none"

    out["collection_date"] = collection_date
    return out


# ── VALIDATION ────────────────────────────────────────────────────────────────
def validate(clean: list[dict], raw: list[dict]) -> dict:
    issues = []

    # duplicates
    ids = [r["game_id"] for r in clean]
    dupes = [k for k, v in Counter(ids).items() if v > 1]
    if dupes:
        issues.append(("ERROR", f"duplicate game_id(s): {dupes}"))

    # required fields present and non-null
    required = ["game_id", "game_title", "release_date", "steam_appid", "primary_genre",
                "all_genres", "concept_category", "world_setting", "review_participation",
                "collection_date"]
    for r in clean:
        for f in required:
            if f not in r:
                issues.append(("ERROR", f"{r.get('game_title')}: missing required field '{f}'"))
            elif r[f] in (None, "") and f not in ("steam_appid", "review_participation"):
                issues.append(("WARN", f"{r.get('game_title')}: required field '{f}' is null"))

    # type / range checks
    for r in clean:
        if r["review_participation"] is not None and not (isinstance(r["review_participation"], int) and r["review_participation"] > 0):
            issues.append(("ERROR", f"{r['game_title']}: review_participation not a positive int"))
        rs = r.get("review_score")
        if rs is not None and not (0 <= rs <= 10):
            issues.append(("ERROR", f"{r['game_title']}: review_score out of 0-10"))
        rd = parse_iso(r["release_date"])
        if rd is None:
            issues.append(("ERROR", f"{r['game_title']}: unparseable release_date {r['release_date']!r}"))
        elif not (WINDOW_START <= rd <= WINDOW_END):
            issues.append(("ERROR", f"{r['game_title']}: release {rd} outside window {WINDOW_START}..{WINDOW_END}"))
        if r["player_count"] is not None and (not isinstance(r["player_count"], int) or r["player_count"] < 0):
            issues.append(("ERROR", f"{r['game_title']}: player_count invalid"))

    # completeness summary
    fields = ["game_id","game_title","release_date","steam_appid","primary_genre","all_genres",
              "themes","keywords","summary","concept_category","world_setting","game_structure",
              "main_gameplay","total_positive","total_negative","total_reviews","review_participation",
              "review_score","review_score_desc","player_count","collection_date","steam_review_url",
              "access_condition","data_limitation_note","legacy_port","release_within_30d_of_collection"]
    null_counts = {}
    for f in fields:
        n = sum(1 for r in clean if r.get(f) in (None, "", []))
        null_counts[f] = n

    # transformation audit: what changed re: concept_category
    changed = []
    for rc, rw in zip(clean, raw):
        if rc["concept_category"] != rw["concept_category"]:
            changed.append((rw["game_title"], rw["concept_category"], rc["concept_category"]))

    return {"issues": issues, "null_counts": null_counts, "category_changed": changed}


# ── REPORT ────────────────────────────────────────────────────────────────────
def write_report(clean, val, raw, ts_slug, date_str, out_paths):
    L = []
    A = L.append
    A(f"# Validation Report — Pilot Clean Dataset")
    A(f"**Date:** {date_str}  ")
    A(f"**Input (read-only):** `data/raw/pilot_raw_v2_20261009_011815.json`  ")
    A(f"**Outputs:** `{out_paths['json']}`, `{out_paths['csv']}`  ")
    A(f"**Records in:** {len(raw)}  **Records out:** {len(clean)}  ")
    A("")
    A("---")
    A("")
    A("## 1. Transformations applied")
    A("")
    A("| # | Field | Transformation | Reason |")
    A("|---|---|---|---|")
    A("| 1 | `release_date` | Unix epoch int → ISO `YYYY-MM-DD` | Codebook C1: canonical ISO date; original kept in `release_date_epoch` |")
    A("| 2 | `theme_ids` | semicolon-string → `list[int]` | Codebook type: list of ints |")
    A("| 3 | `all_genres`, `themes`, `keywords` | semicolon-string → `list[str]` | Consistent list typing |")
    A("| 4 | `concept_category` | recomputed with **pure tag rule** | Decision 005 (Entry 005): tag rule is primary |")
    A("| 5 | `world_setting` | newly derived (theme IDs 39/40) | Decision 005: sensitivity check |")
    A("| 6 | `game_structure` | newly derived (reduced, text-only) | Codebook rule; `game_modes` unavailable |")
    A("| 7 | `main_gameplay` | newly derived (genre + keywords) | Codebook derived variable |")
    A("| 8 | `review_participation` | `total_reviews`, 0 → null | Decision 004 (Entry 004) |")
    A("| 9 | `legacy_port` | flag | Decision 007 (Entry 007) |")
    A("| 10 | provenance fields | `steam_review_url`, `steam_player_url`, `access_condition`, `data_limitation_note` populated | Codebook provenance block |")
    A("")
    A("## 2. `concept_category` recomputation (Decision 005)")
    A("")
    if val["category_changed"]:
        A("The raw file's `concept_category` was computed **theme-first** by the collection script, "
          "which is the opposite of Decision 005. Recomputing with the pure tag rule changes:")
        A("")
        A("| Title | raw (theme-first) | clean (tag rule) |")
        A("|---|---|---|")
        for t, a, b in val["category_changed"]:
            A(f"| {t} | `{a}` | `{b}` |")
    else:
        A("No category changes on recomputation.")
    A("")
    A("**Clean distribution:** " + ", ".join(f"`{k}`={v}" for k, v in sorted(Counter(r['concept_category'] for r in clean).items())))
    A("")
    A("## 3. Validation checks")
    A("")
    errs = [i for i in val["issues"] if i[0] == "ERROR"]
    warns = [i for i in val["issues"] if i[0] == "WARN"]
    A(f"- Duplicate `game_id` check: {'PASS — none' if not any('duplicate' in i[1] for i in val['issues']) else 'FAIL'}")
    A(f"- Required-field presence: {'PASS' if not errs else f'{len(errs)} error(s)'}")
    A(f"- Type/range checks: {'PASS' if not [i for i in val['issues'] if 'out of' in i[1] or 'invalid' in i[1] or 'not a positive' in i[1]] else 'see below'}")
    A(f"- Window compliance: {'PASS — all releases inside 2024-10-09..2026-10-09' if not [i for i in val['issues'] if 'outside window' in i[1]] else 'see below'}")
    A("")
    if val["issues"]:
        A("| Severity | Detail |")
        A("|---|---|")
        for sev, msg in val["issues"]:
            A(f"| {sev} | {msg} |")
    else:
        A("No validation errors or warnings.")
    A("")
    A("## 4. Field completeness (null / empty counts, n=%d)" % len(clean))
    A("")
    A("| Field | Null/empty | Note |")
    A("|---|---|---|")
    for f, n in val["null_counts"].items():
        note = ""
        if f == "review_participation":
            note = "null where total_reviews=0 (Decision 004) or missing"
        elif f in ("steam_appid","steam_review_url"):
            note = "expected null only if no Steam match"
        A(f"| `{f}` | {n} | {note} |")
    A("")
    A("## 5. Known limitations carried into the clean dataset")
    A("")
    A("- `game_structure` uses a **reduced rule** (text cues only). The codebook rule requires `game_modes`, "
      "which the pilot collection script did not store. Either add `game_modes` to the collection query and re-run, "
      "or accept the reduced rule and document it.")
    A("- `platforms_confirmed`, `platform_pc`, `playstation_release`, `xbox_release`, `nintendo_release`, "
      "`age_rating`, and `price` are **manual-entry** codebook fields and are null in the pilot. "
      "Populate during the full 100-title collection.")
    A("- `world_setting` is a sensitivity check only (Decision 005) — on the pilot it does not separate the groups.")
    A("")
    A("---")
    A("")
    A("*Generated by `analysis/scripts/validate_and_clean.py`. Raw data was not modified.*")
    out_paths["report"] = REPORT_DIR / f"validation_report_{date_str}.md"
    Path(out_paths["report"]).write_text("\n".join(L) + "\n", encoding="utf-8")


# ── MAIN ──────────────────────────────────────────────────────────────────────
def main():
    if not RAW_PATH.exists():
        sys.exit(f"raw file not found: {RAW_PATH}")
    raw = json.loads(RAW_PATH.read_text(encoding="utf-8"))

    now = dt.datetime.now()
    ts_slug = now.strftime("%Y%m%d_%H%M%S")
    date_str = now.strftime("%Y-%m-%d")

    CLEAN_DIR.mkdir(parents=True, exist_ok=True)
    REPORT_DIR.mkdir(parents=True, exist_ok=True)

    clean = [transform(r, r.get("collection_date") or now.isoformat()) for r in raw]

    val = validate(clean, raw)

    out_paths = {
        # stable names so the analysis step and report can reference them deterministically
        "json": CLEAN_DIR / "pilot_clean.json",
        "csv":  CLEAN_DIR / "pilot_clean.csv",
    }
    out_paths["json"].write_text(json.dumps(clean, indent=2, ensure_ascii=False), encoding="utf-8")

    # flat CSV (lists joined, provenance string preserved)
    csv_fields = ["game_id","game_title","release_date","release_date_epoch","steam_appid",
                  "primary_genre","all_genres","themes","theme_ids","keywords","game_modes",
                  "player_perspective","summary",
                  "concept_category","world_setting","game_structure","main_gameplay",
                  "total_positive","total_negative","total_reviews","review_participation",
                  "review_score","review_score_desc","player_count","steam_fetch_error",
                  "legacy_port","release_within_30d_of_collection","collection_date",
                  "steam_review_url","steam_player_url","access_condition","data_limitation_note",
                  "platforms_confirmed","platform_pc","playstation_release","xbox_release",
                  "nintendo_release","age_rating","price","igdb_url","igdb_cover"]
    with open(out_paths["csv"], "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=csv_fields, extrasaction="ignore")
        w.writeheader()
        for r in clean:
            row = dict(r)
            for k in ("all_genres","themes","keywords","game_modes","player_perspective"):
                row[k] = "; ".join(row.get(k) or [])
            row["theme_ids"] = ";".join(str(x) for x in (row.get("theme_ids") or []))
            w.writerow({k: row.get(k) for k in csv_fields})

    write_report(clean, val, raw, ts_slug, date_str, out_paths)

    print(f"clean JSON : {out_paths['json']}")
    print(f"clean CSV  : {out_paths['csv']}")
    print(f"report     : {out_paths['report']}")
    print(f"records    : {len(clean)}")
    print("category   :", dict(Counter(r["concept_category"] for r in clean)))
    print("world_set  :", dict(Counter(r["world_setting"] for r in clean)))
    print("issues     :", len(val["issues"]), "(errors:", sum(1 for i in val["issues"] if i[0]=="ERROR"), ")")


if __name__ == "__main__":
    main()
