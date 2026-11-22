# COMM7660-KwokTszFung-16BitNeoHK
## Student
- Name: Kwok Tsz Fung
- Student ID: 25496743

## Project
- Media product idea: 16－Bit Neo HK
- Intended audience: Players aged 12 and above
- Research question: among PC titles released 2024-10-09 → 2026-10-09, does a game's setting — cyberpunk mercenary action (Concept A) versus post-apocalyptic scavenger treasure-hunt (Concept B) — associate with player-review engagement, and if so which concept does the evidence favour?

## Phase 2 — the prototype

**16-Bit Neo HK** is a playable browser prototype built with **Three.js 0.170 + Vite 6**.

You are a scavenger on the ground floor of a ruined Hong Kong public-housing block. Walk north,
vault a broken wall, and find a locket in a cabinet. Taking it hands you a memory — a photograph
of a man, a woman and a child, and a birthmark that matches your dead mother's. The shut door at
the end of the alley opens only once that memory is yours.

**The loop, end to end:**

```
spawn → walk north → vault the broken wall → the cabinet offers the locket
      → F takes it → the memory plays → the door swings open → walk out
```

- **Play it:** [alexaktf610-sys.github.io/COMM7660-KwokTszFung-16BitNeoHK](https://alexaktf610-sys.github.io/COMM7660-KwokTszFung-16BitNeoHK/)
- **Controls:** `WASD` / arrows to move · `SPACE` to vault · `F` to take · `E` to put the memory away · `I` to open the bag · `M` to mute · `R` to restart
- **Source:** [`product/`](product/) — the 2D Phaser version it replaced is kept at [`archive/phaser-2d/`](archive/phaser-2d/) as comparison evidence
- **Run locally:** `cd product && npm ci && npm run dev`
- **Tests:** `cd product && npm test` — 39 Playwright tests: 36 run locally, 3 are smoke tests that need a deployed URL
- **Build narrative:** [`evidence/build-log.md`](evidence/build-log.md) — every correction, with dates that match the commits
- **What `v0.2` could be:** [`docs/v0.2-scope.md`](docs/v0.2-scope.md) — three options, costed, chosen by what the pilot shows
- **Report draft:** [`docs/phase2-report-draft.md`](docs/phase2-report-draft.md) — sections 1–4 written, 5–6 waiting on the pilot
- **The whole intended game:** [`docs/vision.md`](docs/vision.md) — sixteen beats, four acts, costed. `v0.1` is three of them
- **Soundtrack:** *Retro Dreamscape* by Twin Musicom, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) — full attribution in [`LICENSES.md`](LICENSES.md)

### How it got here

The first build was 2D, in Phaser. It worked, but a tilemap cannot produce the behind-the-back
perspective the reference called for, so the product moved to Three.js and the Phaser build was
archived rather than deleted. The character went through three redraws — 16×16, then 32×48, then
48×64 with **eight headings** — after the four-heading version read as snapping between poses
rather than turning.

### What is real and what is not

| | |
|---|---|
| ✅ Working | the loop above, 39 automated tests, CI on every push, a deployed smoke test, `v0.1` released, a defect blocked from merging, production rolled back and restored |
| ⚠ Measured but not valid | frame rate — the test browser is a software rasteriser, so the number says nothing about a real GPU. The pilot is the first real-hardware test |
| ⚠ Design, not guarantee | the locket is taken with `F`, so it *can* be walked past. A bold prompt and a door hint mitigate it; they do not make it impossible |
| ⚠ Known, unfixed | a page refresh keeps the abandoned run's events, so one log can hold two half-runs. Read only the events after the last `session_start`. A `v0.2` fix |
| ⚠ Narrow proof | restoration was proven between two commits that build **identical bytes**. Rolling back a real code change — migrations, stored state — is untested |
| ⬜ Not done | the pilot, the revision it drives, and `v0.2` |

**Scale, stated plainly:** the intended game is [sixteen beats across four acts](docs/vision.md), costed
at roughly 24 working days. `v0.1` is three of those beats. The full arc was scoped and deliberately not
attempted inside a fifteen-day window.

The **[`v0.1` release notes](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNeoHK/releases/tag/v0.1)**
carry the same table. A release note that only lists successes is a marketing document.

## Submission

- Phase 1 (media analytics and product justification): due Mon 19 Oct 2026
- Phase 2 (working prototype): due Thu 19 Nov 2026
- Instructor collaborator: fffchaobu — invited 7/10/2026, accepted 11/10/2026

