# Verification Matrix

**Project:** 16-Bit Neo HK — Concept A vs Concept B (COMM7660 Phase 1)
**Last updated:** 2026-10-10
**Purpose:** every headline claim in the study is paired with the artifact that produced it, an *independent* check that could have falsified it, and a status. Modelled on the verification matrix in the Week 1 handout (slide 85).

**Status key:** `PASS` — checked and reconciled · `REVISE` — claim narrowed or corrected · `FAIL` — check did not clear, correction required · `PENDING` — runs with the model

---

## A · Sampling and frame claims

| # | Claim | Source artifact | Independent check | Status |
|---|---|---|---|---|
| A1 | The frame holds **239** concept-tagged PC games in the window | `collect_pilot_data.py` → `enumerate_concept_frame` | Recounted with the IGDB `/games/count` endpoint *and* by paginating `/games` and counting client-side; both agreed | PASS |
| A2 | Frame splits **88 Concept A / 146 Concept B / 5 both** | Same enumeration | Per-group counts recomputed in Python from the raw frame, not read from the run log | PASS |
| A3 | Window membership uses the **earliest PC date**, not `first_release_date` | `collect_pilot_data.py`, Decision 010 | For 6 named titles, both IGDB dates were pulled and inspected by hand (Glitchpunk: PC 2021-08-11 → 1.0 2024-10-16). The dual-date pattern was confirmed, not assumed | REVISE — first draw of 100 discarded (11 of 100 had pre-window PC exposure) |
| A4 | **0** sampled rows fall outside the release window | `data/raw/main_sample_20261010_131855.json` | Recomputed per row against 2024-10-09 → 2026-10-09 | PASS |
| A5 | Sample is balanced **50 Concept A / 50 Concept B** | Same file | Counted from the raw JSON, not the console summary | PASS |
| A6 | Sample contains **100 unique games** | Same file | Unique Steam app ids (100/100) **and** unique normalised titles — two independent keys | PASS |
| A7 | **14** candidates were rejected to reach 100 kept | `main_sample_20261010_131855_rejected.json` | Reconciled: 114 candidates drawn − 14 rejected = 100 kept | PASS |

## B · Steam identity and outcome claims

| # | Claim | Source artifact | Independent check | Status |
|---|---|---|---|---|
| B1 | Every sampled row is a Steam **base game** | `steam_app_type` field on each record | `check_steam_app_types.py` re-fetched every app id from the store and re-derived the type in a separate script from the collector | PASS (by construction — the gate is what rejected 2 DLC rows) |
| B2 | Every row has a measurable outcome | `total_reviews` per row | Counted non-null values: 100/100 | PASS |
| B3 | **21** rows have 0 reviews and this is a real measurement | Raw Steam `appreviews` response | Exposure recomputed per row: **18 of the 20** zeros in the preceding draw had ≥90 days of exposure; zeros balanced 11 A / 9 B. Nullifying them was tested and rejected — Decision 011 | REVISE — Decision 004 (zeros → null) retired |
| B4 | Steam `appdetails` validation is sound | `analysis/outputs/steam_apptype_check_2026-10-10.json` | A known-good single call was compared against the batch. The batch had returned empty for **all** app ids; adding `cc` and `l` fixed it. Without this probe the whole pass would have silently passed as "no data" | FAIL → corrected, then PASS |
| B5 | Descriptive gap: median reviews **6.5 (A)** vs **28.5 (B)**, n=50 each | Main sample | Medians and means recomputed from the raw JSON | PASS (descriptive only — carries no inferential weight yet) |

## C · Classification claims

