# Decision Log

## Purpose
Track all significant project decisions — what was decided, why, and who approved it.

---

## Entry 001
- **Date:** 2026-10-09
- **Decision:** Freeze the population cutoff date at **2026-10-09** (24-month window: 2024-10-09 to 2026-10-09).
- **Rationale:** The brief (p.3) defines "recent" as release within 24 months before a *declared* data cutoff. 2026-10-09 is the collection date of the most recent pilot record and matches the window already used by the codebook and the collection script (`CUTOFF_START = "2024-10-09"`, `CUTOFF_END = "2026-10-09"`), so no data or code needs to change.
- **Alternatives considered:** The comparison plan's earlier default of 2026-09-01 (window 2024-09-02 to 2026-09-01). Rejected because it would require editing the codebook and the collection script, would exclude records released 2026-09-02 to 2026-10-08 that the script actually collected, and offers no analytical benefit.
- **Approved by:** PM (student)

---

## Entry 002
- **Date:** 2026-10-09
- **Decision:** Final analysis sample size is **100 titles**. The pilot (n=20) is a feasibility check, not the analysis sample.
- **Rationale:** The brief (p.9) says "Plan for 100–200 distinct titles, but justify the actual sample using coverage, group sizes, precision, and model complexity." 100 is the lower bound of that range. With ~5 model parameters, n=100 gives a ~20:1 observation-to-parameter ratio (above the 10:1 rule of thumb) and enough Concept A/B group membership to support a two-group comparison. Chosen over 200 on time-budget grounds (10 days to the Phase 1 deadline).
- **Alternatives considered:** (a) 200 titles — better precision, but likely not achievable in the remaining time and not required. (b) 30–50 titles with a reduced model — defensible but weaker; the brief's model caution would need a longer justification. (c) pilot-only (20) — rejected; the brief explicitly separates the pilot from the analysis sample, and n=20 with n≈1 per group cannot support inference.
- **Approved by:** PM (student)

---

## Entry 003
- **Date:** 2026-10-09
- **Decision:** Primary outcome = `review_participation` (Steam `total_reviews` via the public `appreviews` JSON endpoint). Secondary outcome = `player_count` (Steam `ISteamUserStats/GetNumberOfCurrentPlayers/v1`).
- **Rationale:** The brief (p.8) names Steam's user-review endpoint as a documented game-data route. The pilot confirmed 17/20 titles returned review data and 100% matched a Steam App ID. Review participation is a stable, retrievable proxy for audience reach; `player_count` is a single-snapshot supplementary signal only.
- **Alternatives considered:** The earlier draft outcomes `peak_concurrent_players` (requires the legacy `GetAppList` route which returns HTTP 404) and `igdb_popularity` (removed during pilot v2 as a non-valid IGDB v4 field). Both rejected — neither is actually collectable.
- **Approved by:** PM (student)

---

## Entry 004
- **Date:** 2026-10-09
- **Decision:** Treat `total_reviews = 0` as `null` (missing) for analysis, not as a genuine zero.
- **⚠️ Superseded by Entry 011 (2026-10-10).** A zero count proved to be a valid measurement rather than a missing value: of the 20 zero rows, 18 had at least 90 days of PC exposure.
- **Rationale:** A zero review count conflates three cases: a genuinely un-reviewed game, a recent release with no reviews yet, and a console/port title added to Steam with no activity. Treating it as a true zero would bias the outcome distribution downward. Games released within 30 days of the collection date are also flagged as potentially incomplete.
- **Alternatives considered:** (a) Treat 0 as a genuine zero — rejected (conflates the three cases above). (b) Exclude zero-review games entirely from the record set — rejected; their metadata is still useful and the missing-data rule documents why the outcome is null.
- **Approved by:** PM (student)

---

