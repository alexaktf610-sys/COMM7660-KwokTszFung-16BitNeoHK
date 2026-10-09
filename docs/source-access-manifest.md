# Source Access Manifest
## Pilot: Concept A vs. Concept B Game Comparison
**Version:** 1.0 — 2026-10-09

---

## Source 1 — Steam Reviews (Primary Outcome)

| Attribute | Detail |
|---|---|
| **Source name** | Steam Store — App Review Endpoint |
| **URL pattern** | `https://store.steampowered.com/appreviews/<appid>?json=1&language=all` |
| **Access method** | HTTP GET, public, no authentication required |
| **Access terms** | Publicly accessible. Not listed in `robots.txt` on `store.steampowered.com` (confirmed 2026-10-09). No login or Steam account required. |
| **Documentation** | Not formally documented by Valve; widely used by community and researchers. |
| **Rate limit** | Unknown. Conservative: ≤10 requests/second per IP. |
| **Fields returned** | `total_positive`, `total_negative`, `total_reviews`, `review_score`, `review_score_desc`, `review_score纲领` |
| **Fields used in this study** | `total_reviews` → `review_participation` (primary outcome); `review_score`, `review_score_desc`; `total_positive`, `total_negative` |
| **Limitations** | Returns review counts only (not review text). Does not provide review recency, per-language breakdown, or verified purchase status. |
| **Missing-data risk** | Returns HTTP 200 but `query_summary` may be empty for very new games with few reviews. Treat `total_reviews = 0` as `null` for games released within 30 days of collection date. |
| **Access confirmed** | ✅ Yes — tested 2026-10-09 with Steam App ID 1817070 (returns valid data) |

---

## Source 2 — Steam Web API: GetNumberOfCurrentPlayers

