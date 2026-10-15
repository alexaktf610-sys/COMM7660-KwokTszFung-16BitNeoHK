# Data Codebook — Concept A vs. Concept B Game Comparison
**Version:** 1.1 — 2026-10-09
**Population:** PC indie games on Steam, released 2024-10-09 to 2026-10-09 (frozen by PM, decision-log Entry 001)
**Sample:** 100 titles for final analysis (frozen by PM, decision-log Entry 002); 10–20 pilot records previously collected (see `docs/pilot-review.md`)

---

## Record Identification

| Variable | Definition | Value Type | Source | Missing-Data Rule |
|---|---|---|---|---|
| `game_id` | Unique IGDB identifier for the game | Integer | IGDB `games` endpoint, field `id` | **Required.** Record excluded if `id` is null. |
| `game_title` | Full official English title of the game | String | IGDB `name` | Required. Record excluded if null/empty. |
| `release_date` | First global release date on PC (YYYY-MM-DD) | Date (ISO 8601) | IGDB `release_dates.date` filtered to `platform = 6` (PC) | Required. If no PC release date exists in IGDB, record excluded. |
| `release_date_epoch` | Original Unix epoch seconds of `release_date`, retained for provenance | Integer | Carried over from raw collection (pre-conversion) | Always populated when `release_date` is present. |
| `steam_appid` | Steam application ID (numeric string) | String or null | Derived from IGDB `websites.url` where URL contains `store.steampowered.com/app/` | Code as `null` if no Steam URL found in IGDB `websites`. |
| `igdb_url` | Direct IGDB page URL for the game | String or null | IGDB `url` field | Code as `null` if absent. |
| `igdb_cover` | IGDB cover image URL | String or null | IGDB `cover.url` | Code as `null` if absent or cover not available. |

---

## Game Classification Variables

| Variable | Definition | Value Type | Source | Missing-Data Rule |
|---|---|---|---|---|
| `primary_genre` | First-listed genre from IGDB | Categorical string | IGDB `genres.name[0]` | Code as `"unknown"` if IGDB `genres` list is empty. |
| `all_genres` | Full semicolon-separated list of all IGDB genre names | String | IGDB `genres.name` | Code as `""` if no genres. |
| `themes` | Semicolon-separated list of all IGDB theme names | String | IGDB `themes.name` | Code as `""` if no themes. |
| `keywords` | Semicolon-separated list of top IGDB keyword names (max 20) | String | IGDB `keywords.name` | Code as `""` if no keywords. |
| `game_modes` | Semicolon-separated list of IGDB game modes (e.g. Single player, Multiplayer, Co-operative) | String | IGDB `game_modes.name` | Code as `""` if none. Required by the `game_structure` rule. |
| `player_perspective` | Semicolon-separated list of IGDB player perspectives (e.g. First person, Third person, Side view) | String | IGDB `player_perspectives.name` | Code as `""` if none. |
| `summary` | Full IGDB game summary / description text | String (text) | IGDB `summary` | Code as `""` if null. |
| `concept_category` | **Setting affiliation** of the title, from its own IGDB concept keyword (Decision 009; construct clarified by Decision 012) | Categorical: `"concept_a"` / `"concept_b"` / `"both"` / `"neither"` | IGDB keyword `cyberpunk` (103) → `concept_a`; `post-apocalyptic` (69) → `concept_b`; both → `both`; neither → `neither` | **Read as cyberpunk-SET / post-apocalyptic-SET, not as the full concept.** The concept definitions are conjunctive (setting + play structure); this variable keys on the setting keyword alone, so it admits titles set in the world whose gameplay is different (κ = 0.37–0.40 against an independent coder, with zero A-vs-B confusion). `"neither"` records are excluded from the frame. |
| `setting_category` | Analysis-facing alias of `concept_category`, named so the variable matches the construct it measures (Decision 012) | Same values as `concept_category` | Derived: `setting_category = concept_category` | Use this name in the model, figures and report. |
| `production_tier` | Production scale of the title (supplementary sample only — Decision 008) | Categorical: `"indie"` / `"aa"` / `"aaa"` | Classified from IGDB `involved_companies` publisher/developer via documented heuristic in `collect_supplementary.py` | Code as `"unknown"` if publisher data absent; flagged for PM review. |

---

## Steam Engagement Variables (Primary Outcomes)

