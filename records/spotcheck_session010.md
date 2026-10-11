# Spot-check worksheet — main sample (Session 010)

**Prepared:** 2026-10-11  
**Source of truth:** the live Steam store page and the live IGDB page for each title.  
**Sample file being checked:** `data/raw/main_sample_20261010_131855.json`  
**Selection:** 6 rows — the highest-review title, a zero-review title, one from each setting group, and 3 random picks (seed 1010, so this sheet is reproducible).  

---

## How to run this check

For **each row below**, open the two links and answer three questions:

1. **Review count** — does the number on the Steam page match the *stored review count* column? A small increase is expected (counts only grow); a large gap is a problem.
2. **Release date** — does the Steam page's release date match the *stored PC release* column? If Steam shows an earlier date, the row was coded wrong.
3. **Setting tag** — open the IGDB page and look for the keyword `cyberpunk` or `post-apocalyptic`. Is the *stored setting* column consistent with the tags shown?

Write your finding in the **Your check** column. `match` / `grew by N` / `MISMATCH — <what>` are all valid entries. A mismatch is useful, not embarrassing: it is exactly what this check exists to find.

Then record the verdict in `logs/agent-execution-log.md` (Session 010).

---

## Rows to check

### 1. S.T.A.L.K.E.R. 2: Heart of Chornobyl - Deluxe Edition

*Why this row:* highest review count in the sample (drives the mean)

| Field | Stored value |
|---|---|
| Stored setting | `concept_b` |
| Stored PC release | 2024-11-20 |
| Stored review count | 107546 |
| Steam app id | 1643320 |
| Your check: review count | 107671 |
| Your check: release date | 2024-11-20 |
| Your check: setting tag | post-apocalyptic |
| Notes | Cross-checked, released date and setting tag are consistent, review count increased as date moved forward |

- Steam page: https://store.steampowered.com/app/1643320/  
- Steam review summary (JSON): https://store.steampowered.com/appreviews/1643320?json=1&language=all  
- IGDB page: https://www.igdb.com/games/stalker-2-heart-of-chornobyl-deluxe-edition

### 2. Crystalfall

*Why this row:* zero-review edge case (Decision 011 keeps it as a valid 0)

| Field | Stored value |
|---|---|
| Stored setting | `concept_b` |
| Stored PC release | 2026-04-10 |
| Stored review count | 0 |
| Steam app id | 2574970 |
| Your check: review count | 2166 |
| Your check: release date | 2026-04-10 |
| Your check: setting tag | post-apocalyptic |
| Notes | Cross-checked, released date and setting tag are consistent, review count increased, Decision 011 keep it as a valid 0 as rule applied |

- Steam page: https://store.steampowered.com/app/2574970/  
- Steam review summary (JSON): https://store.steampowered.com/appreviews/2574970?json=1&language=all  
- IGDB page: https://www.igdb.com/games/crystalfall

### 3. Violent Rush

*Why this row:* cyberpunk-set group

| Field | Stored value |
|---|---|
| Stored setting | `concept_a` |
| Stored PC release | 2026-01-20 |
| Stored review count | 38 |
| Steam app id | 3202230 |
| Your check: review count | 39 |
| Your check: release date | 2026-01-20 |
| Your check: setting tag | Cyberpunk |
| Notes | Cross-checked, all 3 elements are consistent |

- Steam page: https://store.steampowered.com/app/3202230/  
- Steam review summary (JSON): https://store.steampowered.com/appreviews/3202230?json=1&language=all  
- IGDB page: https://www.igdb.com/games/violent-rush

### 4. All Will Fall

*Why this row:* random pick

| Field | Stored value |
|---|---|
| Stored setting | `concept_b` |
| Stored PC release | 2025-06-09 |
| Stored review count | 1288 |
| Steam app id | 2706020 |
| Your check: review count | 1293 |
| Your check: release date | 2025-06-09 |
| Your check: setting tag | post-apocalyptic |
| Notes | Cross-checked, released date and setting tag are consistent, review count increased as date moved forward |

- Steam page: https://store.steampowered.com/app/2706020/  
- Steam review summary (JSON): https://store.steampowered.com/appreviews/2706020?json=1&language=all  
- IGDB page: https://www.igdb.com/games/all-will-fall

### 5. Secret File

*Why this row:* random pick

| Field | Stored value |
|---|---|
| Stored setting | `concept_b` |
| Stored PC release | 2025-11-26 |
| Stored review count | 1 |
| Steam app id | 3979880 |
| Your check: review count | 1 |
| Your check: release date | 2025-11-26 |
| Your check: setting tag | post-apocalyptic |
| Notes | Cross-checked, all 3 elements are consistent |

- Steam page: https://store.steampowered.com/app/3979880/  
- Steam review summary (JSON): https://store.steampowered.com/appreviews/3979880?json=1&language=all  
- IGDB page: https://www.igdb.com/games/secret-file

### 6. Machinefall

*Why this row:* random pick

| Field | Stored value |
|---|---|
| Stored setting | `concept_b` |
| Stored PC release | 2026-07-10 |
| Stored review count | 125 |
| Steam app id | 3213120 |
| Your check: review count | 125 |
| Your check: release date | 2026-07-10 |
| Your check: setting tag | post-apocalyptic |
| Notes | Cross-checked, all 3 elements are consistent |

- Steam page: https://store.steampowered.com/app/3213120/  
- Steam review summary (JSON): https://store.steampowered.com/appreviews/3213120?json=1&language=all  
- IGDB page: https://www.igdb.com/games/machinefall

---

## Your overall verdict

```
Rows checked:        6 of 6
Review counts match: 3 of 6
Release dates match: 6 of 6
Setting tags match:  6 of 6
Mismatches found: 2 of 6 review counts unmatched as date moved forward, 1 of 6 review counts unmatched as Decision 011 implied negative reviews would not be counted

Reviewed by: Kwok Tsz Fung         Date: 2026-10-11
Verdict:  [ ] accept the sample as-is   ✅  accept with the noted corrections
```

*Generated by `analysis/scripts/make_spotcheck_worksheet.py`.*