| # | Claim | Source artifact | Independent check | Status |
|---|---|---|---|---|
| C1 | `cyberpunk` = IGDB **keyword 103**; `post-apocalyptic` = keyword 69 | `data/codebook.md`, all scripts | Re-queried `/v4/themes` and `/v4/keywords` directly | FAIL → corrected. The codebook had mapped **theme IDs 39/40**, which are Warfare/Party |
| C2 | Classification is deterministic, not a tag lottery | `concept_category` per row | Derived from the same keyword used for selection, so selection *is* classification | PASS |
| C3 | Games tagged with both concepts are held out of the contrast | Frame enumeration | 5 `both` rows counted and excluded from the 50/50 draw | PASS |
| C4 | Classification is reliable (inter-coder agreement) | `analysis/outputs/doublecoding_agreement_2026-10-10.md` | Two independent blinded coding passes on 20 titles (seed 4242), run in isolated contexts with the outcome and the answer key withheld | **REVISE** — κ = 0.403 (pass 1) / 0.366 (pass 2), both *fair*. Agreement is low, but **zero A-vs-B confusion in either pass**: every disagreement is the classifier including a title whose *setting* matches while its *gameplay* does not. The construct the classifier measures is therefore **setting**, not the conjunctive concept. Reported before reconciliation; a PM decision on relabelling vs tightening is open |
| C5 | The stored `keywords` field is not truncated in a way that biases coding | `data/clean/main_clean.json` | For all 8 disagreeing titles, the full IGDB keyword list was re-fetched and the concept keyword's position checked | PASS — the concept keyword sits at position 1–2 and was present in every packet. The low agreement is **not** an artefact of the collector's 20-name cap |

## D · Pilot artifacts (superseded but retained)

| # | Claim | Source artifact | Independent check | Status |
|---|---|---|---|---|
| D1 | Pilot clean dataset has **0 validation errors** | `analysis/outputs/validation_report_2026-10-09.md` | `validate_and_clean.py` — required fields, types, ranges, duplicates, anomalies | PASS |
| D2 | Pilot's low concept signal was a *discovery* failure, not a classifier failure | Pilot raw + IGDB frame counts | Only **1 of 20** pilot rows carried any cyberpunk/post-apocalyptic tag; the frame it was drawn from (`genres = Indie`) was re-queried | PASS — drove Decision 009 |

## E · Claims still to be verified (run with the model)

| # | Claim | Result |
|---|---|---|
| E1 | The setting coefficient and its 95% CI | **PASS** — β = −1.43, 95% CI [−2.52, −0.34], t(96) = −2.57, p = .010 (OLS on `log(1+reviews)`, HC3). Refit by hand via normal equations + HC3 and matched to **3.1e-14** on coefficients and **4.9e-15** on SEs, against a 1e-6 tolerance |
| E2 | Assumptions hold across the six families | **PARTIAL, documented** — Breusch–Pagan p = .260 (no heteroskedasticity evidence); Jarque–Bera p = .002 (residuals non-normal, covered by n = 100 for coefficient inference); max Cook's D = 0.193, below the conventional 0.5 concern level. Unit/independence and measurement passed; missingness/selection is a documented limitation |
| E3 | The result is robust to zeros and outliers | **REVISE** — zeros dropped: β = −1.54, p = .006 (holds). Outliers dropped (top 5%): β = −0.77, 95% CI [−1.74, 0.19], **p = .115 (does not hold)**. Negative binomial: β = −0.44, p = .053 (marginal). **The mean difference is amplified by a few big titles** |
| E4 | Effect size is decision-relevant | **PASS** — baseline median 28.5 reviews (post-apocalyptic-set); absolute difference 22.0 reviews, bootstrap 95% CI [1.0, 57.0]; relative ×3.9 for the median and ×4.2 for the adjusted mean. Reported together with uncertainty, never as a bare p-value |
| E5 | The tail is not the whole story | **PASS** — the rank test (Mann–Whitney U = 893, p = .0135) is significant on the raw counts, so the **typical** title differs too. The disagreement between the mean-based and rank-based checks is the finding: a robust central-tendency difference that the tail additionally amplifies |
| E6 | No claim exceeds the design | **PASS** — every downstream document uses association language and the setting construct; causal verbs removed |

---

## Sign-off

| Item | Recorded in |
|---|---|
| Student reviewed the sample | `logs/agent-execution-log.md` (Session 010) — ⬜ pending |
| Student approved the sample | Same — ⬜ pending |
