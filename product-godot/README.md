# product-godot

The Phase 2 prototype, ported to **Godot 4.7.2** — the engine the instructor
specified on 7 November 2026.

```
product/        Three.js  — v0.1, the build the pilot tested (frozen at 4f3463c)
product-godot/  Godot     — the delivered build, from v0.2
```

## Why two builds

`v0.1` is frozen because six participants played it. The port is additive: it changes
nothing under `product/`, and **Pages keeps serving the Three.js build until `v0.2` is
tagged**. Switching the deployment earlier would hand a 38 MB wasm page to someone
mid-session.

## Build

```bash
# import assets once, then export
/Applications/Godot.app/Contents/MacOS/Godot --headless --import --path .
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . \
  --export-release "Web" build/web/index.html
```

Requires the 4.7.2 export templates at
`~/Library/Application Support/Godot/export_templates/4.7.2.stable/`.

The Web preset is exported with `thread_support=false`, so it runs on GitHub Pages
without COOP/COEP headers.

### Keeping the test runner out of the pack

The Playwright install lives inside the project, and Godot imports *everything* under the
project root — Playwright's browser icons alone added 22 MB of textures to the pack. Two
things keep it out, and both are needed:

- `exclude_filter` in `export_presets.cfg` keeps those paths out of the export itself;
  it is committed, so it survives a clean checkout.
- `.gdignore` files in `tests/` and `build/`, plus a `postinstall` script that writes
  one into `node_modules/`, keep the *importer* from walking them in the first place.
  Without these the import step takes minutes and fills the cache with browser icons;
  with them it takes 2.4 seconds.

Do not put a `.gdignore` at the project root: it tells Godot to ignore the entire game.


## Size

```
wasm   38.6 MB  →  9.6 MB gzipped
js      274 KB
pck     78 KB
```

Against 1 MB for the Three.js build. That is the honest cost of the engine and belongs
in the report.

## CI

`.github/workflows/godot.yml` — export in a runner, then run the suite against the
artifact.

It is a separate workflow from `ci.yml`, and path-filtered to `product-godot/**`, so a
change to the frozen Three.js build does not pay for a 1.3 GB template download and a
second browser suite.

The engine and the export templates are cached under `.godot-ci` and keyed on the Godot
version. On a cache miss the job downloads ~1.4 GB and takes a few minutes longer; on a
hit it restores and moves straight to importing.

**There is no deploy job, deliberately.** Pages keeps serving `product/dist` until `v0.2`
is tagged. Six participants are playing that build, and swapping a 38 MB wasm page under
someone mid-session is not a deployment. When `v0.2` is cut, the deploy job is added here
and the pages job in `ci.yml` is retired.

## State bridge

Nothing in the game talks to the page except one publisher, fifteen times a second.
The Playwright suite reads `window.__neo` rather than pixels — that is what keeps the
automated tests viable after the engine change, and it is the difference between a
suite that describes behaviour and one that photographs it.

Two flags sit outside the object because they are read before it exists:

| flag | meaning |
| --- | --- |
| `window.__neoBridge` | `'ok'` once the bridge itself works |
| `window.__neoReady` | `true` once the first full state has been published |

Wait on `__neoReady`, not on `typeof window.__neo === 'object'`. The object appears on
the first publish, but a test polling for it can catch a scene that is about to finish
booting.

| field | type | meaning |
| --- | --- | --- |
| `v` | int | bridge schema version, currently `1` |
| `build` | string | `"godot"` — the Three.js build publishes no such field |
| `x`, `y`, `z` | float | player position, 2 dp |
| `heading` | int | 0–7, the sprite column |
| `vaulting` | bool | an arc is running |
| `relicTaken` | bool | the locket has been picked up at least once |
| `doorOpen` | bool | the gate is open |
| `ended` | bool | the far side has been reached |
| `t` | float | seconds since the scene started |
| `bag` | array | ids carried, in pickup order |
| `bagOpen` | bool | the bag screen is up |
| `bagSelected` | string | id under the cursor, `""` when empty |
| `memoryOpen` | bool | the memory overlay is up |
| `memoryLine` | int | 0-based index of the line on screen, `-1` when closed |
| `objective` | string | `search`, `remember` or `leave` |
| `controls` | bool | the key list is showing |
| `music` | bool | the track is audible |
| `musicPos` | float | playback position in seconds |
| `musicVol` | float | volume in dB, `-80` when never started |
| `events` | int | event-log entries so far |
| `session` | string | the `?p=` label, uppercased |

**Tests must enable focus emulation.** A backgrounded tab throttles the game loop to
about two physics ticks per ten seconds, so a test without it reads a frozen world and
concludes the build is broken.
