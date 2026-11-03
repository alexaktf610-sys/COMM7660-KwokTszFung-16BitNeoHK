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
| 16 | Restart without a reload | ⬜ | |
| 17 | Frame budget and input | ⬜ | |
| 18 | Playwright suite | ⬜ | |
| 19 | CI, Pages deployment, smoke test | ⬜ | |
| 20 | `v0.1` release | ⬜ | |
| 21 | Blocked-defect run | ⬜ | |
| 22 | Restoration of an earlier release | ⬜ | |
| 23 | Pilot, 5–8 adults | ⬜ | |
| 24 | One evidence-driven revision → `v0.2` | ⬜ | |
| 25 | Report, 500–700 words | ⬜ | |
| 26 | Presentation, 8 minutes | ⬜ | |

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
| AC6 | No soft-lock on the critical path | ⚠ audited; the dead end is a *hint*, not a guarantee |
| AC7 | Frame budget and input | ⬜ task 17 |

---

## Dates

| Date | Milestone |
|---|---|
| 3 Nov | Tasks 8–15 complete |
| 5 Nov | Tests, CI and deployment live |
| 8 Nov | **`v0.1` released and deployed** |
| 9–13 Nov | Pilot, 5–8 adults, consented |
| 14–16 Nov | Revision from the pilot → **`v0.2`** |
| 17–18 Nov | Report, 500–700 words; presentation |
| **19 Nov** | **Submission** |

The pilot is the longest-lead item and the one that cannot be compressed. It is recruited first and
runs whether or not the build is finished — an unfinished build is a finding, not a reason to delay.
