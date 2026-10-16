---
name: analyze-and-report
description: Run the approved statistical model on cleaned data and report results with uncertainty. Use only after the PM approves the clean dataset.
---

# SKILL.md — Analyze and Report

**Version:** 1.0 — 2026-10-10

## Purpose
Guide statistical analysis and report generation using cleaned, validated data.

---

## Inputs

- `data/clean/main_clean.json` — the PM-approved clean dataset
- `data/codebook.md` — variable definitions and model roles
- `docs/analysis-model.md` — the frozen specification; do not change without a logged decision

---

## Before Analyzing

1. **Confirm data is in `data/clean/`** — never analyze raw data
2. **Confirm codebook is up to date** — all variables documented
3. **Confirm PM (student) has reviewed and approved** the clean dataset
4. **Confirm the analysis plan** is documented in `docs/phase1-working-plan.md`

---

## Analysis Rules

- Use only scripts in `analysis/scripts/`
- All outputs go to `analysis/outputs/` — tables, figures, statistics
- Do not change the analysis model once data collection is complete without PM approval
- Document every statistical test, its parameters, and its results
- Agent output is a draft — the PM must personally review and approve all findings

---

## Report Requirements

- State the research question clearly
- Describe the data: source, size, time period, key variables
- Report all results with actual numbers, not summaries
- Distinguish between statistically significant and non-significant findings
- Flag limitations, uncertainties, and potential confounding variables
- Do not overstate confidence in results

---

## Output

- Analysis script in `analysis/scripts/`
- Results (tables, figures, statistics) in `analysis/outputs/`
- Findings documented in `docs/decision-log.md` if they affect project direction
- `logs/agent-execution-log.md` updated

---

## Checks

- The fitted method matches the frozen specification before execution
- Assumption checks run: influential cases, unequal variance, sparse categories, dependence
- Two sensitivity analyses completed, with the stability of the conclusion reported
- One descriptive quantity and one model estimate independently reproduced — `analysis/outputs/model_results_2026-10-10.md` §7
- Every result sentence links to a saved output, and every claim appears in `docs/verification-matrix.md`

---

## Scripts

- `analysis/scripts/run_model.py` — primary model, diagnostics, sensitivity checks, figures
- `analysis/scripts/sensitivity_flagged_reviews.py` — flagged-review correction
- `analysis/scripts/make_spotcheck_worksheet.py` — spot-check materials
- `analysis/scripts/make_doublecoding_packets.py` — double-coding packets

---

## Stop and Ask Before

- Changing the statistical model or approach
- Drawing conclusions not directly supported by the data
- Reporting results as final rather than preliminary
- Implementing any product feature or media concept
