# The revision — what changed, which finding drove it, and the check that proves it was made

One revision, chosen by the rule in [`docs/v0.2-scope.md`](../docs/v0.2-scope.md): one beat, reuses
something, **has a test that fails without it**, fits the build. The full synthesis is
[`docs/phase2-pilot-findings.md`](../docs/phase2-pilot-findings.md).

## The finding

**The vault window is invisible and a miss says nothing.** 125 presses across five exports, 80 missed
(64 %). P1 hit in two narrow bands with a miss 0.85 units either side; P5 pressed 22 times between
5.5 and 9.6 m from a beam he could see, and said he did not know what *vault* meant; P2 and P4 pressed
it nine metres out. It is the only finding with press-level counts in all five logs.

## The change

A press that cannot vault now **names the distance**: *"Nothing to vault here — the beam is 6.0 m
away."* It is logged as `vault_attempt` with `ok: false`, where before it was silence. The jump still
happens, because SPACE is also the jump key.

| | |
|---|---|
| Code | `product-godot/scripts/main.gd` — `MISS_CUE_RANGE`, `_space_action`, `_try_vault`; `product-godot/scripts/guidance.gd` — `hint_text()`, the hint label |
| Test | `product-godot/tests/miss-cue.spec.js` — two tests, both green against the exported build |
| Event | `vault_attempt` now carries `ok: false` and the press's `z`, so a log can count misses |
| Not changed | the window itself: 1.70 m in `v0.1`, 1.30 m in `v0.2`, because the Godot arc is a timed 0.5 s flight. A wider window still teaches nothing while a miss is silent |

## The acceptance check

`tests/miss-cue.spec.js` fails on the build before this change and passes after it. The two runs were
both made, against the two exports:

| Build | Result |
|---|---|
| export before the fix (01:24) | **1 failed, 1 passed** — test 1 got `hint: ""` while the event log said the miss had been recorded |
| export after the fix (01:27) | **2 passed** |

Test 1 is the discriminating one; test 2 is the guard in the other direction — it passed before the fix
too, because a press that actually vaults never needed the cue.

1. **Short of the beam** — walk to z −8, press SPACE. Expected: no vault, and `window.__neo.hint`
   matches `Nothing to vault here — the beam is N m away.`; the last `vault_attempt` in the log has
   `ok: false` and a `z` more than 1.3 m and at most 8.0 m from the beam.
2. **At the beam** — walk to the beam, press SPACE. Expected: it vaults, `hint` never contains
   *Nothing to vault*, and the last `vault_attempt` has `ok: true`.

```bash
cd product-godot && npx playwright test tests/miss-cue.spec.js
# 2 passed
```

## What the check found that playing did not

Writing it exposed two defects that made the revision inert:

- **the cue could not fire** — `_try_vault` was only ever called with a side, so the branch that names
  a miss was unreachable code;
- **the cue was invisible** — hints shared a label with the acid-rain tell, and `set_stats` rewrites
  that label's visibility on every tick, so every hint the pilot asked for was switched off in the
  frame after it was written.

Both are fixed and both are recorded in the source. The second one means the three defect hints below
never worked in any build before 8 December, which is the kind of thing a suite exists to catch.

## Defect fixes that ride with the revision

Not counted as the revision — cheap, certain, each recorded beside the participant who found it:

| Finding | Fix | Where |
|---|---|---|
| a dismissed card cannot be reopened (P3) | using the locket in the bag reopens the card | `main.gd`, `"locket"` branch |
| the card is too slow to sit through, and any key threw it away (P1, P4, P3) | any non-`E` key reveals the whole card; reveal 2.8 s → 1.9 s a line, type 0.55 s → 0.30 s a character | `memory.gd`, `relic_memory.gd` |
| the card's first line clips (P2, P4) | a plain `Control` scaled by `_fit()` instead of a clipping `MarginContainer` | `memory.gd` |
| the loop keeps answering after the goal (P2, P4, P5) | the door opening says so: *"The chain is off. The way out is east."* | `main.gd`, `door_open` |
| the gate explains nothing when it is shut (P5, P3) | *"The gate is chained shut. Something on the shelf will open it."* | `main.gd`, `door_tried_shut` |
