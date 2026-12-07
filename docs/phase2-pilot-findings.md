# Phase 2 — pilot findings, and what `v0.2` did about them

**Sessions:** 5 (P1–P5), 8 November – 15 December 2026 · **Build played:** `v0.1`, frozen at
`4f3463c` · **Write-ups:** [`evidence/pilot/session-p1.md`](pilot/session-p1.md) … `p5.md`

Five consenting adults played the frozen pilot build on their own machines while recording screen
and voice; each export is labelled `?p=P1`–`P5` so a log and a recording match. This document is the
synthesis: what repeated, how often, which finding was carried forward, and where in `v0.2` each one
landed. The per-session files hold the counts; nothing here is asserted that they do not contain.

The five sessions are **not five clean instruments**, and the findings are written to survive that:

| | Date | Log | Vault presses (hit / miss) | Memory card open | Run length | The instrument's weakness |
|---|---|---|---|---|---|---|
| **P1** | 8 Nov | 82 events | 35 (13 / 22) | 96.3 s | 271.9 s | level finished twice before the recorded run |
| **P2** | 9 Nov | 27 events | 9 (5 / 4) | 27.5 s | 35-min tab | video covers only the last 3 min |
| **P3** | 5 Dec | 115 events | 23 (10 / 13) | 26.1 s | 41.8 s | silent — comments in writing; 7 prior runs |
| **P4** | 10 Nov | 19 events | 4 (1 / 3) | 33.4 s | 82.3 s | a researcher in the room |
| **P5** | 15 Nov | 72 events | 54 (16 / 38) | 36.5 s | 101.6 s | 54 presses span a run and its replay |

**125 vault presses across the five exports, 80 of them missed (64 %).** No session used the control
cleanly, and no session needed to: the findings below are the ones that appear in more than one
participant's data, which is the only defence a sample of five has.

---

## F1 — The vault window is invisible, and "vault" is not the player's word (5 of 5)

Every session missed the beam more often than it hit it: 63 %, 44 %, 57 %, 75 %, 70 %.

- **P1**: 22 misses, and every hit landed in two narrow bands (|z| 12.99–13.26 and 14.74–14.80) with
  the nearest misses 0.85 units either side. "A press 0.85 units outside the window does nothing at
  all and says nothing."
- **P5**: 22 presses in 6.3 s between z −5.5 and −9.6 — **nine metres short of a beam he could see**.
  His own words: he does not know what *vault* means. The legend says `SPACE — vault`; he reads
  *jump*.
- **P2 and P4** pressed first at z −5.0 and −4.75: both at the same nine-metre remove, before the
  beam was reachable at all.
- **P3** missed 13 of 23, but its recorded run hit first time — the finding still holds in the
  aggregate and not in that run, which is exactly the kind of thing a single session would hide.

This is the **dominant** finding: it is the only one with press-level counts in all five logs, and
it is about the game teaching the wrong thing rather than a player being slow.

## F2 — The memory card gives no exit and no way back (5 of 5)

- **P1** sat **74 s inside a finished card** (96.3 s open, all eight lines revealed at 3:05, closed at
  4:18) with no input. A finished memory showed no way out.
- **P2** 27.5 s, **P4** 33.4 s, **P5** 36.5 s — the card is left open long after it has said everything.
- **P4** asked for it in words: *"one button to show all the text at once — the line-by-line reveal
  takes too long."*
- **P3** is the other half: two later runs dismissed the card at **0 lines revealed** (1.4 s, 1.8 s)
  and there was **no way back to it** — the bag held the locket, not the card.

## F3 — The card's type clips (2 of 5, independently)

**P2**: the first line's second sentence lost its tops — "The gold has worn black" rendered as "lhe
gold nas worn black", so **H read as N**. Reported before the log was checked:
*"第一行的字沒有了頭… H 變成 N"*. **P4**, on a different machine and font stack, unprompted: *"here the
text is cut off."* Two independent reports of the same defect is stronger evidence than any
single participant's count.

## F4 — The loop does not close after the goal (3 of 5)

- **P2**: six presses between the door opening and the end card, **four of them successful vaults**,
  while the objective already said *Leave*.
- **P4**: after the end card they walked the whole loop again, unasked, and the card opened a second
  time on the same shelf with no second `relic_taken`.
- **P5**: a 24-press replay at the same wall after the end card.

## F5 — The shut gate explains nothing (2 of 5)

**P5** reached the gate at 16.1 s, before ever holding the relic, and found it shut with nothing on it
saying why. **P3** tried it four times, at z ≈ −30.5, across earlier runs.

---

## What `v0.2` changed, and where

One revision, plus four defect fixes. The revision is F1. The rest are cheap, certain, and each is
recorded in the source next to the participant who produced it.

| Finding | Change | Where |
|---|---|---|
| **F1 (revision)** | A press that cannot vault now **names the distance** — "Nothing to vault here — the beam is 6.0 m away." — and is logged as `vault_attempt` with `ok: false`, instead of doing nothing and saying nothing | `scripts/main.gd` `MISS_CUE_RANGE`, `_space_action`, `_try_vault`; test [`tests/miss-cue.spec.js`](../product-godot/tests/miss-cue.spec.js) |
| F2 | **Any non-`E` key reveals the whole card**; the hint line reads "E closes · space skips" | `scripts/memory.gd` `_input`, `_show_all`, `_hint` |
| F2 | The **locket in the bag reopens the card** (`memory_reopened`), so a dismissed memory is recoverable | `scripts/main.gd` item use, `"locket"` branch |
| F2 | Reveal pacing **2.8 s → 1.9 s** a line, and type **0.55 s → 0.30 s** a character | `scripts/relic_memory.gd` `SECONDS_PER_LINE`; `scripts/memory.gd` `TYPE_TIME` |
| F3 | The card is a plain `Control` scaled by `_fit()` rather than a `MarginContainer` that clips its overflow — the cut fell through the first typed line | `scripts/memory.gd` `_fit()` |
| F4 | The door opening now **says the loop is closed**: "The chain is off. The way out is east." | `scripts/main.gd` `door_open` branch |
| F5 | Standing at the chained gate **says what opens it**: "The gate is chained shut. Something on the shelf will open it." | `scripts/main.gd` `door_tried_shut` branch |

**What the revision is not.** The vault window was *not* widened: `v0.1` accepted a press within
1.70 m, `v0.2` within 1.30 m, because the Godot arc is a timed 0.5 s flight and the reach had to
match it. Widening it would have been the obvious answer to F1 and it is the wrong one — a wider
window still teaches nothing when the miss is silent. The cue is the change; the number is a
consequence of the port, and it is recorded here rather than quietly presented as a fix.

**Not acted on, deliberately:** the legend still says `SPACE — vault` (`scripts/guidance.gd`). P5 asked
for `SPACE — jump over`; the miss cue now names the beam and its distance instead, which does the same
work without renaming a verb the rest of the level uses. If a second round is ever run, that is the
first thing to A/B.

## What this pilot cannot say

- **n = 5, with practice effects.** P1 had completed the level twice, P3 seven times, P5 twice. The
  findings that survive that are about mechanics, not discovery.
- **No second round.** These findings were acted on once; whether the fixes work is unmeasured, and
  the report says so where it draws its conclusion.
- **Nothing about frame rate.** The build was played on real hardware, which is the first time any
  number in this project has been, but no session recorded a frame rate.
- **Nothing about the music.** P2's tab was muted for the whole run and P3's session was silent by
  design.
