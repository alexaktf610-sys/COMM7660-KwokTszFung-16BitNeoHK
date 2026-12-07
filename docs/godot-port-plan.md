# The Godot port — 12 tasks, and what each one was for

The prototype moved from Three.js to **Godot 4.7.2** on 8 November 2026, after the
instructor specified that the project had to be built in a game engine. Godot was
confirmed acceptable on the same day the spike proved the core loop ran on a web export.

`product/` (Three.js) is **not** deleted and **not** modified. It is `v0.1`, the build the
five pilot sessions played, frozen at `4f3463c`. The Godot tree becomes `v0.2`.

## The rule that shapes the plan

**Two builds, one deploy.** Pages keeps serving `product/dist` until `v0.2` is tagged.
Swapping a 38 MB wasm page under someone mid-session is not a deployment, it is an
incident. Every task below is additive: nothing here changes what a participant is
playing today.

## The twelve

| # | task | plan | status | what exists |
| --- | --- | --- | --- | --- |
| 1 | Dressing pass | 10 h | ✅ | `dress.gd` (296) — facades, shutters, laundry, lamps, ceiling gaps, signs, moss, grime, vine, spills |
| 2 | Vault arc | 2 h | ✅ | timed parabola, 0.5 s / 0.55 m / 1.9 m, edge-triggered |
| 3 | Memory overlay | 6 h | ✅ | `memory.gd` (212) — 8 lines at 2.8 s, closing beat, engraved characters as a texture |
| 4 | Inventory and bag screen | 8 h | ✅ | `inventory.gd` (57), `bag_screen.gd` (310) — 12 slots, detail pane, I / Esc / arrows |
| 5 | Event log | 4 h | ✅ | `events.gd` (126) — `?p=`, `Ctrl+E`, milliseconds since boot, localStorage |
| 6 | Guidance | 2 h | ✅ | `guidance.gd` (161) — key list, three-state objective |
| 7 | Audio | 2 h | ✅ | `audio.gd` (77) — off until `M`, looped, preloaded at the user's request |
| 8 | Restart | 2 h | ✅ | `R`; keeps the locket, resets everything else |
| 9 | State bridge | 3 h | ✅ | 23 fields at 15 Hz, `__neoReady`, documented in the README |
| 10 | Test suite parity | 6 h | ✅ | 21 Playwright tests, all green, ~4.5 min |
| 11 | CI for the Godot build | 4 h | ✅ | `.github/workflows/godot.yml`, cached engine + templates |
| 12 | Deploy and smoke | 2 h | ◑ | artifact smoke job; the Pages switch waits for `v0.2` |

## Task 12, in two halves

It was planned as one step: publish to Pages, then smoke the published URL. The
two-builds rule splits it.

**Done now — smoke the artifact.** CI downloads the build it just produced, serves it on
the runner, and runs the smoke spec against it. That proves the exported files boot when
served fresh, which is the half a local run cannot claim.

**Waiting for `v0.2` — smoke the host.** The Pages switch, and the smoke test that points
at the real URL. That is the moment the participant-facing build changes, so it happens
with the tag, not before.

## What the port costs

| | v0.1 (Three.js) | v0.2 (Godot) |
| --- | --- | --- |
| download | ~1 MB js | 9.6 MB wasm + 7.4 MB audio (gzipped) |
| cold load | under a second | ~1 s local, unmeasured on a home connection |
| scripts | 2,130 lines js | 1,818 lines GDScript |

The engine is the honest cost of the instructor's requirement, and it belongs in the
report next to the frame-budget number, not buried.

## Beyond the port

The port is not the submission. Still outstanding from the original task chain:

- **23b** pilot sessions — 5 to 8 adults, remote, self-recorded (the longest lead item)
- **23c** pilot write-up against `evaluation/event-dictionary.md`
- **24** one evidence-driven revision → `v0.2`, cut and released
- **25** the 500–700 word Moodle report
- **26** the 8-minute presentation
- **27** the final decision
