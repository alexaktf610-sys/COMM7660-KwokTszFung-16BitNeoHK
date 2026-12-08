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

- **Play it:** [alexaktf610-sys.itch.io/neo-hk-stories2100](https://alexaktf610-sys.itch.io/neo-hk-stories2100) — `v0.2`, macOS and Windows
- **Controls:** `WASD` / arrows to move · `SPACE` to vault · `F` to take · `E` to put the memory away · `I` to open the bag · `M` to mute · `R` to restart
- **Source:** [`product/`](product/) — the 2D Phaser version it replaced is kept at [`archive/phaser-2d/`](archive/phaser-2d/) as comparison evidence
- **Run locally:** `cd product && npm ci && npm run dev`
- **Tests:** `cd product && npm test` — 39 Playwright tests: 36 run locally, 3 are smoke tests that need a deployed URL
- **Build narrative:** [`evidence/build-log.md`](evidence/build-log.md) — every correction, with dates that match the commits
- **Pilot:** five sessions on the frozen `v0.1` — [`evidence/pilot/`](evidence/pilot/) — synthesised in [`docs/phase2-pilot-findings.md`](docs/phase2-pilot-findings.md), which also lists what `v0.2` changed because of each finding
- **What `v0.2` is:** the Godot 4.7.2 port plus one pilot-driven revision and four defect fixes — [`docs/v0.2-scope.md`](docs/v0.2-scope.md) records the rule the revision had to pass
- **Report:** [`docs/phase2-report.md`](docs/phase2-report.md) — findings and the final decision, inside the 500–700-word limit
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
| ✅ Working | the `v0.1` loop above, 39 automated tests, CI on every push, a deployed smoke test, `v0.1` released, a defect blocked from merging, production rolled back and restored |
| ✅ Working (`v0.2`) | the Godot 4.7.2 build: rooftop, stair, alley, gate, passage, town with two shopkeepers, woodland highway — 40 automated tests against the exported artifact, desktop builds for macOS and Windows, a live itch.io page |
| ✅ Measured | 125 vault presses across five pilot sessions, 80 of them missed — the finding `v0.2` revises, and the one thing in this project a real player actually produced |
| ✅ Measured | frame rate — the download holds **39–41 fps** (vsync on a 120 Hz panel) and the uncapped harness settles at a **median 101 fps** across 227 samples of an 866 m walk, with the two sub-30 seconds named rather than averaged: the first presented frame, and the block-to-town transition. One machine, an Apple M4 — [`evidence/ac7-frame-budget.md`](evidence/ac7-frame-budget.md) |
| ⚠ Design, not guarantee | the locket is taken with `F`, so it *can* be walked past. A bold prompt and a door hint mitigate it; they do not make it impossible |
| ⚠ Known, unfixed | a page refresh keeps the abandoned run's events, so one log can hold two half-runs. Read only the events after the last `session_start`. Still true in `v0.2` |
| ⚠ Narrow proof | restoration was proven between two commits that build **identical bytes**. Rolling back a real code change — migrations, stored state — is untested |
| ⚠ Unmeasured | whether the `v0.2` revision works on players. Five people played `v0.1`; nobody has played `v0.2` in a recorded session |
| ⚠ Costly | the web build is **240 MB** (202 MB of it the asset pack). The desktop downloads on itch.io are the recommended way to play |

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

**Phase 2 — submitted** (due Thu 19 Nov 2026, extended to Sat 12 Dec 2026)

- **`v0.1` (the pilot build):** tag [`v0.1`](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK/releases/tag/v0.1) → commit `4f3463c` — **frozen**
- **`v0.2` (the delivered build):** tag `v0.2` → commit `b47e561`, cut 7 December and **re-cut 8 December**
  once the pilot-driven revision and the icon had landed; the three binaries were exported from a clean
  worktree at that tag and their SHA-256s are in [`evidence/v0.2-artifacts.md`](evidence/v0.2-artifacts.md)
- **Play it:** [alexaktf610-sys.itch.io/neo-hk-stories2100](https://alexaktf610-sys.itch.io/neo-hk-stories2100) — macOS `.dmg`/`.zip`, Windows `.zip`
- **Play in a browser — `v0.1`:** [alexaktf610-sys.github.io/v01](https://alexaktf610-sys.github.io/v01/) — the pilot build, served from the account's user site because this repository's own Pages site answers *"Page not found"* however it is published (branch, artifact, workflow all succeed; the path never serves). Entry 020 records that, and the fallback. The Godot build's 202 MB pack exceeds GitHub's 100 MB per-file limit, so `v0.2` is a download, not a page.
- **CI:** [`.github/workflows/ci.yml`](.github/workflows/ci.yml) for the frozen build, [`.github/workflows/godot.yml`](.github/workflows/godot.yml) for the Godot build — import gate, export, artifact smoke, then 40 Playwright tests on a self-hosted macOS runner (billed minutes: zero). The Pages deploy publishes both builds and smoke-tests both URLs
- **Blocked defect:** [PR #1](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK/pull/1) — a change that played identically by hand, failed four tests, was blocked by branch protection, and never reached production
- **Restoration:** production rolled back to `4f3463c` for eight minutes and returned, verified against the live URL rather than by inspection
- **Phase 2 route:** [working prototype](product/) → [build narrative](evidence/build-log.md) → [tests](product-godot/tests/) → [CI runs](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK/actions) → [pilot](evidence/pilot/) → [findings](docs/phase2-pilot-findings.md) → revision → **`v0.2`** → [report and decision](docs/phase2-report.md)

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
- `docs/` — plan, sources, memo, PRD, Phase 2 execution plan, pilot findings, Phase 2 report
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
- 8/11/2026-**The Godot port, in twelve tasks in a day**: dressing pass, vault arc, memory overlay, bag, event log, guidance, preloaded audio, restart, a deliberate state bridge for tests, the suite ported and green, a CI pipeline for the Godot build, and the plan written down with the artifact smoked. The port exists because the Three.js build had reached the limit of what a 2D-camera prototype could show; `v0.1` stays frozen as the thing the pilot played
- 9/11/2026-**Every CI failure that week was the runner, not the game.** The templates were copied into a directory Godot never reads; the runner is nine times slower than this machine and runs the game at about a third of real time, so waits sized on the laptop expired mid-call; and the vault was never observed because the page renders at 2 fps and a 0.5 s flag rose and fell between two polls. Each fix was a wait sized from measurement, not a longer timeout
- 9/11/2026-Cut **`v0.2-rc1`** on the Godot 4.7.2 port: the same alley, vault, locket and gate rebuilt as a scene with a physics capsule, exported to Web and tested with Playwright against the exported build rather than the source. The port is the Phase 2 product now; the Three.js build stays frozen as `v0.1`, because that is what the five participants actually played
- 9/11/2026-Night grade, neon and flicker; then a **pixel pass over the 3D with the UI left sharp** — the port looked like smooth 3D wearing pixel art as a texture, which is not what the reimagined Hong Kong is supposed to be
- 10/11/2026-The pixel pass was made **affordable and opt-out**: it stands down below 5 fps and `?pixel=0` disables it, so the suite measures the level rather than the shader. Doors were rebuilt to part in the middle, `SPACE` became a jump anywhere and vaults at the beam, and the voxel re-skin was merged into the build
- 11/11/2026-**Driving a Godot game from Playwright had to be rebuilt twice**: key presses pushed through the DOM arrived late or not at all, so the page now sends discrete presses and the actions run in the frame the game is in. The same week the deadline was corrected — **12 Dec**, not the 19 Nov the plan still said — and P1, P2 and P4 were written up
- 12/11/2026-One budget file, every wait sized for the runner rather than the laptop, the per-test ceiling set to clear the slowest test, and "stuck" counted in game time instead of polls. A failed wait now prints the state it saw, which is what turned the next three failures into one-line diagnoses
- 13/11/2026-Each page **measures its own clock** and scales the waits from it; the vault works both ways; survival stats, a sprint and the character cut from the reference sheet; the smoke job was given an hour and changed to check serving rather than the level
- 14/11/2026-Drawn walk, run and jump, and a bag you click instead of a key that swaps a panel. The suite stopped waiting for the game clock and started running it. README corrected: the block is **ruined**, not flooded and abandoned
- 21/11/2026-A rooftop opening with the table pickups, both character sheets imported, and the opening sequence with music and footsteps — the game now starts above the alley instead of in it
- 23/11/2026-First floor: alley detail, surfaces and night lighting, pushed with `[skip ci]` because it was art, not behaviour
- 27/11/2026-**Checkpoint — the town exists**: 3D character, garden, door, an open-area module with shops and paving, then the open area re-laid on the ground plane with textured ground everywhere. This is the commit range where the prototype stopped being one alley
- 28/11/2026-The open area was **enclosed on the plan lines**, with the town buildings outside it, so the district has edges a player cannot walk through and shops you can
- 29/11/2026-The woodland arc, in one day of reversals: a meshed hillside with a mud trail, rocks graded from the Rocks pack, a layout hand-tuned in the editor and guarded by scripts, seventy GLB trees added and then removed again when they read as scenery rather than forest. Textures became real resources — forest treads, pebble town ground — and the passage ground went to cobble
- 30/11/2026-The trail extended to the hill edge with the treads pitched to the slope, and the extension painted into the hillside palette so the join does not read as a seam
- 1/12/2026-A rope bridge at the sand edge, lengthened a third with two gaps to jump; then a closed hillside — solid stone cave with outcrops, a mountain with a waterfall and river, and a campfire savepoint in the cave
- 2/12/2026-Town NPCs onto their own rigs, a camera guard that eases instead of snapping, PCM music, and a quieter CI boot. The baked world now loads as one scene, the painted backdrop panels are hidden, and the town is lit separately from the alley. CI stopped hiding a failed import: the `.blend` sources were aborting the whole import, not the atlas, and the import had been made to depend on itself
- 2/12/2026-Three survival tests were failing because the character was **standing against a wall** — the tests were wrong, not the survival system, which is the only kind of failure that costs nothing to fix
- 4/12/2026-Merchants trade **one item for one** at a counter — a greeting bubble over the keeper, a barter grid, no currency. `sell 1 woodstick can buy 1 apple` was the brief's own example, so the exchange rate is 1:1 by design rather than by omission
- 5/12/2026-The pilot's **seven complaints** were closed in one pass: the memory card's first line was clipped, the card could not be reopened from the bag, the shut gate explained nothing, there was no way to skip a memory, a missed vault did not say how far off it was, the scene read as open after the gate, and 信物 was unglossed. `E` closed the card and `SPACE` skips the text — the first attempt let any key skip, which swallowed `E` and locked the card open
- 5/12/2026-CI went from **three shards to five**: run #60 showed a single shard exceeding the 90-minute job cap (28.0 and 27.2 min for two, the third cancelled at 90.3), so the split is smaller slices rather than a longer timeout. First fully green multi-shard run was #64 at 21.1 / 8.2 / 21.9 / 16.1 / 8.7 min
- 5/12/2026-The minimap became **one plan per space** — roof, stair shaft, first floor, passage and town, woodland — with the three unplanned ones rasterised from collision so the map cannot disagree with the level, and the build spread across frames after 4096 raycasts in a single frame made walking off the stairs feel like a stall. The torch became a real light that follows her facing
- 5/12/2026-The **collapse is back**: it had not been deleted, it was never called. `_build_passage()` early-returns when the passage is a baked scene, so `_collapse_pieces` stayed empty and the guard and the tween list were both no-ops — the animation had been inert since the port, not since the last edit
- 6/12/2026-**Every item in the build was invisible and still pickable.** The pack shipped `.s3tc.ctex` for textures loaded by path at runtime, WebGL has no S3TC, so `load()` returned null and the Sprite3D drew nothing — console: `Failed loading resource: res://assets/prop_coat.png`. Scene-referenced textures were converted per-platform; script-referenced ones were not, including the locket's beacon and the boards `dress.gd` builds by string concatenation. Fixed by importing every asset lossless (pack 179 → 184 MB)
- 6/12/2026-Pickups then sat **inside** the furniture: the deck had been raised and the item heights had not, so the four table things were 0.78 m under a tabletop at 10.380 while staying pickable by XZ distance. They now rest on the surface under them, lifted by half their own sprite height, with the table heights made exact
- 6/12/2026-**"Stuck at the door" was never a door.** The raised bake had dragged a copy of the street ground up 2 m, so over the alley that slab was a *ceiling* at 1.60 m — exactly the capsule height. She was wedged in an unlit 1.6 m cavity between the alley floor and the slab, which is why the screen was black with the HUD still drawn, and why no amount of work on the door changed it. The slab is dropped, a town-only floor is laid at the raised level, and two lamps lit the one unlit stretch in the level (35 lights, none between z −30 and −39)
- 6/12/2026-The passage met the town in a **0.9 m ledge** (floor 1.1 to x 30, 2.0 from x 32). Five treads now join them, verified by ray at 1.28 / 1.46 / 1.64 / 1.82 / 2.00, and the woodland is reachable across a deck where the court's built floor ended 13 m short of the trail. The trade counter closes on `E`/`Esc`/`I` — it sets `frozen` while open and the key handler returned early on `frozen`, so the only way out was walking away
- 6/12/2026-Cut **`v0.2-rc2`** — the checkpoint where the level is walkable end to end: rooftop, bulkhead stair, alley, gate, passage, treads, town and shopkeeper trade. Debug handles added while chasing the above: `?dbg=1` prints position, space and fade state on screen, `?door=1` opens the gate at boot, and `?spawn=` lands on real ground instead of falling through it
- 7/12/2026-Cut **`v0.2`** at `4c6728f`. The three binaries — macOS `.zip`, macOS `.dmg`, Windows `.zip` — were built from a **clean worktree at the tag**, not from the working tree, and their SHA-256s are in [`evidence/v0.2-artifacts.md`](evidence/v0.2-artifacts.md). The title screen now says which release it is, so a screenshot of the menu dates the build
- 8/12/2026-Synthesised the pilot into [`docs/phase2-pilot-findings.md`](docs/phase2-pilot-findings.md): **125 vault presses, 80 missed**, and one finding with press-level counts in all five logs. The revision the pilot bought is the vault's answer — a press that cannot vault now names the distance instead of doing nothing
- 8/12/2026-**The revision could not run.** `_try_vault` was only ever called with a side, so the branch that names a miss was unreachable: the sentence was written and never said. `_space_action` now calls it for any press within 8 m of the beam, and the jump still happens, because SPACE is also the jump key
- 8/12/2026-**Then the sentence was invisible.** Hints and the acid-rain tell shared one label, and `set_stats` rewrites that label's visibility every tick — so every hint the pilot asked for was switched off in the frame after it was written. The hint line is its own label now and is published as `hint`, which is how the test could see that the event log said a miss had been recorded while the screen said nothing. Both defects were found by `tests/miss-cue.spec.js` and neither was visible by playing
- 8/12/2026-Pages now publishes **both** builds: the frozen `v0.1` at the root, where the Phase 1 submission points, and `v0.2` at `/v02/`. One workflow composes the site and smoke-tests both URLs, because swapping the root mid-submission would break a link that is already marked
- 8/12/2026-**AC7 got a number.** The last acceptance check with no measurement was ">= 30 fps during traversal": the CI runner renders in software, so its FPS is meaningless. Measured on the machine that matters instead — an Apple M4 — two ways: the **download itself** (`--print-fps`, 39–41 fps, vsync-bound) and the **project walked by its own input path** (`--fpswalk`, a dev-only autopilot that injects `KEY_W` through `Input.parse_input_event`, taps SPACE and F, and prints the frame counter beside the position). 227 samples, 226 of them with the player moving, 866 m of travel; two seconds fall below 30 and both are named — t=1 s (first frame, shaders compiling) and t=30 s (the block-to-town geometry arriving in one frame). The hook was added after the freeze, so the shipped binaries do not contain it and are unchanged by it: [`evidence/ac7-frame-budget.md`](evidence/ac7-frame-budget.md)
- 8/12/2026-**Re-cut `v0.2` at `b47e561`.** The tag had been cut before the pilot's revision (`65930ee`) and the icon (`b9ebf8c`), so a binary exported from it contained neither while the report described the revision as shipped. Nothing public pointed at the old commit, so the tag was moved rather than left naming code that is not in the download; all three files were exported once from a clean worktree at the new tag, the itch channels were pushed again (`osx` #2634837, `windows` #2634835), and the Release carries the same bytes. The build was then **run**, not only hashed: served locally, booted, walked to six metres short of the beam, and it answers *nothing to vault here, the beam is 5.9 m away*
- 8/12/2026-Wrote [`docs/phase2-report.md`](docs/phase2-report.md) — findings and the final decision — and added Part II of the [Agentic Workflow and Validation Statement](docs/agentic-workflow-and-validation-statement.md), which had covered Phase 1 only
