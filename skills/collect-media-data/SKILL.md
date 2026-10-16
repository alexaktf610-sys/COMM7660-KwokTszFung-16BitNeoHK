---
name: collect-media-data
description: Collect permitted media-product records from approved, documented sources only. Use before any collection run.
---

# SKILL.md — Collect Media Data

**Version:** 1.0 — 2026-10-09

## Purpose
Guide the collection of media-product-related data from approved, documented sources only.

---

## Inputs

- `docs/source-access-manifest.md` — the approved source list and its access conditions
- `docs/phase1-working-plan.md` — population, sampling frame, period and window definition
- `IGDB_CLIENT_ID` / `IGDB_CLIENT_SECRET` — read from the environment; never committed

---

## Before Collecting Any Data

1. **Confirm the source is in `docs/source-access-manifest.md`** with `Approved for use: ✅ Yes`
2. **Read the source's Terms of Use** — confirm academic use is permitted
3. **Check the access method** — use only documented APIs or downloads; do not scrape if an API exists
4. **Get PM (student) approval** before collecting final data

---

## Data Collection Rules

- Use only sources listed in `docs/source-access-manifest.md`
- Respect rate limits — do not hammer APIs
- Do not bypass paywalls, login requirements, or anti-bot controls
- Store raw data in `data/raw/`, not in `data/clean/` directly
- Log every collection run in `logs/agent-execution-log.md`
- Never collect passwords, tokens, cookies, or personal data

---

## Output

- Raw data saved to `data/raw/`
- Collection method and parameters documented
- Source reference updated in `docs/source-access-manifest.md` if new fields are collected
- `logs/agent-execution-log.md` updated with session details

---

## Checks

- Every source in use is marked `Approved for use: ✅ Yes` in `docs/source-access-manifest.md`
- Each record carries its own source identifier, collection timestamp and access method
- Raw output lands in `data/raw/` and is left read-only afterwards
- Row counts reconcile against the declared frame — see `analysis/outputs/data_flow_and_validation_2026-10-10.md`

---

## Scripts

- `analysis/scripts/collect_pilot_data.py` — pilot collection (10–20 records)
- `analysis/scripts/collect_supplementary.py` — supplementary sample, 1990–2026
- `analysis/scripts/fetch_production_tier.py` — production-tier enrichment

---

## Stop and Ask Before

- Collecting final production data
- Using a new data source not already documented
- Attempting to access a source that requires login or payment
- Saving data outside `data/raw/`
