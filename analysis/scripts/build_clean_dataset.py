#!/usr/bin/env python3
"""
build_clean_dataset.py — COMM7660 Phase 1
=========================================
Build the clean ANALYSIS dataset for the 100-title main sample from the
read-only raw file, and emit the data-flow counts the brief requires
("report eligible, retrieved, matched, excluded, and analysed counts, with
reasons").

Supersedes `validate_and_clean.py`, which encoded the retired decisions
(Entry 004 zeros->null, Entry 005 tag-rule classifier). Current rules:
  - Entry 009: concept_category comes from the IGDB concept KEYWORD
  - Entry 010: window membership = EARLIEST PC date
  - Entry 011: a Steam review count of 0 is a VALID measurement

Reads:  data/raw/main_sample_*.json            (read-only, never modified)
        data/raw/main_sample_*_rejected.json   (the rejected-candidate log)
Writes: data/clean/main_clean.json             (full fidelity)
        data/clean/main_clean.csv              (flat, analysis-ready)
        analysis/outputs/data_flow_and_validation_<date>.md

Run:  python3 analysis/scripts/build_clean_dataset.py
"""

from __future__ import annotations

import csv
import datetime as dt
import glob
import json
import math
import re
import sys
from collections import Counter
from pathlib import Path

# ── CONFIG ────────────────────────────────────────────────────────────────────
RAW_GLOB = "data/raw/main_sample_*.json"
TIER_PATH = Path("data/clean/production_tier.json")
CLEAN_DIR = Path("data/clean")
REPORT_DIR = Path("analysis/outputs")

WINDOW_START = dt.date(2024, 10, 9)
WINDOW_END = dt.date(2026, 10, 9)
COLLECTION_DATE = dt.date(2026, 10, 10)

# Frame size, measured by enumerating the IGDB concept frame on 2026-10-10
# (collect_pilot_data.py -> enumerate_concept_frame). Provenance: Decision 010.
FRAME_N = 239
FRAME_BY_CONCEPT = {"concept_a": 88, "concept_b": 146, "both": 5}

# Fields that are manual-entry in the codebook and not machine-collected.
MANUAL_NULL_FIELDS = ["platforms_confirmed", "platform_pc", "playstation_release",
                      "xbox_release", "nintendo_release", "age_rating", "price"]


# ── HELPERS ───────────────────────────────────────────────────────────────────
def split_list(field) -> list[str]:
    if not field:
        return []
    if isinstance(field, list):
        return [str(x).strip() for x in field if str(x).strip()]
    return [p.strip() for p in str(field).split(";") if p.strip()]


def norm_title(t: str | None) -> str:
    """Normalise a title for duplicate detection (strips store-edition suffixes)."""
    t = re.sub(r"[^a-z0-9 ]", "", (t or "").lower())
    t = re.sub(r"\b(collectors?|ultimate|deluxe|definitive|premium|gold|enhanced|"
               r"complete|remastered|edition|the)\b", "", t)
    return re.sub(r"\s+", " ", t).strip()


def parse_iso(s):
    try:
        return dt.date.fromisoformat(s)
    except (TypeError, ValueError):
        return None


