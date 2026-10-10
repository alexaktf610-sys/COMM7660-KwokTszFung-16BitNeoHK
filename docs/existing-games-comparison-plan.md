# Existing Games Comparison Plan
## Project: Comparing Audience Engagement for Concept A vs. Concept B Game Narratives

**Source concepts:** `COMM7660-KwokTszFung-16BitNeoHK/docs/phase1-working-plan.md`  
**Date:** 2026-10-09  
**Cutoff date for population:** **2026-10-09** (24-month window: 2024-10-09 to 2026-10-09) — frozen by PM, see `docs/decision-log.md` Entry 001  
**Default working cutoff:** *No longer applicable — frozen 2026-10-09 above.*

---

## 1. Research Question

**RQ:** Among recent PC indie games, do games with a cyberpunk mercenary linear-action narrative (Concept A) and games with a post-apocalypse scavenger treasure-hunt narrative (Concept B) differ in audience engagement, and are any observed differences associated with specific genre tags or narrative/gameplay features?

This question is **associational**. It does not establish that any feature *causes* higher or lower engagement.

---

## 2. Defined Population

**Target population:** Commercially released PC games whose IGDB tags identify them as **cyberpunk** or **post-apocalyptic** — the two world settings behind Concept A and Concept B.

**Inclusion criteria:**
- Platform includes PC (IGDB platform ID 6, or Steam release confirmed)
- Carries the IGDB keyword `cyberpunk` (id 103) and/or `post-apocalyptic` (id 69) — the concept signal (see `decision-log.md` Entry 009)
- Initial release date between **2024-10-09 and 2026-10-09** (24 months before the frozen cutoff 2026-10-09)
- Game type: video game (not DLC, demo, or soundtrack-only entry)

**Exclusion criteria:**
- Non-English or primarily non-English language games (to maintain narrative coding consistency)
- Mobile-only or console-only titles with no PC release
- Games carrying neither concept keyword
- Games carrying **both** keywords, recorded as `both` and held out of the two-group contrast

**Rationale:** The research question compares two specific concept hooks, so the population is defined by those hooks rather than by genre. Selecting on the concept keyword makes classification deterministic — the selection criterion *is* the classifier — and yields genuine, non-trivial Concept A and Concept B groups. The earlier "Indie genre" filter produced a sample that carried almost no concept signal (1 of 20 pilot records), which is why it was replaced.

**Scope of inference:** conclusions apply to concept-tagged PC games in the window, not to the whole PC market. The analysis must state this restriction explicitly rather than generalising.

---

## 3. Sampling Frame and Proposed Sample

### 3.1 Sampling Frame

**Primary frame:** IGDB API — queried via the `games` endpoint with filters on `release_dates.date` and `keywords` (`cyberpunk` = 103, `post-apocalyptic` = 69). The PC-platform check and the inclusion-date rule are applied client-side because IGDB's server-side platform filter is unreliable.  
API documentation: https://api-docs.igdb.com/

**Frame size (enumerated 2026-10-10):** with membership defined by the date the game **first became available on PC** (`decision-log.md` Entry 010), the frame holds **239 concept-tagged PC games** — 88 cyberpunk, 146 post-apocalyptic, 5 carrying both keywords (held out of the two-group contrast). A balanced 50/50 draw is feasible.

> **Inclusion-date check (2026-10-10):** IGDB stores two PC dates for many games — an early-access start and a 1.0 release. `first_release_date` tracks the 1.0 date, and filtering on it admitted games whose Steam exposure began years earlier (Glitchpunk EA 2021 → 1.0 2024; Cyber Knights EA 2023 → 1.0 2025). Because reviews accrue from the day the store page opens, inclusion uses the **minimum PC date**. A first draw of 100 was discarded when this was found — **11 of 100 titles** had pre-window PC exposure.

