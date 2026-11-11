# Session P2 — 9 November 2026

**Build:** `v0.1` (frozen, `4f3463c`) · **Label:** `?p=P2` · **Recording:** 2:59, starting **32:05** into the session
**Export:** `P2.json`, 27 events, exported 2026-11-09T04:21:07Z

> Write-up only. The export and the recording stay outside this repository — see
> [`README.md`](README.md). Pseudonymous participant id only.

## The recording covers the last three minutes of a thirty-five-minute tab

| | |
|---|---|
| Page clock at export | **2091.5 s — 34.9 min** |
| `session_start` events | **2** — one 6.3 s abandoned run, so unlike P1 there is **no practice effect** |
| Recorded run | 24 events, 2091.5 s |
| Video | 2:59, starting 32:05 in — the first half hour exists only as events |
| `ended` | 2029.3 s on the page clock; the event's own `at` field says **216.7** |
| Those two numbers | **do not reconcile.** Both are recorded rather than one being chosen; the `at` field counts the run's internal clock, which two `session_start` events reset |

## What the export says, counted

| | |
|---|---|
| Vault presses | **9 — 5 hit, 4 missed** (P1: 35) |
| The first two | at **z −5.0**, at 10:08 and 10:48 — nowhere near the beam |
| The vault | taken by a **single press at 1974.0 s**, z −13.26 |
| `relic_taken` | 1979.0 s, at x 2.47 / z −24.05 |
| `memory_closed` | 2006.5 s — **27.5 s after it opened**, 8 of 8 lines |
| `door_opened` | the same instant the card closed, locket in bag |
| **Six more presses after the door opened** | 2014.4–2026.5 s, **four of them successful**, while the objective already read *Leave* |
| `audio_mute` | 2091.5 s, `muted: false` — the last event in the file, 62 s after the run ended |
| Debrief | **never asked.** The file ends with them walking to the open door |

## Three findings this session produced that P1 could not

1. **The shelf keeps answering after the goal.** Six presses between the door opening and the end
   card, four of them successful vaults. The loop has no closed state.
2. **The memory card's type is broken.** Its second sentence is clipped at the top — "The gold has
   worn black" renders as "lhe gold nas worn black", so **H reads as N**. Still clipped at 1:18. The
   participant said so before the log was checked: *"第一行的字沒有了頭… H 變成 N"*.
3. **The card's vocabulary is not landing.** They asked what **信物** means — the word the memory
   rests on.

## Their words

- "第一行的字沒有了頭… H 變成 N" — the clipped first line, unprompted.
- Asked what 信物 meant.
- Otherwise about the *feel* of movement rather than the story.
- The audio was unmuted only at 2091.5 s, at the very end — so for the whole run the tab was silent.

The five debrief questions are **left blank rather than inferred**: there is no audio for them and
nothing was asked on camera.

## The one thing

**Close the loop and fix the type.** Two of the three findings are defects, not preferences: a goal
that keeps responding after it is met, and a card whose first letter is unreadable. Both are cheap,
both are certain, and neither needs a second session to confirm.

## Limits of this session

- The first 32 minutes have no video, so nothing here can say how they found the locket.
- No debrief, so their words are unprompted comments, not answers to the fixed wording.
- The tab was muted for the run (`audio_mute` at the end reports it being switched back on), so
  nothing should be concluded about the music.
