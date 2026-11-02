# Product Requirements Document — 16-Bit Neo HK

**Product:** a bounded, playable 16-bit prototype — one ruin district, three relics, one bloodline thread
**Phase:** 2 (working prototype), due Thu 19 Nov 2026
**Approving PM:** Kwok Tsz Fung (25496743) · **Review location:** this file and the tagged prototype build on GitHub
**Source decision:** `docs/decision-memo.md` (Concept B selected; Concept A rejected)

---

## 1. Intended user and problem

**Who:** players who want to explore a reimagined Hong Kong without pressure — no fail state, no timer, no combat skill check. The memo's evidence and the literature point to a broad age range rather than a 12+ action audience.

**Problem:** Hong Kong appears in games mostly as a backdrop for shooting or driving. Few titles let a player *read* the city — to walk a ruin, notice detail, and assemble a story from objects. The 16-bit register is not nostalgia decoration here; it is what makes a dense city legible at a glance.

## 2. Main benefit and differentiation

**Benefit:** exploration that rewards attention rather than reflexes. Every relic the player finds converts into a piece of the protagonist's bloodline — discovery *is* the progression.

**Differentiation:** a treasure-hunt loop inside a post-apocalyptic Hong Kong, in 16-bit pixel art. The competitor scan (`docs/contextual-reference-games.md`) finds post-apocalyptic Hong Kong settings and treasure-hunt loops separately, not combined. This is the claim the prototype exists to test.

## 3. Core user journey

The complete path from opening the product to completing its main task — one uninterrupted journey, no gaps:

1. **Open.** The prototype launches to a titled screen; one control prompt is visible. No menu, no account, no settings screen.
2. **Spawn.** Alex stands at the edge of a ruined Hong Kong street. A single direction is explorable; two are visibly blocked by rubble.
3. **Traverse.** The player walks and vaults along the street, reading signage, stalls and debris. No enemies, no timer, no death.
4. **Encounter a dead end.** The street terminates at a collapsed building. A rusty metal locket lies on the ground, highlighted by a subtle glint.
5. **Interact.** The player picks the locket up and opens it. A faded photograph appears; the figure is worn away, but three names are legible on the back — one is Alex's nickname.
6. **Unlock.** The photograph triggers a bloodline memory sequence: the scene momentarily renders in a different palette, revealing that the collapsed building was once a family shop.
7. **Continue.** The memory reveals a route that was not visible before — a gap in the rubble now reads as a doorway. Traversal past the dead end is enabled.
8. **Complete.** The player reaches the second relic. At this point the loop is proven: discovery opened the world, and the world contains the next discovery. The session can end here, or continue into the remaining relics.

## 4. Must-have capabilities (no more than three)

1. **Traversable ruin district** — one explorable area in 16-bit pixel art with walk-and-vault movement.
2. **Relic discovery and inspection** — relics can be found, picked up and opened, each triggering a memory sequence.
3. **Memory-gated progression** — at least one route is closed until a specific memory has been unlocked.

Anything else is optional and does not block acceptance.

## 5. Exclusions and resource limits

**Excluded from this prototype:** combat of any kind · multiplayer · procedural generation · voice acting · full soundtrack · console builds · save slots beyond one checkpoint · settings/accessibility menu · localisation · monetisation · store builds · analytics telemetry.

**Resource limits:** one developer (the student PM), no budget, no external artists — all pixel art produced in-house or from licensed packs. Delivery window 12 Oct → 19 Nov 2026. Build must run on the reviewer's machine without installation steps beyond unzipping.

**Engine and platform (amended 30 October 2026 — supersedes the Phaser 3 entry of the same date):** **Three.js 0.170** on **Vite**, authored in JavaScript, exported as a static browser build. The Phase 1 build was Phaser 3 on a 2D tilemap; it satisfied the acceptance criteria but the PM's reference is a third-person view from behind the character, and a 2D tilemap cannot produce that perspective. A side-by-side spike (`archive/phaser-2d/` versus the 3D build) showed the 3D version delivering depth, lighting and the camera relationship at no extra cost — the bundle is smaller and collision is a handful of axis-aligned boxes rather than a tilemap. Art stays 16-bit pixel art: sprites are billboarded into the 3D space. The earlier entry is retained above by decision, not rewritten.

**Engine and platform (superseded 30 October 2026):** Phaser 3 on Vite, static browser build, chosen for Playwright visibility and single-workflow Pages deployment. Replaced the same day after the perspective reference was supplied.

**Art source (fixed 2026-10-30):** Kenney **RPG Urban Pack** and **Roguelike/RPG Pack**, both 16 × 16 and CC0 1.0. Recorded with licence and source in `media/asset-inventory.md`.

