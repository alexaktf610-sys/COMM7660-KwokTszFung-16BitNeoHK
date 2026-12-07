# product-godot

The Phase 2 prototype, ported to **Godot 4.7.2** — the engine the instructor
specified on 7 November 2026.

```
product/        Three.js  — v0.1, the build the pilot tested (frozen at 4f3463c)
product-godot/  Godot     — the delivered build, from v0.2
```

## Why two builds

`v0.1` is frozen because the five pilot sessions played it. The port is additive: it changes
nothing under `product/`. **Pages serves the Three.js build at the root** — that is the URL the
Phase 1 submission names — **and this build at `/v02/`**, from `v0.2` onward. Swapping the root
mid-pilot would have handed a 240 MB wasm page to someone mid-session; moving a marked link four
days before the deadline would have been the same mistake with more paperwork.

## Opening sequence

The web build opens on a title menu and a 30-second intro film, then the game. Both
live in the **HTML shell**, not in Godot: `web/shell.html`, a copy of the 4.7.2 shell
with the menu and film spliced in and one change to the boot — `engine.startGame()`
is chained behind `window.__neoIntroGate`, which the menu resolves when the film ends
or is skipped.

That gate is the whole design. The soundtrack starts on load, so anything that lets
the engine boot early also lets the music play under the film. Two gentler approaches
were tried and abandoned, because **the shell and the engine do not share a `window`
in this build**: a flag written by the page read as `undefined` from inside the engine,
and the JS-to-Godot callback registered but never fired. Gating the boot removes the
question — during the film the engine does not exist.

```
web/shell.html    title menu + film + the gate   (exported as index.html)
web/intro.mp4      H.264, 3.1 MB, for Safari
web/intro.webm     VP9,   3.3 MB, tried first
```

VP9 is tried first on purpose: a Chromium built without H.264 accepts a `video/mp4`
source and then sits at `0:00` forever, so the fallback is driven by the `error`
event, not by `canPlayType`, which says "maybe" for codecs it cannot decode. A film
that fails to load, or whose unmuted playback is refused, finishes itself rather than
stranding the player on a black screen — refused audio retries muted first.

`scripts/attach_intro.sh` copies the two encodes next to `index.html`; the exporter
cannot see them, and CI runs the script after the export. The menu is inside the shell
file, so it needs no copy.

## Audio

| sound | when |
| --- | --- |
| `evening-telecast.mp3` | from load, loops; **M** mutes and unmutes |
| `walk.mp3`, `run.mp3` | while she moves on the ground, swapped by gait |
| `pickup.mp3` | every committed pickup, one-shots on their own player |
| `retro-dreamscape.mp3` | removed; still in history if the old track is wanted |

The music pauses rather than stops on mute, so unmuting resumes at the same point.
Footsteps have separate players from the music, so muting the track does not silence
them, and they switch only on a state change — restarting a loop every frame
machine-guns its first sample.

## Build

```bash
# import assets once, then export
/Applications/Godot.app/Contents/MacOS/Godot --headless --import --path .
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . \
  --export-release "Web" build/web/index.html
```

Then attach the intro film, or the exported page has no menu and no film:

```bash
./scripts/attach_intro.sh build/web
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


## Art pipeline

The character atlases are generated, never hand-edited. Each script reads a sheet from
`~/Desktop/Neo16/` and writes an asset in the layout the game expects — 8 headings ×
23 rows of 48×64, figure height 53 px, feet on the cell floor:

```bash
python3 scripts/build_sheets.py            # both atlases
python3 scripts/build_sheets.py haspack    # one
python3 scripts/build_sleep_sprite.py      # the seated opening pose
python3 scripts/build_dream_bubble.py      # the "Mama… I missed you…" cloud
```

`build_sheets.py` knows which block of each sheet is which animation, because that is
not discoverable: rows 8–11 are the walk (nine frames), the dedicated run sheet is
eight direction columns by four frame rows on a **96 × 128** pitch, and the idle is a
supplied pose strip. It keys white backdrops and the run sheet's drop shadow — flat
mid-grey, distinct from her jeans and her skin — and despeckles the fringe the key
leaves behind.

`build_sleep_sprite.py` transplants only the **face** onto the seated pose. Replacing
the whole head was tried repeatedly and failed three ways: the pose's own face showed
under the new one, its ponytail stood beside the new hair like a second head, or the
neck came away with the old head and she read as beheaded.

`build_dream_bubble.py` bakes the text into the cloud, because Godot renders Label3D
text with antialiasing and an antialiased sentence inside a pixel cloud reads as a
sticker. Glyphs are rasterised with Menlo Bold, thresholded to ink-or-nothing, then
doubled by whole pixels; the outline is a dilate-minus-erode band so it stays centred
on the silhouette.

## Size

```
wasm   37.7 MB  →  9.6 MB gzipped
js      0.3 MB
pck     8.7 MB          textures, audio, level
film    3.1 MB          intro.mp4 (one encode is fetched, not both)
```

Against 1 MB for the Three.js build. That is the honest cost of the engine and belongs
in the report. The pck carries two MP3 tracks and every texture; the 7.8 MB track it
used to carry was removed when the soundtrack changed.

## CI

`.github/workflows/godot.yml` — export in a runner, then run the suite against the
artifact.

It is a separate workflow from `ci.yml`, and path-filtered to `product-godot/**`, so a
change to the frozen Three.js build does not pay for a 1.3 GB template download and a
second browser suite.

**The suite runs in three shards.** On the runner each test costs 45 s to 3.5 minutes
(software rendering), and at commit `b7542e1` the single job was 22 tests in when its
60-minute cap cancelled it — a green local run could never have finished. Playwright
shards by test, not by file, so every assertion still runs; each shard carries its own
browser and its own export. Only shard 1 uploads the build artifact, and the report
artifact is named per shard, or three jobs race to write one name.

The engine and the export templates are cached under `.godot-ci` and keyed on the Godot
version. On a cache miss the job downloads ~1.4 GB and takes a few minutes longer; on a
hit it restores and moves straight to importing.

**The deploy job is here, and it publishes both builds.** Pages gets `product/dist` at the root and
this build at `/v02/` in one artifact, then smoke-tests both URLs. It lived in `ci.yml` while only
one build was deployed; two workflows publishing one site is one workflow deleting the other's
pages.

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
| `usable` | string | what **F** would take from here, `""` when nothing is in reach |
| `steps` | string | `""`, `"walk"` or `"run"` — which footstep loop is playing |
| `has_pack` | bool | she has picked up the backpack, so the atlas has changed |
| `blinks` | int | fade-out-and-back blinks fired |
| `falls` | int | times she has left a platform and dropped |
| `events` | int | event-log entries so far |
| `session` | string | the `?p=` label, uppercased |

**Tests must enable focus emulation.** A backgrounded tab throttles the game loop to
about two physics ticks per ten seconds, so a test without it reads a frozen world and
concludes the build is broken.