**Repository visibility:** private. The deployed build is public at the Pages URL — a Pages site is
readable regardless of repository visibility; only the source is restricted. Going private is not a
privacy measure for participants: no participant data enters this repository at all, public or
private.

## Submitted versions and review routes

**Phase 1**

- **Submitted version (tag):** `phase1-analytics` → commit `8dbc98dd6bd7ff097e1b8dc98234c18e89454166` — pushed and frozen
- **Release:** [`phase1-analytics`](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNeoHK/releases/tag/phase1-analytics) — created with the Phase 1 report PDF (114 KB) attached
- **Phase 1 route:** [data and codebook](data/) → [conceptual and statistical model](docs/analysis-model.md) → [principal findings](analysis/outputs/model_results_2026-10-10.md) → [development decision](docs/decision-memo.md)
- **Moodle report:** [`docs/phase1-report.md`](docs/phase1-report.md); the exported Word/PDF copy is attached to the Release

**Phase 2 — in progress** (due Thu 19 Nov 2026)

- **`v0.1` (the pilot build):** tag [`v0.1`](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNeoHK/releases/tag/v0.1) → commit `4f3463c` — **frozen**
- **Live build:** [alexaktf610-sys.github.io/COMM7660-KwokTszFung-16BitNeoHK](https://alexaktf610-sys.github.io/COMM7660-KwokTszFung-16BitNeoHK/)
- **CI:** [`.github/workflows/ci.yml`](.github/workflows/ci.yml) — build, 39 Playwright tests, deploy to Pages, then a smoke test against the **deployed URL**. `main` requires the test job to pass before a merge is allowed
- **Blocked defect:** [PR #1](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNeoHK/pull/1) — a change that played identically by hand, failed four tests, was blocked by branch protection, and never reached production
- **Restoration:** production rolled back to `4f3463c` for eight minutes and returned, verified against the live URL rather than by inspection
- **Phase 2 route:** [working prototype](product/) → [build narrative](evidence/build-log.md) → [tests](product/tests/) → [CI runs](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNeoHK/actions) → user-pilot findings → revision → **`v0.2`** → final recommendation
- **`v0.2`:** not yet cut. Built from what the pilot shows, between 14 and 16 November.
- **Godot port:** [`product-godot/`](product-godot/) — the Phase 2 prototype in **Godot 4.7.2**, the
  engine the instructor specified on 7 November. It is additive: `product/` is untouched, Pages keeps
  serving the Three.js build, and the port's own README covers the build, the art pipeline, the
  opening sequence and why its CI runs the suite in three shards. It is not deployed yet.

**The tag is frozen.** Participants play `v0.1`, not `main`. A defect found in the pilot is recorded as
a finding and fixed in `v0.2` — otherwise the build that was tested and the build that ships are
different things, and the revision has nothing to be measured against.

## Phase 1 Project structure
- Working plan: [`docs/phase1-working-plan.md`](docs/phase1-working-plan.md) — Concept A & B, research question, audience, sampling
- Data and codebook: [`data/codebook.md`](data/codebook.md) · [`docs/source-access-manifest.md`](docs/source-access-manifest.md) · raw + clean data in [`data/`](data/)
- Analysis model: [`docs/analysis-model.md`](docs/analysis-model.md) — analytic brief, statistical specification, assumption checks, power, effect-size plan
- Analysis and results: [`analysis/`](analysis/) — main sample (n = 100, balanced 50/50) collected and validated; model executed (β = −1.43, 95% CI [−2.52, −0.34], p = .010) with 4 figures, diagnostics and 5 sensitivity checks in [`analysis/outputs/`](analysis/outputs/)
- Verification: [`docs/verification-matrix.md`](docs/verification-matrix.md) — every claim paired with its artifact, independent check and status
- Agentic Workflow and Validation Statement: [`docs/agentic-workflow-and-validation-statement.md`](docs/agentic-workflow-and-validation-statement.md) — required for all major submissions
- Decision log: [`docs/decision-log.md`](docs/decision-log.md) · Agent execution log: [`logs/agent-execution-log.md`](logs/agent-execution-log.md) · My own decision and verification record: [`records/individual-decision-verification-log.md`](records/individual-decision-verification-log.md)
- Decision memo: [`docs/decision-memo.md`](docs/decision-memo.md) — Concept B selected, Concept A and the delay option rejected, with the uncertainty list
- PRD: [`docs/product-requirements.md`](docs/product-requirements.md) — intended user, journey, ≤3 must-haves, success threshold, guardrail, acceptance criteria, rollback, evidence-to-feature record
- Phase 1 report: [`docs/phase1-report.md`](docs/phase1-report.md) — the 1,143-word submission report (the Moodle copy is generated from this file)

## Project structure
- `docs/` — plan, sources, memo, PRD, Phase 2 execution plan
- `data/` — permitted raw and clean data
- `analysis/` — Python/R scripts and outputs
- `product/` — **the Phase 2 prototype**: Three.js source, assets, Playwright tests
- `archive/phaser-2d/` — the superseded 2D build, kept as comparison evidence
- `evidence/` — the build log, with corrections and dates that match the commits
- `media/` — asset inventory; third-party licences are consolidated in [`LICENSES.md`](LICENSES.md)
- `.github/workflows/` — CI: build, test, deploy, smoke test
- `records/` — the student's own spot-checks and decision/verification log
- `skills/` — agent instructions/skills (`collect-media-data`, `validate-media-data`, `analyze-and-report`, `build-media-mvp`, `test-and-release`), mirrored at `.agents/skills/`, the location the brief documents for Codex
- `logs/` — agent-use and personal-review notes

## Phase 1 progress log
- 7/10/2026-Invitation sent to fffchaobu (accepted 11/10/2026)
- 8/10/2026-Project structure + AGENTS.md; working plan drafted (Concept A & B)
- 9/10/2026-Pilot v2 (20 titles), codebook, source manifest; 6 PM decisions frozen; clean dataset; supplementary sample (16 titles, 1990-2026)
- 10/10/2026-Added research question, conceptual rationale and literature; working plan frozen; 3 verified academic sources in docs/reference.md; Word round-trip completed
- 10/10/2026-Main sample collected (n=100, balanced 50/50, Decisions 009-011); concept-keyword discovery; analysis model, verification matrix and Agentic Workflow and Validation Statement drafted
- 10/10/2026-Clean dataset + flow counts; field-extraction verification (20/20 on 8 fields); independent double-coding (κ=0.40/0.37, zero A-vs-B confusion) — construct narrowed to setting (Decision 012)
- 11/10/2026-Model executed — β = −1.43, 95% CI [−2.52, −0.34], p = .010; 4 figures, 6-family diagnostics, 5 sensitivity checks; independent re-implementation matched to 3.1e-14. The sensitivities disagree and that is the headline: dropping the top 5% moves p to .115, while the rank test holds at p = .0135
- 11/10/2026-My own spot-check found a real measurement error — Crystalfall stored 0 reviews against 2,166 on its store page. Cause: Steam's score count excludes reviews flagged as off-topic. A sweep found 2 affected rows; correcting both leaves the conclusion intact (β −1.432 → −1.423). Documented in `analysis/outputs/sensitivity_flagged_reviews_2026-10-11.md`
- 11/10/2026-All 15 agent sessions reviewed and signed off — the personal-review requirement is complete
- 11/10/2026-Decision 013 — Decision 007's `legacy_port` flag extended from the pilot to the main sample (5 rows, incl. Shadow President, 1993); metadata only, model unchanged
- 11/10/2026-OpenClaw independent cross-check of `data/raw/` v1 and v2 — every finding verified against the files; pilot v1 committed to the repo so the check is reproducible
- 11/10/2026-Individual decision and verification log written — my record of the decisions, separate from the agent's log (the brief's "AI-use and individual decision/verification logs"); now covers all 15
- 12/10/2026-Slots 7–8 — decision memo (Concept B selected, Decision 014, with the case for Concept A recorded rather than dismissed) and PRD (journey, 3 must-haves, ≥60% relic-conversion threshold, guardrail, 7 acceptance criteria, rollback, evidence-to-feature record); Phase 1 report drafted
- 13/10/2026-Added **Welch's t** to the sensitivity set (Decision 015) — the two-group test the course designates, which the project had substituted a rank test for without recording it. It agrees with the primary and is slightly stronger (p = .0066); every other estimate unchanged
- 14/10/2026-First inspection of repo, checked through if all data and elements are included and intact.
- 14/10/2026-Full repository audit before the freeze — no secret committed, no commit has ever modified a raw file, the model re-runs byte-identically, and every number in the report traces to `analysis/outputs/model_results_2026-10-10.json`. Six accuracy errors found and fixed, and the `3.11e-14` figure corrected where it was cited as evidence for Decision 013 rather than for agreement between implementations
- 14/10/2026- Finalising Phase 1 report, content checked and matched with `docs/phase1-report.md`. 
- 14/10/2026-My decision and verification record completed — all 15 decisions carry my own prose; nothing of the agent's remains in `records/`
- 15/10/2026-Cross-checked with `Assignment_One.pdf`, checked through if all requirements were met.
- 15/10/2026-Audited the repository against `Assignment_One.pdf` and closed the six compliance gaps it found — the report's required **access block** and APA `Table 1` label, the PRD's ×3.9 → ×4.4, skills mirrored to **`.agents/skills/`** with the required frontmatter, and the codebook's **Model Roles** and **Multi-label fields and ambiguous cases**
- 15/10/2026-Submission report exported to PDF and attached to the `phase1-analytics` Release
- 15/10/2026-Cross-checked the repository against `COMM7660_BMad_Media_Product_Tutorial.pdf`. BMad itself is optional and the assignment handout never mentions it, but the tutorial restated the handout's own `SKILL.md` spec: name and description metadata, inputs, outputs, steps, checks, stopping conditions, and executable scripts
- 15/10/2026-Closed the last skill gaps that check exposed. None of the three skills had **inputs**, none referenced any **script**, and `analyze-and-report` had no **checks**; each now carries all four elements plus a version line — 38 paths added, every one verified to resolve. `.agents/skills/` re-synced, and `docs/agentic-workflow-and-validation-statement.md` corrected: it claimed the skills were "versioned in `skills/`" when none carried a version
- 16/10/2026-Cross-checked the repository against `COMM7660_Regression.pdf` and the Week 1 and Week 4 decks. All teaching material — none adds a repository deliverable. The Week 4 formula reference does confirm the two-group test in use: **Welch t for independent means**, which is what Decision 015 added
- 17/10/2026-Cross-checked against the handout's *Required Results and Checks* and found one requirement unmet: **the standard error was never reported in the report, and no document explained one.** Added it to §3 — SE = 0.557 log units, the interval's ratio span ×0.08 to ×0.71, and what its width means for the decision. Prose 1,175 words, inside the 1,000–1,200 limit
- 18/10/2026-Moved the **`phase1-analytics` tag** from `f36b8c7` to `8dbc98d`. The original tag predated three days of Phase 1 evidence, so the frozen snapshot carried no access block, no `Table 1` label, no standard error and a PRD still saying ×3.9. It now freezes the report as submitted
- 18/10/2026-Corrected the report's **access block** to cite `8dbc98d` rather than the superseded `f36b8c7`, in the markdown and the Word document, and re-exported the PDF. Bound the draft Release to the tag via the API with `target_commitish` pinned to `8dbc98d`, so publishing cannot create a stray tag at `main`

## Phase 2 progress log

- 31/10/2026-Scaffolded Phase 2: `product/` on Three.js 0.170 + Vite 6, the two skills the brief names (`build-media-mvp`, `test-and-release`), the asset inventory and licences, and a dated amendment to the PRD recording the move from Phaser
- 3/11/2026-Built the playable slice: collision, walking, the vault, the relic, the 40 × 60 alley dressed as an abandoned Hong Kong estate — teal facades, shutters, moss, laundry, a broken ceiling with four light shafts. The 2D Phaser build is archived at `archive/phaser-2d/` rather than deleted, as comparison evidence
- 3/11/2026-Redrew the character three times — 16×16, then 32×48, then **48×64 with eight headings** — after the four-heading version read as snapping between poses instead of turning. Movement was never the problem; the art was
- 3/11/2026-Wrote the memory text (134 words, nine beats) into `product/src/data/relic-memory.js`, so the prose lives in data and the engine never holds it
- 3/11/2026-The locket became a double-sided plane that **hovers and spins** — a `Sprite` always faces the camera and cannot turn
- 3/11/2026-Task 12: automatic pickup and the memory overlay, revealed on the simulation clock so a test can walk 24 seconds of story in milliseconds
- 3/11/2026-Task 13: the memory **gates the door** — a steel leaf on a hinge, shut until the memory is seen. Standing at it shut prints *"The door is shut. The locket in your bag must open it."*
- 3/11/2026-Task 15: the soft-lock audit — a breadth-first search over the walkable grid. It found that the shut-door collider was narrower than the opening (you could walk **around** the door) and that the search itself could escape the alley around the north wall. Both fixed; `reachable()` now ships as a test hook
- 3/11/2026-The bag: key items are taken **automatically** within 4.5 units and stored in an inventory, and the door asks the bag rather than a scene flag. The pickup radius was the actual defect — the cabinet sits 3.9 units off the centre line, so walking the alley missed it entirely. AC6's dead end is now closed by construction (Decision 016)
- 3/11/2026-Tasks 16-19: restart without a reload; a frame-budget measurement that is **invalid** because the test browser is SwiftShader, so `fps 7.7` says nothing about real hardware; **13 Playwright tests passing**; and CI that builds, tests, deploys, then smoke-tests the deployed URL
- 4/11/2026-Repository made public temporarily, because GitHub Pages requires a public repository on the free plan and the deployment requirement had to execute. History scanned first: 96 commits, zero tokens, keys or `.env` files
- 6/11/2026-Returned to **private** after moving the account to GitHub Pro. Pages kept deploying and the public build is unchanged; only the source is now restricted. Nothing restricted was committed during the public window — the Phase 1 data is public Steam metadata, pilot records stay off GitHub by design, and `fffchaobu` held collaborator access throughout
- 4/11/2026-Added guidance and interaction: a three-word objective (`Search the block` → `Remember` → `Leave`), a fading control hint, and **`F` to take** the locket. The objective never names the locket, so the memory still lands as a discovery. `F` reverses Decision 016's automatic pickup, which had closed AC6 by construction — that guarantee is now a prompt and a hint, recorded as weaker rather than quietly kept (Decision 017)
- 4/11/2026-The bag opens with **`I`**: a grid of slots on the left, the selected item's picture and description on the right. `inventory.js` became a store with no UI, so a second item is a data change rather than a code change
- 4/11/2026-**Every texture in the game was 404.** The loader used `/assets/...` — a domain-root path — while the site is served from `/<repo>/`. The alley still looked plausible because it is built from plain coloured boxes; only the sprite, which is entirely its texture, disappeared. Reported as "the character is missing" because that was the only visible symptom. One leading slash. A new test now fails on any 404 png
- 4/11/2026-Retired the closed-locket illustration and the HUD bag strip, restored the corner bag with the backpack as its mark, and consolidated third-party attribution into [`LICENSES.md`](LICENSES.md)
- 4/11/2026-Added the soundtrack — *Retro Dreamscape* by Twin Musicom (CC BY 4.0), looped, **off by default**, `M` to start. A browser game that makes noise at someone unexpected is one they close
- 4/11/2026-Cut **`v0.1`** and published the [Release](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNeoHK/releases/tag/v0.1) — a day ahead of the 5 Nov target. Tag frozen; the pilot plays this commit
- 5/11/2026-Compatibility sweep against the **deployed** `v0.1`, because the build froze and a defect found after participants started could not be fixed without invalidating what they tested. Fourteen checks, automated in `compat.spec.js`. Storage blocked, quota exceeded, a missing `?p=`, four viewports down to 900 × 500, and a rejected `play()` all passed. A refresh mid-session did not: the run resets and stays completable, but the log keeps the abandoned half, leaving two `session_start` events with no `ended` between them. Recorded rather than fixed — a fix would have meant a new build
- 5/11/2026-**Blocked-defect run** ([PR #1](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNeoHK/pull/1)). `openDoor()` moved out of `closeMemory()` into the `E` handler — a change that played **identically by hand**. Four tests failed, each twice; branch protection blocked the merge; `deploy` and `smoke` never ran. Fixed and re-verified green, then the PR was closed rather than merged so `main`'s history never contains the regression
- 5/11/2026-The first attempt at that exercise **passed all ten tests** — because `npm test` does not build. `npm run preview` serves `dist/`, so editing `src/` and running the suite tested the previous bundle. CI was never affected; the local loop was. `webServer` now runs `npm run build && npm run preview`
- 5/11/2026-**Restoration** — production rolled back to `4f3463c` for eight minutes and returned, verified by the Pages deployment record and a smoke test against the live URL. The two commits build identical bytes, so the site looked the same throughout: the honest evidence is the deployment record, not the pixels
- 5/11/2026-Scoped [`v0.2`](docs/v0.2-scope.md) before the pilot — three costed options and a selection table, so the three-day revision window goes into building rather than deciding. Doc only; nothing in `product/src` changed, so the pilot build is untouched