## Entry 005
- **Date:** 2026-10-09
- **Decision:** Use `concept_category` (tag-rule) as the **primary** Concept A/B classifier; retain `world_setting` (IGDB theme IDs 39/40) as a **sensitivity check** only.
- **⚠️ Superseded by Entry 009 (2026-10-10).** Both halves failed. The theme field was reading the wrong IGDB IDs — 39 and 40 are *Warfare* and *Party*, not cyberpunk and post-apocalyptic — and the tag rule collapsed 11–12 of the 20 pilot records into "both", leaving no usable A/B split. Discovery and classification both moved to the IGDB concept keyword. Retained because this is the decision that was wrong, and it records why.
- **Rationale:** On the pilot data the `world_setting` theme rule returns `"other"` for 19/20 games (only one game carries theme ID 39; none carry theme ID 40), so it cannot form two comparable groups. The tag-rule classifies 3 concept_a, 4 concept_b, 11 both, 2 neither — a workable, if small, split that will scale with the n=100 collection. The brief's conceptual model targets *world setting*, so `world_setting` is kept for the sensitivity analysis rather than discarded.
- **Alternatives considered:** (a) Use `world_setting` as primary — rejected; produces a 1-vs-0 comparison on pilot data. (b) Two-pass coding of the `summary` text — considered but deferred; the tag-rule plus the planned 20% double-coding pass already gives an agreement statistic.
- **Approved by:** PM (student)

---

## Entry 006
- **Date:** 2026-10-09
- **Decision:** Treat "Indie" as a **soft criterion**, not a hard filter. A title is eligible if it is tagged Indie in IGDB (genre ID 32) **or** is primarily indie-spirited as identified by Steam indie-curated tags.
- **Rationale:** IGDB genre tags are community-contributed and incomplete. A hard genre-32 filter would silently drop genuinely indie-spirited titles that lack the tag, and the brief warns against sampling only a narrow, well-tagged slice. A soft criterion keeps the frame closer to "indie-spirited PC games" while still documenting the restriction.
- **Alternatives considered:** A hard IGDB genre-32 filter — rejected as above. No Indie filter at all — rejected; the frame would be dominated by AAA titles and no longer test the concept's market.
- **Approved by:** PM (student)

---

## Entry 007
- **Date:** 2026-10-09
- **Decision:** Happy Wheels (released 2010, shows a 2026-09-21 Steam date in IGDB) is **included in the sample with a `legacy_port` flag** rather than excluded.
- **Extended by Entry 013 (2026-10-11).** The flag was created here for a single pilot record; it now applies to the main sample as well, where five titles needed it.
- **Rationale:** The game's Steam App ID matches and its Steam release date falls inside the 24-month window, so excluding it would discard a valid in-window record. The 2010 original release is a known IGDB date-attribution artefact (the population filter returns games where *any* release date falls in the window, not only first releases — a limitation already documented in `pilot-review.md`). Flagging it preserves the record while making the anomaly auditable.
- **Alternatives considered:** (a) Exclude outright — rejected; loses a valid in-window observation and hides the limitation rather than documenting it. (b) Keep silently — rejected; the anomaly must be visible to a reviewer. (c) Add a general "verify any title within 90 days of a window boundary" rule — adopted as a companion practice, applied during full collection.
- **Approved by:** PM (student)

---

