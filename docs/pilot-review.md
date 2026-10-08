# Pilot Review — Concept A vs. Concept B Game Comparison
**Updated:** 2026-10-09 01:18 HKT
**Collection run:** v2 (genre ID corrected: 32=Indie, not 9=Puzzle)
**Raw file:** `data/raw/pilot_raw_v2_20261009_011815.json`

---

## Collection Summary

| Metric | Value |
|---|---|
| Total records | 20 |
| Duplicate game IDs | 0 |
| With Steam App ID | **20/20 (100%)** |
| With reviews retrieved | 17/20 (85%) |
| Zero reviews (genuinely un-reviewed) | 3 — Warped Reality, Bullet Force, Sentou Gakuen |
| Git push | PAUSED |

---

## Category Distribution

| Category | Count | Proportion |
|---|---|---|
| `concept_a` | 3 | 15% |
| `concept_b` | 4 | 20% |
| `both` | 11 | 55% |
| `neither` | 2 | 10% |

**Status:** Both concept categories are now represented. Concept A is present for the first time (Happy Wheels, Bullet Force, Sentou Gakuen).

---

## All 20 Pilot Records

| # | Title | Category | Released | Reviews | Steam ID | Notes |
|---|---|---|---|---|---|---|
| 1 | Happy Wheels | concept_a | 2026-09-21 | 3,705 | 1353730 | ⚠️ Released 2026-09-21 (within window but suspiciously recent for this game) |
| 2 | Bullet Force | concept_a | 2025-10-24 | 0 | 3624370 | ⚠️ 0 reviews but 61 current players — genuine engagement, no reviews |
| 3 | Sentou Gakuen: Revival | concept_a | 2025-03-03 | 0 | 405680 | ⚠️ 0 reviews, 0 players |
| 4 | Mewgenics | concept_b | 2026-02-10 | 50,553 | 2435510 | ✅ Highest review count in pilot |
| 5 | EvoCreo | concept_b | 2026-01-07 | 85 | 583470 | ✅ |
| 6 | Cadence | concept_b | 2026-02-11 | 33 | 362800 | ✅ |
| 7 | Sylia | concept_b | 2025-04-30 | 3 | 3354430 | ⚠️ Very low reviews |
| 8 | Routine | both | 2025-12-04 | 7,483 | 1489310 | ✅ |
| 9 | Lost Soul Aside | both | 2025-08-29 | 1,308 | 1948280 | ✅ |
| 10 | Ashes of Creation | both | 2025-05-01 | 12,856 | 1527950 | ✅ |
| 11 | The Siege and the Sandfox | both | 2025-05-20 | 185 | 3310840 | ✅ |
| 12 | Jay and Silent Bob: Chronic Blunt Punch | both | 2026-04-20 | 97 | 3474460 | ✅ |
| 13 | Dead Static Drive | both | 2025-11-05 | 44 | 2981010 | ✅ |
| 14 | Little Ghost | both | 2026-09-22 | 11 | 3104000 | ⚠️ Released 2026-09-22 (very recent) |
| 15 | Ignarus | both | 2026-04-08 | 3 | 3366050 | ⚠️ Very low reviews |
| 16 | No Rush! | both | 2025-03-04 | 2 | 3421600 | ⚠️ Very low reviews |
| 17 | Ultimate Barbarian | both | 2025-01-19 | 2 | 3435850 | ⚠️ Very low reviews |
| 18 | Warped Reality | both | 2026-08-03 | 0 | 604030 | ⚠️ 0 reviews, 0 players |
| 19 | Tavern Keeper | neither | 2025-11-03 | 4,605 | 2510760 | ✅ (not relevant to either concept) |
| 20 | Defender's Quest 2: Mists of Ruin | neither | 2025-01-30 | 243 | 3388540 | ✅ (not relevant to either concept) |

---

## Data Completeness

| Field | Missing | Notes |
|---|---|---|
| `game_id`, `game_title`, `release_date` | 0 | All complete |
| `steam_appid` | 0 | All 20 matched |
| `primary_genre`, `all_genres`, `themes`, `keywords` | 0 | All complete |
| `concept_category` | 0 | All classified |
| `total_reviews` | 3 | Bullet Force, Sentou Gakuen, Warped Reality — genuinely 0 reviews |
| `total_positive`, `total_negative` | 3 | Same as above |
| `review_score` | 3 | Same as above |
| `player_count` | 0 | All retrieved |

---

## Issues Found

