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

`window.__neo` publishes position, heading, bag, `relicTaken`, `doorOpen`, `ended` and
`t` at 15 Hz. The Playwright suite reads it rather than pixels, which is what keeps the
automated tests viable after the engine change.

**Tests must enable focus emulation.** A backgrounded tab throttles the game loop to
about two physics ticks per ten seconds, so a test without it reads a frozen world and
concludes the build is broken.
