# Pilot materials

Source for the two forms the pilot runs on. Both render to a single A4 page from HTML, which is why
they are here as source rather than as binaries: the layout is reproducible and editable.

| File | Renders to |
|---|---|
| `consent-form.html` | `~/Desktop/COMM7660 Pilot Consent Form 25496743.pdf` |
| `observation-sheet.html` | `~/Desktop/COMM7660 Pilot Observation Sheet.pdf` |

Render with Chromium:

```bash
"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
  --headless --disable-gpu --no-pdf-header-footer \
  --print-to-pdf="out.pdf" "file://$PWD/evidence/pilot/consent-form.html"
```

**Nothing in this folder contains participant data.** Consent forms, recordings and event exports
stay outside the repository: the repo is public, and a participant's signature is not evidence the
marker needs.

The session write-ups — [`session-p1.md`](session-p1.md), [`session-p2.md`](session-p2.md),
[`session-p3.md`](session-p3.md), [`session-p4.md`](session-p4.md), [`session-p5.md`](session-p5.md)
— are the exception, and they are written to stay outside that rule: pseudonymous ids only, no names,
no raw event JSON, no recording links. Each carries its own limits section, because every one of the
five sessions is a weaker instrument than it looks: P1 had already finished the level twice before
the recorded run, P2's video misses the first 32 minutes, P3 ran with the audio deliberately off
(eight runs, comments in writing), P4 had a researcher in the room, and P5's 54 presses span a run
and its replay.

The event export schema is in [`evaluation/event-dictionary.md`](../../evaluation/event-dictionary.md).

## Compatibility sweep

The pilot build froze at `4f3463c` on 4 November. A defect found after participants started could not
have been fixed without invalidating the build they tested, so fourteen checks were run against the
**deployed** `v0.1` before the sessions: hostile `localStorage` (Safari private mode, full quota), a
missing `?p=` label, the memory overlay and bag panel at four viewports down to 900 × 500, a rejected
`play()` with no output device, and a refresh mid-session.

All passed except one, which is recorded here rather than fixed, because fixing it would have meant a
new build:

> **A refresh keeps the abandoned run's events.** The game resets to spawn and the run stays
> completable, but the log keeps what happened before the refresh. Two `session_start` events then sit
> in one file with no `ended` between them, and nothing marks which half belongs to the recording.
> Read only the events after the last `session_start`. The observation sheet carries the same
> instruction. A `page_reload` event is a `v0.2` change.

The checks live in [`product/tests/compat.spec.js`](../../product/tests/compat.spec.js) and run in CI
on every push, so `v0.2` cannot regress them. One of them — that a refresh produces a second
`session_start` — is a contract with the instruction above, not an endorsement of the behaviour: if
`v0.2` changes how a reload is logged, that test should fail so the instruction gets updated.
