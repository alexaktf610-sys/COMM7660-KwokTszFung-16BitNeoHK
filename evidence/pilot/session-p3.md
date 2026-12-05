# Session P3 — 5 December 2026

**Build:** `v0.1` (frozen, `4f3463c`) · **Label:** `?p=P3` · **Recording:** 81 s, screen recording 2026-12-05 11:46
**Export:** `neo16-events-P3 .json`, 115 events, exported 2026-12-05T03:46:15Z, Chrome / Windows, viewport 1707 × 932 @1.5×

> Write-up only. The export and the recording stay outside this repository — see
> [`README.md`](README.md). Pseudonymous participant id only; no name appears in this file.

## What the export says, counted

| | |
|---|---|
| `session_start` events | **9** — eight runs after reloads |
| Runs that reached `ended` | **7 of 8**; run 4 holds a `memory_open` with no close |
| Recorded run | run 8: **15 events, ended 41.8 s** (game clock `at: 41.5`) |
| Vault presses, whole export | **23 — 10 accepted, 13 missed** |
| Vault presses, recorded run | **1, accepted first time** at z −13.24 |
| Relic | 10.9 s, at x 2.36 / z −22.76; `memory_open` the same millisecond |
| Memory card, recorded run | **8 of 8 lines**, 2.8 s apart, open **26.1 s** |
| Memory card, earlier runs | two dismissed it with **0 lines revealed** (1.4 s and 1.8 s) |
| `door_opened` | the same instant the card closed |
| `ended` | 41.8 s |
| `door_tried_shut` | **4**, all at z ≈ −30.5: three in earlier runs, **none in the recorded one** |
| `restart` | 1, at 9.1 s of an earlier run |
| Audio | **digitally silent** (−91 dBFS): there is no speech to transcribe |
| `export` event | logged at 130.8 s, **before the last two runs** — the file contains events written after the key was pressed |

## What happened

| Time | What they did |
|---|---|
| 0:00–0:07 | nothing for the first 7.7 s |
| 0:07.7 | **one press, accepted first time** at z −13.24 |
| 0:10.9 | relic taken at z −22.76; the card opens in the same instant |
| 0:13.7–0:33.3 | eight lines at 2.8 s intervals, no input between them |
| 0:33.3–0:37.0 | 3.7 s of nothing after the last line |
| 0:37.0 | card closed (26.1 s), `door_opened` in the same frame |
| 0:41.8 | past the door; run over |

## Where I would have prompted

| Time | What I would have said | What it tells me |
|---|---|---|
| 0:33 | "The card has finished — press to close it." | A finished memory shows no way out; 3.7 s of nothing. |
| — | *(written, not spoken)* "I can't open the memory card again." | The bag has no route back to a dismissed card. |

## The one thing

**A dismissed memory cannot be reopened.** She read all eight lines once; in two later runs she
dismissed the card with nothing revealed (1.4 s, 1.8 s) and there was no way back to it — the bag
holds the locket, not the card. Put the card in the bag so a player can re-read what the level
expects them to have understood.

## Limits of this session

- **Silent by design.** The participant was unwell; the audio track is digitally silent and their
  comments came as written text. Nothing in the "what they did" column is inferred from speech.
- **Eight runs, seven completed.** Runs 1–7 are practice; the recording covers only the last one.
  Any claim about discovery here describes a player who already knew the route.
- **The recording is 81 s and starts on the tail of the previous play**; video = log + 35.9 s.
- **The export was triggered before the final two runs**, so the file contains play that happened
  after the researcher's Ctrl+E. "Recorded run" here follows the video, not the export.
- Windows / Chrome at 1707 × 932 — a different machine and font stack from the Mac sessions, so
  text clipping findings from this session do not transfer directly.
