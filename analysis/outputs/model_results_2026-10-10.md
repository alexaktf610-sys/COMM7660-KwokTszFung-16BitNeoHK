# Model Results — 16-Bit Neo HK (Phase 1, slot 6)

**Date:** 2026-10-10 (revised 2026-10-13 — Welch's t added; primary unchanged)  
**Data:** `data/clean/main_clean.json` (n = 100)  
**Construct:** setting affiliation — cyberpunk-SET vs post-apocalyptic-SET (Decision 012)  
**Specification frozen in:** `docs/analysis-model.md` §3  

---

> **Amendment (2026-10-13).** A sixth specification was added after the frozen run:
> **Welch's t on `log(1 + reviews)`**, the course's designated two-group comparison
> (Week 4, slide 71 — "INDEPENDENT MEANS | Welch t"). It was absent from the
> original sensitivity set, which used a rank test for the two-group comparison
> instead. The primary estimate, all diagnostics, the verification and the other
> four sensitivities are **byte-identical to the 2026-10-10 run** — verified by
> comparing the two result files key by key. The two-group tests now bracket the
> mean question from both sides: Welch's t asks whether the *means* differ,
> Mann–Whitney whether the *distributions* differ.

## 1. What was estimated

The difference in `log(1 + Steam review count)` between games set in a cyberpunk world and games set in a post-apocalyptic world, adjusted for release maturity and early-access status. This is an **associational** estimate on observational data. It is a **setting** contrast: the grouping variable keys on the IGDB concept keyword, so no claim about gameplay mechanics follows from it.

## 2. Descriptives

| Group | n | mean log1p | sd | median reviews | mean reviews | zero-review | median days | early access | major publisher |
|---|---|---|---|---|---|---|---|---|---|
| cyberpunk-set | 50 | 2.38 | 2.19 | 6.5 | 183 | 12 | 296 | 2 | 1 |
| post-apocalyptic-set | 50 | 3.90 | 3.18 | 28.5 | 4874 | 9 | 344 | 4 | 3 |

## 3. Primary model

`log(1 + reviews) ~ cyberpunk_set + log(days_since_release) + early_access`  
OLS with HC3 robust standard errors. Adjusted R² = 0.076.

| Term | β | SE | t | p | 95% CI |
|---|---|---|---|---|---|
| `Intercept` | 3.453 | 2.004 | 1.72 | 0.0849 | [-0.474, 7.380] |
| `cyberpunk_set` | -1.432 | 0.557 | -2.57 | 0.0101 | [-2.524, -0.341] |
| `log_days` | 0.051 | 0.363 | 0.14 | 0.8887 | [-0.661, 0.763] |
| `early_access_i` | 2.041 | 1.301 | 1.57 | 0.1167 | [-0.509, 4.590] |

**Primary coefficient:** β = -1.43, 95% CI [-2.52, -0.34], t(96) = -2.57, p = .010

## 4. Effect size — reported three ways

| Form | Value |
|---|---|
| Baseline (median reviews, post-apocalyptic-set) | 28.5 |
| Absolute difference | -1.43 log units |
| Relative difference | ×0.24 (95% CI ×0.08 to ×0.71) |
| Implied median for a cyberpunk-set title | 6.8 reviews |

## 5. Diagnostics

| Check | Result | Reading |
|---|---|---|
| Breusch–Pagan (heteroskedasticity) | p = 0.2596 | no evidence of heteroskedasticity |
| Jarque–Bera (residual normality) | p = 0.0016 | non-normal residuals; n=100 covers coefficient inference by the CLT |
| Max Cook's D | 0.193 | above the 4/n screening rule (0.04) but well below the conventional 0.5 concern level — no single title drives the fit |
| High-influence points (Cook's D > 4/n) | 7 | most influential: *Nivalis Nights* |

Figures: `fig1_outcome_distribution.png`, `fig2_group_comparison.png`, `fig3_coefficient_plot.png`, `fig4_diagnostics.png`.

## 6. Sensitivity checks

- **Negative binomial** (raw counts, log-days offset, zeros excluded, n = 79): β = -0.440, 95% CI [-0.886, 0.006], p = 0.0534. The count model keeps the same sign and order of magnitude.
- **Zeros dropped** (the retired Decision 004 rule, n = 79): β = -1.538, 95% CI [-2.632, -0.445], p = 0.0058.
- **Outliers dropped** (top 5%, reviews > 4337, n = 95): β = -0.774, 95% CI [-1.737, 0.189], p = 0.1152.
- **Major-publisher control** (4 titles carry a AA/AAA publisher): β = -1.193, p = 0.0180. Tier has almost no variation here (4 of 100), so it cannot explain the gap either way.
- **Rank test on the raw counts** (Mann–Whitney U, robust to the heavy tail): median reviews 6.5 (cyberpunk-set) vs 28.5 (post-apocalyptic-set); difference 22.0, bootstrap 95% CI [1.0, 57.0], U = 893, p = 0.0135. Median ratio ×3.9.
- **Welch's t on the transformed outcome** (the course's designated two-group test, run on log(1 + reviews) — the same outcome the OLS uses, without the controls): mean difference 1.522 log units, 95% CI [0.436, 2.608], t(87.0) = 2.785, p = 0.0066. Ratio of means ×4.58. Raw means: 183 (cyberpunk-set) vs 4874 (post-apocalyptic-set).

### Reading the sensitivities together

| Specification | β (log units) | 95% CI | p | Crosses zero? |
|---|---|---|---|---|
| Primary (OLS, HC3) | -1.43 | [-2.52, -0.34] | 0.0101 | no |
| + major publisher | -1.19 | [-2.18, -0.20] | 0.0180 | no |
| Zeros dropped | -1.54 | [-2.63, -0.45] | 0.0058 | no |
| Outliers dropped (top 5%) | -0.77 | [-1.74, 0.19] | 0.1152 | **YES** |
| Welch's t (no controls, log scale; **sign is B−A**, so positive = post-apocalyptic-set higher) | 1.52 | [0.44, 2.61] | 0.0066 | no |
| Negative binomial | -0.44 | [-0.89, 0.01] | 0.0534 | marginal |

## 7. Independent verification (second implementation)

The primary model was refitted by hand — normal equations `(X'X)⁻¹X'y` with HC3 sandwich standard errors — with no statsmodels involvement, and compared against the statsmodels fit.

| Quantity | Max absolute difference | Tolerance | Status |
|---|---|---|---|
| Coefficients | 3.11e-14 | 1e-6 | **PASS** |
| HC3 standard errors | 4.88e-15 | 1e-6 | **PASS** |

## 8. What this does and does not support

- **Supports:** an association between a title's *setting* and its Steam review activity, adjusted for release maturity and early-access status, within PC titles first released 2024-10-09 → 2026-10-09.
- **Does not support:** any causal claim; any claim about gameplay mechanics (the grouping variable is a setting tag — Decision 012); any claim about sales, revenue or player counts; any claim that a non-significant result means the settings are equivalent.
- **Power:** at n = 50/50 the minimum detectable effect is about ×4.6 (α = .05, power = .80), so a null result would mean 'not detectable here', not 'no difference'.

---

*Generated by `analysis/scripts/run_model.py`.*
