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
| `summary` | Full IGDB game summary / description text | String (text) | IGDB `summary` | Code as `""` if null. |
| `concept_category` | Concept relevance classification derived from tag ruleset | Categorical: `"concept_a"` / `"concept_b"` / `"both"` / `"neither"` | Coded post-collection from `all_genres`, `themes`, `keywords`, `summary` via keyword-matching ruleset | `"neither"` assigned when no relevant tags detected. |

---

## Steam Engagement Variables (Primary Outcomes)

| Variable | Definition | Value Type | Source | Missing-Data Rule |
|---|---|---|---|---|
| `total_positive` | Total number of Steam reviews classified as positive | Integer ≥ 0 or null | Steam `GET /appreviews/<appid>?json=1&language=all` → `query_summary.total_positive` | Code as `null` if Steam App ID not found or request fails. |
| `total_negative` | Total number of Steam reviews classified as negative | Integer ≥ 0 or null | Steam `query_summary.total_negative` | Code as `null` if unavailable. |
| `total_reviews` | Total count of all Steam reviews (positive + negative) | Integer ≥ 0 or null | Steam `query_summary.total_reviews` | Code as `null` if unavailable. |
| `review_score` | Steam's internal review score integer (1–10) | Integer 1–10 or null | Steam `query_summary.review_score` | Code as `null` if unavailable. |
| `review_score_desc` | Steam's textual review score description | String or null | Steam `query_summary.review_score_desc` (e.g., "Overwhelmingly Positive") | Code as `null` if unavailable. |
| `review_participation` | Alias / label for `total_reviews` used in analysis to clarify it is NOT sales, revenue, unique players, or all-platform popularity | Integer ≥ 0 or null | Derived: `review_participation = total_reviews` | Same as `total_reviews`. |
| `player_count` | Current simultaneous player count on Steam at time of collection | Integer ≥ 0 or null | Steam `ISteamUserStats/GetNumberOfCurrentPlayers/v1/?appid=<id>` → `response.player_count` | Code as `null` if API returns error or App ID not matched. |
| `steam_fetch_error` | Error code if Steam data could not be retrieved | String or null | Captured by collection script | `null` if Steam data retrieved successfully; one of: `"no_steam_appid"` / `"reviews_failed"` / `"player_count_failed"` / `"rate_limited"` |

---

## Derived Coding Variables

| Variable | Definition | Value Type | Source | Missing-Data Rule |
|---|---|---|---|---|
| `world_setting` | Thematic world setting derived from IGDB theme IDs | Categorical: `"cyberpunk_urban"` / `"post_apocalypse"` / `"dystopian"` / `"other"` | Coded from IGDB theme IDs: Cyberpunk = ID 39; Post-Apocalyptic = ID 40 | Code as `"other"` if neither theme is present. |
| `game_structure` | Degree of narrative linearity derived from `game_modes`, `summary`, `keywords` | Categorical: `"linear"` / `"semi_linear"` / `"open_world"` / `"unclear"` | Coded post-collection from `game_modes` and text fields | Code as `"unclear"` if insufficient data. |
| `main_gameplay` | Dominant gameplay descriptor derived from genre + keyword overlap | Categorical: `"action_combat"` / `"shooter"` / `"exploration"` / `"puzzle"` / `"platformer"` / `"narrative"` / `"mixed"` | Coded from `primary_genre` and top keywords | Code as `"mixed"` if multiple strong signals present. |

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
- IGDB theme ID 39 (Cyberpunk) → `"cyberpunk_urban"`
- IGDB theme ID 40 (Post-Apocalyptic) → `"post_apocalypse"`
- Both present → `"dystopian"`
- Neither → `"other"`

> **Sensitivity-check only — NOT the primary classifier (decision-log Entry 005).** The brief's conceptual model targets cyberpunk/post-apo *world setting*; on the current pilot data this rule returns `"other"` for 19/20 games (only one game has theme 39), so the rule cannot discriminate Concept A from Concept B in this sample. The primary comparison uses `concept_category` (tag-rule below) and `world_setting` is retained as a sensitivity check at the n=100 stage. If the full sample still yields >50% `"other"`, drop the rule and report only the tag-based comparison.

### `game_structure`
- `game_modes` includes *Single-player* + `keywords`/`summary` contains heist/chase/escape terms → `"linear"`
- `game_modes` includes *Single-player* + `keywords`/`summary` contains explore/discover/optional terms → `"semi_linear"`
- Otherwise → `"unclear"`

---

## Notes on Outcome Interpretation

| Metric | What it measures | What it does NOT measure |
|---|---|---|
| `review_participation` (= `total_reviews`) | Volume of player feedback on Steam — a proxy for audience reach and engagement intensity | Total sales, total players, revenue, review quality/sentiment ratio, long-tail engagement, cross-platform popularity |
| `player_count` | Current simultaneous players at moment of collection | Peak historical players, total unique players, sales, revenue, long-term engagement |
| `review_score` | Steam's aggregated sentiment score (1–10 scale) | Absolute quality, subjective player satisfaction, review representativeness |

**These are engagement signals, not success metrics. Associational analysis only.**