**Complementary frame (Steam engagement data only):** Steam Web API and Steam Store endpoints. The Steam App ID for each IGDB-matched title is extracted from the IGDB `websites.url` field (Source-Access Manifest, Source 4), since `ISteamApps/GetAppList/v0002/` returns HTTP 404 and cannot be used for app enumeration. Review counts (`total_reviews`, `total_positive`, `total_negative`, `review_score`, `review_score_desc`) are retrieved from the public `store.steampowered.com/appreviews/<appid>?json=1` endpoint. Current concurrent players are retrieved from `ISteamUserStats/GetNumberOfCurrentPlayers/v1/?appid=<id>`.  
API documentation: https://partner.steamgames.com/doc/webapi

**Estimated frame size:** Based on typical indie PC release density (~150–250 titles/month), the 24-month window is estimated at **3,000–6,000 titles** (no official IGDB-published count). The exact count will be established during frame enumeration.

### 3.2 Proposed Sample

- **Target (frozen):** **100 titles** for the final analysis (see `decision-log.md` Entry 002)
- **Selection method (frozen 2026-10-10 — Decision 009):** **balanced stratified random draw** — 50 Concept A + 50 Concept B, drawn without replacement from the concept-keyword frame using a seeded RNG (`random.seed(42)`). Games carrying *both* keywords (~10) are held out of the two-group contrast. The balanced allocation is chosen over a proportional one to maximise statistical power for the A-vs-B contrast; the frame's own 108/169 composition is reported separately as a descriptive fact.
- **Pilot sample:** 10–20 titles (already completed — see `docs/pilot-review.md`)
- **Final analysis sample:** 100 titles minimum (frozen by PM); 100 is the lower bound of the brief's 100-200 range and is justified on time-budget grounds (10 days to Phase 1 deadline). The full model has 5 parameters (see §11) so n=100 supports a 20:1 observation-to-parameter ratio, above the 10:1 minimum rule of thumb.

---

## 4. Primary and Complementary Sources

### 4.1 Primary Source: IGDB API

