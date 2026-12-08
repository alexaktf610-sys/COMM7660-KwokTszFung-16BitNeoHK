# Phase 2 Pilot Protocol

**Product:** 16-Bit Neo HK · **Phase:** 2 · **Pilot window:** 9–13 November 2026
**Owner:** Kwok Tsz Fung (25496743) · **Status:** measures fixed before any session

> **Amended 4 November 2026.** The original protocol was written for facilitated, in-person
> sessions. Participants could not attend in person, so the method became **remote and
> self-recorded**: no researcher present, no prompting, no read-aloud brief. The measures in §8 are
> unchanged — they were fixed before the change and are not renegotiable. What changed is *who runs
> the session* and *how the record is made*; §11 lists the differences.

This document is the pilot design. It is written before the sessions so that the measures cannot be
chosen after seeing the results.

---

## 1 · What the pilot is for

Phase 1 established that post-apocalyptic-set titles carry more review activity than cyberpunk-set
ones. It says nothing about whether the loop works — PRD §6 states this explicitly:

> "That a low-pressure relic-discovery loop produces continued exploration — that a player who finds
> one relic chooses to look for the next."

That is the assumption this pilot tests. It is not a test of whether people like the idea.

---

## 2 · Participants

| | |
|---|---|
| **Number** | 6 sessions targeted — 5 is the floor, 8 the ceiling |
| **Who** | Consenting adults, 18+ |
| **Preference** | People who play narrative, exploration or puzzle games |
| **Disclosure** | If participants are adult peers rather than the intended audience, that is stated as a limitation in the report — they are proxies, not a market sample |
| **Excluded** | Minors (not recruited without prior institutional authorisation); anyone who has seen the build before |
| **Length** | 30 minutes of their time, including reading the briefing and answering the sheet |

Participants run the build **at home, alone, on their own machine**, at a time that suits them.
No researcher is present.

## 3 · What participants are sent

Three files and one link:

| | |
|---|---|
| Consent form | `COMM7660 Pilot Consent Form (remote) 25496743` — signed, photographed or scanned, returned |
| Briefing | `COMM7660 Pilot Briefing` — one page, read once before starting |
| Session sheet | `COMM7660 Pilot Observation Sheet` — filled in afterwards |
| Link | `…github.io/COMM7660-KwokTszFung-16BitNEoHK/?p=P1` … `P5` |

The participant number on the link, the consent form and the sheet must match, or the recording
cannot be joined to its event log.

**Where that build is now.** The `…/COMM7660-KwokTszFung-16BitNEoHK/` path answered 404 from
8 December onward — this repository's Pages site, not the query string (decision log Entry 020).
The same tagged build, `v0.1` at `4f3463c`, is served at
<https://alexaktf610-sys.github.io/v01/>, where `?p=P1` … `P5` still label the session exactly as
above. The addresses in this table are left as participants received them: they are a record of what
was sent, and rewriting them would describe a session that never happened.

## 4 · The brief

The briefing page replaces the spoken brief. It is the **same words for every participant**, which is
the property the read-aloud version had and a written message would otherwise lose.

It asks for three things:

1. **Talk out loud while playing** — what they are looking at, trying, expecting
2. **Walk the whole alley and say what they make of the place** — the observations matter more than
   finishing
3. **Do not look anything up and do not ask me** — no help, so what happens is theirs

It states the length honestly: somewhere between ten seconds and half a minute depending on how much
of the memory they read. A participant told to expect ten minutes who finishes in one concludes they
did something wrong.

## 5 · What replaces the facilitator

There is no facilitator, so there is no prompting, no stepping in, and no rescue. Three consequences,
all of which are recorded rather than worked around:

- **Nobody answers "what do I do?"** The session ends in a dead end and that dead end is the finding.
- **Assistance is impossible, so `assisted` is always false.** The observation sheet's prompt log is
  replaced by *"Where I would have prompted"* — filled in afterwards from the recording. Every moment
  I want to interrupt is a moment the interface failed to explain itself, and because nobody
  interrupted, the participant's actual behaviour stays visible.
- **The researcher's judgement happens after the session, not during it.** Watching five recordings
  later is weaker than watching live and stronger than relying on the participant's memory.

## 6 · Observation sheet — one row per session

