# Pilot Review — Concept A vs. Concept B Game Comparison
**Date:** 2026-10-09
**Status:** PRE-COLLECTION (blocked on IGDB OAuth credentials)
**Population window:** 2024-10-09 to 2026-10-09

---

## Collection Status

```
✅  GitHub push:         PAUSED — per researcher instruction
✅  Directory created:    COMM7660-KwokTszFung-16BitNeoHK/analysis/scripts/
✅  Directory created:   COMM7660-KwokTszFung-16BitNeoHK/data/raw/
✅  Directory created:   COMM7660-KwokTszFung-16BitNeoHK/data/clean/
✅  Collection script:   analysis/scripts/collect_pilot_data.py
✅  Codebook:           data/codebook.md
✅  Source manifest:     docs/source-access-manifest.md
✅  Contextual refs:    docs/contextual-reference-games.md
✅  This document:      docs/pilot-review.md
⏳  DATA:                NOT COLLECTED — IGDB OAuth credentials required
```

**To proceed:** Set `IGDB_CLIENT_ID` and `IGDB_CLIENT_SECRET` environment variables, then run:
```bash
cd COMM7660-KwokTszFung-16BitNeoHK
python analysis/scripts/collect_pilot_data.py
```

---

## Pre-Collection Findings

### Finding 1 — Steam App List Not Accessible
The public `ISteamApps/GetAppList/v0002` endpoint returns **HTTP 404**.
The endpoint may have been removed or restricted from the public Steam Web API.
**Impact:** A complete enumerated frame of all Steam apps cannot be built.
**Mitigation:** Use IGDB as the discovery/frame source. Extract Steam App IDs from IGDB `websites.url` field.
**Limitation to disclose:** Sample is purposive tag-based (IGDB coverage), not a probability sample.

### Finding 2 — Steam Review Endpoint Is Accessible
Confirmed 2026-10-09: `GET https://store.steampowered.com/appreviews/1817070?json=1&language=all`
returns valid review data including `total_reviews`, `total_positive`, `total_negative`, `review_score`.
**Not blocked by robots.txt.**
This is the correct permitted route for `review_participation` data.

### Finding 3 — Steam Player Count Endpoint Is Accessible
Confirmed 2026-10-09: `GET https://api.steampowered.com/ISteamUserStats/GetNumberOfCurrentPlayers/v1/?appid=440`
returns `{"response": {"player_count": 86432, "result": 1}}`.
Note: Returns **current** concurrent players (not peak).

---

## Expected Data Quality Issues (Pre-Collection Assessment)

### Issue 1 — IGDB Tag Consistency
IGDB genre, theme, and keyword tags are community-contributed. Indie games, especially non-English titles, may have:
- Missing genre tags → `primary_genre = "unknown"`
- Generic keywords ("adventure", "indie") that create false positives in `concept_category` coding
- Themes missing even when setting is clearly cyberpunk or post-apocalyptic in the game's own description

**Mitigation:** Pilot will identify the proportion of games with empty tag fields. Threshold for exclusion TBD after review.

### Issue 2 — Steam ID Coverage in IGDB
IGDB does not always include a Steam URL in its `websites` field.
Games without a Steam URL in IGDB will have `steam_appid = null` and will not be linked to Steam review data.
**Mitigation:** Note coverage gap. Report number of games that could not be linked to Steam.

### Issue 3 — Zero Reviews for New Releases
Games released within the window may have very few or zero Steam reviews at the time of collection.
`total_reviews = 0` for a recently released game is different from a genuinely unplayed game.
**Mitigation:** Cross-check `release_date`. Flag records where `release_date` is within 30 days of `collection_date`.

### Issue 4 — `player_count` Instability
`GetNumberOfCurrentPlayers` returns **current** concurrent players, which fluctuates by time of day, day of week, and recent updates.
A single snapshot is not a reliable engagement metric.
**Mitigation:** Note this is a snapshot. For full collection, consider multiple time-point collection or drop this metric.

### Issue 5 — Concept Coding Ambiguity
The keyword ruleset for `concept_category` may misclassify games that:
- Have genre tags from both concepts (e.g., "Action-Adventure" could be Concept A or B)
- Have theme keywords that are generic ("post-apocalyptic" in a game that is not the specific Concept B type)
**Mitigation:** Pilot will count ambiguous cases. If >20% of games are "both" or "neither", the ruleset needs revision.

---

## Coding Ambiguities Identified Before Collection

| Ambiguity | Example | Proposed Handling |
|---|---|---|
| "Adventure" genre is generic | Many games are labelled "Adventure" | Require ≥2 Concept A or B tags beyond just "adventure" |
| "Action" appears in both concepts | Concept A and B both involve action | Distinguish via other tags: cyberpunk/dystopian → A; post-apocalyptic/scavenger → B |
| "Post-apocalyptic" may apply to non-exploration games | A post-apocalyptic shooter | Require `game_structure` or `summary` to confirm exploration element |
| Pixel-art games in wrong category | A pixel-art post-apocalyptic shooter (Action RPG) | `primary_genre` and `world_setting` coded separately; pixel-art is descriptive only |
| "Mystery" could be either concept | Mystery thriller in cyberpunk city | Code by `world_setting`, not just keyword |

---

## Decisions Required Before Full Collection

1. **IGDB OAuth credentials:** Provide `IGDB_CLIENT_ID` and `IGDB_CLIENT_SECRET` to run the collection script.

2. **Tag ruleset approval:** Review the `CONCEPT_A_TAGS` and `CONCEPT_B_TAGS` sets in `collect_pilot_data.py`. Approve, modify, or expand keyword lists.

3. **`player_count` metric:** Confirm whether a single snapshot of current concurrent players is useful, or whether to drop it from the full collection protocol.

4. **"Both" category handling:** If >20% of pilot games are classified as "both", decide whether to:
   - (a) Exclude "both" from one concept's analysis
   - (b) Create a "hybrid" category
   - (c) Refine the ruleset

5. **`summary` field storage:** Confirm IGDB `summary` text can be stored locally for narrative coding. (IGDB terms require attribution in publications but allow storage for research purposes.)

6. **`review_score` interpretation:** `review_score` is Steam's internal 1–10 aggregated sentiment. This is directional but not directly comparable across games of different volumes. Confirm it's treated as supplementary only.

7. **Release date handling:** If a game was on Early Access before full release within the window, which date counts? Proposed: use `release_dates.date` from IGDB (earliest PC date). Confirm or specify alternative.

8. **Sample size and composition:** Target is 10–20 pilot titles covering both concepts. Confirm you want roughly equal split between Concept A-relevant and Concept B-relevant games, or weighted by available tag matches.

---

## Pilot Output Files (After Collection Runs)

When `collect_pilot_data.py` is executed, it will produce:

| File | Location | Contents |
|---|---|---|
| Raw JSON | `data/raw/pilot_raw_<timestamp>.json` | Full IGDB + Steam API responses, unaltered |
| Clean CSV | `data/clean/pilot_clean_<timestamp>.csv` | Deduplicated, coded records (after manual review) |
| Collection log | printed to stdout | Shows each game as it is collected, category, review counts |

After collection, this document (`docs/pilot-review.md`) should be updated with:
- Actual collected record count
- Duplicate count
- Missing-field summary
- Coding ambiguity log
- Data quality problems found
- Revised decisions list

---

*This document will be updated after IGDB credentials are provided and pilot collection is run.*