| Variable | Definition | Value Type | Source | Missing-Data Rule |
|---|---|---|---|---|
| `total_positive` | Total number of Steam reviews classified as positive | Integer ≥ 0 or null | Steam `GET /appreviews/<appid>?json=1&language=all` → `query_summary.total_positive` | Code as `null` if Steam App ID not found or request fails. |
| `total_negative` | Total number of Steam reviews classified as negative | Integer ≥ 0 or null | Steam `query_summary.total_negative` | Code as `null` if unavailable. |
| `total_reviews` | Count of Steam reviews that **contribute to the Steam review score** — NOT all reviews ever posted. Steam excludes reviews it flags as off-topic activity, so a title flagged `bIsReviewLanguageOutlier` can read 0 here while its store page displays thousands (found 11 Oct 2026: Crystalfall 0 vs 2,166; D1AL-ogue 0 vs 5,166) | Integer ≥ 0 or null | Steam `query_summary.total_reviews` | Code as `null` if unavailable. **This is a score-counting count, and it must be described that way in the write-up.** |
| `review_score` | Steam's internal review score integer (1–10) | Integer 1–10 or null | Steam `query_summary.review_score` | Code as `null` if unavailable. |
| `review_score_desc` | Steam's textual review score description | String or null | Steam `query_summary.review_score_desc` (e.g., "Overwhelmingly Positive") | Code as `null` if unavailable. |
| `review_participation` | Alias / label for `total_reviews` used in analysis to clarify it is NOT sales, revenue, unique players, or all-platform popularity | Integer ≥ 0 or null | Derived: `review_participation = total_reviews` | Same as `total_reviews`. |
| `player_count` | Current simultaneous player count on Steam at time of collection | Integer ≥ 0 or null | Steam `ISteamUserStats/GetNumberOfCurrentPlayers/v1/?appid=<id>` → `response.player_count` | Code as `null` if API returns error or App ID not matched. |
| `steam_fetch_error` | Error code if Steam data could not be retrieved | String or null | Captured by collection script | `null` if Steam data retrieved successfully; one of: `"no_steam_appid"` / `"reviews_failed"` / `"player_count_failed"` / `"rate_limited"` |

---

## Derived Coding Variables

| Variable | Definition | Value Type | Source | Missing-Data Rule |
|---|---|---|---|---|
| `world_setting` | Thematic world setting derived from IGDB **keywords** | Categorical: `"cyberpunk_urban"` / `"post_apocalypse"` / `"dystopian"` / `"other"` | Coded from IGDB keyword names: `cyberpunk` (id 103) / `post-apocalyptic` (id 69) — see note | Code as `"other"` if neither keyword is present. |
| `game_structure` | Degree of narrative linearity derived from `game_modes`, `summary`, `keywords` | Categorical: `"linear"` / `"semi_linear"` / `"mixed"` / `"unclear"` | Coded post-collection from text fields (see note) | Code as `"unclear"` if insufficient data. |
| `main_gameplay` | Dominant gameplay descriptor derived from genre + keyword overlap | Categorical: `"action_combat"` / `"shooter"` / `"exploration"` / `"puzzle"` / `"platformer"` / `"narrative"` / `"mixed"` | Coded from `primary_genre` and top keywords | Code as `"mixed"` if multiple strong signals present. |

---

## Quality and Provenance Flags

Added during the clean-data build (`analysis/scripts/validate_and_clean.py`). See `analysis/outputs/validation_report_2026-10-09.md`.

| Variable | Definition | Value Type | Source | Missing-Data Rule |
|---|---|---|---|---|
| `legacy_port` | True when the title's **original release predates the sampling window** while its PC release falls inside it — i.e. a port or re-release to Steam rather than a genuinely new title (Decision 007). Such rows are *includable* under Decision 010 (membership keys on the earliest PC date); the flag keeps them auditable rather than silently treated as new. | Boolean | Derived: `first_release_date < 2024-10-09` (IGDB) | Always populated (`False` when not flagged). Decision 007 originally applied to the pilot only; extended to the main sample 2026-10-11. |
| `years_since_original_release` | Whole years between the title's original release and the collection date. Companion to `legacy_port`; `null` when `first_release_date` is absent. | Integer or null | Derived from `first_release_date` and `collection_date` | Code as `null` when `first_release_date` is absent. |
| `first_release_date` | Original first release date (any platform), `YYYY-MM-DD` | Date (ISO 8601) | IGDB `first_release_date` | Code as `null` if absent. |
| `release_within_30d_of_collection` | True when `release_date` is within 30 days of `collection_date`; review count may be incomplete (source-manifest rule) | Boolean | Derived from `release_date` and `collection_date` | Always populated. |
| `review_participation` | Primary outcome — reviews counting toward the Steam review score, kept as a **count**; `0` is a valid observed value (Decision 011, amending Decision 004) | Integer ≥ 0 | Derived from Steam `total_reviews` | Null **only** when Steam data is genuinely unavailable (no app id, or a failed request) — never for a measured zero. **Two rows read 0 because Steam filters their reviews, not because they are unreviewed — see `analysis/outputs/sensitivity_flagged_reviews_2026-10-11.md`.** |
| `steam_app_type` | Steam store item type for the resolved app id | String or null | Steam `store.steampowered.com/api/appdetails` → `data.type` | Must equal `"game"`; rows of any other type (`dlc`, `demo`, `music`, `bundle`) are rejected at collection. |
| `appid_source` | Where the Steam app id came from | `"igdb"` / `"store_search"` / `"unresolved"` | IGDB `external_games` (source 1) + `websites.url`, else the Steam store search endpoint | `"store_search"` marks a fallback resolution for rows IGDB did not link. |
| `steam_appid_candidates` | All Steam app IDs found in IGDB (`external_games` source 1 + `websites.url`) before validation | List of strings | IGDB `external_games`/`websites` | Empty list if none. Supplementary sample only. |

