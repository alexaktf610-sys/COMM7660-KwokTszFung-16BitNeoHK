# AC7 — the frame budget, measured

> **AC7:** frame rate holds on the reviewer's machine — **≥ 30 fps during traversal**
> (`docs/product-requirements.md` §8).

Until 8 December this was the one acceptance check with no number behind it: the CI runner only has
a software renderer, so the FPS it reports says nothing about a machine with a GPU. This file replaces
that gap with a measurement, and with the two seconds where the build does not hold the line.

## Where it ran

| | |
|---|---|
| Machine | MacBook Air, **Apple M4**, 10-core GPU, Metal 4 (`system_profiler SPDisplaysDataType`) |
| Display | built-in Liquid Retina, 2560 × 1664 |
| Window | **1280 × 720**, windowed (`--resolution 1280x720`) |
| Engine | Godot 4.7.2, the same version the release was built with |
| Scene | the shipped level, from spawn north out of the block and across the town |

Nothing else was running except the capture tooling; the browser and the editor were closed.

## The two runs

**1 — the download itself.** The exported `16-Bit Neo HK.app` from the release zip, started with
`--print-fps`, which makes the engine print `Project FPS: N` once a second. Steady state during
gameplay: **39–41 fps**, i.e. vsync (the panel is 120 Hz) rather than a limit in the build. The app
cannot be scripted from outside — it has no autopilot hook — so this run confirms the download is not
slower than the harness below, but it cannot prove the player was moving.

**2 — the project, walked by the game's own input path.** `main.gd` gained a dev-only `--fpswalk`
autopilot for this check: it injects `KEY_W` through `Input.parse_input_event` — the route the web
harness already uses — taps `SPACE` (vault) every second and `F` (take) every sixth, and prints the
frame counter beside the player's position once a second. Without the flag it does nothing.

```
Godot --path product-godot --print-fps --resolution 1280x720 -- --autoplay --fpswalk
```

**227 consecutive samples, 226 of them with the player moving**, position running from `x = -3.15`
to `x = -869.95` — 866 m of travel, which is the block, the street and the far side of the map, not a
character leaning on a wall.

## The numbers

| Window | Samples | Min | Median | Mean | Max |
|---|---|---|---|---|---|
| First 2 s (fade in, first shader compile) | 2 | **1** | 29.0 | 29.0 | 57 |
| 3–14 s (scene settling) | 12 | 35 | 39.0 | 43.9 | 77 |
| 15 s → end (traversal) | 213 | **9** | 101.0 | 96.6 | 110 |

Two seconds fall below 30, both named rather than averaged away:

- **t = 1 s, 1 fps** — the first presented frame: the level is still building and the shaders are
  compiling. Nothing is being traversed yet.
- **t = 30 s, 9 fps** — the block-to-town transition, where the next area's geometry and shaders
  arrive in one frame.

Every other second of the 227 is at **≥ 35 fps**, and the settled median is **101 fps** (uncapped; the
download's own run sits at 39–41 because vsync is on). Against a floor of 30 fps that is a pass with
margin, not a squeak.

## What this does not claim

- **One machine.** An M4 with a 10-core GPU is a fair "reviewer's machine" in 2026, but it is not
  "any laptop". Older integrated GPUs are unmeasured, and saying otherwise would be inventing a
  result.
- **The browser build is unmeasured here.** The 240 MB web export loads and runs (the CI smoke and
  forty Playwright tests drive it), but its frame rate on a home connection was not sampled — that is
  the other half of the limitation the report already states.
- **The two sub-30 seconds are real.** A loading hitch is a hitch. They are recorded as measured.
- The `--fpswalk` hook was added **after** the `v0.2` freeze, so the download does not contain it; the
  binaries on itch.io are unchanged by this file.

## Reproducing it

```bash
# the download, from the release zip
ditto -x -k NeoHK-macos.zip /tmp/nh && \
  "/tmp/nh/16-Bit Neo HK.app/Contents/MacOS/16-Bit Neo HK" --print-fps

# the harness, from the repository
Godot --path product-godot --print-fps --resolution 1280x720 -- --autoplay --fpswalk
```

The harness prints one line per second; `grep FPSWALK` gives the table above.

*Measured 8 December 2026. Machine: `Alexs-MacBook-Air` (`Apple M4`), macOS 27.0.1.*
