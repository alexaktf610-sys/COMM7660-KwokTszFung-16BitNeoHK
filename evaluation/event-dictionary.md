# Event dictionary — pilot

What the prototype records, why each event exists, and which acceptance criterion it tests.

**Everything stays in the browser.** Events are held in memory and mirrored to `localStorage` under
`neo16.events`. Nothing is sent to a server, so the consent form's promise — screen, voice and notes
only — holds without amendment. The researcher exports the session by hand.

---

## Labelling a session

```
http://localhost:5173/?p=P3
https://alexaktf610-sys.github.io/COMM7660-KwokTszFung-16BitNeoHK/?p=P3
```

The `p` parameter becomes the session ID. Use the same number as the consent form and the recording
file, or you cannot join the three together. Without it, the session is labelled `UNLABELLED` — and
a session you cannot attribute is a session you cannot use.

**Start each participant in a fresh tab.** A refresh keeps the same session (so a mid-session reload
does not lose data), but a new `p` value starts clean.

## Exporting

**`Ctrl + E`** (or `Cmd + E`) downloads `neo16-events-P3.json`. Do this **at the end of every
session**, before you close the tab, and before the next participant starts.

Time is **milliseconds since page load**, not wall clock — that is the offset you need when matching
an event to a moment in the screen recording.

---

## The events

| Event | Fires when | Fields | The question it answers |
|---|---|---|---|
| `session_start` | page loads | `sessionId` | Was this session labelled? |
| `jump` | SPACE pressed away from the beam | `x`, `z` | Did they try to jump where jumping does nothing for the route? |
| `vault_attempt` | SPACE pressed at the beam | `ok`, `z` | Did they find the vault, and did it work when they tried? |
| `relic_taken` | locket enters the bag | `x`, `z` | Did the automatic pickup surprise them — and where were they standing? |
| `memory_open` | overlay appears | — | Did the memory open at all? |
| `memory_line` | each line revealed | `line` (1–8) | Did they read it, or click past it? |
| `memory_closed` | overlay dismissed | `at`, `revealed` | How long did they spend, and how far did they get? |
| `door_tried_shut` | reaches the shut door | `x`, `z` | **Did they reach a dead end?** |
| `door_opened` | memory dismissed with the locket held | `bag` | Did the gate open when it should? |
| `ended` | walks past the door | `at`, `bag` | Did they finish the loop? |
| `restart` | R pressed | `at` | Did they replay it, and when? |
| `export` | Ctrl+E | — | Did the researcher actually export? |

## What each event is evidence for

| Acceptance criterion | Events that prove it |
|---|---|
| AC1 — a traversable alley | `relic_taken` (they got there), `ended` |
| AC2 — a vaultable barrier | `vault_attempt` with `ok: true` |
| AC3 — a findable relic | `relic_taken` |
| AC4 — a memory overlay | `memory_open`, `memory_line`, `memory_closed` |
| AC5 — progression gated on the memory | `door_opened` only after `memory_closed` |
| AC6 — no soft-lock | `door_tried_shut` **absent** in a clean run; see below |
| AC7 — input | `vault_attempt`, `restart` |

## The one reading that matters

**`door_tried_shut` is the soft-lock signal.** It fires when a participant reaches the door without
the locket. In normal play the 4.5-unit pickup radius makes that impossible — the bag takes the
locket on the way past. So if it appears in a real session, something is wrong with the level, not
with the participant.

It is logged **once per run** so a participant who stands there pressing forward for a minute does
not fill the file, and it resets on `restart`.

Expected clean session:

```
session_start → relic_taken → memory_open → memory_line ×8 → memory_closed → door_opened → ended
```

Any deviation in that sequence is the finding.

---

## Reading a session

```bash
jq -r '.events[] | "\(.t)\t\(.name)"' neo16-events-P3.json
```

| What you see | What it means |
|---|---|
| `relic_taken` at a low `t` | they walked straight up the alley — the glow worked |
| `memory_closed` with `revealed` < 8 | they clicked past the text — the pacing is wrong or they were bored |
| `memory_closed` with `at` < 5 | they dismissed it almost immediately — that is a finding, not a failure |
| `memory_closed` with `at` > 40 | they left it running and walked away |
| `door_tried_shut` present | **the dead end is reachable — fix the level** |
| no `ended` | they stopped before the end; ask why in the debrief |
| `restart` at a low `t` | they found R — or pressed it by accident |
| no `export` | you lost the session; the recording is all you have |

---

## Limits, stated plainly

- **No cursor or gaze data.** The log says what happened, never what they looked at.
- **No per-frame movement.** A movement trace would be ten thousand rows and would still not say
  whether they were lost.
- **The log does not replace the recording.** It timestamps the recording. The "why" is in what they
  said, and the log only tells you where to look.
- **A refresh keeps the session; a new `p` starts clean.** Deliberate: a crash mid-session should not
  cost you the data, but two participants must never share a file.
