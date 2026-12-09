# Phase 2 report — 16-Bit Neo HK

**Kwok Tsz Fung · 25496743 · COMM7660 · Phase 2 · 12 December 2026**
**`v0.1`:** [the pilot build](https://alexaktf610-sys.github.io/v01/) · **`v0.2`:** [the release](https://alexaktf610-sys.itch.io/neo-hk-stories2100) (macOS, Windows) · **Source:** [repository](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK)

## 1. Product and delivery

The deliverable was fixed by the brief — a bounded prototype, two numbered releases, saved tests,
executed CI/CD, a small pilot and one evidence-driven revision (Feng, 2026). Phase 1 chose, from 100
Steam titles, a post-apocalyptic scavenger game set in a reimagined Hong Kong (Kwok, 2026a). It was
built twice. `v0.1` is the Three.js loop five participants played: walk the alley, vault
a broken beam, take a locket, sit through the memory it carries, walk out the door it unlocks. On 7
November the instructor required a game engine and Godot 4.7.2 was confirmed acceptable — a forced
change, recorded rather than hidden: same level, pacing, eight lines and event vocabulary, a different
engine underneath. `v0.2` is that port plus a rooftop cold open, a bulkhead stair, the gate, a
passage, a town with two shopkeepers and a woodland highway — 8,128 lines of GDScript in `main.gd`
and 40 automated tests in 12 files.

**Releases.** [`v0.1`](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK/releases/tag/v0.1),
tag `4f3463c`, 4 November — the build the pilot played.
[`v0.2`](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK/releases/tag/v0.2),
tag `b47e561`, 8 December — macOS `.dmg` and `.zip`, Windows `.zip`, exported from a clean worktree at
the tag, hashes recorded in `evidence/v0.2-artifacts.md`.

**Executed CI/CD checks.** `godot.yml` imports behind a gate (assets present, no script that failed to
compile), exports, smokes the artifact from a directory it was not exported into, and runs the suite
on a self-hosted Mac — green on
[run #79](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK/actions/runs/47885253750),
which also published both builds to Pages and smoke-tested both URLs at deploy time. That publish
step is gated off now that this repository's Pages site has stopped serving (Entry 020); the two
review environments are the itch release and [`/v01/`](https://alexaktf610-sys.github.io/v01/).
The blocked-defect run moved `openDoor()` from `closeMemory()` into the `E` handler: it played
identically by hand, failed four tests, and branch protection stopped the merge at
[PR #1](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK/pull/1) before `deploy` ran.
Restoration pointed production at `v0.1` for eight minutes and back, verified against the live URL.

**Rights.** Every third-party asset is recorded in `LICENSES.md` with the licence its page states:
four are CC0, seven carry a free-use licence, one was bought, and **five state none at all** — listed
there unresolved rather than assumed free, because they ship inside the build. One of the seven makes
credit a condition rather than a courtesy (pixelando_art, n.d.).

## 2. User evidence, revision and final decision

Five consenting adults played `v0.1` alone, self-recording screen and voice, each session labelled
`?p=P1`–`P5`; nine event types go to `localStorage` and export with `Ctrl+E`. **125 vault presses, 80
of them missed**: the window is invisible, and a miss said nothing. The memory card gave no exit and
no way back — P1 sat 74 seconds inside a finished card, P3 dismissed it twice with nothing revealed and
could not reopen it — and P2 and P4 independently reported the same clipped letter, H reading as N.

The revision is the vault's answer: a press that cannot vault names the distance and is logged as an
attempt, verified by `tests/miss-cue.spec.js`, which failed on the build before the change and passes
after it. Four defect fixes ride with it, each recorded beside the participant who found it.

**Decision: continue, revised once.** The revision addresses what the sessions showed and holds in
test; nothing argues for pivoting or stopping. **Not verified:** whether the fixes work on players —
there was no second round — frame rate outside one M4, the 195–226 MB desktop downloads on a home
connection. **Resources:** the sixteen-beat arc was costed at roughly 24 working days and
deliberately not attempted here; what shipped is the four beats that carry the story. **Reconsider**
if fewer than three of five participants reach the gate without a miss cue, if median frame rate on
older hardware falls below 30 fps, or if the download is not retrieved. Agents wrote the port, the
tests and the pipeline under written specifications; I ran all five sessions myself, approved every
artifact and verified the release — the full record is [the validation
statement](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK/blob/main/docs/agentic-workflow-and-validation-statement.md).

---

### Sources this report cites

| Claim | Evidence |
|---|---|
| pilot findings, counts per session | `evidence/pilot/session-p1.md` … `p5.md`, `docs/phase2-pilot-findings.md` |
| the revision | `docs/phase2-pilot-findings.md` § *What v0.2 changed*, `product-godot/tests/miss-cue.spec.js` |
| blocked defect | [PR #1](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK/pull/1), `evidence/build-log.md` § *The blocked-defect run* |
| restoration | `evidence/build-log.md` § *The restoration test*, Pages deployment record |
| executed CI/CD | `godot.yml`, [run #79](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK/actions/runs/47885253750) |
| 40 tests | `product-godot/tests/`, `godot.yml` run on the tagged commit |
| releases | tags `v0.1` and `v0.2`, `evidence/v0.2-artifacts.md` |
| frame rate | `evidence/ac7-frame-budget.md` |
| `v0.1` deployment | `gh-pages` built from tag `4f3463c`; Pages host failure in `docs/decision-log.md` Entry 020 |
| resources, scope | `docs/vision.md`, `docs/phase2-execution-plan.md` |
| agent contributions, verification | `docs/agentic-workflow-and-validation-statement.md` Part II |
| events | `evaluation/event-dictionary.md` |

## References

Feng, C. (2026). *COMM7660 individual project: From media evidence to a working media product
prototype* [Assignment brief]. Hong Kong Baptist University.

Kwok, T. F. (2026a). *COMM7660 Phase 1 report: Concept A vs. Concept B media analytics* [Report].
GitHub. https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK/blob/main/docs/phase1-report.md

Kwok, T. F. (2026b). *Asset licences* [Rights record]. GitHub.
https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK/blob/main/LICENSES.md

pixelando_art. (n.d.). *City background* [Digital asset pack]. itch.io.
https://pixelando-art.itch.io/city-background