# ── TRANSFORM ─────────────────────────────────────────────────────────────────
def transform(rec: dict) -> dict:
    out = dict(rec)  # copy; raw file untouched

    pc_date = parse_iso(rec.get("release_date_str"))
    out["release_date"] = pc_date.isoformat() if pc_date else None

    # Exposure window: the outcome accrues from the day the Steam page opened.
    if pc_date:
        out["days_since_pc_release"] = (COLLECTION_DATE - pc_date).days
    else:
        out["days_since_pc_release"] = None

    # Decision 011: 0 is a valid count, so review_participation == total_reviews.
    tr = rec.get("total_reviews")
    out["review_participation"] = tr if isinstance(tr, int) and tr >= 0 else None
    out["log1p_review_participation"] = (
        round(math.log1p(tr), 6) if isinstance(tr, int) and tr >= 0 else None
    )

    # Typing for analysis
    out["all_genres"] = split_list(rec.get("all_genres"))
    out["themes"] = split_list(rec.get("themes"))
    out["keywords"] = split_list(rec.get("keywords"))
    out["game_modes"] = split_list(rec.get("game_modes"))
    out["player_perspective"] = split_list(rec.get("player_perspective"))

    # Model-ready indicator for the primary contrast.
    # Decision 012: this variable measures the title's SETTING affiliation, not the
    # full concept (setting + play structure), so it is aliased to an
    # analysis-facing name that says what it is.
    out["setting_category"] = rec.get("concept_category")
    out["concept_a_indicator"] = 1 if rec.get("concept_category") == "concept_a" else 0

    # Decision 010 audit fields
    out["early_access"] = bool(rec.get("early_access"))
    out["first_release_date"] = rec.get("first_release_date")

    # Decision 007: flag titles whose ORIGINAL release predates the window while
    # their PC release falls inside it — i.e. a port or re-release to Steam, not
    # a genuinely new title. Decision 010 makes such rows *includable* (membership
    # keys on the earliest PC date), so the flag is what keeps them auditable
    # rather than silently treated as new releases.
    _frd = parse_iso(rec.get("first_release_date"))
    out["legacy_port"] = bool(_frd and _frd < WINDOW_START)
    out["years_since_original_release"] = (
        (COLLECTION_DATE - _frd).days // 365 if _frd else None
    )

    # Provenance
    appid = rec.get("steam_appid")
    out["steam_review_url"] = (
        f"https://store.steampowered.com/appreviews/{appid}?json=1&language=all" if appid else None
    )
    out["access_condition"] = "public_api (Steam); igdb_twitch_oauth_noncommercial (IGDB)"
    out["raw_title_normalised"] = norm_title(rec.get("game_title"))

    for f in MANUAL_NULL_FIELDS:
        out.setdefault(f, None)

    # Per-record limitation notes
    notes = []
    if not appid:
        notes.append("no Steam App ID")
    if tr == 0:
        notes.append("zero Steam reviews; kept as a valid count (Decision 011)")
    if out["days_since_pc_release"] is not None and out["days_since_pc_release"] < 30:
        notes.append(f"<30 days of Steam exposure ({out['days_since_pc_release']}d); review count may be immature")
    if out["early_access"]:
        notes.append("shipped in early access before entering the window")
    if out["legacy_port"]:
        notes.append(f"original release {rec.get('first_release_date')} predates the window — "
                     f"PC/Steam release is a port or re-release (Decision 007)")
    out["data_limitation_note"] = "; ".join(notes) if notes else "none"

    return out


# ── VALIDATION ────────────────────────────────────────────────────────────────
def validate(clean: list[dict]) -> list[tuple[str, str]]:
    issues: list[tuple[str, str]] = []

    ids = [r["game_id"] for r in clean]
    for k, v in Counter(ids).items():
        if v > 1:
            issues.append(("ERROR", f"duplicate game_id: {k}"))

    apps = [r["steam_appid"] for r in clean if r.get("steam_appid")]
    for k, v in Counter(apps).items():
        if v > 1:
            issues.append(("ERROR", f"duplicate steam_appid: {k}"))

    titles = [r["raw_title_normalised"] for r in clean]
    for k, v in Counter(titles).items():
        if v > 1:
            issues.append(("ERROR", f"duplicate normalised title: {k!r}"))

    for r in clean:
        t = r.get("game_title")
        if r.get("steam_app_type") != "game":
            issues.append(("ERROR", f"{t}: steam_app_type is {r.get('steam_app_type')!r}, not 'game'"))
        rp = r.get("review_participation")
        if rp is None:
            issues.append(("ERROR", f"{t}: review_participation is null"))
        elif not isinstance(rp, int) or rp < 0:
            issues.append(("ERROR", f"{t}: review_participation is not a non-negative int"))
        rd = parse_iso(r.get("release_date"))
        if rd is None:
            issues.append(("ERROR", f"{t}: unparseable release_date"))
        elif not (WINDOW_START <= rd <= WINDOW_END):
            issues.append(("ERROR", f"{t}: PC release {rd} outside window"))
        cc = r.get("concept_category")
        if cc not in ("concept_a", "concept_b"):
            issues.append(("ERROR", f"{t}: concept_category is {cc!r}; the contrast needs A or B"))
        if r.get("days_since_pc_release") is not None and r["days_since_pc_release"] < 0:
            issues.append(("ERROR", f"{t}: negative exposure days"))

    return issues


