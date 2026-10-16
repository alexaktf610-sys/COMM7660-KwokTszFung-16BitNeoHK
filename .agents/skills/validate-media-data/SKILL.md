---
name: validate-media-data
description: Validate and clean collected records against the codebook before analysis. Use after every collection run.
---

# SKILL.md — Validate Media Data

**Version:** 1.0 — 2026-10-09

## Purpose
Validate and clean collected data against the codebook, ensuring data quality before analysis.

---

## Inputs

- `data/raw/*.json` — the collected records, read-only
- `data/codebook.md` — variable definitions, coding values and missing-data rules
- `docs/source-access-manifest.md` — permitted fields and access conditions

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

## Checks

- Required fields present and correctly typed; values inside documented ranges
- Duplicates and missing values identified and documented
- Independent double-coding of 20 titles; agreement reported before reconciliation — `analysis/outputs/doublecoding_agreement_2026-10-10.md`
- Key extracted fields verified in a 10 % sample — `analysis/outputs/field_verification_2026-10-10.md`
- Flow counts reconcile: eligible → retrieved → matched → excluded → analysed — `analysis/outputs/data_flow_and_validation_2026-10-10.md`

---

## Scripts

- `analysis/scripts/validate_and_clean.py` — validation rules and quality flags
- `analysis/scripts/build_clean_dataset.py` — clean-dataset build
- `analysis/scripts/verify_extracted_fields.py` — 10 % field audit
- `analysis/scripts/check_steam_app_types.py` — base-game vs DLC rejection
- `analysis/scripts/compute_doublecoding_agreement.py` — agreement statistic

---

## Stop and Ask Before

- Removing a large number of records as outliers
- Creating new derived variables not in the codebook
- Saving cleaned data to a new format or location
