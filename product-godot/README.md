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

## Size

```
wasm   38.6 MB  →  9.6 MB gzipped
js      274 KB
pck     78 KB
```

Against 1 MB for the Three.js build. That is the honest cost of the engine and belongs
in the report.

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
