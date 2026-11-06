# Phase 2 report — draft

**Target: 500–700 words.** Sections 1–4 are written and can be checked. Sections 5–6 are empty on
purpose: they depend on the pilot, and drafting them now would mean inventing the findings.

---

## 1. Context and brief — `[written]`

A post-apocalyptic scavenger game set in a reimagined Hong Kong, built as a browser prototype. The
brief asked for a functioning product rather than a plan: a playable loop, two numbered releases,
tests, executed CI, a deployed artifact with a smoke test, a blocked defect, a restoration, a pilot,
and one revision driven by what it showed. The intended game is sixteen beats across four acts; the
prototype is three, costed at roughly twenty-four working days and deliberately not attempted inside
a fifteen-day window.

## 2. What was built — `[written]`

A Three.js alley, eight sprite headings, collision, a vault, and a relic locket that opens a
twenty-two-second memory. The inventory is the gate's authority: no locket, no way through. Read in
full the run takes twenty-nine seconds; dismissed at the first line, about seven. Either way the game
is short — a limitation rather than a design choice worth defending, and naming it is more useful
than hiding it.

## 3. Method — `[written]`

Thirty-nine automated tests driven through a `window.__neo` hook rather than the clock, so a
twenty-three-second memory runs in milliseconds and results do not vary by machine. Nine events
logged to `localStorage` and exported with `Ctrl+E`, timestamped in milliseconds since page load so
an event can be matched to a moment on a recording. Six remote participants, each self-recording
screen and voice on a frozen build.

## 4. Pipeline — `[written]`

Three CI jobs: build and test, deploy to Pages, then a smoke test **against the deployed URL** —
because a passing local suite does not prove the published artifact boots.

The blocked-defect run tested whether that pipeline stops a bad change rather than only publishing
good ones. `openDoor()` was moved from `closeMemory()` into the `E` key handler. Played by hand, the
door still opened. Four tests failed, each twice. With branch protection requiring the check, the
merge was blocked by the repository rather than by discipline, and `deploy` and `smoke` — downstream
of `test` — never ran.

> The commit message said *"behaviour should be identical for anyone playing"*, and it was. Only
> something that dismisses the memory without pressing `E` could tell the difference.

Restoration was tested by re-running the `v0.1` workflow: production pointed at `4f3463c` for eight
minutes, the restored build was smoke-tested against the live URL, and it returned to `main`. The two
commits build **identical bytes**, so the site looked the same throughout — which is what a rollback
of a non-functional change is, and why the evidence is the deployment record rather than the pixels.

## 5. Findings — `[needs the pilot]`

`[Six sessions. What participants did, in their words. What repeated. One finding carried forward.]`

## 6. Revision and decision — `[needs the pilot]`

`[The one revision, why it came from the findings, and the decision: proceed, revise, pivot or stop.
Plus what remains unverified — frame budget on real hardware, and scope chosen rather than run out.]`

---

### Sources this report cites

| Claim | Evidence |
|---|---|
| blocked defect | [PR #1](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNeoHK/pull/1), `evidence/build-log.md` § *The blocked-defect run* |
| restoration | `evidence/build-log.md` § *The restoration test*, Pages deployment record |
| 39 tests | `product/tests/`, CI run on `main` |
| scope decision | `docs/vision.md` |
| events | `evaluation/event-dictionary.md` |
