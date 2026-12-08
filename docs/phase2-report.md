# Phase 2 report — 16-Bit Neo HK

**Kwok Tsz Fung · 25496743 · COMM7660 · Phase 2 · 12 December 2026**
**Play:** [alexaktf610-sys.itch.io/neo-hk-stories2100](https://alexaktf610-sys.itch.io/neo-hk-stories2100) (macOS, Windows; `v0.2`) · **Source:** [repository](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK) · **Web:** the pilot build is committed in `product/dist` and deployed to GitHub Pages by CI; that host binding has since degraded, so no web link is offered here (decision log Entry 019).

## 1. Context and brief

The brief asked for a functioning prototype, not a plan: a playable loop, two numbered releases,
saved tests, executed CI, an automated deployment with a smoke test against the deployed URL, a
blocked defect, a tested restoration, a pilot, and one revision driven by it. Phase 1 chose the
concept — a post-apocalyptic scavenger game in a reimagined Hong Kong — from 100 Steam titles.
Phase 2 built it twice and ships the second.

## 2. What was built

`v0.1` is a 29-second Three.js loop: walk the alley, vault a broken beam, take a locket, sit through
its memory, walk out the door it unlocks. Five participants played it. On 7 November the instructor
required a game engine; Godot 4.7.2 was confirmed acceptable, so the product moved rather than
restarted — same level, pacing, eight lines and event vocabulary, a different engine underneath.
`v0.2` adds a rooftop cold open, a bulkhead stair, a gate, a passage, a town with two shopkeepers and
a woodland highway: 8,128 lines of GDScript in `main.gd`, 40 automated tests, desktop builds for
macOS and Windows cut from the tag.

## 3. Method

Five consenting adults played the frozen `v0.1` alone, self-recording screen and voice, each labelled
`?p=P1` … `P5` so a log matches a recording. Nine event types go to `localStorage` and export with
`Ctrl+E`, timestamped in milliseconds. The tests drive a published state bridge, not the clock, so a
36-second memory runs in milliseconds. Every write-up states its own instrument's weakness: P1 had
finished the level twice, P2's video misses 32 minutes, P3 was silent by design, P4 had a researcher
in the room.

## 4. Pipeline

`godot.yml` imports behind a gate (textures present, no script that failed to compile), exports Web,
smokes the artifact from a directory it was not exported into, and runs the suite on a self-hosted
Mac — zero billed minutes. Pages publishes the frozen `v0.1` at the root, where the Phase 1
submission points, and `v0.2` at `/v02/`, then smoke-tests both URLs: a deployed build that boots is
a different claim from a green local suite.

The blocked-defect run tested the opposite direction. `openDoor()` moved from `closeMemory()` into
the `E` handler opened the door by hand, failed four tests, and branch protection stopped the merge
before `deploy` ran. Restoration was proven by pointing production at `v0.1` for eight minutes and
returning it, checked against the live URL.

## 5. Findings

**125 vault presses across five exports, 80 of them missed.** Twenty-two of P5's presses never got
within nine metres of a beam he could see; P1 hit in two narrow bands with a miss 0.85 units either
side; P2 and P4 pressed nine metres out. The window is invisible, and a miss said nothing — the game
taught nothing at the one moment it was needed.

The memory card gave no exit and no way back: P1 sat 74 seconds inside a finished card, P3 dismissed
it twice with nothing revealed and could not reopen it, P4 asked for one button that shows all the
text at once. P2 and P4 independently reported the same clipped type, H reading as N. Three sessions
found the level still answering after the goal.

## 6. Revision and decision

The revision is the vault's answer: a press that cannot vault names the distance — *nothing to vault
here, the beam is 6.0 m away* — and is logged as an attempt, where before it was silence. It is the
one finding with press-level counts in all five logs, and the only fix that changes what the game
teaches rather than how hard it is. The window was not widened (1.70 m in `v0.1`, 1.30 m in `v0.2`)
because the Godot arc is a timed flight. Four defect fixes ride with it, each recorded in the source
beside the participant who found it.

**Decision: proceed.** Not verified: whether the fixes work on players — there was no second round;
claiming otherwise would be inventing a result; and the 240 MB web download, unmeasured on a home
connection. Frame rate is measured: ≥ 35 fps in every second of a 227 s walk at 1280×720, two sub-30 s
load moments recorded (`evidence/ac7-frame-budget.md`); older hardware untested.

---

### Sources this report cites

| Claim | Evidence |
|---|---|
| pilot findings, counts per session | `evidence/pilot/session-p1.md` … `p5.md`, `docs/phase2-pilot-findings.md` |
| the revision | `docs/phase2-pilot-findings.md` § *What v0.2 changed*, `product-godot/tests/miss-cue.spec.js` |
| blocked defect | [PR #1](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK/pull/1), `evidence/build-log.md` § *The blocked-defect run* |
| restoration | `evidence/build-log.md` § *The restoration test*, Pages deployment record |
| 40 tests | `product-godot/tests/`, `godot.yml` run on the tagged commit |
| releases | tags `v0.1` and `v0.2`, `evidence/v0.2-artifacts.md` |
| events | `evaluation/event-dictionary.md` |
