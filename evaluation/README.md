# evaluation/

What the pilot produced and what was changed because of it. This is the folder the brief asks for
under *Table 8 → `evaluation/` and `records/`*, and it holds the evidence a marker needs to judge the
revision without reading five recordings.

## Here now

| File | What it is |
|---|---|
| [`event-dictionary.md`](event-dictionary.md) | The nine events the build records, what each is evidence for, and how a session is labelled and exported |
| [`pilot-summary.md`](pilot-summary.md) | One row per participant — completion, time to the locket, whether they read the memory, where they got stuck — with no identifying detail |
| [`usage-results.md`](usage-results.md) | The primary measure (completion ≥ 60 %) and the guardrail (≤ 1 stuck, crashed or soft-locked session in 10), computed from the exported logs rather than from impressions |
| [`revision.md`](revision.md) | What changed in `v0.2`, which finding drove it, and the acceptance check that proves it was made |
| [`limitations.md`](limitations.md) | What five remote sessions cannot establish — proxy audience, uncontrolled before/after, novelty, N = 5 |

The longer synthesis — per-session counts, the five findings, and the finding-to-change table — is
[`docs/phase2-pilot-findings.md`](../docs/phase2-pilot-findings.md).

## What never goes in here

**The repository is public.** So:

- no names, no signatures, no consent forms
- no recordings, no screenshots of participants
- no event exports as downloaded — the JSON carries a session label and timestamps, but it is filed
  per session on the Desktop and summarised here
- no contact details, no demographic information

Participants are `P1`–`P5` and nothing else; a sixth was recruited and did not sit a recorded session. Consent forms, recordings and raw exports stay off
GitHub by design; the brief allows privacy-protected records, and this is the protected remainder.

## Why the event dictionary is here and not in `docs/`

It was in `docs/` until 5 November. The brief files the event dictionary under
`evaluation/`, next to the results it explains — a dictionary separated from its data is a document
nobody opens. It was moved rather than copied, because two copies drift.
