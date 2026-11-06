#!/usr/bin/env python3
"""
check_primary_estimate.py — Table 6, "Analytical correctness"
==============================================================

Assignment_One.pdf, Table 6, page 24:

    Analytical correctness
    A checked estimate or calculation is reproduced from frozen permitted inputs
    within a justified tolerance. Never require a statistically significant result
    as a software test.

This is that check, run in CI on every push.

It refits the Phase 1 primary model from `data/clean/main_clean.json` — which is
frozen and never modified — and compares the `cyberpunk_set` coefficient to the one
recorded in `analysis/outputs/model_results_2026-10-10.json`.

What it asserts, and what it deliberately does not:

  asserts   the estimate reproduces to 1e-9 from the frozen inputs
  asserts   the sample size is still 100
  does NOT  assert the estimate is significant, large, or has any particular sign.
            A statistically significant result is not a software test, and pinning
            p < .05 here would make the suite fail on a correct re-analysis.

Tolerance: 1e-9 on a coefficient of magnitude ~1.4 is about 7 significant figures.
Looser than bit-exact, so a different BLAS or a statsmodels patch release does not
fail the build for rounding; far tighter than any substantive change, so a real
alteration to the data or the specification cannot pass. If the model is *meant* to
change, this file and the recorded values change with it — in a commit that says why.

Run:  .venv/bin/python analysis/scripts/check_primary_estimate.py
Exit: 0 pass, 1 fail.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "analysis" / "scripts"))

from run_model import build_frame, fit_ols  # noqa: E402

RECORDED = ROOT / "analysis" / "outputs" / "model_results_2026-10-10.json"
TOLERANCE = 1e-9
TERM = "cyberpunk_set"
EXPECTED_N = 100


def recorded() -> dict:
    with open(RECORDED) as fh:
        return json.load(fh)


def main() -> int:
    rec = recorded()
    row = next((r for r in rec["model1"] if r["term"] == TERM), None)
    if row is None:
        print(f"FAIL  no '{TERM}' term in the recorded model1")
        return 1

    expected_beta = row["beta"]
    expected_n = rec["n"]

    df = build_frame()
    if len(df) != expected_n:
        print(f"FAIL  clean data has {len(df)} rows, the frozen analysis used {expected_n}")
        return 1

    model = fit_ols(df)
    actual_beta = float(model.params[TERM])
    delta = abs(actual_beta - expected_beta)

    print(f"  term        {TERM}")
    print(f"  recorded    {expected_beta:.12f}")
    print(f"  recomputed  {actual_beta:.12f}")
    print(f"  |delta|     {delta:.3e}   (tolerance {TOLERANCE:.0e})")
    print(f"  n           {len(df)}")

    if delta > TOLERANCE:
        print("FAIL  the estimate does not reproduce from the frozen inputs")
        return 1

    # Not asserted: significance, sign, or magnitude. Only reproduction.
    print("PASS  the recorded estimate reproduces from the frozen inputs")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
