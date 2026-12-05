# Session P5 — 15 November 2026

**Build:** `v0.1` (frozen, `4f3463c`) · **Label:** `?p=P5` · **Recording:** 3:06, with audio
**Export:** `p5.json`, 72 events, exported 2026-11-15T11:28:33Z, Chrome / macOS, viewport 1728 × 876 @2×

> Write-up only. The export and the recording stay outside this repository — see
> [`README.md`](README.md). Pseudonymous participant id only; no name appears in this file.

## What the export says, counted

| | |
|---|---|
| `session_start` events | **4** — two runs |
| Recorded run | run 1: **46 events, ended 101.6 s** |
| Vault presses, whole export | **54 — 16 accepted, 38 missed** across two runs |
| Vault presses, recorded run | **30 — 7 accepted**; the replay holds the other 24 |
| Where the recorded presses landed | **5** ≥8 m from the beam, **18** in the 6–12.6 m approach in **6.1 s**, 7 at the band |
| First accepted press | **20.5 s** at z −13.23 — after 22 misses |
| Accepted range | z −12.92 … −14.77 |
| Relic | 59.6 s at x 2.84 / z −23.57; `memory_open` the same millisecond |
| Memory card | **8 of 8 lines**, open **36.5 s** |
| `door_opened` | the same instant the card closed |
| `ended` | 101.6 s (game clock `at: 101.6`) |
| `door_tried_shut` | **1**, at 16.1 s, z −30.52 — **before the relic**: the gate was tried first, while still shut |
| Replay after the end card | 24 more presses at the same wall, one more shut-door try |

## What happened

| Time | What they did |
|---|---|
| 0:05.8 | first press, z −4.4 — the beam is 9 m away |
| 0:07.3–0:13.6 | **22 presses in 6.3 s**, all between z −5.5 and −9.6: mashing SPACE while walking up |
| 0:16.1 | the gate: shut, logged |
| 0:20.5 | **first accepted press**, z −13.23 |
| 0:23–0:59 | presses around the band, alternating hit and miss |
| 0:59.6 | relic taken at z −23.57; the card opens in the same instant |
| 1:36.2 | card closed after 36.5 s, 8 of 8 lines; `door_opened` in the same frame |
| 1:41.6 | past the door; run over |
| 1:41.6–2:05 | replay: 24 more presses at the same wall, nine of them accepted |

## Where I would have prompted

| Time | What I would have said | What it tells me |
|---|---|---|
| 0:09 | "SPACE is only for the broken beam ahead." | Twenty-two presses between 5.5 and 9.6 m out; the legend says `vault`, which he reads as jump. |
| 0:17 | "That door opens once you have the locket." | He reached the gate before the relic and found it shut, with nothing on it explaining why. |
| 0:31 | "You were inside the window — keep it." | Hits and misses alternate at the same depth; the boundary is invisible. |

## The one thing

**The legend calls it `vault`, and he does not know that word.** His own words in the recording: he
does not know what "vault" means, and the 22 presses at z −5.5 … −9.6 are what that looks like — he
is pressing SPACE at the barrier he can see from nine metres away. Rename it (`SPACE — jump over`)
and widen the window, because the accepted band is 1.9 units wide and he missed at 12.82 having hit
at 12.92.

## Limits of this session

- **Two runs, and the second is a replay** after the end card; the 54-press total is not 54 presses
  of a first-time player.
- The replay's `door_tried_shut` is a shut door tried *after* the level restarted itself, not a
  participant blocked mid-run — the recorded run's own shut-door try is the honest one, at 0:16.
- **The recording is 3:06 against a 1:41.6 log** (video = log + 4 s): it holds the run plus the
  start of the replay, so the debrief after the replay is not in it.
- He talks while playing, which is why the prompt table can quote him; a quieter participant would
  have left the press counts with no explanation.
- One participant, one machine (macOS Chrome, 1728 × 876). The legend finding is corroborated by P1,
  who also called the vault a jump; the press bursts are this session's.