---

## Platform and Metadata Variables

| Variable | Definition | Value Type | Source | Missing-Data Rule |
|---|---|---|---|---|
| `platforms_confirmed` | Comma-separated list of confirmed platform releases | String | Cross-referenced from IGDB `release_dates.platform` and `websites`; PlayStation/Xbox/Nintendo confirmed via official manufacturer pages | Code as `"PC_only"` if only PC confirmed. |
| `playstation_release` | PlayStation platform confirmed | Boolean or null | Official PlayStation page (store.playstation.com) — manual check | Code as `null` if not confirmed. |
| `xbox_release` | Xbox platform confirmed | Boolean or null | Official Xbox page (xbox.com) — manual check | Code as `null` if not confirmed. |
| `nintendo_release` | Nintendo platform confirmed | Boolean or null | Official Nintendo page (nintendo.com) — manual check | Code as `null` if not confirmed. |
| `age_rating` | Publicly available age rating (e.g., ESRB E10+, PEGI 12) | String or null | IGDB `age_ratings` field, or official publisher page | Code as `"missing"` if not publicly documented. |
| `price` | Current Steam listed price in USD at time of collection | Float or null | Steam store page (accessed via browser or Steam API if available) | Code as `null` if not available or game is not yet released. |
| `collection_date` | ISO 8601 timestamp of when this record was retrieved | DateTime (ISO 8601) | Recorded by collection script at time of API call | Always populated. |

---

## Access and Provenance Variables

| Variable | Definition | Value Type | Source | Missing-Data Rule |
|---|---|---|---|---|
| `steam_review_url` | Full URL used to fetch Steam review data | String | Constructed: `https://store.steampowered.com/appreviews/{steam_appid}?json=1&language=all` | Always populated when App ID exists. |
| `steam_player_url` | Full URL used to fetch Steam player count | String | Constructed: `https://api.steampowered.com/ISteamUserStats/GetNumberOfCurrentPlayers/v1/?appid={steam_appid}` | Always populated when App ID exists. |
| `access_condition` | Permitted access route used for each data source | String | `"public_api"` for Steam; `"igdb_twitch_oauth_noncommercial"` for IGDB | Required. |
| `data_limitation_note` | Any restriction or limitation on the data from this source | String | Free-text note | Code as `"none"` if no limitations. |

---

## Coding Ruleset Summary

### `concept_category` (primary classification)
```
CONCEPT_A_TAGS = {
    "cyberpunk", "science-fiction", "action", "shooter", "pixel-art",
    "dystopian", "narrative", "跑酷", "side-scroller", "metroidvania",
    "2d", "indie", "heist", "corporate",
}
CONCEPT_B_TAGS = {
    "post-apocalyptic", "post-apocalypse", "exploration", "puzzle",
    "platformer", "parkour", "treasure-hunt", "mystery", "narrative",
    "scavenger", "survival", "open world", "adventure",
}
```
Game must share ≥1 tag with a concept's set to be classified as that concept.
If both sets match → `"both"`. If neither → `"neither"` (excluded from pilot).

### `world_setting`
> **Corrected 2026-10-09 — uses KEYWORDS, not theme IDs.** IGDB has **no** Cyberpunk or Post-Apocalyptic *theme*; themes 39 and 40 are actually **Warfare** and **Party**. Cyberpunk and post-apocalyptic are IGDB **keywords** (`cyberpunk` = id 103; `post-apocalyptic` = id 69). The earlier draft rule that keyed on theme IDs 39/40 was factually wrong and has been replaced. Verified against the IGDB `/themes` and `/keywords` endpoints.
- `cyberpunk`/`cyberpunk rpg`/`cybernetics`/`cyberspace` keyword present → `"cyberpunk_urban"`
- `post-apocalyptic`/`postapocalyptic`/`apocalyptic`/`apocalypse` keyword present → `"post_apocalypse"`
- both present → `"dystopian"`
- neither → `"other"`

> **Sensitivity-check only — NOT the primary classifier (decision-log Entry 005).** The brief's conceptual model targets cyberpunk/post-apo *world setting*; on the current pilot data this rule returns `"other"` for 19/20 games (only one game carries the `cyberpunk` keyword), so the rule cannot discriminate Concept A from Concept B in this sample. The primary comparison uses `concept_category` (tag-rule below) and `world_setting` is retained as a sensitivity check at the n=100 stage. If the full sample still yields >50% `"other"`, drop the rule and report only the tag-based comparison.