| Attribute | Detail |
|---|---|
| **Name** | IGDB (Internet Game Database) |
| **URL** | https://www.igdb.com |
| **API docs** | https://api-docs.igdb.com/ |
| **Access method** | OAuth2 client-credentials flow via Twitch developer account (free tier) |
| **Access terms** | Free for non-commercial use under the [Twitch Developer Service Agreement](https://www.twitch.tv/p/legal/developer-agreement/). Requires a Twitch account with 2FA enabled and a registered application in the Twitch Developer Portal. |
| **Rate limits** | 4 requests per second |
| **Fields used in this study** | `id`, `name`, `release_dates.date`, `release_dates.platform`, `genres.name`, `themes.name`, `game_modes.name`, `player_perspectives.name`, `keywords.name`, `summary`, `popularity`, `url` (Steam URL if available) |

**Access conditions:** Non-commercial academic research only. Commercial use requires a paid IGDB license. All published outputs must attribute IGDB.

### 4.2 Complementary Source: Steam Web API

| Attribute | Detail |
|---|---|
| **Name** | Steamworks Web API |
| **URL** | https://partner.steamgames.com/doc/webapi |
| **Access method** | Public HTTP GET; no authentication required for read-only endpoints used here |
| **Access terms** | Governed by the [Steam Web API Terms of Use](https://steamcommunity.com/dev/apiterms) and [Steam Online Subscription Agreement](https://store.steampowered.com/subscriber_agreement/). |
| **Key endpoints used** | `ISteamUserStats/GetNumberOfCurrentPlayers/v1/` (current concurrent players by app ID); `store.steampowered.com/appreviews/<appid>?json=1` (review counts) |
| **Fields used in this study** | Steam App ID (extracted from IGDB `websites.url`), current player count (`GetNumberOfCurrentPlayers`), review counts (`total_reviews`, `total_positive`, `total_negative`, `review_score`, `review_score_desc`) |

> **Note on SteamDB:** SteamDB (steamdb.info) explicitly states it has **no public API**. Automated access is prohibited. Researchers requiring Steam data must use the official Steam Web API. Do not attempt to scrape or programmatically access SteamDB.

> **Note on Steam review counts:** Steam review counts are publicly visible on store pages but are **not available via any official Steam API**. Scraping Steam store pages violates `robots.txt` and the Steam Subscriber Agreement. Review counts are therefore **not used** in this study.

---

## 5. Pilot Sampling Rule

**Pilot sample size (completed):** 20 titles, drawn under the frozen 24-month window (2024-10-09 to 2026-10-09). The pilot as actually run returned 20 records; see `docs/pilot-review.md` and `data/raw/pilot_raw_v2_20261009_011815.json`.

**Procedure (as executed for the pilot):**
1. Query IGDB for PC games with `release_dates.date` between 2024-10-09 and 2026-10-09.
2. Expand/tag-filter as needed until ≥10 titles are obtained (pilot returned 20).
3. Retrieve all IGDB fields listed in the codebook (Section 8) for each pilot title.
4. Attempt to match each title to a Steam App ID by parsing the IGDB `websites.url` field for any `store.steampowered.com/app/<id>/` URL.
5. If matched, retrieve `total_reviews` (→ `review_participation`) via `GET https://store.steampowered.com/appreviews/<appid>?json=1`, and `player_count` via `ISteamUserStats/GetNumberOfCurrentPlayers/v1`.
6. Apply the narrative coding ruleset (Section 7.2) to each pilot title to test codeability.

**Pilot exit criterion (met):** Data successfully retrieved from IGDB for ≥10 titles (20 retrieved, 100% Steam ID match).

**Purpose:** Validate field availability, test Steam ID matching success rate, identify missing-data patterns, and refine the narrative-coding ruleset before full collection.

---

## 6. Outcome Measure: Audience Engagement

### 6.1 Primary Outcome: Review Participation (Steam Review Endpoint)

| Attribute | Detail |
|---|---|
| **Variable name** | `review_participation` (alias of Steam `total_reviews`) |
| **Source** | Steam Store — App Review Endpoint, `GET https://store.steampowered.com/appreviews/<appid>?json=1&language=all` |
| **Definition** | Total count of all Steam reviews (positive + negative) for a given title, returned by `query_summary.total_reviews`. Used as a proxy for audience reach and engagement intensity on the Steam platform. |
| **What it measures** | Volume of player feedback on Steam — a proxy for audience reach and engagement intensity within the Steam player base. |
| **What it does NOT measure** | Total sales, total unique players, revenue, review quality or sentiment ratio, long-tail engagement, cross-platform popularity. |
| **Metric type** | Continuous numeric (integer count), right-skewed; analysed as `log(1 + review_participation)` in the statistical model. |
| **Known biases** | Inflated for longer-lived and AAA-scale titles; depressed for very recent releases; biased toward English-speaking Steam users; does not capture players who do not leave reviews. |
| **Access status** | ✅ Confirmed. The app-review JSON endpoint is publicly accessible and is the documented route named in the assignment brief (Valve, n.d.). |

### 6.2 Secondary Outcome: Current Concurrent Players (Steam Web API)

| Attribute | Detail |
|---|---|
| **Variable name** | `player_count` |
| **Source** | Steam Web API — `ISteamUserStats/GetNumberOfCurrentPlayers/v1/?appid=<id>` |
| **Definition** | Number of players simultaneously connected to the game on Steam at the moment of API call. |
| **What it measures** | Point-in-time concurrent activity — a supplementary signal of live engagement, not a stable measure. |
| **What it does NOT measure** | Peak historical players, total unique players, sales, revenue, long-term engagement. |
| **Metric type** | Continuous numeric (integer count), single-snapshot. |
| **Known biases** | Fluctuates constantly; not a stable engagement metric without repeated time-point sampling. Inflated for F2P titles and games bundled with Steam hardware. |

> **Steam review counts are not collected via web scraping.** The Steam store HTML is off-limits under `robots.txt` and the Steam Subscriber Agreement. However, Steam's own app-review JSON endpoint (`store.steampowered.com/appreviews/<appid>?json=1`) is publicly accessible without authentication and is the documented route for retrieving review counts. This study uses that endpoint, not store-page scraping. The Steam `GetAppList/v0002` endpoint was previously planned for app enumeration but is confirmed to return HTTP 404; the app ID is instead extracted from each game's IGDB `websites.url` (see Source-Access Manifest, Source 4).

---

## 7. Predictors Relevant to Both Concepts

### 7.1 Genre Variable

| Variable | Definition | Values |
|---|---|---|
| `primary_genre` | The first-listed genre classification from IGDB | Action, Adventure, Role-Playing (RPG), Simulation, Strategy, Puzzle, etc. |
| `all_genres` | Full comma-separated list of all IGDB genre names for the game | Comma-separated string |

IGDB allows multiple genre tags. The first-listed genre is used as `primary_genre` to avoid multi-label fragmentation in categorical analysis. Games with no genre in IGDB are coded `"unknown"`.

**Concept alignment:**
- **Concept A** (cyberpunk mercenary linear-action): Expected genres — *Action*, *Action RPG*, *Adventure*, *Shooter*, or *Hack and Slash*.
- **Concept B** (post-apocalypse scavenger treasure-hunt): Expected genres — *Adventure*, *RPG*, *Action*, *Puzzle*, or *Open World*.

### 7.2 Narrative/Gameplay Feature: Protagonist Motivation

| Variable | Definition | Values |
|---|---|---|
| `protagonist_motivation` | Dominant motivation of the player-character, derived from IGDB text fields via keyword ruleset | `"wealth_fame"` (Concept A type), `"identity_mystery"` (Concept B type), `"other"`, `"undetermined"` |

**Coding ruleset (to be validated in pilot):**

*"wealth_fame" (Concept A) — coded when at least 2 of the following conditions are met:*
- IGDB `themes.name` contains *Cyberpunk* or *Dystopian*
- IGDB `keywords.name` contains *mercenary*, *corporate espionage*, *heist*, *corporate*, *theft*, or *upgrade/transformation*
- IGDB `summary` contains terms suggesting wealth, fame, corporate rivalry, or involuntary physical transformation

*"identity_mystery" (Concept B) — coded when at least 2 of the following conditions are met:*
- IGDB `themes.name` contains *Post-Apocalyptic* or *Survival*
- IGDB `keywords.name` contains *scavenger*, *relic*, *bloodline*, *memory*, *treasure hunt*, *mystery*, or *history*
- IGDB `summary` contains terms suggesting ancestry, identity discovery, or relic collection

*"other"* — meets neither ruleset  
*"undetermined"* — insufficient text fields to apply ruleset

Inter-rater reliability should be established during the pilot phase if multiple raters are involved.

### 7.3 Narrative/Gameplay Feature: Game Structure

| Variable | Definition | Values |
|---|---|---|
| `game_structure` | Degree of narrative linearity, derived from IGDB `game_modes` and `summary` | `"linear"` (Concept A type), `"semi_linear"` (Concept B type), `"unknown"` |

**Coding rule:**
- If IGDB `game_modes` includes *Single-player* and `summary` or `keywords` reference a heist, chase, escort, or time-limited objective → `"linear"`
- If IGDB `game_modes` includes *Single-player* and `summary` or `keywords` reference exploration, discovery, optional objectives, or backtracking → `"semi_linear"`
- If insufficient data → `"unknown"`

### 7.4 Narrative/Gameplay Feature: World Setting

| Variable | Definition | Values |
|---|---|---|
| `world_setting` | Dominant thematic setting of the game world | `"cyberpunk_urban"` (Concept A type), `"post_apocalypse"` (Concept B type), `"dystopian"`, `"other"` |

**Coding rule:**
- IGDB theme ID 39 (*Cyberpunk*) present → `"cyberpunk_urban"`
- IGDB theme ID 40 (*Post-Apocalyptic*) present → `"post_apocalypse"`
- Both present or ambiguous → `"dystopian"`
- Neither present → `"other"`

### 7.5 Narrative/Gameplay Feature: Player Perspective

| Variable | Definition | Values |
|---|---|---|
| `player_perspective` | Dominant player camera perspective | First-person, Third-person, Isometric, Bird-view, Side-view, Text-based, Unknown |

Sourced directly from IGDB `player_perspectives.name`. Coded `"Unknown"` if field is empty.

---

## 8. Draft Codebook Table

| Variable | Definition | Value Type | Source | Missing-Data Rule |
|---|---|---|---|---|
| `game_id` | Unique IGDB identifier | Integer | IGDB `games` endpoint, field `id` | Required — exclude record if null |
| `game_title` | Full official title of the game | String | IGDB `games` endpoint, field `name` | Exclude if `name` is null/empty |
| `release_date` | First global release date (YYYY-MM-DD) | Date | IGDB `release_dates` subfield, `date` | Exclude if `release_dates.date` is null for PC platform |
| `steam_appid` | Steam application ID if available | String or null | Extracted from IGDB `websites.url` where URL contains `store.steampowered.com/app/` | Code as `null` if no match found |
| `platform_pc` | PC platform confirmed in IGDB | Boolean | IGDB `release_dates.platform` = 6 | Required — if false, game excluded from frame |
| `primary_genre` | First-listed IGDB genre name | Categorical string | IGDB `genres.name`[0] | Code as `"unknown"` if `genres` list is empty |
| `all_genres` | Full comma-separated list of IGDB genre names | String | IGDB `genres.name` | Code as `""` if no genres |
| `themes` | All IGDB theme names | String (comma-separated) | IGDB `themes.name` | Code as `""` if no themes |
| `game_modes` | Single-player / Multiplayer / Co-op | Categorical string | IGDB `game_modes.name` | Code as `"unknown"` |
| `player_perspective` | Dominant player perspective | Categorical string | IGDB `player_perspectives.name` | Code as `"unknown"` |
| `keywords` | IGDB keyword tags (top relevant entries) | String (comma-separated) | IGDB `keywords.name` | Code as `""` |
| `summary` | IGDB summary / description text | String (text) | IGDB `games` endpoint, field `summary` | Code as `""` if null |
| `protagonist_motivation` | Derived narrative type per ruleset | Categorical: `"wealth_fame"` / `"identity_mystery"` / `"other"` / `"undetermined"` | Coded post-collection from `keywords`, `themes`, `summary` | Code as `"undetermined"` if ruleset returns no match |
| `game_structure` | Derived linearity type | Categorical: `"linear"` / `"semi_linear"` / `"unknown"` | Coded from `game_modes`, `summary`, `keywords` | Code as `"unknown"` if insufficient data |
| `world_setting` | Derived thematic setting | Categorical: `"cyberpunk_urban"` / `"post_apocalypse"` / `"dystopian"` / `"other"` | Coded from IGDB theme IDs | Code as `"other"` if no relevant themes present |
| `review_participation` | Total Steam reviews for the title; primary outcome | Integer ≥ 0 or null | Steam `GET /appreviews/<appid>?json=1&language=all` → `query_summary.total_reviews` | Code as `null` for games released within 30 days of collection date |
| `total_positive` | Total positive Steam reviews | Integer ≥ 0 or null | Steam `query_summary.total_positive` | Code as `null` if unavailable |
| `total_negative` | Total negative Steam reviews | Integer ≥ 0 or null | Steam `query_summary.total_negative` | Code as `null` if unavailable |
| `review_score` | Steam internal review score (1–10) | Integer 1–10 or null | Steam `query_summary.review_score` | Code as `null` if unavailable |
| `review_score_desc` | Steam textual review score description | String or null | Steam `query_summary.review_score_desc` | Code as `null` if unavailable |
| `data_collection_date` | Date this record was retrieved | Date | Recorded at time of API query | Required for all records |

---

## 9. Risks, Unmeasured Factors, and Access Limitations

### 9.1 Data Quality Risks

| Risk | Description | Mitigation |
|---|---|---|
| Community annotation inconsistency | IGDB genre, theme, and keyword tags are user-contributed; may be missing, inconsistent, or inaccurate for niche indie titles | Pilot phase identifies missing-data patterns; games with insufficient tags excluded from narrative-coding analysis |
| Missing engagement data | Games unavailable on Steam (e.g., itch.io-exclusive, Epic Games Store) have no `review_participation` value | Record as `null`; report coverage gap in analysis limitations |
| IGDB coverage gaps | Some indie games — especially non-English or region-specific titles — may not be indexed in IGDB | Document frame incompleteness as a limitation; do not claim sample is representative of all indie games |
| Zero-review records | `review_participation = 0` may indicate a genuinely un-reviewed game, a recent release with no reviews yet, or a console/port title that has not generated Steam activity | Cross-check `release_date` and `player_count`; treat zero values as `null` for releases within 30 days of data collection |

### 9.2 Unmeasured Factors

The following factors influence audience engagement but are **not captured** by this study's sources and methods:

| Factor | Why Unmeasured | Potential Impact |
|---|---|---|
| Marketing budget | No public comprehensive database | Games with large marketing spend likely confounded with higher engagement |
| Publisher prestige / backing | Not in IGDB or Steam API | Named publishers may provide audience-building advantages |
| Streamer / YouTuber coverage | No comprehensive public database | A single viral streamer can dramatically inflate engagement for any game |
| Review quality (sentiment) | Steam review text not available; only review counts and Steam's internal 1–10 score | Cannot distinguish highly praised from poorly received games based on text; the 1–10 score is a coarse summary |
| Game pricing / F2P status | Not currently included as a variable | Free-to-play games mechanically inflate player-count metrics; price can signal quality |
| Platform exclusivity and visibility | Steam algorithm visibility not in API data | Games featured by Steam curators have structural engagement advantages |
| Post-release update pipeline | Static API data cannot capture content updates | Games receiving major updates post-launch may show engagement spikes unrelated to core concept |
| Developer reputation and prior works | Not in IGDB fields used | Established indie developers may carry built-in audience trust |

### 9.3 Access Limitations

| Limitation | Detail |
|---|---|
| **Steam review counts** | Review counts are retrieved from Steam's public app-review JSON endpoint (`store.steampowered.com/appreviews/<appid>?json=1`) — not from store-page scraping. The HTML store page is off-limits under `robots.txt` and the Steam Subscriber Agreement, but the JSON endpoint is publicly accessible and is the documented route named in the assignment brief (Valve, n.d.). |
| **SteamDB is not a data source** | SteamDB explicitly states it has no public API. Automated access is prohibited by SteamDB's terms. All Steam data must come from the official Steam Web API. |
| **IGDB free tier — non-commercial only** | The free tier is used under the Twitch Developer Service Agreement. If research use becomes commercial, a paid IGDB license is required. |
| **Steam Web API unauthenticated** | Basic read-only endpoints used here require no auth but may be rate-limited under heavy request volume. A request rate of ≤10 requests/second is recommended. |
| **Twitch account required for IGDB** | Access requires a free Twitch developer account with 2FA enabled and a registered application in the Twitch Developer Portal. |

---

## 10. Associational Statement

**This study measures associations, not causal effects.**

The analysis will describe patterns of co-occurrence between narrative/gameplay features (e.g., cyberpunk urban setting, linear heist structure, wealth-fame protagonist motivation) and audience engagement metrics (primary: `review_participation`; secondary: `player_count`).

Any observed differences between Concept A-type games and Concept B-type games may be **confounded** by unmeasured variables including but not limited to: marketing spend, publisher backing, release timing, streamer coverage, game pricing, and platform visibility algorithms.

**A positive association between a given feature and higher engagement does not imply that adding that feature to a game will causally increase its engagement.** Causal claims require experimental manipulation, natural experiments with identified instruments, or rigorous quasi-experimental designs — none of which are feasible with this observational cross-sectional sampling frame.

Any published output resulting from this study must include this associational caveat explicitly.

---

## 11. Decisions Requiring Researcher Approval

> All six pending decisions have been frozen by the PM (student). See `docs/decision-log.md` for the full decision records. This section now records the frozen values, not open questions.

1. **Cutoff date (frozen 2026-10-09):** The 24-month population window is **2024-10-09 to 2026-10-09**. The cutoff matches the IGDB-derived `release_dates.date` of the most recent pilot record and aligns with the codebook and collection script (which already use this window). The previously-listed default of 2026-09-01 is superseded.
2. **Sample size (frozen 100):** Final analysis sample is **100 titles**. This is the lower bound of the brief's 100-200 range and is justified on time-budget grounds. The pilot (n=20) and the final analysis (n=100) serve different purposes per the brief: the pilot is a feasibility check, the final sample is the inferential base.
3. **Outcome measure priority (frozen):** Primary = `review_participation` (Steam `total_reviews` via the `appreviews` JSON endpoint); Secondary = `player_count` (Steam `ISteamUserStats/GetNumberOfCurrentPlayers/v1`). Supersedes the earlier draft in this document that named `peak_concurrent_players` and `igdb_popularity`, neither of which is actually collected; `peak_concurrent_players` requires the legacy `GetAppList` route which returns 404, and `igdb_popularity` was removed from the codebook as a non-valid IGDB v4 field during pilot v2.
4. **Keyword lists for narrative coding:** Use the pilot-validated ruleset already in the codebook (sections §3, §7.2, §7.3). No re-validation needed; the pilot confirmed both rule sets fire.
5. **`summary` field collection:** Accepted. IGDB `summary` text is stored in raw records and used by the ruleset.
6. **Population scope (frozen, soft Indie criterion):** Non-English games and non-Steam PC games remain excluded. **Indie is a soft criterion** — a game is eligible if it is either tagged Indie in IGDB (genre ID 32) or primarily indie-spirited as identified by Steam indie-curated tags. This avoids dropping genuinely indie-spirited titles that lack the IGDB Indie tag.
7. **Software stack:** Python with `requests` library for IGDB and Steam HTTP calls. The pilot script (`analysis/scripts/collect_pilot_data.py`) is the template for the full collection run.
8. **Git commit:** Working tree currently holds an in-progress batch (six PM decisions + AGENTS.md path fix + decision-log + agent-execution-log population). All changes in one commit, reviewed by PM before push.

---

## 12. Supplementary Sample (Contextual Only) — Decision 008

A **separate** supplementary sample of **16 titles** spanning **1990–2026** across **indie / AA / AAA** tiers is collected for *contextual* evidence only. It is **excluded from the main A-vs-B inferential comparison** in §1–§11.

| Attribute | Detail |
|---|---|
| Purpose | Contextual/descriptive evidence on how cyberpunk and post-apocalyptic concepts perform across eras and production scales |
| Window | 1990-01-01 → 2026-10-09 (wide, historical) |
| Tiers | `production_tier` ∈ {indie, aa, aaa}, ~6/5/5 split |
| Discovery | IGDB theme IDs 39/40 (the Concept A/B world settings); genre fallback |
| Script | `analysis/scripts/collect_supplementary.py` |
| Output | `data/raw/supplementary_raw_<timestamp>.json` (kept separate from the main pilot) |
| Status | 🔴 **Blocked — waiting on IGDB credentials** (`IGDB_CLIENT_ID`, `IGDB_CLIENT_SECRET`) |

**Why it cannot enter the main analysis:** the brief warns that production scale (marketing budget, publisher backing) confounds engagement; `docs/contextual-reference-games.md` already classes AAA/franchise titles as statistical outliers. Reporting the supplementary sample separately preserves that distinction and keeps the main sample's "recent = 24 months" rule intact (Decision 001).

---

*Document version: 1.4 — 2026-10-09 (Decision 008: supplementary sample added as a separate artefact)*  
*Source: `COMM7660-KwokTszFung-16BitNeoHK/docs/phase1-working-plan.md` (confirmed populated as of 2026-10-09)*
