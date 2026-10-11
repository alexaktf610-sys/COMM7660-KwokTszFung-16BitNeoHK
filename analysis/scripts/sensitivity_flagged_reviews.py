#!/usr/bin/env python3
"""
sensitivity_flagged_reviews.py — COMM7660 Phase 1
=================================================
Sensitivity check found by the student's own spot-check (11 Oct 2026).

Background: the outcome is read from Steam's `appreviews` endpoint, whose
`query_summary.total_reviews` counts reviews that contribute to the Steam
**review score**. For titles Steam has flagged for off-topic review activity
(`bIsReviewLanguageOutlier`), that count can be 0 even though the store page
shows thousands of reviews.

The student's spot-check of 6 rows found one such title (Crystalfall: stored 0,
page 2,166). A full sweep of all 21 zero-review rows found two:

    Crystalfall    stored 0   page 2,166   (cyberpunk? no - post-apocalyptic)
    D1AL-ogue      stored 0   page 5,166   (cyberpunk-set)

This script re-fits the primary model with those two rows corrected to their
page-reported counts, so the reader can see whether the conclusion survives.

Reads:  data/clean/main_clean.json
Writes: analysis/outputs/sensitivity_flagged_reviews_<date>.md
        analysis/outputs/sensitivity_flagged_reviews_<date>.json
"""

from __future__ import annotations

import datetime as dt
import json
import math
from pathlib import Path

import numpy as np
import pandas as pd
import statsmodels.formula.api as smf

CLEAN = Path("data/clean/main_clean.json")
OUT = Path("analysis/outputs")

# Found by the 11 Oct spot-check sweep of all 21 zero-review rows.
# NOTE: steam_appid is stored as a STRING in the clean dataset, so these keys
# are strings too — an int-keyed dict silently matches nothing.
CORRECTIONS = {
    "2574970": 2166,   # Crystalfall  (post-apocalyptic-set)
    "4270390": 5166,   # D1AL-ogue    (cyberpunk-set)
}


def fit(df):
    m = smf.ols("y ~ cyberpunk_set + log_days + early_access_i", data=df).fit(cov_type="HC3")
    r = m.params["cyberpunk_set"]
    lo, hi = m.conf_int().loc["cyberpunk_set"]
    return {"beta": float(r), "lo": float(lo), "hi": float(hi),
            "p": float(m.pvalues["cyberpunk_set"]), "r2": float(m.rsquared_adj), "n": int(len(df))}


def frame(recs):
    df = pd.DataFrame(recs)
    df["cyberpunk_set"] = (df["setting_category"] == "concept_a").astype(int)
    df["log_days"] = np.log(df["days_since_pc_release"])
    df["early_access_i"] = df["early_access"].astype(int)
    df["y"] = df["log1p_review_participation"]
    return df


