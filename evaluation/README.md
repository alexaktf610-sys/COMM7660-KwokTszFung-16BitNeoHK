# evaluation/

What the pilot produced and what was changed because of it. This is the folder the brief asks for
under *Table 8 → `evaluation/` and `records/`*, and it holds the evidence a marker needs to judge the
revision without reading six recordings.

## Here now

| File | What it is |
|---|---|
| [`event-dictionary.md`](event-dictionary.md) | The nine events the build records, what each is evidence for, and how a session is labelled and exported |

## Arriving after 9–13 November

| File | What it will hold |
|---|---|
| `pilot-summary.md` | One row per participant — completion, time to the locket, whether they read the memory, where they got stuck — with no identifying detail |
| `usage-results.md` | The primary measure and the guardrail from the protocol, computed from the exported logs rather than from impressions |
| `revision.md` | What changed in `v0.2`, which finding drove it, and the acceptance check that proves it was made |
| `limitations.md` | What six remote sessions cannot establish — proxy audience, uncontrolled before/after, novelty, N = 6 |

## What never goes in here

**The repository is public.** So:

- no names, no signatures, no consent forms
- no recordings, no screenshots of participants
- no event exports as downloaded — the JSON carries a session label and timestamps, but it is filed
  per session on the Desktop and summarised here
- no contact details, no demographic information

Participants are `P1`–`P6` and nothing else. Consent forms, recordings and raw exports stay off
GitHub by design; the brief allows privacy-protected records, and this is the protected remainder.

## Why the event dictionary is here and not in `docs/`

It was in `docs/` until 5 November. The brief files the event dictionary under
`evaluation/`, next to the results it explains — a dictionary separated from its data is a document
nobody opens. It was moved rather than copied, because two copies drift.
