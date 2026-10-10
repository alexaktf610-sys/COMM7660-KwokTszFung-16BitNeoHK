#!/usr/bin/env python3
"""
make_doublecoding_packets.py — COMM7660 Phase 1
===============================================
Build the BLINDED packets for the independent double-coding pass the brief
requires:

    "Independently double-code a random 20% of titles, with a minimum of 20 or
     all titles when fewer exist. Report an appropriate agreement statistic
     before reconciliation and explain disagreements. AI coding must use actual
     source descriptions, not model memory; hide outcome values during feature
     coding where feasible."

Blinding rules enforced here:
  - the OUTCOME (`review_participation`, `total_reviews`, `player_count`,
    `review_score`) is stripped from every packet, so a coder cannot code
    toward the result;
  - the stored `concept_category` is stripped, so the coder cannot anchor on it;
  - only IGDB source description material is supplied — nothing about the game
    from general knowledge.

Two packets are produced, because they answer two different questions:

  pass1_rule_replication.json  — title + summary + genres + keywords.
      The coder has everything the collector had. Agreement here measures
      whether the classification rule is applied reproducibly.

  pass2_description_only.json  — the same rows with `keywords` REMOVED.
      The concept keywords (`cyberpunk`, `post-apocalyptic`) are the signal the
      classifier keys on, so withholding them forces a judgment from the game's
      own description. Agreement here measures whether the label survives
      without the tag that defines it — a validity check, not just a
      reproducibility one.

Reads:  data/clean/main_clean.json
Writes: analysis/outputs/doublecoding_pass1_rule_replication.json
        analysis/outputs/doublecoding_pass2_description_only.json
        analysis/outputs/doublecoding_answer_key.json   (kept separate — the
                                                         coders must not see it)

Run:  python3 analysis/scripts/make_doublecoding_packets.py [n]
"""

from __future__ import annotations

import datetime as dt
import json
import random
import sys
from pathlib import Path

CLEAN_PATH = Path("data/clean/main_clean.json")
OUT_DIR = Path("analysis/outputs")
SAMPLE_N = 20          # the brief's 20% of 100, and its minimum
SEED = 4242            # independent of the collection seed (42)

OUTCOME_FIELDS = ("review_participation", "log1p_review_participation",
                  "total_reviews", "total_positive", "total_negative",
                  "review_score", "review_score_desc", "player_count",
                  "concept_category", "concept_a_indicator")

INSTRUCTIONS = """You are coding video games for a media-analytics study.

For EACH game below, assign exactly one label describing which concept it belongs to.

CONCEPT A — cyberpunk mercenary linear action
  A future/cyberpunk urban setting. Corporate power, hacking, augmentation or
  body modification, a mercenary or hired-operative protagonist, a linear
  mission or chase structure, action/shooter combat.

CONCEPT B — post-apocalyptic scavenger treasure-hunt
  A ruined or post-collapse world. Scavenging, survival, salvage and trade,
  a relic or lost-bloodline mystery, semi-linear exploration, puzzle-solving
  or parkour traversal.

Allowed labels: "concept_a", "concept_b", "both", "neither"

RULES
- Use ONLY the text supplied for each game. Do not use anything you already
  know about the title from outside this packet.
- Score what the description SAYS, not what you assume the genre usually does.
- "both" only if the description genuinely carries BOTH concepts.
- "neither" if it carries neither.
- Base the decision on the description as a whole (setting + protagonist role
  + structure), not on one word.

Return ONLY a JSON array, one object per game, with no prose surrounding it:
[{"game_id": <int>, "label": "<concept_a|concept_b|both|neither>", "reason": "<one short sentence>"}]
"""


def redact(rec: dict) -> dict:
    out = {k: v for k, v in rec.items() if k not in OUTCOME_FIELDS}
    return out


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 and sys.argv[1].isdigit() else SAMPLE_N
    recs = json.loads(CLEAN_PATH.read_text(encoding="utf-8"))
    sample = random.Random(SEED).sample(recs, min(n, len(recs)))
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    base = []
    for r in sorted(sample, key=lambda x: x["game_id"]):
        base.append({
            "game_id": r["game_id"],
            "game_title": r["game_title"],
            "summary": (r.get("summary") or "").strip() or "(no summary supplied by the source)",
            "genres": r.get("all_genres") or [],
            "themes": r.get("themes") or [],
            "keywords": r.get("keywords") or [],
            "game_modes": r.get("game_modes") or [],
            "player_perspective": r.get("player_perspective") or [],
        })

    # pass 1: the collector's full material
    p1 = {"instructions": INSTRUCTIONS, "games": base}
    (OUT_DIR / "doublecoding_pass1_rule_replication.json").write_text(
        json.dumps(p1, indent=2, ensure_ascii=False), encoding="utf-8")

    # pass 2: same rows, concept keywords withheld
    p2_rows = []
    for g in base:
        h = dict(g)
        h["keywords"] = "(withheld for this pass)"
        p2_rows.append(h)
    p2 = {"instructions": INSTRUCTIONS, "games": p2_rows}
    (OUT_DIR / "doublecoding_pass2_description_only.json").write_text(
        json.dumps(p2, indent=2, ensure_ascii=False), encoding="utf-8")

    # answer key, kept in a separate file the coders are never given
    key = [{"game_id": r["game_id"], "title": r["game_title"],
            "stored_label": r["concept_category"]} for r in
           sorted(sample, key=lambda x: x["game_id"])]
    (OUT_DIR / "doublecoding_answer_key.json").write_text(
        json.dumps({"seed": SEED, "n": len(key), "rows": key}, indent=2, ensure_ascii=False),
        encoding="utf-8")

    from collections import Counter
    print(f"titles sampled : {len(base)} (seed {SEED})")
    print(f"stored labels  : {dict(Counter(k['stored_label'] for k in key))}")
    print("wrote:")
    for f in ("doublecoding_pass1_rule_replication.json",
              "doublecoding_pass2_description_only.json",
              "doublecoding_answer_key.json"):
        print(f"  analysis/outputs/{f}")
    # prove the outcome is gone from the packets
    leaked = [f for f in OUTCOME_FIELDS
              if any(f in g for g in p1["games"])]
    print(f"outcome leakage check: {'CLEAN' if not leaked else 'LEAKED ' + str(leaked)}")


if __name__ == "__main__":
    main()