# ── REPORT ────────────────────────────────────────────────────────────────────
def write_report(clean, issues, rejected, raw_name, rejected_name, out_paths, date_str):
    L = []
    A = L.append
    analysed = len(clean)
    excluded = len(rejected)
    retrieved = analysed + excluded
    reasons = Counter(r.get("reason", "unknown") for r in rejected)

    A("# Data Flow and Validation Report — Main Sample")
    A("")
    A(f"**Date:** {date_str}  ")
    A(f"**Input (read-only):** `data/raw/{raw_name}`  ")
    A(f"**Rejected log:** `data/raw/{rejected_name}`  ")
    A(f"**Outputs:** `{out_paths['json']}`, `{out_paths['csv']}`  ")
    A("")
    A("---")
    A("")
    A("## 1. Data flow (the brief requires these counts, with reasons)")
    A("")
    A("| Stage | n | Definition / reason |")
    A("|---|---|---|")
    A(f"| **Eligible** (frame) | {FRAME_N} | Concept-tagged PC games whose earliest PC release falls in "
      f"{WINDOW_START} → {WINDOW_END}. Frame composition: "
      f"{FRAME_BY_CONCEPT['concept_a']} cyberpunk, {FRAME_BY_CONCEPT['concept_b']} post-apocalyptic, "
      f"{FRAME_BY_CONCEPT['both']} tagged both (held out of the contrast) |")
    A(f"| **Retrieved** (drawn candidates) | {retrieved} | Seeded balanced draw (seed 42), drawn until "
      f"{analysed} rows passed every gate |")
    A(f"| **Matched** | {analysed} | Resolved to a Steam app id and confirmed `type == \"game\"` |")
    A(f"| **Excluded** | {excluded} | " +
      " · ".join(f"{v} × {k}" for k, v in reasons.most_common()) + " |")
    A(f"| **Analysed** | {analysed} | 50 Concept A / 50 Concept B |")
    A("")
    A("```")
    A(f"eligible {FRAME_N}  ->  retrieved {retrieved}  ->  matched {analysed}  "
      f"->  excluded {excluded}  ->  analysed {analysed}")
    A("```")
    A("")
    A("**Why the exclusions matter.** The 10 titles with no Steam link in IGDB skew small, new and "
      "niche — the same population that dominates Concept A. The loss to validation is therefore not "
      "random, and is documented as a selection limitation rather than treated as noise.")
    A("")
    A("## 2. Transformations applied")
    A("")
    A("| # | Field | Transformation | Authority |")
    A("|---|---|---|---|")
    A("| 1 | `release_date` | epoch/`release_date_str` → canonical ISO `YYYY-MM-DD` (earliest PC date) | Entry 010 |")
    A("| 2 | `days_since_pc_release` | `collection_date − release_date` in days — the exposure clock | Entry 010 |")
    A("| 3 | `review_participation` | `= total_reviews`, **zeros kept** | Entry 011 |")
    A("| 4 | `log1p_review_participation` | `log(1 + review_participation)` — primary model outcome | Entry 011 |")
    A("| 5 | `setting_category` | analysis-facing alias — the variable measures **setting**, not the full concept | Entry 012 |")
    A("| 6 | `concept_a_indicator` | 1 for cyberpunk-set, 0 for post-apocalyptic-set | Entry 009 / 012 |")
    A("| 7 | `concept_category` | kept from the collection keyword classifier (not recomputed) | Entry 009 |")
    A("| 8 | list fields | semicolon-string → `list[str]` | codebook types |")
    A("| 9 | `raw_title_normalised` | edition suffixes stripped, for duplicate detection | Entry 009 |")
    A("| 10 | provenance | `steam_review_url`, `access_condition`, `data_limitation_note` | codebook |")
    A("")
    A("## 3. Validation checks")
    A("")
    errs = [i for i in issues if i[0] == "ERROR"]
    checks = [
        ("Unique `game_id`", not any("duplicate game_id" in m for _, m in issues)),
        ("Unique `steam_appid`", not any("duplicate steam_appid" in m for _, m in issues)),
        ("Unique normalised title", not any("duplicate normalised title" in m for _, m in issues)),
        ("Every row is a Steam base game", not any("steam_app_type" in m for _, m in issues)),
        ("Outcome present on every row", not any("review_participation" in m for _, m in issues)),
        ("Non-negative integer outcome", not any("non-negative int" in m for _, m in issues)),
        ("PC release inside the window", not any("outside window" in m for _, m in issues)),
        ("Every row is Concept A or B", not any("concept_category is" in m for _, m in issues)),
        ("No negative exposure", not any("negative exposure" in m for _, m in issues)),
    ]
    A("| Check | Result |")
    A("|---|---|")
    for name, ok in checks:
        A(f"| {name} | {'**PASS**' if ok else '**FAIL**'} |")
    A("")
    A(f"**{len(errs)} error(s).**" + ("" if not errs else " Details:"))
    if errs:
        A("")
        A("| Severity | Detail |")
        A("|---|---|")
        for sev, msg in issues:
            A(f"| {sev} | {msg} |")
    A("")
    A("## 4. Composition of the analysed sample (n=%d)" % analysed)
    A("")
    cats = Counter(r["concept_category"] for r in clean)
    A("| Concept | n | zero-review rows | median reviews | mean reviews | max |")
    A("|---|---|---|---|---|---|")
    import statistics as st
    for c in ("concept_a", "concept_b"):
        g = [r for r in clean if r["concept_category"] == c]
        rev = [r["review_participation"] for r in g]
        A(f"| {c} | {len(g)} | {sum(1 for v in rev if v == 0)} | {st.median(rev):g} | "
          f"{st.mean(rev):.0f} | {max(rev)} |")
    A("")
    ex = [r["days_since_pc_release"] for r in clean if r["days_since_pc_release"] is not None]
    A(f"- Exposure (days since PC release): min **{min(ex)}**, median **{int(st.median(ex))}**, max **{max(ex)}**")
    A(f"- Early-access titles: **{sum(1 for r in clean if r['early_access'])}**")
    lp = [r for r in clean if r.get("legacy_port")]
    A(f"- **Legacy ports (Decision 007): {len(lp)}** — titles whose original release predates the window "
      f"while their PC release falls inside it. Kept and flagged rather than excluded, so the re-release "
      f"is auditable: " + ("; ".join(f"{r['game_title']} ({r['first_release_date']})" for r in lp) if lp else "none"))
    A(f"- Rows with <30 days exposure: **{sum(1 for r in clean if (r['days_since_pc_release'] or 999) < 30)}**")
    A("")
    A("## 5. Known limitations carried into the clean dataset")
    A("")
    A("- `platforms_confirmed`, `platform_pc`, `playstation_release`, `xbox_release`, "
      "`nintendo_release`, `age_rating` and `price` are manual-entry codebook fields and are null here.")
    A("- `review_participation` is a proxy for review activity — not sales, revenue or player counts.")
    A("- **The contrast is a SETTING contrast, not a concept contrast (Decision 012).** An independent "
      "double-coding pass returned κ = 0.37–0.40 with **zero A-versus-B confusion**, so the groups are "
      "genuinely distinct — but the classifier admits titles whose gameplay differs from the concept's "
      "definition (a geopolitics simulator tagged `cyberpunk`, a 3v3 football game, a cozy diorama builder). "
      "No claim about gameplay mechanics may be made from this variable.")
    A("- The frame is an IGDB keyword frame, so weakly-tagged titles are invisible to the study.")
    A("- Cross-sectional: supports association, not causation.")
    A("")
    A("---")
    A("")
    A("*Generated by `analysis/scripts/build_clean_dataset.py`. Raw data was not modified.*")

    out_paths["report"] = REPORT_DIR / f"data_flow_and_validation_{date_str}.md"
    out_paths["report"].write_text("\n".join(L) + "\n", encoding="utf-8")


