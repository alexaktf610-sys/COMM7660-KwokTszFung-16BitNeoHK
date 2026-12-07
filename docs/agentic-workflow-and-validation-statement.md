# Agentic Workflow and Validation Statement

**Project:** 16-Bit Neo HK — Concept A vs Concept B media analytics (COMM7660 Phase 1) and the
`v0.2` prototype built from it (Phase 2)
**Student PM:** Kwok Tsz Fung (25496743)
**Status of this document:** living — Part I covers the Phase 1 analysis; Part II covers the Phase 2
prototype, its pipeline and its pilot, and was added for the Phase 2 submission.
**Required by:** course syllabus (p4, p9) and Week 1 deck slide 97.

> *"All major assignments must include an Agentic Workflow and Validation Statement documenting how AI was used, what was checked, what was corrected, and what remains uncertain."*

Structure follows the six-part template from the Week 1 handout. Every claim below is traceable to a file in this repository.

---

## 1 · Tools used

| Role | Tool | Notes |
|---|---|---|
| Agent / execution environment | Hermes Agent (Nous Research) | Ran in a terminal-shaped workspace with file, shell and browser tools |
| Model | `deepseek-flash` via provider DeepSeek | Earlier work in this project ran on MiniMax-M3 via OpenRouter; the switch is noted in the execution log rather than hidden |
| Statistical engine | Python 3 standard library + `requests` | Collection and validation. Model fitting to use `statsmodels`/`scipy` |
| Product surface | GitHub repository + Markdown deliverables | `alexaktf610-sys/COMM7660-KwokTszFung-16BitNeoHK` |
| Primary data source | IGDB API v4 (Twitch OAuth, free non-commercial tier) | Discovery frame |
| Outcome data source | Steam public JSON endpoints | `appreviews` (reviews), `GetNumberOfCurrentPlayers` (players), `appdetails` (type validation) |
| Repository skills | `collect-media-data`, `validate-media-data`, `analyze-and-report` | Versioned **v1.0, dated** in `skills/` and mirrored at `.agents/skills/`, so the workflow is reproducible |

**What the agent did:** wrote and revised collection/validation scripts, enumerated the frame, fetched Steam outcomes, ran cross-checks, drafted repository documentation.
**What the student did:** chose the research question and both game concepts, approved all eleven logged decisions, selected the balanced 50/50 draw, and reviewed every artifact before commit.

---

## 2 · Instructions given

The agent did not work from a vague prompt. It worked against written specifications held in the repository:

| Specification | Version / date | What it fixes |
|---|---|---|
| `AGENTS.md` | — | Read-only raw data; no credentials in the repo; stay inside the project folder; stop and ask before final collection or model changes |
| `docs/existing-games-comparison-plan.md` | v1.2 | Population, frame, variables, sampling method, outcome definition |
| `docs/phase1-working-plan.md` | **FROZEN 2026-10-10** | Research question, literature, design table, prototype boundary, success criteria |
| `docs/decision-log.md` | Entries 001–011 | Every frozen methodological choice, with the alternatives that were rejected |
| `data/codebook.md` | v1.1 | Variable definitions, types, permitted values, derived-variable rules |

**Human approval gates** (from the Week 1 operating protocol: question & data → method → verification → final claim). In this project they were enforced as: the plan was frozen before collection; the PM chose the sample design (balanced 50/50); and no commit or push occurred without an explicit instruction from the PM. Every session is recorded in `logs/agent-execution-log.md` with a *Student reviewed / Student approved* field.

---

## 3 · Outputs checked

| Artifact | Check applied | Result |
|---|---|---|
| Pilot clean dataset | `validate_and_clean.py` — required fields, types, ranges, duplicates, anomalies | 20 records, **0 validation errors** → `analysis/outputs/validation_report_2026-10-09.md` |
| Steam app-id validation (pilot) | Every resolved app id looked up on the Steam store | 18/18 resolved app ids are base games |
| Main sample (n=100) | `check_steam_app_types.py` — store type per app id | 87 `game`, **2 `dlc`**, 2 unresolved → `analysis/outputs/steam_apptype_check_2026-10-10.json` |
| Main sample inclusion | PC-minimum release date inside the window | **0 violations** |
| Main sample integrity | Unique app ids (100/100), unique normalised titles, group balance 50/50 | **PASS** |
| Outcome coverage | Non-null review count per row | **100/100** |
| Frame enumeration | Counted three ways (any release date / `first_release_date` / PC-minimum) | Discrepancies explained — see §5 |

