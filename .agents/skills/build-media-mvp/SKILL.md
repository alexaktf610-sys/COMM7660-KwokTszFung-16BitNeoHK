---
name: build-media-mvp
description: Build one bounded feature of the Phase 2 prototype against the approved PRD, one task at a time, with its acceptance check. Use only after the PRD and the task contract are approved.
---

# SKILL.md — Build Media MVP

**Version:** 1.0 — 2026-10-30

## Purpose
Turn one **approved** PRD capability into working, playable code — the smallest change that
satisfies its acceptance check — without expanding scope.

Scope authority is `docs/product-requirements.md`. If a request is not traceable to one of its
three must-haves, it is out of scope.

---

## Inputs

- `docs/product-requirements.md` — the three must-haves, AC1–AC7, exclusions, resource limits
- `docs/decision-log.md` — approved decisions, including any scope change
- `docs/phase2-pilot-protocol.md` — the measures the build must make observable
- `media/asset-inventory.md` — the only permitted art sources
- `product/` — the current build

---

## Outputs

- Working code in `product/src/`
- A playable state reachable from a cold start
- A test in `product/tests/` asserting the acceptance check this change satisfies
- `evidence/build-log.md` entry: task, acceptance check, what changed, what was run

---

## Procedure

1. **Name one capability** from the PRD — one of:
   - must-have 1: traversable ruin district (walk + vault)
   - must-have 2: relic discovery and inspection → memory sequence
   - must-have 3: memory-gated progression
2. **Name its acceptance check** from AC1–AC7. If a change satisfies no AC, it is not required —
   stop and ask.
3. **Show the files to change** and the test to add, before writing either. Wait for approval.
4. **Write the test first.** Run it. Confirm it **fails** for the right reason.
5. **Implement the smallest change** that makes it pass.
6. **Run the full suite**, not just the new test.
7. **Play it.** A test asserting game state does not prove the level is playable.
8. **Record** the task, the check, the files and the run result in `evidence/build-log.md`.

---

## Checks

- The change maps to a named must-have and a named AC
- A failing test existed before the implementation
- The full suite passes, not only the new test
- The build loads from a cold start with no console errors
- Frame rate ≥30 fps during traversal (AC7)
- Assets used are listed in `media/asset-inventory.md`
- No new dependency added without a stated reason

---

## Scripts

- `product/package.json` — `npm run dev`, `npm run build`, `npm run test`
- `product/tests/` — Playwright specs, one file per capability

---

## Stop and ask before

- Adding a capability beyond the three must-haves
- Changing an acceptance criterion
- Adding a dependency, an engine, or a hosting route
- Editing `data/`, `analysis/` or the Phase 1 evidence
- Recording to a new storage location

## Deliverable boundary
A change is complete when **it is playable and its acceptance check passes**, not when an agent
reports success. The PM plays it before the task is closed.