# ── MAIN ──────────────────────────────────────────────────────────────────────
def main():
    cands = [p for p in glob.glob(RAW_GLOB) if not p.endswith("_rejected.json")]
    if not cands:
        sys.exit(f"no main sample found matching {RAW_GLOB}")
    raw_path = Path(sorted(cands)[-1])
    rej_path = raw_path.with_name(raw_path.stem + "_rejected.json")

    raw = json.loads(raw_path.read_text(encoding="utf-8"))
    rejected = json.loads(rej_path.read_text(encoding="utf-8")) if rej_path.exists() else []
    if not rejected:
        print(f"  warning: no rejected log at {rej_path}; the flow table will understate the retrieved count")

    CLEAN_DIR.mkdir(parents=True, exist_ok=True)
    REPORT_DIR.mkdir(parents=True, exist_ok=True)

    clean = [transform(r) for r in raw]

    # Merge the production-tier control (fetched separately, since the main
    # collector did not query involved_companies).
    tiers = {}
    if TIER_PATH.exists():
        raw_tiers = json.loads(TIER_PATH.read_text(encoding="utf-8"))
        tiers = {int(k): v for k, v in raw_tiers.items()}
    else:
        print(f"  warning: {TIER_PATH} missing — production_tier will be null")
    for r in clean:
        r["production_tier"] = tiers.get(r["game_id"], "unknown")
        r["major_publisher"] = 1 if r["production_tier"] in ("aa", "aaa") else 0

    issues = validate(clean)
    errors = [i for i in issues if i[0] == "ERROR"]
    if errors:
        print(f"  {len(errors)} validation ERROR(s):")
        for sev, msg in errors[:20]:
            print(f"    {sev}: {msg}")

    date_str = dt.date.today().isoformat()
    out_paths = {"json": CLEAN_DIR / "main_clean.json", "csv": CLEAN_DIR / "main_clean.csv"}
    out_paths["json"].write_text(json.dumps(clean, indent=2, ensure_ascii=False), encoding="utf-8")

    csv_fields = ["game_id", "game_title", "release_date", "first_release_date",
                  "steam_appid", "steam_app_type", "appid_source",
                  "concept_category", "setting_category", "concept_a_indicator", "early_access",
                  "production_tier", "major_publisher", "legacy_port", "years_since_original_release",
                  "primary_genre", "all_genres", "themes", "keywords", "game_modes",
                  "player_perspective", "summary",
                  "total_positive", "total_negative", "total_reviews",
                  "review_participation", "log1p_review_participation",
                  "review_score", "review_score_desc", "player_count",
                  "days_since_pc_release", "collection_date",
                  "steam_review_url", "access_condition", "data_limitation_note",
                  "raw_title_normalised", "igdb_url", "igdb_cover"]
    with open(out_paths["csv"], "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=csv_fields, extrasaction="ignore")
        w.writeheader()
        for r in clean:
            row = dict(r)
            for k in ("all_genres", "themes", "keywords", "game_modes", "player_perspective"):
                row[k] = "; ".join(row.get(k) or [])
            w.writerow({k: row.get(k) for k in csv_fields})

    write_report(clean, issues, rejected, raw_path.name, rej_path.name, out_paths, date_str)

    print(f"clean JSON : {out_paths['json']}")
    print(f"clean CSV  : {out_paths['csv']}")
    print(f"report     : {out_paths['report']}")
    print(f"records    : {len(clean)}")
    print(f"concept    : {dict(Counter(r['concept_category'] for r in clean))}")
    print(f"outcome    : {sum(1 for r in clean if r['review_participation'] is not None)}/{len(clean)} non-null, "
          f"{sum(1 for r in clean if r['review_participation'] == 0)} zeros")
    print(f"errors     : {len(errors)}")


if __name__ == "__main__":
    main()