### `game_structure`
> **`game_modes` is now collected** (added to the collection script 2026-10-09). The full rule applies when a record has `game_modes`; the pilot raw (collected before this change) lacks the field, so those records fall back to a text-only reduced rule. Re-running the collection backfills it. See `analysis/outputs/validation_report_2026-10-09.md` §5.
- requires the **Single player** mode precondition; if modes are present and exclude single-player → `"unclear"`
- text contains heist/chase/escape/pursuit cues only → `"linear"`
- text contains explore/discover/optional/backtrack cues only → `"semi_linear"`
- both cue families present → `"mixed"`
- otherwise → `"unclear"`

---

## Model Roles

Every variable's part in the estimated model, so that no input is used without
a stated role. The full specification is `docs/analysis-model.md` §3.

| Role | Variable | Notes |
|---|---|---|
| **Outcome** | `review_participation` (= `total_reviews`), log-transformed as `log(1 + review_participation)` | A count of Steam reviews that contribute to the review score. Not sales, revenue, players or all-platform popularity. `0` is a valid observation (Decision 011). |
| **Primary predictor** | `cyberpunk_set` — 1 when `setting_category == concept_a`, else 0 | **β₁ is the quantity of interest.** Read as cyberpunk-*set*, not as the full concept (Decision 012). |
| **Control** | `log_days` = `log(days_since_pc_release)` | Release maturity is the one variable that mechanically drives review accumulation. |
| **Control** | `early_access_i` = `early_access` as an indicator | Early-access titles accumulate reviews on a different curve. |
| **Not in the primary model** | `production_tier`, `price`, `review_score`, `age_rating`, `player_count`, `major_publisher` | `production_tier` varies only on the supplementary sample (Decision 008) and is not identifiable here. `player_count` is a same-day snapshot, not a cumulative measure. The remainder are block-level or unmeasured factors — named as limitations rather than claimed as controls. |
| **Sensitivity-only** | `world_setting`, `review_score_desc`, `legacy_port`, `years_since_original_release` | Diagnostics and sensitivity checks. None ever substitutes for the frozen primary specification. |

---

## Multi-label fields and ambiguous cases

IGDB **genre, theme, keyword and game-mode fields are multi-label** — one title
may carry several values in each. They are kept in full: a list in
`data/clean/main_clean.json`, joined with `"; "` in the CSV export. Nothing is
collapsed to a single value, so the complete label set stays auditable.

**`primary_genre` is a display field, not a model input.** It takes IGDB's
first-listed genre, and first-listing order is a provider convention rather
than a property of the title. The full set lives in `all_genres` and the model
roles table above records what is actually estimated.

**Ambiguous cases** are records a rule cannot assign one value to. Each is
resolved by stated precedence and flagged — never dropped silently:

| Field | Ambiguity | Rule applied |
|---|---|---|
| `concept_category` | both concept keywords present | coded `"both"` — outside the balanced A/B contrast |
| `concept_category` | neither concept keyword present | coded `"neither"` — outside the sampling frame |
| `world_setting` | both keyword families present | `"dystopian"` |
| `game_structure` | both cue families present in the summary | `"mixed"` |
| `main_gameplay` | several strong genre or keyword signals | `"mixed"` |
| `production_tier` | publisher data absent or conflicting | `"unknown"`, flagged for PM review |

The 100-title main sample contains **no `"both"` and no `"neither"` rows** — the
balanced draw is 50 `concept_a` / 50 `concept_b`. Titles that could not be
assigned a side were removed before the draw, alongside the 14 rows rejected at
collection (`no_steam_appid` n = 10, `steam_type=dlc` n = 2, `steam_type=None`
n = 2), recorded in `data/raw/main_sample_20261010_131855_rejected.json`.

Where a stored label disagreed with the independent second coder, the
disagreement is reported **before** reconciliation rather than resolved
silently — see `analysis/outputs/doublecoding_agreement_2026-10-10.md`.

---

## Notes on Outcome Interpretation

| Metric | What it measures | What it does NOT measure |
|---|---|---|
| `review_participation` (= `total_reviews`) | Volume of player feedback on Steam — a proxy for audience reach and engagement intensity | Total sales, total players, revenue, review quality/sentiment ratio, long-tail engagement, cross-platform popularity |
| `player_count` | Current simultaneous players at moment of collection | Peak historical players, total unique players, sales, revenue, long-term engagement |
| `review_score` | Steam's aggregated sentiment score (1–10 scale) | Absolute quality, subjective player satisfaction, review representativeness |

**These are engagement signals, not success metrics. Associational analysis only.**