| Field | Type | Notes |
|---|---|---|
| participant | P1–P5 | no names |
| date | YYYY-MM-DD | |
| recording | HH:MM–HH:MM | clock time, not duration |
| release | v0.1 / v0.2 | which build they played |
| plays_games | y / n / volunteered | for proxy disclosure only |
| t_relic_taken | offset in recording | from the event log, `relic_taken` |
| t_memory_closed | offset + lines | `memory_closed` and how many of 8 were revealed |
| door_tried_shut | yes / no | `door_tried_shut` — **should be no**; yes is a level defect |
| stuck_episodes_gt_3min | integer | from the recording |
| crash_or_softlock | true / false | |
| recovered_unaided | true / false / n/a | |
| route_taken | short text | straight / explored / backtracked |
| first_unprompted_comment | verbatim | |
| notes | free text | anything anomalous |

The event log is exported by the participant with `Ctrl+E` and sent back as JSON. If it holds more
than one `session_start`, only the events after the last one belong to the recorded run — a refresh
keeps the abandoned fragment.

**Target: 6 sessions on `v0.1`.** Two or three sessions on `v0.2` after the revision, to check the
change did what it was supposed to.

## 7 · Questions after play — fixed wording

Answered in writing on the session sheet:

1. **"What were you trying to do, in your own words?"** — tests whether the goal was legible (AC2)
2. **"Was anything confusing?"** — finds the drop-off point
3. **"What did you think of the locket?"** — tests whether the memory landed
4. **"If you could change one thing, what would it be?"**
5. **"Did it feel smooth, or did it stutter?"** — the only route to AC7 on real hardware
6. **"What was that about?"** — whether the story read at all

Not asked: *"Did you enjoy it?"*, *"Was it fun?"*, *"Would you play a full version?"* — an opinion
about an unfinished two-minute build is not evidence.

## 8 · What counts as a pass

Measures fixed here, before the sessions, and matching PRD §7. **Unchanged by the move to remote.**

| Measure | Definition | Threshold |
|---|---|---|
| **Primary — completion** | sessions reaching the end ÷ sessions started, on one release | ≥ 60 % (planned for 6 sessions: 4 of 6; realised at 5: 3 of 5) |
| **Guardrail — unwanted effects** | sessions stuck > 3 min without progress, crashed, or soft-locked | ≤ 1 in 10 (planned for 6 sessions: 0; realised at 5: 0) |

**Rate limit:** if the completion rate falls short, the assumption in PRD §6 fails and the revision
must address it — either the loop, or the legibility of the goal. A shortfall is not grounds for
lowering the threshold after the fact.

## 9 · Privacy and retention

- Session records contain no personal data — participant codes only, no names
- Recordings belong to the participant; they are sent for this purpose and deleted once the session is
  written up and confirmed
- Nothing recording- or consent-related is committed to the public repository. The repository holds
  findings with no identifying detail; the recordings never enter it
- Participants may withdraw within 14 days of sending; the record is deleted and the count in the
  report is corrected
- The event JSON contains no personal data: a session label, timestamps, and nine event names

## 10 · Known limitations — to be stated in the report

**Proxy audience.** Adult peers are not the intended audience; this is a convenience sample of five,
not a market.

**Remote and self-recorded.** The original design had a facilitator present. Remote sessions remove
facilitator effects but add others: no one checks that the recording captured audio, no one can
clarify a task, and participants may play in conditions the design never anticipated.

**One release per participant.** `v0.1` and `v0.2` sessions are different people, so the before/after
comparison is uncontrolled — it supports a decision, not a causal claim.

**Novelty.** A first-time player of a new build behaves differently from a returning player.

**N = 5.** Six were recruited and five sat a recorded session, so the threshold set here — 60 %,
which for six sessions read "4 of 6" — is realised at "3 of 5". The measure is applied **unchanged**:
a sample that shrank is not grounds for moving the bar, and the one who did not sit is a fact about
recruitment, not about the product. The interval around five sessions is wider than around six, and
no claim about population demand follows from either.

## 11 · What the amendment changed

| Original (facilitated, in person) | Now (remote, self-recorded) |
|---|---|
| Researcher reads the brief aloud | Briefing page, identical for every participant |
| Researcher watches and times events | Participant records screen and voice; timings come from the event log |
| Prompts are logged as deviations | No prompts possible; *"Where I would have prompted"* filled in afterwards |
| `assisted` is a real field | Always false — recorded as such, not as a missing value |
| Three questions asked verbally | Six questions answered in writing on the sheet |
| No recording of voice or screen | Screen and voice recorded by the participant, for this purpose only |
| Session lengths set by the researcher | Participant chooses the time |
