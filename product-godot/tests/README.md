# tests

Playwright, driving the exported Godot build the same way the old suite drove the
browser build: real keystrokes, real frames, and the game's own state read back through
`window.__neo`.

```bash
npx playwright test          # needs build/web to exist
npx playwright test --headed # to watch it
```

The suite does **not** export the game. `build/web` is an artifact produced by the Godot
CLI, and a test run that quietly rebuilds it would stop being a test of the artifact that
ships. Export first, then test.

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . \
  --export-release "Web" build/web/index.html
```

## What changed from the Three.js suite

The old suite read the DOM: `#bagscreen .slot.filled`, `#bagscreen .detail h3`,
`#objective .text`. None of that exists in a canvas, and rebuilding it as pixels would
be slower and more brittle than testing the thing the DOM was standing in for.

So every assertion is on the bridge. `bag` is an array, `bagSelected` is an id,
`objective` is a string, `memoryLine` is an index. That is closer to the behaviour than
a class name ever was: the old bag test proved a class was present, this one proves the
locket is selected.

Two conversions worth naming:

| old assertion | new assertion |
| --- | --- |
| `#bagscreen .detail h3` has text | `bagSelected === 'locket'` |
| `#objective .text` reads "Remember" | `objective === 'remember'` |
| `#memory` is visible | `memoryOpen === true` |
| slot count is 12 | not asserted — the grid is not state, it is layout |

That last row is a deliberate loss. The slot count is a property of the screen, and the
screen is checked by eye in the backup demonstration, not by the suite.

## Helpers

`boot(page, label)` — enables **focus emulation** and waits for `window.__neoReady`.
Focus emulation is not optional: a backgrounded tab throttles Godot's loop to about two
physics ticks per ten seconds, and a test without it reads a frozen world.

`walkTo(page, z)` — holds W and polls until the player passes a z, with a cap.
`takeLocket(page)` — the wall, the vault, the locket. The setup most tests need.
`tap(page, key)` — a press long enough for a physics frame to see it.

## Coverage

Twenty-one tests across boot, the core loop, the gate, the bag, the vault, audio and the
event log. The old suite had thirty-six local tests; the difference is mostly tests that
existed to check a rendering path that no longer exists — window sizes, the bag fitting
in four viewports, CSS transitions — plus the smoke tests, which belong to the deploy
job and move with it.
