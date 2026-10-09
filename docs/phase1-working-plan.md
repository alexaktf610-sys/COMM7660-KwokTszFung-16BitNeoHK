# Phase 1 Working Plan

**Status: FROZEN 2026-10-10.** The analysis plan is locked from this date. Any post-freeze change is recorded as exploratory in `docs/decision-log.md`.

**Decision-maker:** Kwok Tsz Fung (student PM). I approve every dataset, model change, and output before it is final.

> **Note:** The full working-plan text is maintained in the Word document and will be pasted in before submission. Sections marked `[FILL IN from WORD]` are placeholders.

---

## Research question

[FILL IN from WORD]

---

## Conceptual rationale and literature

[FILL IN from WORD]

---

## Investigation design (summary)

Full specification: `docs/existing-games-comparison-plan.md`.

| Element | Value |
|---|---|
| Population | PC games on Steam |
| Sampling frame | IGDB API (discovery) → Steam public endpoints (outcomes) |
| Period | released 2024-10-09 → 2026-10-09 (24 months) |
| Unit of analysis | one game |
| Outcome | `review_participation` (Steam total review count) |
| Predictors | concept category, `world_setting`, `game_structure`, `main_gameplay`, `primary_genre`, release age |
| Sample | pilot n = 20 (complete); analysis target n = 100 |
| Provisional model | `log(1 + review_participation) = β₀ + β₁·concept + β₂·release_age + ε` |
| Source permissions | IGDB (free non-commercial, Twitch OAuth) + public Steam JSON endpoints — see `docs/source-access-manifest.md` |

---

## Concept A

### Game concept

[FILL IN from WORD]

### Target user

[FILL IN from WORD]

### User need

[FILL IN from WORD]

### Core gameplay loop

[FILL IN from WORD]

### Why this concept is different

[FILL IN from WORD]

---

## Concept B

### Game concept

[FILL IN from WORD]

### Target user

[FILL IN from WORD]

### User need

[FILL IN from WORD]

### Core gameplay loop

[FILL IN from WORD]

### Why this concept is different

[FILL IN from WORD]

---

## Prototype boundary and success criteria

[FILL IN from WORD]

---

## References

Ma, J. (2025). Unveiling success drivers in gaming: A machine learning study across Steam, Twitch, and Metacritic. *International Journal of Computer Games Technology, 2025*, 5776632. https://doi.org/10.1155/ijcg/5776632

Pérez-Latorre, Ó. (2019). Post-apocalyptic games, heroism and the Great Recession. *Game Studies, 19*(3). https://gamestudies.org/1903/articles/perezlatorre

Viegas, A. F. (2025). From player to posthuman: Subjectivity and meaning-making in Cyberpunk 2077. *Games and Culture*. https://doi.org/10.1177/15554120251408707

*(Also collected in `docs/reference.md`.)*