### Issue 1 — Happy Wheels date anomaly
Happy Wheels (concept_a) shows release date **2026-09-21** in IGDB — but the game was originally released in 2010. The 2026 date likely represents when it was posted/updated on Steam, not its true original release. **This is a data quality issue**: the population window filter in IGDB returns games whose *any* release date falls in the window, not games whose *first* release falls in the window. The filter does not correctly exclude legacy games that were merely updated or re-released.

**Impact:** Happy Wheels is not a 2026 game. It should arguably be excluded. But it is a valid Steam game within the window. The analysis must note this limitation.

**Recommendation:** For any game with a release date near the window boundary (within 90 days of cutoff), manually verify the original release year.

### Issue 2 — Three games with zero reviews
- **Bullet Force**: 0 reviews, 61 current players. Genuine engagement but no reviews — likely a game that is active but un-reviewed on Steam.
- **Sentou Gakuen: Revival**: 0 reviews, 0 players. Likely a console/mobile game or recently added to Steam.
- **Warped Reality**: 0 reviews, 0 players. Potentially a very new or vapourware title.

**Recommendation:** Treat zero-review games as `review_participation = null` in analysis. Bullet Force's active player count is notable but cannot substitute for review data.

### Issue 3 — "Both" remains dominant (55%)
The expanded Concept A keywords now return games, but 11/20 (55%) still fall into "both" because many indie games share genre tags across both cyberpunk/sci-fi and post-apocalypse themes. The tag-based ruleset alone cannot cleanly separate the two concepts.

**Recommendation:** Use `world_setting` (theme IDs) as the primary classifier:
- Theme ID 39 (Cyberpunk) → Concept A
- Theme ID 40 (Post-Apocalyptic) → Concept B
- Games without explicit theme tags but with both tag sets → "both" (handled separately)

### Issue 4 — Sample size for Concept A is small (n=3)
Only 3 Concept A games were found in the first 20 matches. This is borderline for descriptive statistics. The full 100–200 title collection should aim to capture more Concept A examples.

---

## Engagement Statistics by Category (Review Participation)

| Category | n | Median Reviews | Min | Max |
|---|---|---|---|---|
| concept_a (with reviews) | 1 | 3,705 | 3,705 | 3,705 |
| concept_b | 4 | 59 | 3 | 50,553 |
| both | 10 | 97 | 2 | 12,856 |

**⚠️ Interpretation caution:** Only Happy Wheels has Concept A review data. Concept B has Mewgenics skewing the median upward (50,553 reviews). Descriptive statistics are not meaningful with n=1 for Concept A.

---

## Field Corrections (vs. v1 script)

| Field | Status |
|---|---|
| `igdb_popularity` | ✅ Removed — not a valid IGDB v4 field |
| Genre ID 32 = Indie | ✅ Confirmed — was 9=Puzzle in v1 |
| PC-platform filter | ✅ Applied client-side — IGDB server filter unreliable |
| Steam App ID match rate | ✅ 100% (v1: 85%) |

---

## Decisions Required Before Full Collection

1. **[HIGH] Happy Wheels treatment:** This game (concept_a, 3,705 reviews) was released in 2010 but shows a 2026 Steam date. Confirm: include or exclude from analysis? What rule should be applied to prevent legacy games from entering the sample?

2. **[HIGH] Zero-review games:** Three games have 0 reviews. In analysis, should `review_participation = 0` be treated as `null` (unreliable) or as a genuine zero? Bullet Force's 61 players complicates this — it has engagement but no reviews.

3. **[MEDIUM] "Both" handling for analysis:** 55% of pilot games are "both". Options:
   - (a) Exclude "both" games from A vs B comparison entirely
   - (b) Include "both" games in both groups (double-counting)
   - (c) Create a separate "hybrid" category in analysis

4. **[MEDIUM] Release date integrity:** The IGDB filter returns games where *any* release date is in the window — not just original releases. Recommend adding a manual verification step for any game released before 2024-10-09 (flag for exclusion or keep with a `legacy_port` flag).

5. **[LOW] `player_count` instability:** Single snapshot — confirm: keep or drop from full collection protocol?

6. **[LOW] Sentou Gakuen: Revival:** Investigate whether this title is genuinely a PC game or a console title incorrectly indexed in IGDB as PC.

---

## Files Created/Updated

| File | Change |
|---|---|
| `data/raw/pilot_raw_v2_20261009_011815.json` | New — v2 collection (20 records) |
| `analysis/scripts/collect_pilot_data.py` | Updated — v2 with bug fixes |
| `docs/pilot-review.md` | Updated — this document |

---

*Awaiting researcher decisions before full collection.*
