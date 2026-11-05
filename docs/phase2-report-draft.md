# Phase 2 report — draft

**Target: 500–700 words.** Sections 1–4 are written from what exists and can be checked. Sections 5–6
are placeholders: they depend on the pilot, and inventing them now would be inventing the findings.

Status: `[written]` · `[needs the pilot]`

---

## 1. Context and brief — `[written]`

`[one paragraph: the game, the phase, what the brief asked for, and the scope decision]`

Draft: A post-apocalyptic scavenger game set in a reimagined Hong Kong, built as a browser prototype
for the Phase 2 brief. The brief asked for a functioning prototype rather than a plan: a playable
loop, two numbered releases, automated tests, executed CI, a deployed artifact with a smoke test, a
blocked defect, a restoration, a pilot of five to eight adults, and one revision driven by what that
pilot showed. The intended game is sixteen beats across four acts (`docs/vision.md`); the prototype
is three of them, costed at roughly twenty-four working days and deliberately not attempted inside a
fifteen-day window.

## 2. What was built — `[written]`

Draft: A Three.js alley, eight sprite headings, collision, a vault, a relic locket that opens a
twenty-three-second memory, an inventory that is the gate's authority, and a door that cannot open
until the memory has been dismissed. The critical path is twenty-nine seconds. That is a limitation
rather than a design choice worth defending, and naming it is more useful than hiding it.

## 3. Method — `[written]`

Draft: 36 automated tests driven through a `window.__neo` hook rather than the clock, so a
twenty-three-second memory runs in milliseconds and results do not vary by machine. Nine events
logged to `localStorage` and exported as JSON with `Ctrl+E`, timestamped in milliseconds since page
load so an event can be matched to a moment on a recording. Six remote participants, each self-
recording screen and voice, each on a frozen build.

## 4. Pipeline — `[written]`

Draft: Three CI jobs: build and test, deploy to Pages, then a smoke test **against the deployed URL** —
because a passing local suite does not prove the published artifact boots.

The blocked-defect run was the test of whether that pipeline stops a bad change rather than only
publishing good ones. A defect was introduced that a human cannot see: `openDoor()` was moved from
`closeMemory()` into the `E` key handler. Played by hand, the door still opened. Four automated tests
failed, each twice. With branch protection requiring the check, the merge was blocked by the
repository rather than by discipline, and `deploy` and `smoke` — downstream of `test` — never ran, so
the bad build never reached production. The fix was verified green before the gate reopened.

> The commit message said *"behaviour should be identical for anyone playing"*, and it was. Only
> something that dismisses the memory without pressing `E` could tell the difference. That is the
> argument for automated tests, and this run is the evidence for it.

`[task 22 — restoration — to be added once run]`

## 5. Findings — `[needs the pilot]`

`[Six sessions. What participants did, in their words. What repeated. One finding carried forward.]`

## 6. Revision and decision — `[needs the pilot]`

`[The one revision, why it was chosen from the findings, and the final decision: proceed, revise,
pivot or stop. Plus what remains unverified — frame budget on real hardware, and the scope that was
chosen rather than run out.]`

---

### Sources this report cites

| Claim | Evidence |
|---|---|
| blocked defect | [PR #1](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNeoHK/pull/1), `evidence/build-log.md` § *The blocked-defect run* |
| 36 tests | `product/tests/`, CI run on `a54afe0` |
| deployed smoke | `ci.yml` job `smoke`, running against the Pages URL |
| scope decision | `docs/vision.md` |
| events | `docs/event-dictionary.md` |
