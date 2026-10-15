---
name: validate-media-data
description: Validate and clean collected records against the codebook before analysis. Use after every collection run.
---

# SKILL.md — Validate Media Data

## Purpose
Validate and clean collected data against the codebook, ensuring data quality before analysis.

---

## Validation Steps

1. **Check required fields** — every variable in `data/codebook.md` must be present
2. **Check data types** — integers are integers, dates are dates, etc.
3. **Check valid ranges** — values fall within documented ranges
4. **Identify missing values** — flag and document nulls or blanks
5. **Check for duplicates** — remove duplicate records if found
6. **Flag anomalies** — out-of-range values, garbled text, suspicious patterns

---

## Output

- Validated clean data saved to `data/clean/`
- Validation report generated (e.g., `validation_report_2026-10-01.md`)
- All issues and resolutions documented
- `data/codebook.md` updated if new derived variables are created
- `logs/agent-execution-log.md` updated

---

## Rules

- Do not modify `data/raw/` files — cleaning belongs in `data/clean/`
- Document every transformation applied
- The PM (student) must review and approve the clean dataset before analysis begins
- If data cannot be cleaned, flag it and stop — do not force it through

---

## Stop and Ask Before

- Removing a large number of records as outliers
- Creating new derived variables not in the codebook
- Saving cleaned data to a new format or location
