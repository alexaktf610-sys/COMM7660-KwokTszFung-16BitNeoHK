# Analysis Model — Conceptual and Statistical Specification

**Project:** 16-Bit Neo HK — Concept A vs Concept B (COMM7660 Phase 1)
**Author:** Kwok Tsz Fung (25496743) · **Status:** FROZEN plan, model not yet fitted
**Supporting documents:** `docs/phase1-working-plan.md` (frozen 2026-10-10) · `docs/existing-games-comparison-plan.md` v1.2 · `docs/verification-matrix.md` · `docs/decision-log.md`

---

## 1 · Analytic brief

The ten-line specification the Week 1 handout asks for, so an agent cannot guess the intent.

| # | Element | Value |
|---|---|---|
| 1 | **Decision to support** | Which of two game concepts — A (cyberpunk mercenary linear action) or B (post-apocalyptic scavenger treasure-hunt) — should the 16-Bit Neo HK prototype be built around? |
| 2 | **Population / audience** | PC games released on Steam, aimed at players aged 12+ who play 16-bit style action and exploration games |
| 3 | **Unit of analysis** | **One game title** (not one player, not one game session) |
| 4 | **Primary outcome and definition** | `review_participation` = total Steam review count for the title, as at collection (2026-10-10). A zero is a valid value |
| 5 | **Comparison / predictors** | Primary: `setting_category` (cyberpunk-set vs post-apocalyptic-set). Controls: `log(days since PC release)`, `early_access`, `production_tier` |
| 6 | **Design and time ordering** | Observational, cross-sectional. Release date precedes review accumulation — no reverse causality |
| 7 | **Data-quality rules** | Raw data read-only; rows must be base games (`steam_app_type == "game"`), unique app id and unique normalised title; PC release inside the window |
| 8 | **Candidate method and assumptions** | Primary: OLS on `log(1 + review_participation)` with HC3 robust SEs. Robustness: negative binomial. Assumptions and their checks are §5 |
| 9 | **Required verification** | Second-implementation refit, six-family assumption evidence, sensitivity to zeros and outliers, effect size reported with uncertainty (`docs/verification-matrix.md` §E) |
| 10 | **Deliverable and prohibited claims** | Decision memo + PRD + 1,000–1,200-word report. **Prohibited:** any causal verb ("causes", "drives", "leads to"), any sales/revenue/player-count claim from review counts, any claim beyond the 2024-10-09 → 2026-10-09 PC window |

**When to stop:** if the assumption evidence fails or the two implementations disagree beyond tolerance, stop and report the discrepancy rather than fitting a third variant until something significant appears.

---

## 2 · Conceptual model

The mechanism the literature suggests, and what the data can and cannot see.

```
        CONCEPT (setting + core loop)
   A: cyberpunk mercenary, linear action
   B: post-apocalyptic scavenger, treasure-hunt
                    │
                    │  identity work / safe-space processing
                    │  (Viegas 2025; Pérez-Latorre 2019)
                    ▼
          PLAYER ENGAGEMENT  ── observed only through ──►  STEAM REVIEW ACTIVITY
                    ▲                                              │
                    │                                              ▼
        ┌───────────┴───────────┐                        review_participation
        │ confounds the design  │                        (count, ≥ 0)
        │ cannot remove:        │
        │ · production tier     │   ← measured, adjusted for
        │ · genre / mechanics   │   ← measured, not adjusted for
        │ · release maturity    │   ← measured, adjusted for
        │ · marketing spend     │   ← NOT observable (see §7)
        └───────────────────────┘
```

**Measurement level.** `concept_category` is **nominal**; `review_participation` is a **ratio** count with a true zero; `days since release` is ratio. A rank would carry order but not magnitude — no rank variables enter the model.

**What the model estimates.** The mean difference in log review activity between the two concept groups, holding release maturity and early-access status constant. It is an **association**, not an effect of setting.

---

## 3 · Statistical specification

**Primary model**

```
log(1 + review_participation_i) = β0
                               + β1 · cyberpunk_set_i      (primary coefficient)
                               + β2 · log(days_since_PC_release_i)
                               + β3 · early_access_i
                               + β4 · tier_AA_i + β5 · tier_AAA_i
                               + ε_i
```

- `cyberpunk_set` = 1 for a title tagged cyberpunk, 0 for one tagged post-apocalyptic. **β1 is the quantity of interest.** Because the outcome is `log(1 + y)`, `exp(β1)` approximates the multiplicative ratio in review counts between a typical post-apocalyptic-set title and a typical cyberpunk-set title, adjusted for the controls.