| Attribute | Detail |
|---|---|
| **Source name** | Steamworks Web API — ISteamUserStats |
| **URL pattern** | `https://api.steampowered.com/ISteamUserStats/GetNumberOfCurrentPlayers/v1/?appid=<id>` |
| **Access method** | HTTP GET, public, no authentication required |
| **Access terms** | Governed by [Steam Web API Terms of Use](https://steamcommunity.com/dev/apiterms). Public; no registration required. |
| **Documentation** | https://partner.steamgames.com/doc/webapi/ISteamUserStats |
| **Rate limit** | Not formally documented. Conservative: ≤10 requests/second. |
| **Fields returned** | `response.result` (1 = success), `response.player_count` |
| **Fields used in this study** | `player_count` — current concurrent players at moment of collection |
| **Limitations** | Returns **current** concurrent players only, not peak historical. Value fluctuates constantly. Not a stable engagement metric without multiple collection time-points. |
| **Missing-data risk** | Returns HTTP 200 with `result: 42` (failure) for games without stats enabled. Treat `result != 1` as `null`. |
| **Access confirmed** | ✅ Yes — tested 2026-10-09 with App ID 440 (TF2, returns `player_count: 86432`) |

---

## Source 3 — IGDB API (Game Metadata + Discovery)

| Attribute | Detail |
|---|---|
| **Source name** | IGDB (Internet Game Database) |
| **API endpoint** | `https://api.igdb.com/v4/games` (POST) |
| **Access method** | OAuth2 client-credentials flow via Twitch developer account |
| **Access terms** | Free for **non-commercial** use under the [Twitch Developer Service Agreement](https://www.twitch.tv/p/legal/developer-agreement/). Requires free Twitch account with 2FA enabled and a registered application in the Twitch Developer Portal. |
| **Documentation** | https://api-docs.igdb.com/ |
| **Rate limit** | 4 requests per second |
| **Fields used in this study** | `id`, `name`, `release_dates.date`, `release_dates.platform`, `genres.name`, `themes.name`, `keywords.name`, `game_modes.name`, `player_perspectives.name`, `summary`, `popularity`, `websites.url`, `url`, `cover.url` |
| **Limitations** | Genre/theme/keyword tags are user-contributed and may be inconsistent for niche indie games. Coverage is incomplete for non-Western or less-popular titles. Popularity score is proprietary and opaque. |
| **Missing-data risk** | Games with no IGDB genre tag cannot be reliably coded for `primary_genre`. Summary text may be absent for obscure games. |
| **Access status** | ⚠️ Requires Twitch OAuth credentials (`IGDB_CLIENT_ID`, `IGDB_CLIENT_SECRET`). Set as environment variables before running collection script. |

---

## Source 4 — IGDB Games Field: Steam App ID Extraction (websites + external_games)

| Attribute | Detail |
|---|---|
| **Source name** | IGDB `websites` and `external_games` subtables |
| **Access method** | Included in IGDB API response for the `games` endpoint |
| **Access terms** | Same as IGDB API (Source 3) |
| **Steam URL pattern** | `https://store.steampowered.com/app/<appid>/` |
| **fields used** | `websites.url`; `external_games.url` and `external_games.external_game_source` (source id 1 = Steam) |
| **Limitation** | IGDB may store a DLC/edition app id rather than the base game (observed: Metro: Last Light → appid 222801 "Ranger Mode" DLC). Every candidate app id is therefore validated against the Steam appdetails endpoint (Source 5) and only `type == "game"` is accepted. |
| **Missing-data risk** | Games without any Steam link in either field have `steam_appid = null` and no Steam outcome data (e.g. GOG-only titles). |

---

## Source 5 — Steam Appdetails (App-Type Validation)

| Attribute | Detail |
|---|---|
| **Source name** | Steam Store — App Details Endpoint |
| **URL pattern** | `https://store.steampowered.com/api/appdetails?appids=<appid>&filters=basic` |
| **Access method** | HTTP GET, public, no authentication |
| **Access terms** | Same public JSON endpoint family as the app-review endpoint (Source 1); not the store HTML page. |
| **Fields used** | `data.type` — accepts only `"game"`; rejects `dlc`, `demo`, `advertising`, `mod`, `video`, etc. |
| **Limitations** | Adds one request per candidate app id; results are cached within a run. |
| **Access confirmed** | ✅ Yes — tested 2026-10-09 (returned type for appid 222801 = "advertising", confirming DLC rejection works) |

---

## Prohibited Sources (NOT Used)

| Source | Reason excluded |
|---|---|
| **SteamDB (steamdb.info)** | Explicitly states it has no public API. Automated access prohibited by SteamDB's terms. Do not use. |
| **Steam store page HTML scraping** | Prohibited by `robots.txt` on `store.steampowered.com`. Violates Steam Subscriber Agreement. Review counts are obtained via Steam's own JSON app-review endpoint, not via store-page scraping. |
| **Steam review page scraping** | Same restriction as above. The Steam app-review JSON endpoint (`store.steampowered.com/appreviews/<appid>?json=1`) is the documented alternative and is the route actually used in this study. |
| **IGDB paid tier** | Free non-commercial tier is used. A paid tier would be required for commercial use. |
| **Third-party review aggregators** | Not an official source. Access terms and data rights not verified. Not used. |

---

## Access Summary Table

| Data needed | Source | Access route | Auth required | Confirmed |
|---|---|---|---|---|
| Game list, metadata (genres, themes, keywords, summary) | IGDB API | POST `https://api.igdb.com/v4/games` | Twitch OAuth (free tier) | ⚠️ Credentials required |
| Steam App ID (base game) | IGDB `external_games` (source 1 = Steam) or `websites.url` | Included in IGDB response | Twitch OAuth | ⚠️ Credentials required |
| App type check (reject DLC/demo/advertising) | Steam Store API | GET `https://store.steampowered.com/api/appdetails?appids=<appid>&filters=basic` | None | ✅ Confirmed |
| Review counts (`review_participation`) | Steam Store API | GET `https://store.steampowered.com/appreviews/<appid>?json=1` | None | ✅ Confirmed |
| Review score | Steam Store API | Same endpoint | None | ✅ Confirmed |
| Current player count | Steam Web API | GET `ISteamUserStats/GetNumberOfCurrentPlayers/v1/` | None | ✅ Confirmed |
| Price | Steam store | Manual entry only (not in Steam APIs) | None | ✅ Via browser |
| PlayStation / Xbox / Nintendo availability | Official manufacturer pages | Manual entry only | None | ✅ Via browser |
| Age rating | IGDB or official publisher | Manual entry; IGDB `age_ratings` field if available | None | ✅ Via IGDB or manual |

---

## Key Constraint Found During Verification

> **Finding:** The public `ISteamApps/GetAppList/v0002` endpoint (used to enumerate all Steam apps) returns **HTTP 404**. This means a complete, reproducible random sample frame cannot be built by enumerating all Steam apps alone.
>
> **Workaround:** Use IGDB as the primary discovery/frame source, which indexes Steam games via its `websites` field. Steam App IDs are extracted from IGDB website URLs, then validated against the Steam review endpoint. This is a non-random convenience frame based on IGDB coverage. Its limitations must be disclosed in analysis.
>
> **Impact on sampling:** A true random sample of all Steam games is not achievable without a Steam partner account that provides GetAppList access. The pilot sample is therefore a **purposive tag-based sample** — not a probability sample. This affects the generalisability of any findings and must be clearly stated.