## Entry 008
- **Date:** 2026-10-09
- **Decision:** Create a **separate supplementary sample** of 16 titles spanning **1990–2026** across **indie, AA, and AAA** production tiers, with a new `production_tier` variable. The **main analysis sample remains on the frozen 2024-10-09 → 2026-10-09 window** (Entry 001) and the **pilot stays at 20 records** (within the brief's 10–20 cap). The supplementary sample is kept out of the main A-vs-B inferential comparison.
- **Rationale:** The pilot under-represented Concept A (n=2 after the tag-rule recompute). A broader historical/tier spread gives contextual evidence on how cyberpunk/post-apocalyptic game concepts perform across eras and production scales, without contaminating the main comparison. The brief's "recent = 24 months" rule and its warning about AAA marketing confounding (see `docs/contextual-reference-games.md`) still govern the main analysis; the supplementary sample is explicitly contextual, not inferential.
- **Alternatives considered:** (a) Replace the frozen window with 1990–2026 — rejected; a 36-year period would need heavy justification and breaks the "recent" rule. (b) Widen the single window to 2020–2026 — rejected; still mixes tiers into the main comparison. (c) Skip the supplementary sample — rejected; the user wants broader context.
- **Variable added:** `production_tier` ∈ {`indie`, `aa`, `aaa`} — classified by a documented publisher-based heuristic, flagged for PM review.
- **Approved by:** PM (student)

---

## Entry 009
- **Date:** 2026-10-10
- **Decision:** Change the main collection's discovery from `genres = Indie (32)` to `keywords = (cyberpunk 103, post-apocalyptic 69)`, and make the **concept keyword the primary classifier**. The population becomes "PC games tagged cyberpunk or post-apocalyptic, released 2024-10-09 → 2026-10-09", across all production tiers.
- **Rationale:** The pilot's genre-based discovery produced a sample with almost no concept signal — only **1 of 20** records carried any cyberpunk/post-apocalyptic keyword or theme, and 12 of 20 collapsed to `both`. Enumeration on 2026-10-10 shows the frozen window contains **350 concept-tagged games** (138 cyberpunk, 221 post-apocalyptic), ample for the 100-title target. Selecting on the concept keyword makes the selection criterion identical to the classifier, so the two groups are genuine and the classification is deterministic rather than a post-hoc tag lottery.
- **Alternatives considered:** (a) keep genre-based discovery and only tighten the tag rulesets — rejected; the pilot sample genuinely lacks concept titles, so no tag rule can separate groups that are not present. (b) concept keywords AND Indie genre — rejected; narrows the frame to 235 and re-imposes a genre filter the research question does not require.
- **Amends:** Entry 006 (Indie soft criterion); **supersedes Entry 005** (the tag-rule classifier and the `world_setting` theme field are both retired). Indie is no longer a population filter; `production_tier` is recorded as a control variable instead.
- **Approved by:** PM (student)

---

## Entry 010
- **Date:** 2026-10-10
- **Decision:** Membership in the window is defined by the date the game **first became available on PC** — the minimum of its Steam/PC `release_dates` entries — not by `first_release_date`.
- **Context:** IGDB stores **two PC dates** for many games: the early-access start and the 1.0 release. `first_release_date` tracks the 1.0 date, so filtering on it admitted titles whose Steam review accumulation had begun years before the window (Glitchpunk — EA 2021-08, 1.0 2024-10; Cyber Knights — EA 2023-10, 1.0 2025-06; Remnants of the Rift — EA 2023-05, 1.0 2025-05). A first draw of 100 titles was discarded: **11 of 100 had PC exposure predating the window**, which would have made `review_participation` non-comparable across the sample.
- **Corrected frame:** **239 concept-tagged PC games** first available on PC inside the window — 88 cyberpunk, 146 post-apocalyptic, 5 carrying both.
- **Retained field:** `first_release_date` and a derived `early_access` flag stay on every record as audit fields (5 of the final 100 shipped in early access), but neither gates inclusion.
- **Rationale:** the outcome is Steam review participation, which accrues from the day the store page goes live — i.e. from the PC date. Anchoring the window to that date gives every title a comparable 0–24-month exposure window.
- **Approved by:** PM (student)

---

## Entry 011
- **Date:** 2026-10-10
- **Decision:** Amend Decision 004 — a Steam review count of **0 is a valid measurement**, not a missing value. `review_participation` is retained as a **count** (0 allowed) and the model controls for exposure instead of deleting zeros.
- **Evidence:** of the 20 zero-review rows in the 2026-10-10 draw, **18 had ≥90 days of PC exposure** (median 347 days) — they are genuine "no engagement" outcomes, not short-exposure artefacts. Only 3 sample rows had <30 days exposure and none of those were zero-review. Zeros are also balanced across concepts (11 A / 9 B; 24% vs 22%), so nullifying them removed real observations and pulled the Concept A mean upward — biasing the very contrast under study.
- **Consequence:** every row enters the analysis with `review_participation >= 0`; `log(1 + review_participation)` is the primary specification with a negative-binomial robustness check, and days-since-PC-release enters as a control.
- **Related:** the same sitting adopted **collect-until-n** sampling — draw until 100 rows pass validation (Steam `type == "game"`, non-duplicate, review data present), so the published sample is exactly 100 and no post-hoc trimming is needed.
- **Approved by:** PM (student)

---

## Entry 012
- **Date:** 2026-10-10
- **Decision:** The construct carried by `concept_category` is the title's **setting affiliation** — not the full concept. `concept_a` / `concept_b` are read as **cyberpunk-set** / **post-apocalyptic-set**, and the estimand is restated as a setting contrast. A `setting_category` alias is added to the clean dataset so the analysis-facing variable name matches what it actually measures.
- **Evidence:** The independent double-coding pass (`analysis/outputs/doublecoding_agreement_2026-10-10.md`) returned κ = 0.403 (pass 1) and κ = 0.366 (pass 2) — *fair* — but with **zero A-versus-B confusion in either pass**. Every one of the 8–9 disagreements is the classifier admitting a title whose **setting** matches while its **gameplay** does not: *Shadow President* (a geopolitics simulator tagged `cyberpunk`), *Superball* (a 3v3 football game), *Midnight Moments* (a cozy diorama builder), *Deadly Rails* (a zombie horde shooter). The concept definitions in `docs/phase1-working-plan.md` are conjunctive — a setting **and** a play structure — while the classifier keys on the IGDB setting keyword alone (Entry 009). It therefore captures "games set in the world", not "games that are the concept".
- **Alternatives rejected:** **(B)** tighten the classifier to require the setting keyword *and* a gameplay signal — correct, but the frame must be re-enumerated, re-drawn and re-validated, putting the 19 Oct deadline at risk. **(C)** hand-adjudicate the ~40 ambiguous titles — improves precision, but adds a judgement step that would itself require a reliability check, and cannot be completed and documented inside the remaining slack.
- **Consequence:** the A-versus-B comparison stays valid — the groups are genuinely distinct and the classifier never mis-sorts between them — but it is narrower than originally worded. **No claim about gameplay mechanics may be made from this variable**, and every downstream document must use setting language.
- **Approved by:** PM (student)

---

## Entry 013
- **Date:** 2026-10-11
- **Decision:** Extend **Decision 007**'s `legacy_port` flag from the pilot to the main sample, and add a companion `years_since_original_release` field. Five sample rows are flagged. No row is added, removed or relabelled.
- **Evidence:** Cross-checking every sample row against `first_release_date` found **5 titles whose original release predates the window** while their PC release falls inside it: *Shadow President* (original 1993-02-01 → PC 2025-09-27, 33 years), *Togainu no Chi: True Blood* (2008-05-29 → 2025-07-23, 18y), *Wasteland Punk* (2021-06-25 → 2026-06-30, 5y), *Bad 2 Bad: Apocalypse* (2023-02-22 → 2024-10-29, 3y), *The Last of Us Part II Remastered* (2024-01-19 → 2025-04-03, 2y). Decision 007 established this flag on the pilot alone, so the main sample carried **none** — the flag did not exist anywhere it was actually needed.
- **Rationale:** Decisions 007 and 010 must be consistent. Decision 010 makes these rows **includable** (membership keys on the earliest *PC* date), which is correct — their Steam review activity genuinely occurs inside the window. But that rule silently treats a 1993 title as a new release. The flag is what makes the difference visible without discarding valid observations.
- **Consequence:** metadata only. The model is unchanged: **β = −1.43, 95% CI [−2.52, −0.34], p = .010, adjusted R² = .076**, the same as the pre-change run. That is shown by the dataset diff — 46 → 48 columns, no value altered beyond the five `data_limitation_note` rows — and by the re-run reproducing the same estimates; **not** by the 3.11e-14 in the verification table, which measures the two model implementations agreeing and would read the same with or without this flag. `legacy_port` is now available as an optional sensitivity check.
- **Note:** the `legacy_port` definition in `data/codebook.md` was rewritten to match the implemented rule (`first_release_date < 2024-10-09`); the earlier wording ("materially later than the original release") was not operationalisable.
- **Approved by:** PM (student)

---

## Entry 014
- **Date:** 2026-10-12
- **Decision:** Build **Concept B — the post-apocalyptic scavenger**. Reject Concept A (cyberpunk mercenary). Reject the delay / smaller-test option.
- **Evidence:** the setting contrast on the frozen sample (n = 100, balanced 50/50): median reviews 6.5 (cyberpunk-set) vs 28.5 (post-apocalyptic-set); β = −1.43, 95 % CI [−2.52, −0.34], p = .010; rank test U = 893, p = .0135, bootstrap CI for the median difference [1.0, 57.0]. Cited in `docs/decision-memo.md` with the full strength-of-evidence readout.
- **The case for A, recorded rather than dismissed:** the interval is wide — as a ratio, ×0.24 with a 95 % CI of ×0.08 to ×0.71, so cyberpunk-set titles could be only ~29 % behind rather than 4× behind. **26 % of cyberpunk-set titles beat the median post-apocalyptic-set title**, and A clears review thresholds at about half B's rate, not at zero. The observed median ratio (×4.4) is also **below the ×4.6 minimum detectable effect at 80 % power**, so the mean-based test never had the power to see it; the outliers sensitivity crosses zero (p = .115).
- **What the evidence cannot speak to:** the variable is a **setting** tag (Entry 012), so it carries no information about either concept's gameplay loop, art direction, Hong Kong setting execution, or target audience. Both concepts' *play* halves remain untested.
- **Why B anyway:** the only quantitative estimate the project produced points to it; B's all-ages, low-pressure exploration loop fits the broader literature better than a 12+ linear action loop; and the cost of being wrong is asymmetric — if B underperforms, the setting choice was still the evidence-based one.
- **Why not delay:** the brief's Phase 2 **is** the bounded prototype, so the small test is the plan rather than an alternative to it. The response to weak evidence is a pre-committed success threshold, which `docs/product-requirements.md` now sets (≥60 % relic conversion).
- **Approved by:** PM (student)

---

## Entry 018
- **Date:** 2026-12-08
- **Decision:** **Proceed** with `v0.2` as delivered (tag `4c6728f`, re-cut 8 Dec at `b47e561` — see *Re-cut* below), and publish it beside `v0.1` rather than in place of it: the Pages site serves the frozen Three.js build at the root and the Godot build at `/v02/`.
- **Why proceed:** the pilot produced one finding with press-level counts in all five logs — 125 presses, 80 missed, and a miss that said nothing — and `v0.2` answers it with a change a test can catch (`tests/miss-cue.spec.js`). The rubric's revision requirement is *one* evidence-driven change, and this is the one the evidence supports; four defect fixes (card cannot be reopened, card cannot be skipped, clipped type, gate explains nothing) ride with it, each recorded in the source beside the participant who found it.
- **Why not replace the root:** the root URL is what the Phase 1 submission points at, and it is already marked. Pointing it at a 240 MB Godot export four days before the Phase 2 deadline would break a live link to fix nothing. Both builds are smoke-tested on the deployed URL instead (`/` and `/v02/`).
- **Presentation, not delivered:** the course's final session was the exam sitting rather than a presentation session, so task 26 was dropped by the student. Recorded here because the plan lists it, and an item that disappears from a plan without a line is indistinguishable from an item that was forgotten.
- **Second pilot round, not run:** the fixes in `v0.2` are therefore **unmeasured with players**. The report says so in the decision paragraph rather than implying the revision was validated.
- **Re-cut (8 Dec):** the tag was moved from `4c6728f` to `b47e561` because the release it named predated both the pilot's revision and the icon — a download built from it would not have contained the change the report describes. Nothing public pointed at the old commit (no Release, no document), so moving it was cheaper and more honest than shipping a `v0.2.1` to correct a name; all three binaries were rebuilt from a clean worktree at the new tag, re-uploaded to both itch channels, and attached to the GitHub Release. The build was verified by running it, not only by hashing it.
- **Found while doing this:** the revision as first written could not fire twice over. `_try_vault` was only ever called with a side, so the branch naming a miss was unreachable; and every hint shared a label whose visibility `set_stats` rewrites every tick, so hints were switched off in the frame after they were written. Both were found by writing the test, not by playing, and both are fixed in `main.gd` / `guidance.gd` with the reason recorded in place.
- **Approved by:** PM (student)

---

## Entry 017
- **Date:** 2026-11-03
- **Decision:** Add a persistent three-word objective and a fading control hint. Add **F to interact** for the locket, replacing automatic pickup. Defer lootable items to `v0.2`.
- **Why:** the PM asked for a "Main quest: find the relic" banner on the grounds that players expect one, and that is correct — guidance is conventional. The objection was never to guidance but to the spoiler: naming the relic answers the very question the pilot asks, and pre-spoils a memory built on discovery.
- **What changed:** `product/src/guidance.js`. Objective reads `Search the block` → `Remember` → `Leave`, never naming the locket, so it reports progress rather than directing search. Control hint lists WASD / SPACE / F / E and fades after 22 seconds or on pickup.
- **Consequence for AC6:** F reintroduces the possibility of reaching a shut door empty-handed, which automatic pickup had closed. Mitigated by a bold `F — take it` prompt within range and by the door hint naming the bag. The gate test was rewritten from "the locket cannot be walked past" to "walking past without pressing F leaves the door shut" — a weaker guarantee, recorded rather than hidden.
- **Deferred:** lootables. They change what the pilot measures — a 10-minute session testing a memory gate would become one testing scavenging — and they are the strongest candidate for the `v0.2` revision.
- **Approved by:** PM (student)

---

## Entry 016
- **Date:** 2026-11-03
- **Decision:** Key items are picked up **automatically on approach** and stored in an **inventory**, and the door gate reads the inventory rather than a scene flag.
- **Why:** the PM asked for a bag so a player "cannot walk out the door when the locket is missed". A bag alone does not achieve that — a player who never walks within reach of the locket never puts anything in it. The pickup radius was the actual defect: the cabinet sits 3.9 units off the centre line and the trigger was 1.9, so walking straight up the alley missed it entirely.
- **What changed:** pickup radius 1.9 → 4.5 (catches anyone walking the alley); `product/src/inventory.js` added; `openDoor()` now tests `inventory.has('locket')` instead of `relicTaken`; the HUD prompt for the locket was removed because there is no longer a key to press.
- **Consequence:** the AC6 dead end recorded under task 15 is closed by construction rather than by a hint. A player cannot reach the shut door without the locket. The door's fallback message now names the bag, because the bag is visible from the first pickup.
- **Scope:** no change to the PRD's three must-haves or AC1–AC7. The inventory is the mechanism for AC3 and AC5, not a new feature.
- **Approved by:** PM (student)

---

## Entry 015
- **Date:** 2026-10-13
- **Decision:** Add a sixth specification to the frozen sensitivity set — **Welch's t-test on `log(1 + reviews)`** — the two-group comparison designated by the course itself (Week 4 slide 71, "INDEPENDENT MEANS | Welch t").
- **Why it was missing:** the original sensitivity set compared the two groups with a rank test (Mann–Whitney U), a test the course materials do not use; neither weekly deck nor either PDF names it anywhere. The course's own formula reference covers one-proportion z, two-proportion pooled z, Welch t, chi-square and paired t. The project had substituted a test outside that vocabulary for the one inside it, and never recorded the substitution.
- **Evidence:** Welch's t on the transformed outcome returns a mean difference of **1.522 log units, 95 % CI [0.436, 2.608], t(87.0) = 2.785, p = .0066** — the same direction as the primary and slightly stronger, because dropping the two non-significant controls recovers a little power. The two-group question is now bracketed from both sides: Welch's t asks whether the **means** differ (p = .0066), Mann–Whitney whether the **distributions** differ (p = .0135).
- **Consequence:** an amendment to a frozen artifact, recorded rather than silent. The primary estimate (β = −1.43, p = .010), all diagnostics, the independent verification and the other four sensitivities are **byte-identical** to the 2026-10-10 run — confirmed by comparing the two result files key by key; only `sens_ttest` is new. The results file keeps its canonical 2026-10-10 name and carries a revision note.
- **Also amended:** `docs/phase1-report.md` §3 now cites the Welch result alongside the rank test, and its §4 power statement was corrected — the ×4.6 minimum detectable effect applies to the **raw-count** mean, not to the log-scale comparison, which both tests detect.
- **Approved by:** PM (student)

---

## Entry 019
- **Date:** 2026-12-08
- **Decision:** Distribute `v0.2` as a **downloadable release on itch.io**, and stop offering the GitHub Pages URL as a play link. The Pages deployment stays in CI and is still smoke-tested at deploy time, but the documents no longer link it as the way in.
- **Why:** the Pages deployment is green end to end and its deployed smoke passed against the real URL at 18:44Z on 7 December — and from outside that same URL answers **404** on all four Pages IPs, with `pages.status: null`, zero build records in `/pages/builds`, and an API that refuses both `DELETE /pages` (422) and `POST /pages` (409, "already enabled"). The repo was made public on the assumption that private-repo entitlements were the cause; it was not, the behaviour is identical on a public repo. Publishing to a `gh-pages` branch by hand is not available either: `index.pck` is 193 MB and GitHub rejects files over 100 MB.
- **What changed:** `docs/phase2-report.md` header — the itch link is the play link, the web claim is a sentence pointing at this entry rather than a dead hyperlink. `docs/phase2-execution-plan.md` — the review-deployment row moves from ✅ to ⚠ with the deploy-time evidence and the host failure recorded, the smoke row states the timestamp it last passed, and the closing paragraph names itch as the deployment target. `README.md` — same substitution in both places it appeared.
- **What did not change:** the workflow, the artifact, the deployment job or the smoke tests. CI still publishes both builds from one Pages artifact; if the host binding returns, the URL starts working with no code change, and the documents would be corrected again rather than quietly reverted.
- **Evidence:** `godot #78` jobs `deploy both builds to pages` (success) and `smoke the deployment` (success, `SMOKE_URL` printed as the github.io URL); `godot #79` attempt 2 for the icon build; `butler status alexaktf610-sys/neo-hk-stories2100` showing `windows` and `osx` channels at `v0.2`.
- **Approved by:** PM (student)

---

## Entry 020
- **Date:** 2026-12-08
- **Decision:** Re-bind the Pages site to the `gh-pages` branch and publish **`v0.1` from tag `4f3463c`** there, rather than leaving the site in a state where neither artifact deployments nor branch content reached a visitor.
- **Why:** the report needed a v0.1 link that is the build five participants actually played. The root had been serving `product/` from `main`, and `main` is not `v0.1`: commit `94548c8` (5 Dec) renamed the legend `SPACE vault` → `SPACE jump over` and widened the vault **after** the tag. A page showing "jump over" is therefore not the pilot build, whatever URL it sits at.
- **What was found:** `build_type` said `workflow` while `source` said `gh-pages` — a half-migrated record. Builds reported `built`, deployments reported `success`, and the domain answered GitHub's *"Site not found"*. An external fetcher (`r.jina.ai`) returned the same 404, so it was not a local cache: the site was genuinely unpublished at the domain. `DELETE /pages` → 422 *"Deactivating GitHub Pages for this repository is not allowed"*; `POST /pages` → 409 *"already enabled"*; `PUT` with `build_type: workflow` → 204 and no effect.
- **What was done:** `PUT /pages {build_type: legacy, source: gh-pages}` → 204, which changed the record and made `POST /pages/builds` succeed (it had been 403 *"does not have a GitHub Pages site"*); `product/dist` was built from a worktree at tag `v0.1` and force-pushed to `gh-pages` (9 MB, 26 files, `.nojekyll`); a branch build then completed as `built`. The domain still answered 404 from outside afterwards, so the remaining fault is on GitHub's side of the domain binding, not in the repository.
- **Consequence for the pipeline:** artifact deployments can only publish in `workflow` mode, and the Godot export's 202 MB pack exceeds GitHub's 100 MB per-file limit, so the composed site cannot move to `gh-pages`. The deploy and deployment-smoke jobs stay in `godot.yml`, gated behind `vars.PAGES_WORKFLOW` (unset), so the next push cannot turn a green history red on a fault it did not cause; one variable restores them if the binding recovers.
- **Resolved (22:50):** not by repairing the project site — by serving the build from a site that publishes. The account's user site (`alexaktf610-sys.github.io`, created the same day to make the hostname register) serves a landing page at `/` and answers 200; the project site answers *"Page not found"* for the same bytes pushed three ways. So `product/dist` built from tag `4f3463c` was added at `/v01/` in that user-site repository and verified from outside: **HTTP 200**, bundle 520 KB, and the bundle contains `SPACE</kbd> vault` — the pilot build, not main's patched "jump over". The report and README now link `github.io/v01/`.
- **What this does not fix:** the project site is still broken, so the Godot build cannot be published there either, and `deploy-pages` remains gated off rather than red. `.github/workflows/publish.yml` was deleted after it proved the point — its `verify` job failed on the same 404, and a workflow that fails on every push is not evidence, it is noise. Entry 019's reasoning stands; only the fallback changed.
- **Approved by:** PM (student)

---

---

*Add new entries above. Do not delete old entries.*
