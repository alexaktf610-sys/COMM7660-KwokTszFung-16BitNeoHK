# Usage results — the two measures fixed before the sessions

Both measures were set in [`docs/phase2-pilot-protocol.md`](../docs/phase2-pilot-protocol.md) §8
before any session ran, and the threshold has not moved since. Computed from the exported event logs,
not from impressions.

## Primary — completion

> sessions reaching `ended` ÷ recorded sessions · **threshold ≥ 60 %** (with six sessions, 4 of 6)

| | Result |
|---|---|
| Recorded sessions | **5** |
| Reached `ended` | **5** |
| Completion | **100 %** |
| Threshold | ≥ 60 % — **met** |

**The caveat that belongs next to that number:** three of the five were not first contact. P1 had
completed the level twice before the recorded run, P3 eight runs, P5 replayed after the end card. Of
the two first-contact runs, both completed (P2, P4). Five for five is a statement about a level five
people could finish; it is not a claim about five strangers.

## Guardrail — unwanted effects

> sessions stuck > 3 minutes without progress, crashed, or soft-locked · **threshold ≤ 1 in 10**
> (with six sessions, 0)

| Session | Crash | Soft-lock | Stuck > 3 min |
|---|---|---|---|
| P1 | no | no (`door_tried_shut` absent) | no — the longest silence inside the run is 74 s |
| P2 | no | no | **unverifiable** — the first 32 minutes have no video |
| P3 | no | no | no |
| P4 | no | no | no |
| P5 | no | no | no |

**0 incidents in 5 sessions, with one session partially unverifiable. Met.**

The two near-misses are worth naming because they were close: P1 sat 74 seconds inside a finished
memory card with no indication that it could be closed, and P2 pressed the vault six more times after
the door opened. Neither crossed the three-minute line; both are the defects `v0.2` fixes.

## What these numbers do not say

- **Not a time-on-task measure.** The page clock in P2's export says 2091.5 s while the event's own
  `at` field says 216.7 s; the two do not reconcile because two `session_start` events reset the run
  clock. Durations are quoted per session in [`pilot-summary.md`](pilot-summary.md) and are not pooled.
- **Not a rating.** Nobody was asked to score the game on a five-point scale, because a score from
  five people who have played for ten minutes measures politeness more than product.
- **N = 5, not 6.** The protocol planned six; one recruited participant did not sit a session. The
  threshold reading was "4 of 6" and is applied unchanged to 5 sessions, which makes it stricter, not
  looser.