> **What β1 estimates — read this before interpreting it (Decision 012).** An independent double-coding pass returned κ = 0.37–0.40 with **zero A-versus-B confusion**, but the disagreements show the classifier admitting titles whose *setting* matches while their *gameplay* does not (a geopolitics simulator tagged `cyberpunk`, a 3v3 football game, a cozy diorama builder). The variable therefore measures **setting affiliation**, not the conjunctive concept defined in the working plan. β1 is the **difference in review activity between games set in a cyberpunk world and games set in a post-apocalyptic world** — not a statement about mechanics. No gameplay claim may be drawn from this coefficient.
- **Why `log(1 + y)`:** review counts run 0 → 107,546 with 21 zeros and heavy right skew. The log transform makes the mean a meaningful summary and bounds the influence of the single 107k-review title. `+1` keeps the zeros in the model (Decision 011) rather than deleting the bottom of the Concept A distribution.
- **Why robust SEs:** the two groups have unequal variance (SD 2.19 vs 3.18 in log units). HC3 standard errors do not assume homoskedasticity.
- **Why these controls:** release maturity is the one variable that mechanically drives review accumulation (span in sample: 10–719 days). Early access changes how long a store page has existed. Production tier is capacity to attract an audience — recorded per Decision 009 amending Entry 006.
- **Robustness:** negative binomial on the raw count, with `log(days)` as an offset. If β1 changes sign or materially changes magnitude, that discrepancy is reported, not buried.

---

## 4 · Inference plan (fixed **before** the model is inspected)

Following the Week 4 rule *"set the false-alarm rate before seeing results"*:

| Setting | Value | Rationale |
|---|---|---|
| α (Type I error rate) | **0.05**, two-sided | Conventional; the decision tolerates a 5% false-alarm risk |
| Power target | **0.80** | Conventional; balanced against the time budget |
| Smallest effect worth acting on | **≈3×** in typical review activity (ln 3 = 1.10 log units) | Below this, the two concepts are not different enough to outweigh the cost of switching the prototype concept |
| Multiplicity | No correction needed — **one** primary coefficient is tested. Any additional contrasts are labelled exploratory | Prevents an unstated fishing expedition |

### Power — and the honest warning

Computed from the observed pooled SD of `log1p(review_participation)` (**2.733**, from n=50/50):

| α | Power | Minimum detectable effect |
|---|---|---|
| 0.05 | 80% | **1.53 log units = ×4.6** |
| 0.05 | 90% | 1.77 log units = ×5.9 |
| 0.01 | 80% | 1.87 log units = ×6.5 |

**The sample can only reliably detect a difference of about ×4.6 or larger — and the decision threshold is ×3.** The study is therefore **underpowered for the effect that would actually justify acting**. Two honest consequences:

1. The observed descriptive gap (median 6.5 vs 28.5 reviews; group means 2.38 vs 3.90 in log units, a difference of 1.52 log units ≈ ×4.6) sits **right on the detection boundary**. A borderline p-value should be expected, and a non-significant result must not be read as "no difference" — only as "not detectable at this n".
2. The course treats this as planning, not failure: the frame still holds **88 Concept A** titles, so a draw of 88/88 = 176 is available and would lower the MDE to roughly **×3.2** — close to the decision threshold.

> **Open decision for the PM (recorded, not yet resolved):** keep n=100 as frozen, or enlarge to 176 before fitting. Enlarging now is legitimate planning — it happens **before** the model is inspected. Doing it after would not be.

---

## 5 · Assumption checks (six families, with the evidence each requires)

No boilerplate. Each row names the artifact that will be produced.

| Family | Assumption | Evidence to produce | In the build? |
|---|---|---|---|
| **Unit & independence** | One row = one title; no title appears twice; titles are not nested in a shared release event | Unique app id + unique normalised title (100/100 verified); duplicate audit | ✅ done |
| **Functional form** | The relationship between `log(days)` and `log1p(reviews)` is approximately linear | Added-variable plot / residual-vs-fitted plot for the continuous control | 🟡 with model |
| **Error structure** | Residual variance does not depend on fitted values; the two groups' variances differ | Residual-vs-fitted plot; Breusch–Pagan test; group SD comparison (2.19 vs 3.18) → HC3 SEs | 🟡 with model |
| **Measurement** | `review_participation` validly represents engagement; the grouping variable assigns correctly | Proxy limitation stated (§7). Grouping validity tested: independent double-coding returned κ = 0.403 / 0.366 with **zero A-vs-B confusion**, and the construct was narrowed to **setting** accordingly (Decision 012) | ✅ tested — and it changed the construct |
| **Missingness & selection** | No systematic reason a title lacks an outcome | 100/100 outcome coverage; **but** 10 candidates with no Steam link were rejected — selection is not random (see §6) | ⚠️ limitation, documented |
| **Influential cases** | No single title drives the result | Cook's distance, leverage, DFBETA; refit excluding the top review-count outliers | 🟡 with model |

---

## 6 · Selection and coverage

The Week 4 rule: *"Ask who is missing from the frame, and how could that change the conclusion."*

