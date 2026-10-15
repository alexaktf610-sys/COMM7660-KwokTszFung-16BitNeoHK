---
name: analyze-and-report
description: Run the approved statistical model on cleaned data and report results with uncertainty. Use only after the PM approves the clean dataset.
---

# SKILL.md — Analyze and Report

## Purpose
Guide statistical analysis and report generation using cleaned, validated data.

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

## Stop and Ask Before

- Changing the statistical model or approach
- Drawing conclusions not directly supported by the data
- Reporting results as final rather than preliminary
- Implementing any product feature or media concept
