# Phase 2 — execution plan

**Window:** 20 October – 12 December 2026 · **Submission:** 12 December 2026
**Engine:** Godot 4.7.2 from `v0.2`; `v0.1` (Three.js) is frozen as the pilot build
**Deliverable:** a functioning prototype, two numbered releases, saved tests, executed CI, an
automated deployment with a deployed smoke test, a blocked-defect run, a tested restoration, and a
pilot of 5–8 consenting adults that drives one meaningful revision.

> The brief is explicit: *the main deliverable is the functioning prototype — not another plan, a
> task board, or a report.* This file records what was built and in what order, so the history can
> be audited. It is not the deliverable.

---

## The task chain

| # | Task | State | Evidence |
|---|---|---|---|
| 1–7 | Phase 2 setup: stack, art sources, rights, skills, PRD amendment | ✅ | `product/`, `media/asset-inventory.md`, `skills/` |
| 8 | Collision on the alley | ✅ | `product/src/player.js` |
| 9 | Walk and turn — eight headings | ✅ | `player.js`, `player.png` 384 × 192 |
| 10 | Vault the broken wall | ✅ | `player.js` *Vault* |
| 11 | The relic in the cabinet | ✅ | `world.js`, `relic-memory.js` |
| 12 | Pickup and the memory overlay | ✅ | `overlay.js` |
| 13 | The memory gates the door | ✅ | `world.js` door hinge, `main.js` `openDoor()` |
| 14 | The end of the prototype | ✅ | `main.js` `ended` |
| 15 | Soft-lock audit | ✅ | `window.__neo.reachable()` |
| 16 | Restart without a reload | ✅ | `main.js` `restart()` |
| 17 | Frame budget and input | ✅ | measured on a GPU: ≥ 35 fps in every traversal second of a 227 s walk, Apple M4, 1280×720; two sub-30 s loading moments named — [`evidence/ac7-frame-budget.md`](../evidence/ac7-frame-budget.md) |
| 18 | Playwright suite | ✅ | `product/tests/` — 39 tests (36 run locally, 3 need a deployed URL) |
| 19 | CI, Pages deployment, smoke test | ✅ | `.github/workflows/ci.yml` — two jobs (`analysis`, `test`) green; the Pages deploy and the deployed smoke test live in `.github/workflows/godot.yml` and are gated off since the host stopped serving (Entry 020). Latest full run: `godot #83` on `26c8432` |
| 20 | `v0.1` release | ✅ | tag `v0.1` → `4f3463c`, [Release](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNeoHK/releases/tag/v0.1) |
| 21 | Blocked-defect run | ✅ | [PR #1](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNeoHK/pull/1) — 4 tests failed, `mergeable_state: blocked`, deploy skipped, fixed and re-verified green |
| 22 | Restoration of an earlier release | ✅ | production → `4f3463c` for 8 min, smoke 3/3, back to `7d6d4e8`; deployment record is the evidence — the artifact is byte-identical either way |
| 23a | Recruit 5–8 adults — invitations sent | ✅ | PM, 3 Nov |
| 23b | Run the sessions, 8 Nov – 5 Dec | ✅ | five sessions on the frozen `v0.1`; write-ups in [`evidence/pilot/`](../evidence/pilot/) |
| 23c | Write up the findings | ✅ | [`phase2-pilot-findings.md`](phase2-pilot-findings.md) — 125 presses, 80 missed, five findings, one carried forward |
| 24 | One evidence-driven revision → `v0.2` | ✅ | tag `v0.2` → `b47e561` (cut 7 Dec at `4c6728f`, re-cut 8 Dec once the revision and the icon had landed). The revision is the vault's miss cue; four defect fixes ride with it. [`phase2-pilot-findings.md`](phase2-pilot-findings.md) § *What `v0.2` changed* |
| 25 | Report, 500–700 words | ✅ | [`phase2-report.md`](phase2-report.md) — two sections, 676 words; References and the table counted separately |
| 26 | Presentation, 8 minutes | ➖ | not delivered. The course's final session was the exam sitting, so the student dropped it; the decision is recorded in the decision log rather than quietly omitted |
| 27 | Final decision: proceed / revise / pivot / stop | ✅ | **proceed, revised once**, with the unverified list attached — [`phase2-report.md`](phase2-report.md) §2; decision log Entry 018 |

---

## The engine requirement — added after the consultation

**The consultation (November 2026).** The instructor's advice was that the prototype must be built
in a game engine, deliberately — not on a browser 3D library. Unity was suggested; the choice was
put back to the instructor, and **Godot 4.7.2 was confirmed acceptable**. Decision recorded
8 November 2026.

This is a scope change and it is treated as one. The Three.js build was not wrong, but it is not
what was asked for, so the delivered artifact moves to Godot.

### How the change is handled without breaking the pilot

| Rule | Why |
|---|---|
| `v0.1` (`4f3463c`, Three.js) stays frozen and stays the pilot build | five sessions played it; a build that moves under them invalidates every recording |
| `product/` is not modified | the port is additive — every commit so far touches only `product-godot/` |
| Pages keeps serving `product/dist` until `v0.2` is tagged | swapping a 38 MB wasm page mid-session is an incident, not a deployment |
| the level, loop, pacing and event names are unchanged | pilot data stays comparable, and the event dictionary needs no new version |

That last point is what makes the port defensible rather than a restart: the pilot measures the
same eight lines, the same 2.8-second pacing, the same nine-event vocabulary. Only the engine
changed.

### Tasks 28–39 — the port

Twelve tasks, costed at 53 hours. Full detail in [`godot-port-plan.md`](godot-port-plan.md).

| # | Task | Plan | State | Evidence |
|---|---|---|---|---|
| 28 | Dressing pass — facades, shutters, laundry, lamps, ceiling gaps | 10 h | ✅ | `product-godot/scripts/dress.gd` (296) |
| 29 | Vault as a timed arc | 2 h | ✅ | 0.5 s / 0.55 m / 1.9 m, edge-triggered; sampled flight in the suite |
| 30 | Memory overlay | 6 h | ✅ | `memory.gd` (212) — 8 lines at 2.8 s, closing beat, engraving as texture |
| 31 | Inventory and bag screen | 8 h | ✅ | `inventory.gd` (57), `bag_screen.gd` (310) |
| 32 | Event log | 4 h | ✅ | `events.gd` (126) — `?p=`, `Ctrl+E`, eleven dictionary names |
| 33 | Guidance | 2 h | ✅ | `guidance.gd` (161) — key list, three-state objective |
| 34 | Audio | 2 h | ✅ | `audio.gd` (77) — off until `M`, looped, preloaded by request |
| 35 | Restart | 2 h | ✅ | `R` keeps the locket, resets the run |
| 36 | State bridge | 3 h | ✅ | 23 fields at 15 Hz, `__neoReady`, documented |
| 37 | Test suite ported | 6 h | ✅ | `product-godot/tests/` — 40 Playwright tests in 12 files, one shard on the Mac runner |
| 38 | CI for the Godot build | 4 h | ✅ | `.github/workflows/godot.yml` — cached engine and templates |
| 39 | Deploy and smoke | 2 h | ◑ | artifact smoke job; the Pages switch waits for `v0.2` |

### What the port found that playing had not

Four defects, none of which showed up by hand:

- the vault and the pickup were **polled** rather than evented, so a short press could fall between
  frames and vanish — visible only under software rendering, and fatal for a participant pressing
  `F` beside the relic
- the published clock stopped at the ending
- the export swept Playwright's browser icons into the pack, 32 MB where 7.8 MB belonged

Each is recorded in the commit that fixed it. They are the strongest evidence in the project that
the tests are doing work rather than decorating it.

### What the engine costs

| | `v0.1` Three.js | `v0.2` Godot |
|---|---|---|
| download | ~1 MB | 9.6 MB wasm + 7.4 MB audio, gzipped |
| cold load | under a second | ~1 s locally; unmeasured on a home connection |
| source | 2,130 lines js | 1,818 lines GDScript |

The engine is the honest price of the requirement, and it belongs in the report next to AC7 rather
than buried.

---

## The cut list, and why

Phase 2 is worth 10 for the MVP and revision, 10 for skills and reproducibility, 10 for CI/CD and
release quality. **Content volume is worth nothing.** Everything below was cut for that reason, not
because it was hard:

| Cut | Reason |
|---|---|
| A second room and a second relic | Multiplies test surface and pilot time; scores no marks |
| A full scripted scenario | 5–10 days of writing and staging; no rubric line rewards it |
| A 3D character model | Eight sprite headings read as rotation at a fraction of the cost |
| Sound and music | Not in the PRD's acceptance criteria |
| Mobile and touch input | Not in the PRD's scope; the pilot runs on a laptop |

**Never cut:** the pilot, the two releases, CI and deployment, the revision. Those are the marks.

---

## The gate is the PRD's third must-have

`docs/product-requirements.md` fixes three must-haves and AC1–AC7. The build is not complete until
all seven are reachable in play:

| AC | Requirement | State |
|---|---|---|
| AC1 | A traversable alley | ✅ |
| AC2 | A vaultable barrier | ✅ |
| AC3 | A findable relic | ✅ |
| AC4 | A memory overlay | ✅ |
| AC5 | Progression gated on the memory | ✅ audited |
| AC6 | No soft-lock on the critical path | ✅ closed by construction — the locket cannot be walked past |
| AC7 | Frame budget and input | ✅ both measured — input exercised by the Playwright suite; **≥ 35 fps in every traversal second** of a 227 s walk on an Apple M4 at 1280×720 (median 101 fps uncapped, 39–41 in the vsync'd download), with two sub-30 s moments at load: 1 fps on the first presented frame and 9 fps on the first block-to-town transition. Recorded in [`evidence/ac7-frame-budget.md`](../evidence/ac7-frame-budget.md); older hardware untested |

---

## Dates

The submission date is **12 December**. The earlier table in this document ended at 19 Nov, which
was wrong by three weeks and made the plan look three weeks tighter than it is; the schedule below
is the one that governs.

| Date | Milestone |
|---|---|
| 3 Nov | Tasks 8–19 complete — build, tests, CI and deployment live |
| 4 Nov | `v0.1` cut and released (a day early) |
| 5 Nov | Blocked-defect run, restoration tested |
| 6–8 Nov | Buffer — pilot materials complete (briefing, consent, sheet) |
| 8 Nov | Consultation: a game engine is required; Godot 4.7.2 confirmed acceptable |
| 8 Nov | Port complete — tasks 28–38, 21 tests green; `v0.1` untouched and still the pilot build |
| 9–13 Nov | Pilot sessions, 5–8 adults — **invited 3 Nov**, playing `v0.1` |
| 14–18 Nov | Sessions written up; feedback triaged into **defects** (fixed now) and **preferences** (need a pattern, not one voice) |
| 19–25 Nov | Revision from the pilot → **`v0.2`, cut in Godot**; suite green in CI; Pages switches at the tag |
| 26 Nov–5 Dec | Two or three sessions on `v0.2`, to check the revision rather than to discover the product |
| 6–9 Dec | Report, 500–700 words; 8-minute presentation |
| 10–11 Dec | Buffer — restoration re-tested on the shipped build, evidence checked against this document |
| **12 Dec** | **Submission** |

The pilot is the longest-lead item and the one that cannot be compressed. It is recruited first and
runs whether or not the build is finished — an unfinished build is a finding, not a reason to delay.

The revision date is the one worth defending: revising against a single session makes the change one
person's quirk, and the report then has to claim evidence it does not have. The four weeks between
v0.1 and v0.2 purchase the thing a tighter schedule could not — a second round of sessions on the
revised build.

---

## What the brief asks for, and where it stands

| Requirement | State |
|---|---|
| A playable level and core loop | ✅ |
| Source, assets and rights records | ✅ `media/asset-inventory.md` |
| Two numbered releases, `v0.1` and `v0.2` | ✅ `v0.1` released 4 Nov; `v0.2` tagged 7 Dec and re-cut 8 Dec at `b47e561`, with a Release carrying the three binaries whose hashes are in `evidence/v0.2-artifacts.md` |
| Saved automated tests | ✅ 39 in `product/tests/`, 40 in `product-godot/tests/` (12 files) |
| Executed CI | ✅ every push that can change the build — build, test, deploy, smoke; plus `godot.yml` for the port. Docs-only pushes are excluded by path filter, because they cannot change the artifact |
| Automated deployment to a review environment | ✅ two review environments. **`v0.2`:** itch.io, published from the tag and verified from outside. **`v0.1`:** [github.io/v01](https://alexaktf610-sys.github.io/v01/), the pilot build served from the account's user site after this repository's own Pages site stopped serving — its path answers "Page not found" for the same bytes pushed as a branch, an artifact and a workflow, all three of which report success. Decision log Entries 019–020 |
| A deployed smoke test | ✅ `product/tests/smoke.spec.js` against `/` and `product-godot/tests/smoke.spec.js` against `/v02/`, both after the deployment and both passing on 7 Dec 18:44Z — the last moment the host served; plus the artifact smoke job, which the host binding cannot affect |
| Built in a game engine — **the instructor's requirement** | ✅ Godot 4.7.2, `product-godot/`, tasks 28–39 |
| One blocked-defect run | ✅ [PR #1](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNeoHK/pull/1) — blocked by branch protection, never deployed |
| Tested restoration of an earlier release | ✅ production rolled to `4f3463c` for 8 min and back |
| A pilot of 5–8 consenting adults — recruited | ✅ invitations sent 3 Nov |
| A pilot — sessions run and written up | ✅ five sessions, 8 Nov – 5 Dec; [`evidence/pilot/`](../evidence/pilot/), synthesised in [`phase2-pilot-findings.md`](phase2-pilot-findings.md) |
| An event dictionary (PostHog or local export) | ✅ `evaluation/event-dictionary.md` |
| One meaningful, evidence-driven revision | ✅ the vault's miss cue — `main.gd`, `tests/miss-cue.spec.js` |
| A final decision: proceed / revise / pivot / stop | ✅ **proceed** — [`phase2-report.md`](phase2-report.md) §2, decision log Entry 018 |
| Skills `build-media-mvp` and `test-and-release` | ✅ `skills/`, mirrored to `.agents/skills/` |
| 500–700-word report | ✅ [`phase2-report.md`](phase2-report.md) |
| 8-minute presentation | ➖ not delivered — the final session was the exam sitting (decision log Entry 018) |

**Seventeen of eighteen complete, one not delivered.** Done: playable loop, rights records, tests,
CI, deployment of both builds, both smoke tests, the engine requirement, blocked defect, restoration,
recruitment, the five sessions and their write-up, the revision, the final decision, the event
dictionary, the skills and the report. Not delivered: the eight-minute talk, because the course's
final session was the exam sitting — recorded in the decision log rather than dropped silently.

One qualification added after the freeze: the review deployment is evidenced **at deploy time** — the
deployed smoke passed against both URLs at 18:44Z on 7 December — but the Pages host has since stopped
serving them (Entry 019). The distribution link the report carries is the itch.io release, which was
verified from outside after publication.

The engine requirement is deployed **to itch.io** — the macOS and Windows builds of `v0.2` — and the
Pages artifact that carries it (`v0.1` at the root, `v0.2` at `/v02/`) is still produced and uploaded
by CI. Serving `v0.2` at the root instead would have pointed a marked link at a 240 MB build four days
before the deadline to gain nothing, which is why the split was chosen while the host was still
answering.