- **The frame is a tagging frame, not a Steam population.** A title is eligible only if someone tagged it `cyberpunk` (103) or `post-apocalyptic` (69) on IGDB. Weakly-tagged titles are invisible. This is a coverage limitation, not sampling noise, and no amount of extra sampling removes it.
- **Loss to validation is not random.** 114 candidates were drawn to reach 100 usable rows. The 14 rejected were 10 with no Steam link, 2 DLCs and 2 unresolvable. Titles without a Steam link skew small, new and niche — the population that dominates **Concept A**. If anything this makes Concept A's observed review activity *conservative*, which is the safer direction for the conclusion.
- **The window is a PC window.** A game first released on console before 2024-10-09 and ported to PC inside the window counts by its PC date (Decision 010). One title of this kind — *The Last of Us Part II Remastered* — remains in the sample; it is flagged for the sensitivity check.
- **Not addressed:** whether review activity generalises beyond Steam, or beyond the 24-month window.

---

## 7 · Effect size and reporting

Week 4: *"Statistical significance is not the same as business value."* Every result is therefore reported three ways, never as a bare p-value:

| Form | Example of the required presentation |
|---|---|
| **Baseline** | Median review activity for Concept B (reference group) |
| **Absolute difference** | Difference in `log1p(reviews)`; on the raw scale, the corresponding change in expected review count for a median title |
| **Relative difference** | The ratio `exp(β1)` — "×N in typical review activity" |
| **Uncertainty** | 95% CI for β1, and the same CI back-transformed into a ratio interval |
| **Not claimed** | Sales, revenue, unique players, cross-platform popularity, review sentiment |

APA 7 formatting is used for all statistics: `β = 1.52, 95% CI [0.61, 2.43], t(94) = 3.31, p = .001`.

---

## 8 · Sensitivity and robustness plan

Two pre-specified checks plus one independent verification, per the rubric for *sensitivity checks (2) + independent verification*:

1. **Zero rows.** Refit treating the 21 zero-review titles as missing instead of 0. If the coefficient moves materially, the effect depends on the low-engagement tail and must be reported as such.
2. **Outliers.** Refit excluding titles above the 95th percentile of review count. Reports how much of the **mean** difference is a few hits.
3. **Rank test (added at execution).** Mann–Whitney U on the raw counts, with a bootstrap CI for the difference in medians. The outcome is heavily right-skewed, so the mean-based specifications disagree about the tail while the rank test asks whether the **typical** title differs. This is the check that separates a central-tendency finding from a big-hits finding — and the two specifications disagreeing is itself the result to report, not a problem to resolve.
4. **Tier control (amended at execution).** `analysis-model.md` §3 lists `production_tier` as a primary control, but its variation in this sample is minimal — 70 indie, 2 AA, 2 AAA, 26 unknown (no publisher record). It is therefore carried as a `major_publisher` binary **sensitivity check** rather than a primary control; with 4 of 100 titles flagged it cannot absorb or create the effect either way.
5. **Welch's t on the transformed outcome (added at execution — Decision 015).** The two-group comparison designated by the course's own formula reference (Week 4, slide 71, "INDEPENDENT MEANS | Welch t"). It runs on `log(1 + reviews)` — the same outcome as the primary model — without the two controls, so it is the simple paired form of the primary specification. It was absent from the original set, which compared the two groups with Mann–Whitney U, a test the course materials never name; the project had substituted a test outside that vocabulary for the one inside it, and the substitution went unrecorded until Decision 015. Welch's t asks whether the **means** differ (p = .0066); Mann–Whitney asks whether the **distributions** differ (p = .0135). The two-group question is now bracketed from both sides. Citation: Welch (1947).
6. **Independent verification.** Refit the primary model in a second implementation — `statsmodels` OLS versus a hand-rolled normal-equations solve with HC3 — and compare to a 1e-6 tolerance. Agreement is recorded in `docs/verification-matrix.md` §E.

---

## 9 · What this model cannot establish

- That the setting *causes* engagement. The comparison is observational and the two groups are not matched on anything but the recorded controls.
- **Anything about gameplay mechanics (Decision 012).** The grouping variable keys on the setting keyword alone, so it admits titles set in the world whose gameplay differs. A "cyberpunk-set" coefficient is not evidence about mercenary or linear action, and a "post-apocalyptic-set" coefficient is not evidence about scavenging or treasure-hunting.
- That a non-significant β1 means the settings are equivalent — at this n the study cannot detect differences below about ×4.6 (see the power warning in §4).

---

## References

Ma, J. (2025). Unveiling success drivers in gaming: A machine learning study across Steam, Twitch, and Metacritic. *International Journal of Computer Games Technology, 2025*, 5776632. https://doi.org/10.1155/ijcg/5776632

Pérez-Latorre, Ó. (2019). Post-apocalyptic games, heroism and the Great Recession. *Game Studies, 19*(3). https://gamestudies.org/1903/articles/perezlatorre

Viegas, A. F. (2025). From player to posthuman: Subjectivity and meaning-making in Cyberpunk 2077. *Games and Culture*. https://doi.org/10.1177/15554120251408707

Welch, B. L. (1947). The generalization of "Student's" problem when several different population variances are involved. *Biometrika, 34*(1–2), 28–35. https://doi.org/10.1093/biomet/34.1-2.28