Figures, model tables and diagnostics are the remaining items in this section (🟡 after the model run).

---

## 4 · Independent checks

The Week 1 rule is *"Do not ask 'Are you sure?' — require independent evidence."* Checks applied:

1. **Primitive recount** — frame sizes were recomputed with the IGDB `/games/count` endpoint *and* by paginating `/games` and counting client-side. Both agreed.
2. **Second implementation** — `check_steam_app_types.py` is a separate script from the collector; it re-fetched every app id and re-derived the type independently. It is what caught the two DLC rows the collector had accepted.
3. **Contradictory-evidence test** — the ID mapping was re-queried against `/v4/themes` and `/v4/keywords` rather than trusted. This is how the theme-vs-keyword error was found (§5, correction 1).
4. **Re-run after repair** — after the inclusion rule was corrected, the collection was re-run from scratch and the six checks in §3 re-applied to the new file.
5. **Rejected-candidate audit** — every rejected candidate and its reason is written to `data/raw/main_sample_20261010_131855_rejected.json`, so the published n can be reconciled against the drawn n rather than asserted.

---

## 5 · Corrections made after errors were found

These are the substantive ones. Each was found by verification, not by assumption, and each is recorded in `docs/decision-log.md`.

| # | What was wrong | How it was caught | Correction |
|---|---|---|---|
| 1 | The codebook mapped `world_setting` to IGDB **theme** IDs 39/40 as Cyberpunk/Post-Apocalyptic | Re-queried `/v4/themes` | 39/40 are **Warfare/Party**. The concepts are **keywords** 103/69. Fixed across codebook and all scripts |
| 2 | Frame selected on **any** `release_dates` entry, admitting old games re-released in the window | Inspected the drawn titles | Cyberpunk 2077 (2020), S.T.A.L.K.E.R. (2007) and others appeared. Filter moved to `first_release_date` |
| 3 | Filtering on `first_release_date` admitted **11 of 100** titles whose Steam exposure began years earlier (IGDB keeps two PC dates: early-access start and 1.0) | Compared the two dates per title | Inclusion redefined to the **earliest PC date** — Decision 010. A first draw of 100 was discarded and re-drawn |
| 4 | Two sample rows resolved to **DLC**, not games (*Of the Devil: Episode 1*; *The Division 2 — Battle for Brooklyn*) | Independent app-type pass | Collector now rejects any Steam `type != "game"` |
| 5 | One game entered the sample **twice** (IGDB lists store editions as separate entries: S.T.A.L.K.E.R. 2 Deluxe and Collector's) | Normalised-title check | Duplicate detection by app id and normalised title |
| 6 | **Decision 004** set `total_reviews = 0` to null | Tested the assumption against the data | Of 20 zero-review rows, **18 had ≥90 days exposure** and zeros were balanced across concepts (11 A / 9 B). The rule was deleting real observations and biasing the Concept A mean — recoded as Decision 011 |
| 7 | Steam `appdetails` returned an empty body for every app id | Compared a known-good single call against the batch | The endpoint needs `cc` and `l`; without them it returns nothing, which silently invalidated the whole validation pass |
| 8 | Publisher-tier matching resolved Team17 to AAA | Unit test with 18 cases | Substring matching — `"ea"` inside `"team17"`. Replaced with word-boundary matching |
| 9 | The construct labelled `concept_category` was treated as the full game concept | Independent double-coding pass (κ = 0.403 / 0.366, **zero A-vs-B confusion**) | The classifier keys on the IGDB **setting** keyword alone, so it admits titles set in the world whose gameplay differs. The construct was **narrowed to setting** and the estimand restated — Decision 012. No gameplay claim may be drawn from the variable |
| 10 | `total_reviews` was documented as "all Steam reviews" | **The student's own spot-check of the sample (11 Oct 2026)** — the store page for Crystalfall showed 2,166 reviews against a stored 0 | Steam's `query_summary.total_reviews` counts only reviews that **contribute to the review score**; it excludes reviews Steam flags as off-topic. A sweep of all 21 zero rows found **two** such titles (Crystalfall 0 vs 2,166; D1AL-ogue 0 vs 5,166). Codebook corrected, a sensitivity check added (`sensitivity_flagged_reviews_2026-10-11.md`), and the conclusion confirmed robust (β −1.432 → −1.423, p .0101 → .0125). **This correction was found by the student, not the agent.** |

**Discrepancy log.** The items above are the project's discrepancy record. A concise pass/fail table per claim is maintained in `docs/verification-matrix.md`.

---

## 6 · Remaining limits and uncertainties

Stated plainly, in the order they are most likely to affect the conclusion.

1. **Selection bias in the loss to validation.** 114 candidates were drawn to yield 100 usable rows. The 14 rejected were 10 with no Steam link, 2 that were DLC, and 2 unresolvable. The unlinked titles skew small and new — the same population that dominates Concept A. Coverage is therefore not random, and the Concept A group is conservative as a result.
2. **The frame is an IGDB keyword frame, not a Steam population.** Inclusion depends on someone having tagged a game `cyberpunk` or `post-apocalyptic` in IGDB. Titles with weak tagging metadata are invisible to the study. This is a coverage limitation, not a random-sampling one.
3. **`review_participation` is a proxy.** Steam review count is a proxy for *review activity*, not sales, revenue, unique players or all-platform popularity. The Week 1 deck's warning applies directly: *"Automation can optimize the wrong objective faster."* Review counts are available for all 100 sampled titles, so the proxy is not missing data here — it is simply a narrower construct than demand.
3a. **The review count is a *score-counting* count, not all reviews.** Steam excludes reviews it flags as off-topic activity, so a flagged title can read 0 while its store page shows thousands. Two of the 100 rows are affected (Crystalfall, D1AL-ogue); the other 19 zero rows are genuinely unreviewed. The conclusion is unchanged when the two are corrected (`sensitivity_flagged_reviews_2026-10-11.md`), but the construct must be described accurately.
4. **Exposure time varies within the window** (10 to 719 days). Because reviews accrue gradually, days-since-PC-release enters the model as a control. It cannot fully equalise maturity.
5. **Heavy right skew and outliers.** Review counts run from 0 to 107,546, with 21 zeros. The mean is not a robust summary and a single title (107k reviews) moves it. `log(1 + reviews)` is the primary specification with a negative-binomial robustness check.
6. **The grouping variable measures setting, not concept (Decision 012).** `setting_category` keys on the IGDB concept keyword, so it captures "games set in a cyberpunk / post-apocalyptic world". The independent double-coding pass found **zero A-vs-B confusion** — the two groups are genuinely distinct — but roughly 40% of the sample satisfies the setting without satisfying the gameplay half of the concept definition. Any finding is therefore about **setting**, and no claim about mechanics follows from it.
7. **Cross-sectional and observational.** The design supports an **association** claim only. It cannot establish that a setting *causes* engagement.
8. **Confounds are controlled, not removed.** Production tier, genre and early-access status are recorded and can be adjusted for, but the two groups are not otherwise matched.
9. **Single coder for the main pass.** The double-coding reliability check covers 20 of 100 titles (the brief's minimum). Agreement was *fair*, and the disagreements were diagnostic rather than random — but the remaining 80 titles are single-coded.
10. **Alpha has not yet been pre-registered.** The false-alarm rate and the smallest effect worth acting on will be fixed before the model is inspected, and reported in the analysis-model document (`docs/analysis-model.md` §4).
11. **Power is limited by the frame.** At n = 50/50 the study can reliably detect only differences of about ×4.6 in review activity, while the decision threshold is ×3. No draw available within the frame reaches that threshold.
12. **IGDB data itself may be incomplete or wrong.** Release dates, publisher records and keyword tags are community-maintained. Where two IGDB fields disagreed (the dual PC dates), the study resolved it by rule and documented the rule rather than trusting either value.
13. **No confidential or personal data was used.** All inputs are public game metadata and public Steam aggregates. No credentials were committed; the IGDB client secret is held outside the repository and was recommended for rotation after collection.

---

## Declaration

The analysis pipeline in this repository was executed by an AI agent under the specifications in §2. I directed the work, reviewed every artifact listed in §3, and applied the corrections in §5. I understand the statistical logic, the assumptions and the limitations stated in §6, and I can explain them. The remaining items marked 🟡 are outstanding and will be completed and re-reviewed before submission.

**Kwok Tsz Fung** — student PM, 2026-10-10

---
---

# Part II — Phase 2 (the prototype)

**Added:** 8 December 2026, covering everything from the first Phase 2 commit to the `v0.2` tag.

## 7 · Tools used in Phase 2

| Role | Tool | What it did |
|---|---|---|
| Agent / execution environment | Hermes Agent (Nous Research), `deepseek-flash` | Wrote the Godot scenes and scripts, ran the exports, drove the test suite, wrote the documentation |
| Engine | **Godot 4.7.2**, headless CLI (`/Applications/Godot.app`) | Import, export to Web/macOS/Windows, the game itself |
| Art | Blender 5.3 via a local bridge; Photoshop-free pixel work in Python/PIL | Models, sprite sheets, textures |
| Tests | Playwright (Chromium) | 40 assertions against the exported build, not the source |
| CI | GitHub Actions on a **self-hosted macOS runner** | `ci.yml` (the frozen Three.js build), `godot.yml` (the Godot build) |
| Release | `butler` (itch.io) | Uploads the macOS `.dmg`/`.zip` and the Windows `.zip` from the tag |

**What the agent did:** everything in `product-godot/` — the port, the level, the guidance, the state
bridge, the suite, the workflow, and the drafts of the Phase 2 documents.
**What the student did:** decided to port at all, chose what the level contains, played every build
before the pilot and after it, ran all five pilot sessions himself, and reviewed each artifact before
commit. No commit or push happened without his explicit instruction, and the record of that is the
commit list.

## 8 · Instructions given

| Specification | What it fixes |
|---|---|
| `AGENTS.md` | read-only raw data, no credentials, stop and ask before collection or model changes |
| `docs/product-requirements.md` | three must-haves and AC1–AC7; the gate is AC7, not a feeling |
| `docs/phase2-execution-plan.md` | the task chain, the cut list, and what "never cut" means |
| `docs/v0.2-scope.md` | the four rules any revision had to pass — one beat, reuses something, has a test that fails without it, fits the build |
| `docs/phase2-pilot-protocol.md` | what the five sessions were, what they could and could not measure |
| `evaluation/event-dictionary.md` | the nine event names and their fields, so a log from any build is comparable |

The fourth rule is the one that did the work: a change with no test that fails without it was not a
revision, it was a preference. It is why the revision in this phase is one sentence of feedback
rather than a new level.

## 9 · Outputs checked in Phase 2

| Artifact | Check applied | Result |
|---|---|---|
| Web export | exit code **and** a grep of the export log for `Parse Error` / `SCRIPT ERROR` | 0 errors, pck 202 MB |
| Desktop builds | the same, plus `--shot` rendering the menu from inside the game | menu identical to the pre-tag export |
| `v0.2` binaries | SHA-256 recorded in `evidence/v0.2-artifacts.md`, built from a clean `git worktree` at the tag | three hashes, reproducible |
| The suite | `npx playwright test` against the **exported** build | 40 tests, 12 files |
| The artifact | `godot.yml` smoke job serves the uploaded artifact from a different directory and boots it | green |
| The deployment | Pages smoke test against the **live URL**, both `/` and `/v02/` | green |
| The pilot | five session write-ups, each with its own counts and its own limits section | `evidence/pilot/` |
| The synthesis | every finding counted per session before it was written down | `docs/phase2-pilot-findings.md` |

## 10 · Independent checks in Phase 2

1. **The test runs against the artifact, not the source.** `godot.yml` uploads the export, downloads it
   on a clean job, serves it from a directory it was never exported into, and boots it. A build that
   only passes from the folder it was made in is not a build that ships.
2. **State, not pixels.** Every assertion reads the published bridge (`window.__neo`), so a test cannot
   pass because a screenshot looked plausible. When the bridge was missing a field, the test that
   needed it failed — which is how the hint defect below was found.
3. **The same claim tested twice.** The vault is asserted by `vault.spec.js` (the arc) and by
   `miss-cue.spec.js` (what a failed press says), so a change that satisfies one by breaking the other
   cannot pass.
4. **A deliberately broken change.** `openDoor()` moved into the `E` handler played identically by hand
   and failed four tests; branch protection stopped it before `deploy` ran. A pipeline that only
   publishes good code has not been tested.
5. **A restoration, on the live URL.** Production was pointed at `v0.1` for eight minutes and back,
   with a smoke test at each end.

## 11 · Corrections made in Phase 2

| # | What was wrong | How it was caught | Correction |
|---|---|---|---|
| 1 | Every texture was 404 in `v0.1`: the loader used `/assets/...` while the site is served from `/<repo>/` | The sprite disappeared; only the character was visibly wrong | Root-relative → relative path, plus a test that fails on any 404 image |
| 2 | The vault and the pickup were **polled** each frame instead of evented, so a short press could fall between frames | Software-rendered test runs only | Event-driven input; `_space_action` and `_try_take` run in the physics frame |
| 3 | The vault's *miss cue* was **unreachable code**: `_try_vault` was only ever called with a side, so the branch that names a miss could never run | Writing the test for it — the event never appeared | `_space_action` now calls it when a press lands within 8 m of the beam; `MISS_CUE_RANGE` |
| 4 | The hints the pilot asked for were **switched off in the next frame**: hints and the acid-rain tell shared one label, and `set_stats` rewrites that label's visibility every tick | The new test read `hint: ""` while the event log said a miss had been recorded | The hint line is its own label with its own tween; published as `hint` |
| 5 | The memory card clipped its first line's letter tops (H read as N) | P2 reported it unprompted; P4 independently | A plain `Control` scaled by `_fit()` replaces the `MarginContainer` |
| 6 | A duplicate `retention-days` key made `godot.yml` invalid | The workflow failed with a YAML error, not a test failure | Key removed; the artifact is kept 3 days |
| 7 | CI was billing GitHub minutes for a suite it could run locally | The student's allowance ran out mid-project | Every job moved to the self-hosted Mac runner; billed minutes are now zero |

Items 3 and 4 were found on **8 December, four days before submission**, by writing a test for the
revision the pilot asked for. Neither would have been visible by playing: item 3 looked like silence,
and item 4 looked like a hint that faded too fast.

## 12 · Remaining limits and uncertainties (Phase 2)

1. **The revision is unmeasured with players.** Five people played `v0.1`; nobody has played `v0.2` in
   a recorded session. The claim this report makes is that the change answers a measured finding and is
   caught by a test — not that it works.
2. **The pilot is n = 5, and every session is a compromised instrument.** P1 had finished the level
   twice, P2's video misses 32 minutes, P3 was silent and had seven prior runs, P4 had a researcher in
   the room, P5's presses span a run and its replay. The findings carried forward are the ones that
   appear in more than one participant's data; that is the strongest statement a sample of five
   supports, and it is weaker than it looks.
3. **CI runs on one laptop.** The self-hosted runner is the student's Mac. Green means green on that
   machine; a runner that is asleep, or that is upgraded, is a pipeline that stops.
4. **Frame rate is still unmeasured on ordinary hardware.** The suite renders under software WebGL by
   design. The pilot ran on real machines but recorded no frame rate, so AC7 remains an input test
   with a frame budget that is unverified.
5. **The web download is 240 MB** (202 MB of it the `.pck`). It is the honest cost of the engine and
   it is unmeasured on a home connection; the desktop builds on itch.io are the recommended way to
   play.
6. **The vault window is narrower than `v0.1`'s** — 1.30 m against 1.70 m — because the Godot arc is a
   timed flight. Recorded here rather than presented as a fix: the cue is the change, the number is a
   consequence of the port.
7. **A page refresh still keeps the abandoned run's events** in `v0.1`. `v0.2` logs the same nine
   events; the reload behaviour was not re-tested against the new build, so the pilot instruction —
   read only the events after the last `session_start` — still stands.
8. **No participant data is in this repository.** Consent forms, recordings and raw exports stay
   outside it; the session write-ups carry pseudonymous ids only.

## Declaration (Phase 2)

The Phase 2 prototype, its pipeline and its tests were built by an AI agent under the specifications in
§8. I chose the engine port, directed what the level contains, ran every pilot session myself, and
reviewed each artifact before commit. I can explain every finding in the report, including the two
defects the tests found that playing did not.

**Kwok Tsz Fung** — student PM, 2026-12-08