**Delivery route:** GitHub Actions runs the test suite and the build, then deploys `product/dist` to **GitHub Pages** on merge to `main`, with deployment gated on all checks passing. Smoke tested against the deployed URL, not the local build.

## 6. The important assumption to test

> **That a low-pressure relic-discovery loop produces continued exploration — that a player who finds one relic chooses to look for the next.**

This is the project's real uncertainty. The market evidence behind the concept choice concerns the **setting**, not the loop (Decision 012), so the loop is an **explicitly untested assumption**. If it fails, the setting decision still stands — but the concept's differentiation does not.

## 7. Success measure, threshold and guardrail

**Primary success measure** — *relic conversion*, measured per session by observing a test session start to finish:

| | |
|---|---|
| **Measure** | Share of test sessions in which the player discovers and opens a **second** relic |
| **Threshold** | **≥ 60 %** of test sessions |
| **Pass condition** | At least 6 of 10 recorded sessions reach relic two within a 15-minute session |

**Guardrail measure** — *unwanted effects*: the loop must not become confusing or punitive.

| | |
|---|---|
| **Measure** | Sessions in which a player is stuck at one point for **more than 3 minutes** without progress, or the build crashes or soft-locks |
| **Limit** | **≤ 1 session in 10** may hit either |
| **Breach response** | Fix traversal readability before adding the third relic |

## 8. Acceptance criteria

Observable pass/fail. No criterion uses the words *engaging*, *fun* or *high quality*.

| # | Criterion | Pass |
|---|---|---|
| AC1 | A cold-started build reaches a controllable character | ≤ 10 seconds, no crash |
| AC2 | A player who has never seen the build completes journey steps 2–7 unaided | 3 of 3 first-time testers |
| AC3 | The first relic is discoverable without instructions | 3 of 3 testers find it within 5 minutes |
| AC4 | The memory sequence visibly changes what is traversable | 3 of 3 testers take the newly opened route |
| AC5 | Relic 2 is reachable only after the first memory unlocks | Verified by attempting the route before and after, in one recorded session |
| AC6 | No soft-lock on the critical path | 10 consecutive sessions, no blocked state |
| AC7 | Frame rate holds on the reviewer's machine | ≥ 30 fps during traversal |

## 9. Approving PM, review location, rollback

- **Approving PM:** Kwok Tsz Fung — approves this PRD and every change to it before implementation.
- **Review location:** this file, plus the tagged Phase 2 prototype and its recorded test sessions, in the GitHub repository.
- **Rollback process:** each reviewable build is tagged. If an update fails its acceptance check, the previous tag is restored, the failure is logged in `logs/agent-execution-log.md`, and the change returns as a new request. No update is patched forward on a failed build.

## 10. Evidence-to-Feature Record

One row per must-have capability.

| Evidence or Assumption | Feature Decision | Acceptance Check | User Evidence |
|---|---|---|---|
| **Finding (with uncertainty):** post-apocalyptic-set PC titles show ×4.4 the median review activity of cyberpunk-set ones (median 28.5 vs 6.5; rank test U = 893, p = .0135; bootstrap CI for the median difference [1.0, 57.0]). The *mean* difference is tail-driven (outliers dropped → p = .115), and the variable measures setting, not the full concept (Decision 012). | **A 16-bit post-apocalyptic Hong Kong ruin district as the traversable environment** — capability 1. | AC1, AC2, AC7: a cold start reaches a controllable character in ≤10 s; 3 of 3 first-time testers complete steps 2–7 unaided; ≥30 fps during traversal. | Recorded first-time test sessions — route taken, time to first relic, frame-rate trace. |
| **Explicitly untested assumption:** that a low-pressure relic-discovery loop sustains exploration. Supported directionally by Pérez-Latorre (2019) on the resonance of the ruins-and-discovery frame, but no evidence in this project tests the loop itself. | **Relic discovery and inspection with a memory unlock** — capability 2. | AC3, AC4: 3 of 3 testers find the first relic within 5 minutes without instructions; 3 of 3 take the newly opened route after the memory plays. | Observed relic-open count per session, and the share of sessions reaching a second relic (primary threshold ≥60 %). |
| **Finding:** the competitor scan finds post-apocalyptic Hong Kong settings and treasure-hunt loops in the market separately, never combined (`docs/contextual-reference-games.md`). Differentiation is therefore claimed, not yet demonstrated. | **Memory-gated progression — a route that only a specific memory opens** — capability 3. | AC5, AC6: relic 2 is reachable only after the memory unlocks, verified before and after in one recorded session; no soft-lock across 10 consecutive sessions. | Testers' unprompted statement of the protagonist's goal after play; the recorded before/after traversal attempt. |

---

**Status:** proposed — awaiting PM approval. No capability may be implemented before this PRD is approved and referenced in the Phase 2 task list.
