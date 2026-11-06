# Phase 2 — execution plan

**Window:** 20 October – 19 November 2026 · **Submission:** 19 November 2026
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
| 17 | Frame budget and input | ⚠ | `__neo.perf()` — fps measured on a software renderer, not valid |
| 18 | Playwright suite | ✅ | `product/tests/` — 39 tests (36 run locally, 3 need a deployed URL) |
| 19 | CI, Pages deployment, smoke test | ✅ | `.github/workflows/ci.yml` — 3/3 jobs green |
| 20 | `v0.1` release | ✅ | tag `v0.1` → `4f3463c`, [Release](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNeoHK/releases/tag/v0.1) |
| 21 | Blocked-defect run | ✅ | [PR #1](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNeoHK/pull/1) — 4 tests failed, `mergeable_state: blocked`, deploy skipped, fixed and re-verified green |
| 22 | Restoration of an earlier release | ✅ | production → `4f3463c` for 8 min, smoke 3/3, back to `7d6d4e8`; deployment record is the evidence — the artifact is byte-identical either way |
| 23a | Recruit 5–8 adults — invitations sent | ✅ | PM, 3 Nov |
| 23b | Run the sessions, 9–13 Nov | ⬜ | needs the PM |
| 23c | Write up the findings | ⬜ | |
| 24 | One evidence-driven revision → `v0.2` | ⬜ | [`v0.2-scope.md`](v0.2-scope.md) — three costed options, chosen by the dominant finding, threshold 3 of 6 |
| 25 | Report, 500–700 words | ⬜ | |
| 26 | Presentation, 8 minutes | ⬜ | |
| 27 | Final decision: proceed / revise / pivot / stop | ⬜ | written, in the report |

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
| AC7 | Frame budget and input | ⚠ input tested; frame budget unverified on real hardware |

---

## Dates

| Date | Milestone |
|---|---|
| 3 Nov | Tasks 8–19 complete — build, tests, CI and deployment live |
| 4 Nov | `v0.1` cut and released (a day early) |
| 5 Nov | Blocked-defect run, restoration tested |
| 6–8 Nov | Buffer — pilot materials complete (briefing, consent, sheet) |
| 9–13 Nov | Pilot sessions, 5–8 adults — **invited 3 Nov** |
| 14–16 Nov | Revision from the pilot → **`v0.2`** |
| 17–18 Nov | Report, 500–700 words; presentation |
| **19 Nov** | **Submission** |

The pilot is the longest-lead item and the one that cannot be compressed. It is recruited first and
runs whether or not the build is finished — an unfinished build is a finding, not a reason to delay.

---

## What the brief asks for, and where it stands

| Requirement | State |
|---|---|
| A playable level and core loop | ✅ |
| Source, assets and rights records | ✅ `media/asset-inventory.md` |
| Two numbered releases, `v0.1` and `v0.2` | ◑ `v0.1` released 4 Nov; `v0.2` after the pilot |
| Saved automated tests | ✅ 39, `product/tests/` |
| Executed CI | ✅ every push — build, test, deploy, smoke |
| Automated deployment to a review environment | ✅ [live build](https://alexaktf610-sys.github.io/COMM7660-KwokTszFung-16BitNeoHK/) |
| A deployed smoke test | ✅ 3 tests against the live URL, in CI |
| One blocked-defect run | ✅ [PR #1](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNeoHK/pull/1) — blocked by branch protection, never deployed |
| Tested restoration of an earlier release | ✅ production rolled to `4f3463c` for 8 min and back |
| A pilot of 5–8 consenting adults — recruited | ✅ invitations sent 3 Nov |
| A pilot — sessions run and written up | ⬜ 9–13 Nov |
| An event dictionary (PostHog or local export) | ✅ `evaluation/event-dictionary.md` |
| One meaningful, evidence-driven revision | ⬜ |
| A final decision: proceed / revise / pivot / stop | ⬜ |
| Skills `build-media-mvp` and `test-and-release` | ✅ `skills/`, mirrored to `.agents/skills/` |
| 500–700-word report | ⬜ |
| 8-minute presentation | ⬜ |

**Eleven of seventeen complete, one half-done, five outstanding.** Done: playable loop, rights
records, tests, CI, deployment, smoke test, blocked defect, restoration, recruitment, event
dictionary, skills. Half-done: two numbered releases — `v0.1` is out. Outstanding: the sessions and
their write-up, the revision, the final decision, the report and the talk — every one of which needs
the PM, and four of which need the pilot first.
