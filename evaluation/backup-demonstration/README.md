# Backup demonstration

What the prototype looked like, if the live URL ever stops answering.

The Phase 2 access block asks for *"the working prototype address or run instructions **and backup
demonstration**."* The deployed build is the first of those; this is the second.

## Identity

| | |
|---|---|
| Build | `v0.1` — commit `4f3463c` |
| Bundle | `index-B5c_Frfm.js` (sha256 `4f2aa229…`) |
| Captured from | the **live deployment**, not a local build |
| Captured | 5 November 2026 |
| Viewport | 1280 × 720, device pixel ratio 1, Chromium |

Captured from production deliberately: a screenshot of a local dev server proves the code compiles,
not that the deployment serves it.

## The six frames

| Frame | What it shows |
|---|---|
| `01-spawn-the-alley.png` | Cold start. The objective reads *Search the block*; the control hint is bottom-right |
| `02-the-broken-wall.png` | The waist-high wall across the alley, `SPACE` to vault it |
| `03-the-locket.png` | The cabinet, the locket, and the *F — take it* prompt |
| `04-the-memory.png` | The memory overlay: title, photograph, engraving, and lines revealing on the clock |
| `05-the-door-opens.png` | The steel leaf swung open, objective changed to *Leave* |
| `06-the-end.png` | *"You step out into the light. · end of the prototype"* |

Six frames, first input to last output. Nothing is staged: each was taken by driving the real build
through `window.__neo` and capturing the frame that resulted.

## What this is not

**Screenshots show appearance, not behaviour.** The evidence that the loop works is the Playwright
suite — 39 tests, run in CI on every push, including three against the deployed URL. If you are
checking whether the game *functions*, read `product/tests/` and the green CI run. If you are checking
whether it was ever *there*, read these.

A backup demonstration that is mistaken for test evidence is worse than none, which is why the
distinction is written down rather than implied.
