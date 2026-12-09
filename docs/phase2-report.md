# Phase 2 report — 16-Bit Neo HK

**Kwok Tsz Fung · 25496743 · COMM7660**

**`v0.1`:** [the pilot build](https://alexaktf610-sys.github.io/v01/) · **`v0.2`:** [the release](https://alexaktf610-sys.itch.io/neo-hk-stories2100) (macOS, Windows) · **Source:** [repository](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK) · 12 December 2026

## 1. Product and delivery

The delivered game is a bounded prototype released on itch.io, downloadable for Windows and macOS, titled *NEO-HK Stories: 2100*.

### Synopsis

In a post-apocalyptic Hong Kong in C.E. 2100, the protagonist Alexandra scavenges to survive. Exploring an abandoned building, she finds something that could explain her long-lost memory, and the bloodline behind it.

### What was implemented, and what changed

In Phase 1 I chose a post-apocalyptic scavenger game set in a reimagined Hong Kong (Concept B) over the cyberpunk one (Concept A), because the analysis favoured it (Kwok, 2026a). The game was built twice. v0.1 is the Three.js loop five participants played: walk the alley, vault a broken beam, take a locket, sit through the memory it carries, walk out the door it unlocks. I rebuilt it in Godot after consultation (Feng, 2026), keeping the same level, pacing, narrative and walkthrough, then kept developing: four more scenes — the rooftop, the passage, the town, the woodland — plus character stats, inventory, merchandise, a title menu and an opening film. v0.2 was committed on 8 December to finish the module as required.

### Releases

v0.1 is tag `4f3463c`, 4 November — the build participants tested. v0.2 is tag `b47e561`, 8 December: macOS `.dmg` and `.zip`, Windows `.zip`, all three exported from a clean worktree at the tag, with hashes recorded in `evidence/v0.2-artifacts.md`. Third-party art is credited and licensed in `LICENSES.md` (Kwok, 2026b; pixelando_art, n.d.).

### Executed CI/CD checks

I had the Hermes agent run `godot.yml` on every change that could alter the build: it imports behind a gate (assets present, no script that failed to compile), exports, then smokes the artifact from a directory it was not exported into. It ran on GitHub's hosted runners first, then on a self-hosted Mac once the free minutes ran out. Run #79 was green and published both builds to Pages, smoke-testing both URLs; that publishing job is now switched off, because the site answers "Page not found" to every visitor since 8 December (Entry 020). Both builds stay open — v0.2 on the itch release, the pilot at `/v01/`.

A blocked-defect run showed the gate works: moving `openDoor()` out of the `E` handler played identically by hand and failed four tests, and branch protection stopped the merge at [PR #1](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK/pull/1) before deploy ran. Restoration then moved production from `7d6d4e8` back to `4f3463c` and forward again in nine minutes, proved by the deployment record rather than by the page, because the two bundles are byte-identical.

## 2. User evidence, revision and final decision

I recruited five consenting adults to play v0.1 privately, each session labelled `?p=P1`–`P5`, each returning a screencast and a `.json` event log. Their materials were reviewed into observation sheets. The logs recorded 125 vault presses, 80 of them missed. All five reached the end, two of them on first contact. Everyone commented concretely on asset textures, environment, controls, objectives and the key-item lines.

Revisions followed the sheets. The main one is the vault: a press that cannot reach the beam now names the distance and is logged as an attempt, verified by `tests/miss-cue.spec.js`, which failed on the build before the change and passes after it. Four defect fixes ride with it, each recorded beside the participant who found it.

### Decision

Continue: the revision addresses what the sessions showed and holds in test, and nothing argues for pivoting or stopping. Not verified is whether the fixes work on players — there was no second round — nor the frame rate outside this machine, nor the 195–226 MB download on another person's connection.

### Resources

The sixteen-beat arc would cost roughly 24 working days; I deliberately did not build it before v0.2, and shipped the four beats that carry the story. Reconsider if a later round shows fewer than three of five players reaching the end without the miss cue, if the build falls below 30 fps on older hardware, or if players cannot complete the download. Agents wrote the port, the tests and the pipeline under written specifications, while I approved every artifact, tested the v0.2 build through itch.io and verified the release — [full record](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK/blob/main/docs/agentic-workflow-and-validation-statement.md).

### Sources this report cites

| Claim | Evidence |
|---|---|
| pilot findings, counts per session | `evidence/pilot/session-p1.md` … `p5.md`, `docs/phase2-pilot-findings.md` |
| completion, guardrail | `evaluation/usage-results.md`, `evaluation/event-dictionary.md` |
| the revision | `docs/phase2-pilot-findings.md` § *What v0.2 changed*, `product-godot/tests/miss-cue.spec.js` |
| blocked defect | [PR #1](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK/pull/1), `evidence/build-log.md` § *The blocked-defect run* |
| restoration | `evidence/build-log.md` § *The restoration test* |
| executed CI/CD | `.github/workflows/godot.yml`, [run #79](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK/actions/runs/47885253750) |
| 40 tests | `product-godot/tests/`, `godot.yml` on the tagged commit |
| releases | tags `v0.1` and `v0.2`, `evidence/v0.2-artifacts.md` |
| frame rate | `evidence/ac7-frame-budget.md` |
| `v0.1` deployment | [github.io/v01](https://alexaktf610-sys.github.io/v01/); Pages failure in `docs/decision-log.md` Entry 020 |
| resources, scope | `docs/vision.md`, `docs/phase2-execution-plan.md` |
| agent contributions, verification | `docs/agentic-workflow-and-validation-statement.md` Part II |

## References

Feng, C. (2026). *COMM7660 individual project: From media evidence to a working media product prototype* [Assignment brief]. Hong Kong Baptist University.

Kwok, T. F. (2026a). *COMM7660 Phase 1 report: Concept A vs. Concept B media analytics* [Report]. GitHub. https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK/blob/main/docs/phase1-report.md

Kwok, T. F. (2026b). *Asset licences* [Rights record]. GitHub. https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNEoHK/blob/main/LICENSES.md

pixelando_art. (n.d.). *City background* [Digital asset pack]. itch.io. https://pixelando-art.itch.io/city-background