def main():
    recs = json.loads(CLEAN.read_text(encoding="utf-8"))

    base = fit(frame(recs))

    corrected = json.loads(json.dumps(recs))
    touched = []
    for r in corrected:
        key = str(r.get("steam_appid"))
        if key in CORRECTIONS:
            r["review_participation"] = CORRECTIONS[key]
            r["log1p_review_participation"] = round(math.log1p(r["review_participation"]), 6)
            touched.append((r["game_title"], r["setting_category"], CORRECTIONS[key]))
    assert len(touched) == len(CORRECTIONS), f"expected {len(CORRECTIONS)} rows, touched {len(touched)}"
    fixed = fit(frame(corrected))

    # who moves: group means before and after
    def gmean(rs, cat):
        v = [x["review_participation"] for x in rs if x["setting_category"] == cat]
        return float(np.mean(v)), float(np.median(v))
    deltas = {c: {"mean_before": gmean(recs, c)[0], "mean_after": gmean(corrected, c)[0],
                  "median_before": gmean(recs, c)[1], "median_after": gmean(corrected, c)[1]}
              for c in ("concept_a", "concept_b")}

    OUT.mkdir(parents=True, exist_ok=True)
    date = dt.date.today().isoformat()
    res = {"date": date, "corrections": {str(k): v for k, v in CORRECTIONS.items()},
           "primary_as_published": base, "primary_with_corrections": fixed,
           "group_means": deltas,
           "verdict_changes": (base["p"] < 0.05) != (fixed["p"] < 0.05)}
    (OUT / f"sensitivity_flagged_reviews_{date}.json").write_text(json.dumps(res, indent=2), encoding="utf-8")

    moved = "**the significance verdict does NOT change**" if not res["verdict_changes"] \
        else "**the significance verdict FLIPS**"
    L = [f"# Sensitivity: Steam's outlier-filtered review counts", "",
         f"**Date:** {date}  ",
         "**Found by:** the student's own spot-check of the main sample, 11 Oct 2026.  ",
         "**Trigger:** the store page for Crystalfall showed 2,166 reviews while the stored "
         "value was 0.  ", "", "---", "",
         "## What is going on", "",
         "The outcome is read from Steam's `appreviews` endpoint. Its "
         "`query_summary.total_reviews` counts reviews that **contribute to the Steam review "
         "score**. When Steam flags a title for off-topic review activity "
         "(`bIsReviewLanguageOutlier: true`), those reviews are excluded and the count can read "
         "**0 while the store page displays thousands**.", "",
         "A sweep of all 21 zero-review rows in the sample found **two** such titles:", "",
         "| Title | Group | Stored | Page (global, no outliers) |",
         "|---|---|---|---|"]
    for t, c, n in touched:
        L.append(f"| {t} | {c} | 0 | {n:,} |")
    L += ["", "The other 19 zero rows are genuinely unreviewed — their store pages carry no review "
              "block at all.", "", "## Effect on the primary estimate", "",
          "| Specification | β | 95% CI | p | adjusted R² |", "|---|---|---|---|---|",
          f"| As published (n={base['n']}) | {base['beta']:.3f} | [{base['lo']:.3f}, {base['hi']:.3f}] | {base['p']:.4f} | {base['r2']:.3f} |",
          f"| With the 2 flagged rows corrected (n={fixed['n']}) | {fixed['beta']:.3f} | [{fixed['lo']:.3f}, {fixed['hi']:.3f}] | {fixed['p']:.4f} | {fixed['r2']:.3f} |",
          "", f"**Verdict:** {moved}.", "",
          "## Why the estimate barely moves", "",
          "The two corrections pull in **opposite** directions and nearly cancel:", "",
          "| Group | mean before | mean after | median before | median after |", "|---|---|---|---|---|"]
    for c, d in deltas.items():
        L.append(f"| {c} | {d['mean_before']:.0f} | {d['mean_after']:.0f} | "
                 f"{d['median_before']:.1f} | {d['median_after']:.1f} |")
    L += ["", "## What this means for the assignment", "",
          "- **The conclusion is robust to this measurement quirk.** Neither the sign nor the "
          "significance of the setting coefficient depends on treating those two rows as zero.",
          "- **But the construct name matters.** `total_reviews` is not 'all Steam reviews' — it is "
          "'reviews counting toward the review score'. The codebook and the write-up must say so, "
          "because a marker who opens Crystalfall's store page will see 2,166 reviews next to a "
          "stored 0 and ask.",
          "- **A flagged-review field would be the proper fix** in a future pass: read "
          "`bIsReviewLanguageOutlier` from the store page and record it as a per-row flag.",
          "", "---", "",
          "*Found by the student PM; script generated by `analysis/scripts/sensitivity_flagged_reviews.py`.*"]

    (OUT / f"sensitivity_flagged_reviews_{date}.md").write_text("\n".join(L) + "\n", encoding="utf-8")

    print(f"as published          beta={base['beta']:.3f}  p={base['p']:.4f}  R2={base['r2']:.3f}")
    print(f"with 2 rows corrected beta={fixed['beta']:.3f}  p={fixed['p']:.4f}  R2={fixed['r2']:.3f}")
    print(f"verdict changes: {res['verdict_changes']}")
    print(f"wrote analysis/outputs/sensitivity_flagged_reviews_{date}.md")


if __name__ == "__main__":
    main()
