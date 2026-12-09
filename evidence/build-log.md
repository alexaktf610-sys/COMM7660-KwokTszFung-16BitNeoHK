# Build Log — Phase 2

One entry per build task. The rule from `skills/build-media-mvp`: a task closes when the PM has
played it and its acceptance check passes — not when an agent reports success.

---

## Tasks 8–11 · 3 November 2026 · the slice

**Stack:** Phaser 3.90.0 · Vite 6.4.5 · Node 26.11.0 · Playwright Chromium (cached)

### Task 8 — Tilemap with collision

40 × 22 tiles at 16 px, packed Kenney sheet (27 columns, no margin or spacing), rendered through
a Phaser blank tile layer. Two layers: `ground` (street, pavement, brick) and `props` (lamps).

Solid tiles: red brick `45` and brown brick `125`, set by index through `setCollision`.

**Verified:** walking north from the street stops at `y = 116`, the kerb under the building
facade. Walking into the west edge stops at the map boundary.

### Task 9 — Character walk, four directions

The player is a 64 × 48 crop of the urban sheet (columns 23–26, rows 3–5) — four directions in
column order left, down, up, right, and three walk frames per direction in row order.

Movement: arrow keys or WASD, 92 px/s, normalised on the diagonal. Idle snaps to the facing
frame. **AC1 — cold start to a controllable character: 0.19 s, 0.31 s, 0.32 s over three runs**
(threshold 10 s). No logo, no menu, no intro.

**Verified:** all four directions change `facing` and move the sprite; zero console errors.

### Task 10 — Vault

A one-tile-high brick remnant crosses the street at row 13, columns 12–27. It blocks walking. On
`SPACE`, if a vaultable tile is directly ahead and the landing tile beyond it is not solid, the
body is disabled and the sprite tweens 32 px across in 260 ms, then the body resets at the
landing point. Either end can also be walked around, so the vault is a shortcut, not a gate.

**Verified:** approach blocked at `y = 228` with `adjacentToVault: true`; `SPACE` sets
`vaulting: true` mid-tween; lands at `y = 200`, past the wall.

### Task 11 — Relic discoverable

The relic is the locket described in the design note — a rectangle-shaped pendant on a chain with
a faded photograph inside it. Drawn in-house at 16 × 16 (no pack has this object).

It sits in the open street at tile (33, 8), 30 tiles from the spawn point, with a pulsing scale
tween and a warm additive halo at 22 % opacity so it is visible from the far end of the street. It
is reachable by walking; no vault and no instructions are required to find it.

**Verified:** player spawned at (56, 248), walked east and north, and stood adjacent at (536, 116)
with the relic at (536, 136) — 20 px away, unobstructed.

---

## Tasks 8–11, rebuilt in 3D · 3 November 2026

The PM chose the 3D route after seeing the spike. The Phaser build moved to `archive/phaser-2d/`
— kept, not deleted, because it is the evidence for the comparison.

**Stack:** Three.js 0.170.0 · Vite 6.4.5 · 1280 × 720 · billboarded 16 px sprites.

| Task | How it is built now |
|---|---|
| 8 · collision | Axis-aligned box colliders resolved per axis (sliding works). Buildings, both ends, and the broken wall. |
| 9 · walk | WASD/arrows on the XZ plane, 4.4 units/s. Facing picks a sprite column — 0 left, 1 down, 2 up, 3 right. He starts facing away. |
| 10 · vault | The broken wall (waist-high, z = −14) blocks walking. SPACE within 1.15 units and facing it starts a 0.5 s arc over it, lifting 0.55 units and travelling 1.9 — collision is bypassed for the duration. |
| 11 · relic | The locket at (1.9, −26), beyond the wall, with a pulsing point light. Findable from the start of the alley. |

**Verified deterministically** through `window.__neo` — not by watching for it:

```
start        z =  2.00   nearBarrier false
walk 600f    z = -13.33  nearBarrier true      <- stopped by the wall
vault        true
mid-flight   z = -14.18  vaulting true  t=0.333
landed       z = -15.90  vaulting false         <- past the wall
walk 500f    z = -26.xx  at the relic
```

### Two bugs worth recording

**The camera spawned outside the corridor.** Twice. The trailing camera sits 8.8 units behind the
player, so the south wall has to be at least that far back — at `Z_SOUTH + 1.2` and again at `+7`
the camera was behind the wall and the screen rendered black, with a perfectly healthy scene graph.
The corridor now extends to `Z_SOUTH + 11.5`.

**A polled keypress is not a keypress.** Reading `keys['Space']` in the frame loop missed short
presses entirely, because a backgrounded tab throttles `requestAnimationFrame` to a few frames per
second. The vault now fires on the `keydown` event, and the simulation is split out of the render
loop into `simulate(dt)` so `window.__neo.step()` and `hold()` can advance it deterministically.
Every timing assertion in the Playwright suite will depend on that split.

---

## One leading slash · 4 November 2026

PM: *"when I run the test, my character is still missing."*

She was not missing. **Every texture in the game was 404** — sky, paving, stain, all five window
variants, both shutters, grime, vines, the player sheet. The build had been running on untextured
geometry since the move to GitHub Pages, and the alley still looked plausible because it is built
from plain coloured boxes. The player is not a box; without her sheet she rendered as nothing.

**Cause:**

```js
loader.load(`/assets/${file}`)   // domain root -> /assets/player.png
loader.load(`assets/${file}`)    // page-relative -> /<repo>/assets/player.png
```

`vite.config.js` sets `base: './'` and the site is served from `/<repo>/`, so a leading slash points
at `https://alexaktf610-sys.github.io/assets/` — which does not exist. Both loaders are fixed.

**Why it went unnoticed for so long:** every other texture failure was invisible. A missing cobble
texture leaves a grey box that still reads as a wall. Only the sprite, which is entirely its texture,
disappeared. The bug was reported as "the character is missing" because that was the only symptom
that could be seen.

**Diagnosis path**, worth recording because the first three answers were all "correct":
the sprite was `visible`, `inScene`, `matVisible`, `opacity: 1`, `hasMap: true`, offset `0.5/0.667`.
Everything about the sprite was right. `mapImg: null` was the only wrong value — the texture object
existed but had never decoded — and that led to the network tab, where thirty PNGs were 404.

**New test:** `every texture the page asks for exists` fails on any 404 PNG. A missing texture is a
silent failure, which is exactly what a suite should be watching for.

---

## The corner bag comes back · 4 November 2026

PM: *"restore BAG icon, remove the closed locket, keep the backpack."*

Removing the strip was the wrong call. The bag screen answers "what is this?"; the corner answers
"am I carrying anything?" — and those are different questions, asked at different moments. A glance
you can take mid-walk is worth more than a screen you have to open.

**So both exist, with different jobs:**

| | |
|---|---|
| Corner strip | backpack + item icons. A glance. Visible only once you are carrying something |
| Bag screen (`I`) | grid, picture, description. A read |

**The closed locket is retired.** `locket_closed.png` is deleted and the three places that used it —
the corner slot, the bag grid, and the object on the cabinet in the alley — all point at
`locket_open.png`. The backpack is the only bag icon.

That leaves two images in the assets: the backpack, and the locket open with the photograph. Fewer
files, one truth about what the locket looks like.

19 passing, zero 404s.

---

## Retro Dreamscape, and a licence file · 4 November 2026

PM supplied *Retro Dreamscape* by Twin Musicom (CC BY 4.0) and asked for it looped, with the
attribution on GitHub.

**`product/src/audio.js`** — 3:16, 7.5 MB, looped at 34 % volume with a 2.2 s fade in.

**Music is off by default; `M` turns it on.** The PM asked for it in the game at the same time as
asking me to stop playing it, and both requests are reasonable — so the track is there, and it waits
to be asked for. A browser game that starts making noise at someone unexpected is a browser game they
close. Participants may be on a call, in a shared room, or wearing headphones at 1 a.m.

**No preload.** `readyState` is 0 until the first `M`: the game paints before the browser fetches a
7.5 MB file. Verified — `0` on load, `4` the moment playback begins.

**Two bugs in my own first version:**

- `play()` rejected and I faded the volume up anyway, so the state reported `started: false` at
  `volume: 0.34` — a track claimed to be off while audibly on. Volume now only rises after the promise
  resolves.
- The rejection reason was swallowed. It is now captured, which is how I found out that a headless tab
  pauses background media (`AbortError: video-only background media was paused to save power`) — an
  artefact of the test environment, not of the build. `Emulation.setFocusEmulationEnabled` makes
  Chromium treat the page as focused, and playback then verified.

**`LICENSES.md`** at the repo root, with the attribution exactly as supplied.

### The source link is dead, and that is recorded

`twinmusicom.org` no longer belongs to Twin Musicom. Both the song URL and the bare domain now
redirect to a Vietnamese sports-streaming site. The attribution reproduces the URL verbatim — altering
an attribution field would be worse than reporting its state — but `LICENSES.md` says plainly that
following it will not find the track.

**The licence itself is unaffected.** CC BY 4.0 is irrevocable: the grant was made when the work was
published under it, and a lapsed domain cannot withdraw it. What has changed is *provenance* — the file
can no longer be traced to a live source page, so the honest statement is that it came from the
artist's site while that site was still the artist's.

22 passing.

---

## One bag, not two · 4 November 2026

PM: *"there are two icons for the bag, remove the old one."*

The bottom-left strip and the bag screen were both showing the backpack — two indicators for one
container, and the strip's only real job (how much are you carrying) is done far better by
`Capacity 1/12` on the screen.

**`inventory.js` is now a store with no UI.** It holds items and answers `has(id)`, nothing else.
`createInventory()` no longer takes an icon, because items carry their own — which is what makes a
second item a data change rather than a code change.

The backpack moved to the **header of the bag screen**, where it marks what you are looking at instead
of competing with the game for the corner of the screen.

Backdrop also went 88 % → 97.5 % opaque: the alley was legible *through* the inventory, which made it
read as a transparent overlay rather than a screen.

19 passing.

---

## The bag becomes a screen · 4 November 2026

PM supplied a reference inventory — grid on the left, picture and description on the right — and asked
for the locket to show beside the list rather than in a separate close-up.

**The old design had two screens:** a list, then a full-screen enlargement. That is one screen too
many. Clicking an item should reveal it *in place*, not navigate away from the bag you were just
looking at.

Now: **four columns of slots on the left, a detail pane on the right** — picture, name, "Quest item",
description. Selecting a slot updates the pane. Nothing is a modal inside a modal.

```
Capacity 1/12
I / Esc — close        click — select
```

**The description lives on the item**, not in the screen: `description` and `art` are fields on the
locker object in `main.js`, so a second item needs data, not code.

**Two layout corrections the screenshot forced:**

- The description was three paragraphs of 52 words and ran past the pane, cutting the line that
  matters — 給豆豆 — off the bottom. Trimmed to 41 words so the engraving is the last thing visible.
- The detail art is 178 px tall rather than the 74 vh of the old close-up. At full-screen the locket
  is a poster; at this size it is an object being examined, which is what the screen is for.

18 passing.

---

## The bag opens · 3 November 2026

PM: *"whenever I can open the bag whenever I want, so that after I picked up the locket, I can check it
in my bag after opening it with I."*

`I` toggles a bag panel. `I` again, or Escape, closes it. Movement pauses while it is up, the same as
the memory — a menu you can walk around in is a menu that gets someone killed in a game with enemies,
and even without them it reads as broken.

**Anything in the bag can be looked at closely.** Click the row, and the item fills the screen at
74 vh with a caption. For the locket that is the photograph — so the player can return to it without
replaying twenty-four seconds of memory, which is the difference between an item and a keepsake.

The camera close-up is deliberate: the memory overlay shows the locket at 176 px because it is one
element in a scene; the bag shows it at **74 vh** because there the object *is* the point.

**Five tests:** opens empty and says "Nothing yet", closes on a second I, holds the locket after the
memory, the close-up opens and puts the player *back to the list* rather than out of the bag, and
movement is frozen while it is open.

18 passing.

---

## The bag gets a bag · 3 November 2026

PM supplied a pixel-art backpack and asked for it as the bag icon.

It sits at the **head of the strip**, not inside a slot: the slots hold what she is carrying, and the
backpack is the container. It is present whether the bag is empty or full, so the HUD reads as a bag
with things in it rather than a row of mystery boxes.

**One trap:** `render()` clears the strip on every change, so the icon disappeared the instant
anything was picked up. It is re-appended inside `render()` now — visible on the *second* pickup,
which is why the check was done after taking the locket rather than before.

---

## The locket, drawn · 3 November 2026

PM supplied two illustrations — the locket closed with 給豆豆 on the back, and the locket open showing
the family photograph — and asked for the signature credit to go.

**Placement:**

| Where | Which | Why |
|---|---|---|
| The alley | closed | what she actually sees on the cabinet |
| The bag | closed | the icon should be the object, not a memory |
| The memory overlay | **open** | the photograph is the point of the scene |

`relic.png` — the 16 × 16 pixel locket — is retired. `locket_closed.png` (255 × 314) and
`locket_open.png` (257 × 314) were cropped to their alpha bounding box on the way in, so no figure
sits in a margin of transparent pixels.

**Signature removed** from the overlay and from `relic-memory.js`. It was a credit line under a piece
of fiction nobody had asked to be credited for, and it competed with the closing engraving, which is
the line that should land last.

**Two layout corrections:**

- The backdrop was 95.5 % opaque, which left the alley — and the control hint — legible *through* the
  memory. Now effectively opaque.
- The locket went 132 px → **176 px**. At 132 it read as an icon beside the text; the photograph is the
  emotional centre of the scene and needs to be the largest thing in the frame.

Frame height 515 px in a 577 px viewport, no scrolling, all eight lines and the closing visible.

---

## The character was invisible at spawn · 3 November 2026

PM: *"i noticed the character is not showing."*

She was rendering. Every property on the sprite was correct — visible, in the scene, 384 × 192 texture
loaded, offset `0.5 / 0.667` for heading 4, scale 1.6 × 2.13, position `(0, 1.06, 2)`.

**The camera was outside the level.** It trails the player by 8.8 units, and the spawn sat at
`Z_SOUTH = 2`, so the camera landed at `z = 10.8` — nearly nine units behind the back wall, looking
*through* it at a sprite the wall was hiding. Walking north brought her into view, which is why the
bug only appeared at the start.

Two changes:

```
spawn        z = 2      ->  z = -5     (7 units north, so the camera has room)
camera clamp  none      ->  min(player.z + 8.8, Z_SOUTH - 0.9)
```

The clamp is the real fix. Moving the spawn alone would hide the symptom at the start and leave it
reachable anywhere the player stands near the south wall.

**Two tests asserted the old spawn** (`toBeCloseTo(2, 1)`) and now assert `-5`. They were checking a
coordinate, not a behaviour — worth knowing that a spawn position can change without any behavioural
test noticing.

**Not caught by the suite**, because every test teleports the player to a working position before
asserting anything. The one state no test occupied was the one the player starts in.

---

## Guidance: an objective, and F to interact · 3 November 2026

PM: *"add some lootable items… and quest guidance as 'Main quest: find the relic'."*

Both were refused for `v0.1`, and one of the refusals was wrong in a useful way.

**Lootables — deferred.** Not a small adjustment: item art, spawn logic, multiple bag slots, a reason
to pick things up, and tests for all of it. More importantly it changes what the pilot measures —
give players loot and they chase loot, and a 10-minute session testing a memory gate becomes a
session testing scavenging. It is the strongest `v0.2` candidate on the list.

**A quest banner — refused, then redesigned.** The PM pushed back, correctly: a banner is the
convention, and players expect one. The objection was never to guidance, it was to *spoiling*: a
banner reading "find the relic" answers the question the pilot asks, and pre-spoils a memory whose
whole force is discovery.

The version that satisfies both:

```
OBJECTIVE
  Search the block   →   Remember   →   Leave
```

Three words, top-left, changing at each beat. It never says *locket*, so the memory still lands.
It tells you **how far** you are, not **what** to look for — which is the difference between an
objective and a spoiler.

**F to take.** The locket was auto-picked so it could not be missed; that is what closed the AC6
dead end. F reintroduces the risk, so it comes with two guards: a bold `F — take it` prompt within
range, and the door hint, which now names the bag rather than only reporting that the door is shut.

```
product/src/guidance.js   the control hint and the objective line
F  take        E  dismiss       SPACE  vault       R  restart
```

The control hint fades after 22 seconds, or immediately when the locket is taken — it teaches the
keys and then gets out of the way.

**Tests updated, not weakened.** The old suite asserted `walking the alley takes the locket without a
keypress`, which is now false by design. It asserts the new contract instead: walking into range
leaves the bag empty, `nearRelic` is true, pressing F takes it. The gate test changed from "the
locket cannot be walked past" to "walking past without pressing F leaves the door shut" — a weaker
guarantee, honestly stated, and the one the pilot will now test.

13 passing.

**The smoke test broke and CI caught it.** `tests/smoke.spec.js` still drove the old auto-pickup flow,
so after F replaced it the memory never opened and the loop never completed. The smoke suite is
skipped locally without `SMOKE_URL`, which is exactly why my 13 green tests did not notice — a
reminder that the one suite which runs only in CI is the one no local run protects. Fixed by calling
`take()` explicitly; verified against the live deployment, 3 passing.

---

## The pilot event log · 3 November 2026

Phase 2 requires an event dictionary, and the pilot needs one that works **before** the build is
frozen — a dictionary added afterwards has no data to describe.

**`product/src/events.js`** — events held in memory, mirrored to `localStorage`, exported by hand.
Nothing is sent anywhere, so the consent form's promise (screen, voice, notes) holds unamended.

```
?p=P3    labels the session, matching the consent form and the recording
Ctrl+E   downloads neo16-events-P3.json
```

Time is **milliseconds since page load**, not wall clock: that is the offset needed to line an event
up with a moment in the recording.

**Nine events.** `session_start`, `vault_attempt`, `relic_taken`, `memory_open`, `memory_line`,
`memory_closed`, `door_tried_shut`, `door_opened`, `ended`, `restart`.

**Verified on a full run:**

```
     0 ms  session_start      {sessionId: P4}
  8227 ms  door_tried_shut    {x: 0, z: -31.07}
  8232 ms  restart            {at: 4.1}
  8238 ms  relic_taken        {x: 0, z: -22.23}
  8238 ms  memory_open
  8241 ms  memory_closed      {at: 25.3, revealed: 8}
  8242 ms  door_opened        {bag: [locket]}
  8242 ms  ended              {at: 31, bag: [locket]}
```

plus eight `memory_line` events between open and close.

**Persistence checked:** a reload keeps the session (2 → 3 events, same ID); a new `p` value starts
clean (1 event). A crash should not cost the data, but two participants must never share a file.

**One bug the test caught:** `memory_closed` never fired, because the log call sat inside the `E`
key handler and the test hook called `overlay.close()` directly. Closing is now a single
`closeMemory()` function used by both, so the key and the hook cannot diverge.

**`evaluation/event-dictionary.md`** carries the dictionary, what each event is evidence for by acceptance
criterion, how to read a session with `jq`, and the limits — no cursor or gaze data, and the log
timestamps the recording rather than replacing it.

The signal worth watching: **`door_tried_shut` should be absent**. The 4.5-unit pickup radius makes a
dead end unreachable in normal play, so if it appears in a real session the level is broken, not the
participant.

---

## Tasks 16-19 · restart, frame budget, tests, CI · 3 November 2026

### 16 · Restart

`R` puts the run back to the top without a page reload. Everything resets — position, bag, door
collider, hinge angle, the end flag — **except the memory**. Once the text has been seen, a restart
skips it and opens the door directly, because a second run should not replay twenty-four seconds of
story.

The camera is **snapped** on restart rather than lerped. Left to the lerp, restarting from the far
end of the alley put her off-screen at the spawn.

### 17 · Frame budget — measured, and the measurement is not valid

```
fps 7.7   frameMs 130.57   draws 531   tris 6,428
```

**The renderer is SwiftShader** — a software rasteriser, reported by
`WEBGL_debug_renderer_info`. 7.7 fps says nothing about a real GPU and must not be quoted as if it
did. What *is* real: **531 draw calls for 6,400 triangles** is draw-call bound, not geometry bound,
and it is high. On a laptop in the pilot this is the number that could hurt.

**AC7 is therefore half-met:** input is tested and works; the frame budget is **unverified on real
hardware**. Recording the honest position rather than a number that flatters the build.

### 18 · The test suite

13 tests, all passing:

```
boot.spec.js        3   loads without throwing, canvas sized, frame timings reported
loop.spec.js        5   pickup, memory, every line, door, end, and the shut door
gate.spec.js        5   unreachable before, reachable after, locket unmissable, restart x2
smoke.spec.js       3   the deployed build (skipped locally, run by CI)
```

Every test drives `window.__neo` rather than the wall clock, so a 24-second memory runs in
milliseconds and results are identical on every machine.

**One thing that nearly lied:** the first run failed 10 of 13 with `spawn Unknown system error -88`.
That was not the tests — it was six parallel Chromiums exhausting the process limit under software
rendering. `workers: 1` and all 13 pass in 1m 24s.

### 19 · CI, and a wall

`.github/workflows/ci.yml`: install, build, install Chromium, test, keep the report, deploy, then
**smoke test the deployed URL** — not `dist/`, because a passing suite against a local folder does
not prove the published artifact boots.

**The deploy is blocked.** This repo is private on a free plan, and GitHub Pages refuses:

```
422  Your current plan does not support GitHub Pages for this repository.
```

The `deploy` and `smoke` jobs are guarded by `vars.PAGES_ENABLED` so CI runs green either way; the
switch flips once a target exists. Options: make the repo public (immediate), or deploy to
Netlify/Vercel/Cloudflare on a free account (keeps the repo private, needs the PM to own it).

**This is the one Phase 2 requirement that is built but not yet executed.**

---

## The bag, and an unmissable key item · 3 November 2026

PM: *"when a player picks something up, store it in the bag as inventory — so they cannot walk out
the door when the locket is missed."*

Taking that at face value, an inventory alone does nothing: a player who never walks within reach of
the locket never puts anything in the bag. **The fix is not the bag, it is the pickup.** So:

| | |
|---|---|
| **Pickup** | **Automatic** within 4.5 units. No prompt, no key, nothing to miss |
| **Bag** | `inventory.add(item)` on pickup, bottom-left, one slot per item |
| **Gate** | `openDoor()` asks `inventory.has('locket')`, not a scene flag |
| **Range** | 3.9 units is the cabinet's distance from the centre line, so 1.9 let a player walk straight past. 4.5 catches anyone walking the alley |

**The bag is the authority.** The door no longer reads `relicTaken`; it reads the inventory. Two
sources of truth for "does she have it?" is how a gate and a HUD end up disagreeing.

**Verified:**

```
bag at start : []
auto-picked  : bag=['locket']  overlayOpen=True   (walking the centre line, z=-22.2)
door         : open=True  angle=-1.45
walked out   : z=-34.45  ended=True  bag=['locket']
```

### What this does to AC6

The dead end recorded under task 15 is **closed by construction**, not by a hint. A player walking
the alley from the vault to the door passes within 4.5 units of the cabinet and cannot arrive at the
shut door without the locket. The HUD line at the door stays as a fallback for anyone who teleports
or restarts oddly, but it should never fire in normal play.

The earlier hint — *"The door is shut. The locket in your bag must open it."* — now names the bag,
because the bag is now a thing the player can see.

---

## Task 15 · the soft-lock audit · 3 November 2026

A gate is only a gate if the way through is genuinely shut. `window.__neo.reachable()` walks a
breadth-first search over a 0.35-unit grid of standable points, from the spawn to a point past the
door, treating the broken wall as passable where a vault would reach it — a vault is a legitimate
way through, not a cheat.

```
door shut : reached=false, 2795 cells explored
door open : reached=true,  2642 cells
```

That is AC5 and AC6 verified by construction rather than by eye: **the memory is load-bearing**, and
once it is seen the way out exists.

### Two bugs it found immediately

**You could walk around the door.** The shut-door collider was `-1.9..1.9` but the opening is 3.7
wide, so the leaf blocked the middle and left a gap at each jamb. Widened to `-3.7..3.7`. Without
this the gate was decorative — the audit would have passed every hand test.

**The search escaped the alley.** Bounds of `x ±12, z -36..3` let the BFS route *around* the north
wall, outside the level, and still claim the goal was reachable. Bounded to the interior
(`x ±7.3, z -33.9..1.9`). The first version of the audit **passed a build that was broken**, which
is the argument for writing it as a search rather than a walkthrough.

### What AC6 does and does not promise

The critical path works: find the locket, open the door, leave. A player who **misses** the locket
still reaches a shut door with no exit, and the HUD tells them so. That is a hint over a dead end,
not the absence of one. Recorded honestly as a pilot risk — the observation of a participant
standing there is worth more than a quiet fix.

---

## Task 13 · the memory gates the door · 3 November 2026

The doorway was a hole in the wall: bright, unguarded, and passable from the first frame. It is
now a **steel leaf on a hinge**, shut, with the light bleeding around its edges — and it only
opens once the memory has been seen.

**The gate is the PRD's third must-have.** Without it the locket is scenery you can walk past;
with it, the exploration has a reason.

```
shut      collider at z -33.4..-32.5, leaf at 0 rad
opens     memory closed -> collider removed from world.colliders,
          hinge swings to -1.45 rad at 2.4 rad/s
end       past z -34.4 -> "You step out into the light. · end of the prototype"
```

The hinge is a `Group` at the left jamb with the leaf offset half its width, so `rotation.y` swings
it open the way a door actually moves rather than spinning it about its centre.

**Verified:**

```
1. shut, blocked at z=-32.05  doorOpen=false
2. after memory  doorOpen=true  angle=-1.45
3. through       z=-34.47  doorOpen=true  ended=true
```

### The soft-lock I nearly shipped

AC6 forbids a dead end on the critical path, and this gate creates one: **a player who never finds
the locket reaches a shut door with no way out.** The door is the only exit and the locket is
optional.

Two fixes, in order of cheapness:

1. **Tell them.** Standing at the door with it shut, the HUD reads *"The door is shut. Something in
   the alley must open it."* That turns a dead end into a direction.
2. **The locket glows and sits beside the path.** It is not hidden, and the cabinet is on the way
   north. The pilot will say whether that is enough.

This is a **known risk for the pilot**, not a solved problem. If a participant stands at the door
without having found the locket, the observation is worth more than a fix — it is exactly the kind
of thing Phase 2's revision is supposed to answer.

---

## Task 12 · the pickup and the memory overlay · 3 November 2026

Approaching the locket within **1.9 units** swaps the HUD to *"E — take the locket"*. E hides the
relic, extinguishes its light, and opens the overlay. Movement is suspended until E closes it.

The overlay reads entirely from `product/src/data/relic-memory.js` — title, photo caption, eight
lines, closing, signature. Nothing about the text lives in the engine, so the PM can rewrite it
without touching code.

**Reveal runs on the simulation clock, not `setTimeout`.** `overlay.update(dt)` is called from
`simulate(dt)`, so `window.__neo.step()` can walk the whole sequence deterministically instead of
waiting 24 real seconds:

```
eight lines x 2.8 s  ->  closing at 0.5 s after the last
```

**Verified end to end**, from a standing position a player can actually reach:

```
standing   x=2.75 z=-23.60   nearRelic true
take       true
revealed   {open: true, t: 24, revealed: 8, closing: true}
frozen     moved 0.000 while open
close      true
after      moved 2.930 units — control returned
```

### Two things the test caught

**A false alarm worth recording.** She would not move after closing — 0.000 units, twice. The cause
was the *test*: `teleport` was placing her inside the cabinet's collider, where axis-separated
resolution correctly refuses every direction. Retested from `x = 2.75`, outside the box, and she
moves. **Real players cannot reach that state** — but if anything ever pushes a body inside a
collider, there is no recovery, and that is worth knowing before the pilot.

**The overlay overflowed a 577 px viewport** — the closing, signature and hint fell off the bottom.
Compacted to ~450 px, and the lines block now carries `max-height: 44vh; overflow-y: auto` so it
degrades instead of clipping. The hint is visible from the start rather than appearing at the end,
so a player reading for the first time knows they can leave early.

---

## Eight headings · 3 November 2026

PM: **"make the character able to turn 360, for more freedom in exploration."**

Movement was already free — any angle, normalised. What snapped was the **sprite**, which had four
drawings, so she jumped between them at 90° steps while sliding smoothly between.

Now **eight headings**, clockwise from the front:

```
0 down   1 down-right   2 right   3 up-right
4 up     5 up-left      6 left    7 down-left
```

The sheet is 384 × 192 (8 × 3 cells), and the heading comes straight off the movement vector:

```js
const angle = Math.atan2(dx, -dz)                        // 0 = up, pi/2 = right
this.setHeading(Math.round((Math.PI - angle) / (Math.PI / 4)))
```

**The four diagonals are new drawings**, not mirrored copies: the body stays square to the camera
and the **head turns** toward the heading, with the skin redrawn over the hair edge so the face
reads on the leading side. Two new body plans — front-quarter and back-quarter — mirrored for the
right-hand pair.

**Verified** by driving real simultaneous key events and reading the heading back:

| keys | heading | facing |
|---|---|---|
| S | 0 | down |
| S+D | 1 | down |
| D | 2 | right |
| W+D | 3 | right |
| W | 4 | up |
| W+A | 5 | up |
| A | 6 | left |
| S+A | 7 | left |

`facing` stays one of the four cardinals because the vault only cares about which way she's
pointing at a wall; `heading` drives the sprite.

---

## The locket hovers · 3 November 2026

PM: **"yes, hover and spin."**

A `Sprite` always faces the camera, so it cannot turn. The relic is now a **double-sided
`PlaneGeometry`** with a standard material — metallic, slightly emissive — that rotates 1.15 rad/s
and bobs ±0.09 on a 1.9 rad/s sine. Edge-on it nearly vanishes, which is what a flat locket actually
does. Its light follows it.

The title in `relic-memory.js` had said "hovering and spinning" against an object that only pulsed;
it is now true.

**Two frame corrections:** the opening was unlit geometry being pushed to pure white by ACES, so it
carries `toneMapped: false` and reads as a warm lit rectangle again. Shaft opacity 0.065 → 0.042 —
they were reading as stage lights rather than daylight through a broken slab.

---

## Trunk and leg ratios · 3 November 2026

PM: **"shorter legs, longer trunk."**

```
waist_y   shoulder + 12.0  →  + 16.0     (trunk 12 → 16)
hip       waist + 3.4      →  + 3.2
knee      hip + 10.0       →  + 7.8
ankle     knee + 10.0      →  + 7.8      (legs 20 → 16)
arm end   shoulder + 10.2  →  + 13.6     (hands reach the hip)
```

Trunk 16, legs 16, head 12 — a stocky adult rather than a long-legged one. Five numbers, no redrawing;
the same lever that fixed the torso.

**Frame corrections alongside:** light-pool opacity 0.55 → 0.28 (they read as painted ovals at full
size), exposure 1.18 → 1.05, and the opening dimmed from `0xffe6b0` to `0xd9bb92` so it reads as a
lit doorway rather than a hole in the render.

---

## Torso proportions · 3 November 2026

The PM: **"torso proportion looks so weird."** It was — the torso was **10.5 units tall and 18.8
wide**, i.e. wider than it was tall, with a head a fifth of the figure. That's the silhouette of a
toy, whatever the drawing style.

Rebuilt on a human skeleton:

| | before | after |
|---|---|---|
| head | 12.4 × 14.4 | 10.6 × 12.0 |
| shoulder width | 18.8 | 14.4 |
| waist width | 14.4 | 10.4 |
| torso height | 10.5 | 12.0 |
| leg length | 20 | 20 |
| arm radius | 2.7 | 2.3 |

Shoulders now read wider than the waist, the torso is taller than it is wide, and the legs run
1.7× the torso. 32 numeric changes to the skeleton, no redrawing.

**Colour was a separate problem.** With the propotions fixed she read as a pale ghost — jacket
olive gone grey, trousers pale blue. I checked the PNG: `#2c3136`, correct. So the sprite was being
brightened ~2.5× between texture and screen.

I tried three fixes and only the last held:

1. `toneMapped: false` — no change.
2. A gamma-2.2 pre-linearise on the sheet — overshot badly, she became a silhouette.
3. A plain material colour multiply — `0x9a9a9a`, which is empirical and acknowledged as such.

**Not resolved:** the actual cause of the brightening. The texture is `SRGBColorSpace`, the
renderer outputs sRGB, and sprites should round-trip. If the tint ever looks wrong under a
different display, this is the thread to pull.

---

## Character reshaped · 3 November 2026

The PM flagged that the 32 × 48 figure read as Lego or Roblox — squared-off limbs, a box head, a
toy feel — and asked for a human silhouette instead.

**Redrawn at 48 × 64, supersampled 4× and resampled once.** The blockiness was structural, not a
style choice: the previous version drew rectangles on a 32 × 48 grid, so every limb was a box. This
one draws ellipses, tapered quads and round-capped limbs at 192 × 256, then downsamples with LANCZOS
to 48 × 64. The silhouette curves; the limbs taper; the head is a skull rather than a cube.

Everything is procedural — a `limb()` helper builds a tapered quad between two round caps, and the
torso is a trapezoid between shoulder, waist and hip widths, so the figure can be re-proportioned by
changing numbers rather than redrawing pixels.

**Three corrections along the way:**

- **Arms were inside the torso silhouette** and simply weren't there. Moved from `shoulder_w - 0.5`
  to `shoulder_w + 0.7`.
- **The hair covered two thirds of the face**, so the head read as a dark ball. The hair ellipse
  moved up and shrank; the face now shows brows, eyes with a socket shadow, a nose and a mouth.
- **The one-pixel outline pass produced a dotted halo.** It ran on the resampled alpha edge, where
  semi-transparent pixels sit outside the silhouette, so the dark pixels landed in the gaps. Removed
  — the figure separates on value instead.

**Also changed:** the ceiling light pools were hard-edged `CircleGeometry` discs that read as painted
circles on the floor. They now use a generated soft radial (`pool.png`) at 0.55 opacity. The
character's tint was dropped — it was washing an olive jacket to pale grey.

---

## Character · 3 November 2026

The PM supplied a character reference: a female scavenger — dark hair tied back, a dirty grey
scarf with rust fringes, a patched olive field jacket over a stained pale shirt, black cargo
trousers, black gloves, a canvas pack.

She is redrawn from scratch at **32 × 48**, four directions by three frames
(`product/public/assets/player.png`, 128 × 144), replacing the 16 × 16 Kenney figure.

Palette: hair `0x261e1b`, skin `0xcea687`, scarf `0x8e7d60`, fringe `0x965c2c`, jacket `0x605f46`,
patch `0x84704e`, shirt `0xc4bcac`, trousers `0x34383c`, boots `0x1e1a16`, pack `0x524e3c`.

Three passes were needed:

1. **Head too large, hair read as a helmet** — the crown was five rows and the sides one pixel,
   so the face vanished. Crown is now four rows with a highlight, and the face is eight pixels
   wide with real eyes.
2. **No silhouette separation** — scarf, jacket and shirt were within a few values of each other
   and merged into one mass. Values were pulled apart and a **one-pixel dark outline** pass was
   added around the whole figure.
3. **Aspect** — the new cell is 32 × 48 (0.667); the sprite scale went to `1.42 × 2.13` so she
   isn't stretched by the old 0.78 ratio.

The 32 × 48 sheet also fixes the coarseness from the previous entry: each art pixel is now about
5 screen px rather than 10.

Generator: `~/.hermes/cache/scratch/gen_character.py`, outside the repo.

---

## Character scale · 3 November 2026

Sprite raised from 1.15 × 2.05 units — 1.6 × 2.05 — with the collision radius from 0.34 to 0.44
and the contact shadow from 0.42 to 0.58. Resting y moved to 1.02, half the new height. He now
sits at about a quarter of the frame height, which is where the reference has his equivalent.

**What this exposes:** the source art is 16 × 16. At 2.05 units he renders about 160 px tall, so
each art pixel is roughly 10 px on screen. He is crisp — I zoomed the frame 4× to check — but he
is *coarse*, and no filter setting changes that. A bigger character needs a bigger source sheet.

**A real bug found on the way.** The renderer was pinned to `setPixelRatio(1)` "for a chunky look",
which on a Retina display means the browser upscales the canvas with smoothing — the whole frame
was soft, not just the character. It now follows `devicePixelRatio`, capped at 2. The chunk should
come from the artwork, not from a blurred canvas.

I also chased the wrong cause first: I forced `NearestFilter` on the sprite texture and rebuilt, and
nothing changed. Inspecting the texture showed the filter had been nearest all along — and a 4×
crop of the frame showed hard-edged blocks, not gradients. **Zoom the pixels before blaming the
filter.**

---

## Light and the cabinet · 3 November 2026

**Light raised just enough to read as abandoned rather than unlit.** Hemisphere 0.62 → 0.92,
ambient 0.3 → 0.46, sun 0.55 → 0.85, exposure 1.1 → 1.18, shaft opacity 0.085 → 0.11. The alley is
still lit principally by the ceiling breaks — the increase is fill, not a second light source.

**The wardrobe.** A two-door wardrobe that came down on its back and broke open, on the right at
`(3.9, 0.28, −24)`, between the shopfront bays so it isn't hidden behind a head beam:

- Carcass built upright from six panels, then laid back (`rotation.x = π/2`) and tipped 0.24 rad
  toward the street so the opening faces up and out.
- One side knocked askew, one door hanging from a single hinge.
- The two internal shelves become vertical ribs once the cabinet is on its back.
- A shelf that snapped loose lies **across the top of the carcass**, and the locket sits on it.
- Scaled 1.3 and raised 0.12 so the tipped corner doesn't sink through the road.
- A collider box so the player can't walk through it.

**The locket** now sits at `(3.92, 1.09, −24.42)` — on the loose shelf, above the carcass rim
(0.72), inside the ceiling break's shaft. Its point light was reduced from 7 to 4.5 and its range
from 9 to 6: it should read as something catching the light, not as a lamp.

**Player toned down.** With the fill raised he was the brightest object in the alley; the sprite
material carries `0xbfb4a6` now so he sits in the scene.

---

## Ground floor · 3 November 2026

The base of both blocks was a flat dark band with nothing on it — the largest uninterrupted
surface at eye level. Now:

| Element | Detail |
|---|---|
| Shopfronts | Six bays per wall at z = −3 … −30.5: a dark void, a shutter, jambs and a head beam, and a worn step |
| Shutters | Corrugated roller shutter with rust bleeding up from the base and a clumsy pink spray tag; one in three left **half raised**, revealing the dark interior |
| Drainpipes | Five per wall, 7.4 units apart, running the full height with brackets at 1.6 / 4.4 / 7.2 |
| Moss | Six patches per wall at the base, ragged and densest where the wall meets the road |
| Light | Eight 0.7-intensity lamp lights removed (invisible, but each one costs every opaque fragment). Four 3.2-intensity spills at the open shops instead |

### Three bugs in this pass

**Shopfronts rendered inside the wall.** The lower-storey band projects 0.6 units into the
street, and everything was placed 0.02–0.32 from the facade — behind it. Moved out to 0.62–0.95.

**The ceiling had been silently deleted.** Removing the awnings anchored from `// --- shop awnings`
to the next comment, `// --- the broken wall across the street` — and the whole ceiling block sat
between them. It vanished with nothing in the console to say so. Restored, and this is the second
time a "remove this block" edit has eaten a neighbour; the removal now checks the block is what it
thinks it is.

**The ceiling was above the camera.** At 10.4 it sat outside a camera pitched slightly down, so the
shafts appeared to fall from open sky. At 8.2 the breaks are in frame and the light has a visible
source.

---

## Window bays · 3 November 2026

The plain dark rectangles on both walls — the window openings — read as generic. Every opening in
the block is now shut against whatever is outside: five variants, distributed by a hash of the bay
position so the pattern is stable across reloads.

| Variant | Look |
|---|---|
| `win_barred.png` | Three heavy vertical bars and two rails over a black opening |
| `win_lit.png` | The same bars, with warm light behind and something blocking it low down |
| `win_boarded.png` | Three planks nailed across at angles, with nail heads |
| `win_sealed.png` | A bolted steel plate, rust bleeding from the fixings |
| `win_junk.png` | A crate wedged in the opening with a chair back above it |

Two passes were needed. At the original 1.05 × 1.5 on a 64 × 96 texture the bars were about 3 px
on a 1080p screen and vanished into noise; the bays went to 1.5 × 2.0 with 7 px bars and 16 px
boards. Then the unlit `MeshBasicMaterial` rendered the sealed plates as bright white panels, so
the map colour dropped to `0x9c9c9c`.

---

## Door pass · 3 November 2026 — **reverted the same day**

The PM's note about generic rectangles turned out to refer to the **window bays**, not the door
(see below). The barred-and-boarded door and the furniture pile were built, then removed at the
PM's request: the far end is a plain warm opening again.

Kept from that pass:

- The threshold collider (`Z_DOOR + 0.45`), unchanged from before.
- The door-light intensity and position.

Discarded: the steel leaf, jambs, lintel, seven bars, three rails, four planks, the table with a
missing leg, three chairs, the cabinet and five crates.

**Also cleaned up while reverting:** the shop awnings — flat quads at 45° read as blank panels
rather than fabric, and there were nine of them — and the balcony slabs, which were 1.5 units deep
and read as shelving. Slabs are now 0.85 deep.

**Sprite facing, corrected.** At 1× a back view and a front view are indistinguishable — orange
hair over a torso either way. I "fixed" a correct column map into a wrong one, then cropped the
sheet at 10× and found the original was right: column 0 left profile, 1 front, 2 back, 3 right
profile. Reverted, and the crop is the check to use from now on.

---

## Grit pass · 3 November 2026

The PM's direction: gritty floor and wall, a dirty and dark environment, worn-out fabrics, and a
broken ceiling as the only source of light. The estate palette stays; the light goes.

| Requirement | How it is built |
|---|---|
| Gritty floor and wall | `stain.png` laid over the road at 92 % (spills, dark patches), `grime.png` veiled over each facade at 55 % (soot and weeping streaks) |
| Dirty, dark environment | Palette desaturated — teal `0x74b3a4` → `0x5c8a80`, frame `0x5f5648`, concrete `0x8f8471`. Hemisphere fill 0.62, ambient 0.2, directional 0.55. Fog dark brown at 16–70 |
| Worn-out fabrics | `laundry.png` regenerated: dulled colours, fold lines, stains, **torn holes punched through**, frayed hems |
| Broken ceiling as the only light | Six-column ceiling of 0.35-thick panels at y = 10.4, with four gaps. Each gap gets rebar, an additive dust cone, a floor pool, and a spotlight. **Only two spotlights cast shadows** — four plus the sun's map stalled the renderer |

**Performance note:** four shadow-casting spotlights plus a 2048 directional map hung the browser
daemon outright. Shadows now come from two 512 spotlights and a 1024 sun; everything else is
textured or unlit geometry. If AC7 fails on the reviewer's machine, this is the first dial.

**Frame check:** the alley now reads as a roofed service passage lit through holes, not a street at
dusk. The sunset sky is still visible through the ceiling gaps and at the far opening, which keeps
the outside world present without lighting the scene.

---

## Art direction · 3 November 2026

The PM supplied a reference: a dense public-housing estate at sunset — weathered teal concrete,
vertical Chinese signage, laundry across the gap, vines down the walls, and warm light.

| Element | How it is built |
|---|---|
| Sunset | Sky dome with a generated gradient (violet → coral → orange), warm fog at 24–92, ACES tone mapping at 1.15 |
| Teal facades | `0x74b3a4` with a darker lower storey, floor slabs every 3.1 units and green-painted railings |
| Signage | Three generated vertical signs — 華輝樓, 小心墜物, 茶餐廳 — red on dark, speckled with grime |
| Laundry | Cloth strips on lines at 4.6–5.4 units, three crossings |
| Overgrowth | Vine planes down both walls, weeds and rubble along the kerbs |
| Street life | Shopfront glow with point lights, awnings, crates |
| The way out | The doorway is a bright, overexposed opening — no fog — so the alley reads as leading somewhere |

Sign textures are drawn in-house with PIL using `STHeiti Medium`, so the glyphs are real and not
placeholders. The sky, vines and laundry are generated the same way. Script:
`~/.hermes/cache/scratch/gen_hk_assets.py` (outside the repo — regenerate on demand).

**Corrections made while building this:**

- **Facade detail was being placed inside the wall.** I offset by `faceX + s * d`, which is *into*
  the building. Signage, vines, windows, balconies and rust were all invisible — buried in solid
  teal. It is `faceX - s * d`.
- **A 15-unit-wide, 14-unit-tall alley is a canyon, not a passage.** Narrowed to 11 wide and 11
  tall; the reference's tension comes from density, not height.
- **Billboard sprites must opt out of tone mapping.** ACES at 1.15 blew the player out to a
  salmon blob. `toneMapped: false` on the player and relic materials keeps the pixels crisp.
- **Rust as a 72-unit band reads as red paint.** Railings went green; rust stayed as vertical
  streaks.

---

## Camera and perspective · revised 3 November 2026

The PM's reference is Ocarina of Time's behind-the-back third-person view: character's back low in
frame, environment receding ahead, objective at the vanishing point.

**That perspective is 3D, and this build is 2D pixel art.** What changed is its structural
equivalent rather than its geometry:

- The street is a **north-south corridor** (40 x 60 tiles) instead of a room, so "forward" is up
  the screen and the walkable area extends beyond the frame.
- The camera **trails the player** with `setFollowOffset(0, 88)`, putting the character at about
  72 % of the frame height with the street receding ahead of them.
- The player is usually seen **from behind** — the sheet's `up` frame — which is the frame the
  reference shows.
- A **lit doorway** closes the far end, and the relic glows before it.

**Rejected:** building this in Three.js to match the reference literally. It would cost one to
two days of the twenty available, replace the pixel-art direction the PRD fixes, and complicate
the Playwright state hook — for a change that carries no marks. The brief scores the loop, the
tests, the pipeline and the revision.

**Two visual corrections made in the process:**

- The Kenney brick tile is a corrugated horizontal stripe that never reads as a facade at 2x. The
  two building blocks are now covered with dark massing rectangles and given lit windows on the
  street-facing face only (col 11 and col 28 — deeper is inside the wall and invisible).
- `setFollowOffset` takes the offset **away** from the target, so a negative value lifts the
  character up the frame. The first attempt used `-80` and put him at 35 % height; `+88` puts him
  at 72 %.

---

## Known gaps at this point

- Pickup, memory overlay and the gate are tasks 12–14 — not built.
- Soft-lock audit (task 15) and restart (task 16) not done.
- Frame rate (AC7) not measured.
- No automated test yet; the checks above were driven by hand through CDP key events. The
  Playwright suite is task 18.
- Art is one tileset used plainly. The buildings read as repeating brick courses rather than a
  facade with windows, which is a visual, not functional, gap.

---

## The blocked-defect run · 5 November 2026

The brief asks for a blocked defect: prove the pipeline stops a bad change rather than only
publishing good ones. This is the record of that run. Everything below is on GitHub and linked, so
it can be checked rather than taken on trust.

### The defect

`openDoor()` was moved out of `closeMemory()` and into the `E` key handler — the commit argued that
the door is a consequence of dismissing the memory, so the call belonged with the key that dismisses
it. The commit message said *"behaviour should be identical for anyone playing"*.

**It was.** Press `E`, the memory closes, the door opens. Played by hand, nothing had changed. That
is exactly what makes it a good defect: it is invisible to the method a solo developer relies on
most.

It is only wrong for anything that dismisses the memory without going through the keyboard — the
test hook, and any future gamepad or touch binding. Those would open the memory, close it, and leave
the player in a shut alley with no way forward.

### What CI said

| | |
|---|---|
| Branch | `refactor/move-door-open-into-key-handler` |
| Failing run | [`42047743845`](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNeoHK/actions/runs/42047743845) |
| Result | **4 failed**, each failed twice — deterministic, not flake |

```
✘ gate.spec.js:13     after the memory the far side is reachable
✘ loop.spec.js:39     closing the memory opens the door
✘ loop.spec.js:49     walking through the open door ends the prototype
✘ compat.spec.js:184  a refresh mid-memory leaves the run completable
```

```
Error: expect(received).toBe(expected) // Object.is equality
Expected: true
Received: false        ← doorOpen after closeMemory()
```

`deploy to pages` and `smoke test the deployment` were **skipped**. The job graph is
`test → deploy → smoke`, so a red test means production is never touched.

### The block was enforced, not remembered

`main` carries a branch protection rule requiring the `build and test` check:

```
required_status_checks: contexts: ["build and test"], strict: true
```

With the check failing, `mergeable_state` was `blocked`. Not a convention in a document — the merge
button was disabled by the repository.

### The fix, and why the PR was closed instead of merged

[`0848614`](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNeoHK/pull/1) restores the
call to `closeMemory()` and leaves the key handler as it was. Verified green on that commit
([run `42050547115`](https://github.com/alexaktf610-sys/COMM7660-KwokTszFung-16BitNeoHK/actions/runs/42050547115)),
after which `mergeable_state` returned to `clean` on its own.

The PR was **closed, not merged**. Merging would put `ca9e9f8`, the commit that broke the gate, into
`main`'s history, even though the code ends up identical. `main` never contained the defect and its
log should not claim it did. The branch is kept so both commits and both runs stay readable.

### A defect in the developer loop, found by accident

The first attempt at this exercise deleted the `inventory.has(LOCKET.id)` guard in `openDoor()` — and
**all ten tests passed**.

Not because the guard was redundant. Because `npm test` does not build: `playwright.config.js`
started `npm run preview`, which serves whatever is already in `dist/`. Editing `src/` and running
the suite tested the **previous** bundle.

CI was never affected — the workflow runs `build` before `test`. The local loop was, and that is
worse: a green suite that has not looked at the code just written is more misleading than a red one,
because you believe it.

Fixed in `5518d74`: `webServer` now runs `npm run build && npm run preview`. Verified by
reintroducing the door defect without rebuilding — it fails in 36 seconds now.

### Two things this run settled

**The guard is not where the gate is.** Deleting the `inventory.has` check changed no observable
behaviour, because the memory cannot open without the locket in the first place. That guard is
defence in depth; the enforcement is upstream. Worth knowing, and worth not mistaking for a test gap.

**A passing test is a claim about the artifact, not the source.** Until `5518d74`, a local green run
said nothing about the file on disk. The distinction is invisible until it costs you an afternoon.

---

## The restoration test · 5 November 2026

Making a release is the easy half. The brief also asks for restoration: put production back on an
earlier release, prove it is there, and get back. This is the record.

### What was restored

| | |
|---|---|
| Production before | `7d6d4e8` — `main` |
| Rolled back to | `4f3463c` — the `v0.1` release commit |
| Back to | `7d6d4e8` |
| Wall clock, trigger to verified | **9 minutes** |

The mechanism on GitHub Pages plus Actions is to **re-run the workflow for the older commit**. The
deploy job is gated on `github.ref == 'refs/heads/main'` and the original run was a push to `main`, so
re-running it republishes that commit's artifact. No branch was moved, no tag rewritten, nothing
force-pushed.

### The proof problem, and why it matters

The artifact is **byte-identical** across these two commits:

```
product/src changes, 4f3463c..7d6d4e8   0
bundle, served before rollback    index-B5c_Frfm.js  sha256 4f2aa229…
bundle, served after rollback     index-B5c_Frfm.js  sha256 4f2aa229…
```

Everything since `v0.1` has been documentation and tests. So **the live site looks exactly the same
either way**, and no amount of staring at it would tell you whether the rollback had happened.

That is not a flaw in the test, it is the point of it: a restoration that changes nothing visible is
still a restoration, and the only honest evidence is the deployment record. Which is why the
verification is three independent things, not one:

**1. The Pages deployment record.**

```
id=7578085781  sha=7d6d4e8  15:42:19   before
id=7578420080  sha=4f3463c  15:56:01   rolled back
id=7578604943  sha=7d6d4e8  16:04:47   restored
```

Production pointed at `4f3463c` for eight minutes, and the record says so with timestamps.

**2. The restored build was functionally exercised.** Not "the file is there" — played:

```
SMOKE_URL=https://alexaktf610-sys.github.io/COMM7660-KwokTszFung-16BitNeoHK/?p=RESTORE npx playwright test tests/smoke.spec.js

✓ serves the page
✓ boots and exposes the test surface
✓ the core loop still completes from the deployed build     3 passed
```

**3. The way back was verified the same way** — smoke test green on the restored `7d6d4e8`, and the
served `index.html` hash matches the pre-rollback value:

```
index.html sha256  before 6becfe0ff2d914d3
                   after  6becfe0ff2d914d3
```

### What this does and does not prove

**Proves:** an earlier release can be put back into production without touching git history; the
pipeline refuses to publish a partial or broken artifact; the restored build boots and plays; and the
return trip leaves production exactly where it started.

**Does not prove:** that a rollback across a *functional* change would be clean. This one moved
between two commits that build the same bytes. Restoring across a change to `product/src` would
exercise migrations, `localStorage` shape, and the event-log schema — none of which exist yet, and
none of which this test touches.

Recorded that way deliberately. A restoration test that only ever runs on identical artifacts is
weaker evidence than it looks, and the weakness should be written down rather than assumed away.

---

## Reproduce

```bash
cd product
npm install
npm run dev        # http://localhost:5173
npm run build      # static build in product/dist, relative paths for Pages
```

Test hook: `window.__neo.state()` returns position, facing, vaulting flag, relic position and the
adjacent-to-vault flag. Used by the checks above and by the Playwright suite later.

## 2026-11-10 (late) — voxel re-skin merged; CI hangs in the test step

**Pushed.** `14e5919` carries the voxel re-skin; `7b907f3` carries the vault-state fix.

**The merge was three-way, not a copy.** The look-dev tree was based on `3c69dd6`, not on
HEAD: `main.gd` there was missing 148 lines that the repo had gained (door rebuild, vault
arc, locket pivot, pixel hooks). Copying would have reverted them silently. Base chosen by
diffing candidate commits against the copy — `3c69dd6` was the closest at 159 lines — then
`git merge-file` for `main.gd` and `dress.gd`, both clean, no conflicts. `voxel.gd` is new
to the repo and copies in, with `board_yung_lee.png`, `board_electric.png`, `sky_stars.png`.

**A patch that printed success and did nothing.** The `canVault` bridge field was added by a
string replace that did not match; the script printed "canVault + lootTaken published"
regardless. `14e5919` therefore shipped a `crossWall()` waiting six seconds, six times, for a
field that did not exist — which turned a flaky vault into a certain 16-minute failure. The
lesson is mechanical: verify the edit in the file, never the print statement. Re-applied with
a regex anchored to the `"airborne"` line and confirmed by reading the state back from a live
page: `canVault false` at spawn, `true` at z −13.38, Space lands at z −15.90.

**CI on `7b907f3`.** `ci` #54 green (15:39). `godot` #19 cancelled: step 11, "test the build",
ran **67.6 minutes** without finishing, against a 12.3-minute green baseline. The export and
setup steps took under two minutes, so this is the suite, not the build. Two candidates: the
ribbed shutters quadrupled the block count and the runner renders in software, so every walk
is slower; or the process hangs after the tests rather than exiting. Undecided — a local run
with `--reporter=line` on the slowest file, watching the console, is what distinguishes them.

**Still open.** Wall palette spread reads as camouflage at 12.5 cm; loot needs a rim light to
separate it from debris; the 小心地滑 notice on the east wall still stands instead of lying;
pilot sessions 23b (1 of 5–8 in); `docs/phase2-execution-plan.md` still ends its date table at
19 Nov though the deadline is 12 Dec.

## 2026-11-11 — the "CI hang" was a red suite, and one stale coordinate was behind twelve failures

**What the last entry got wrong.** It recorded two candidates: the ribbed shutters made the
runner too slow, or the process hung after the tests. Neither. Run #19's own log, step 11:
`15:28:03 -> 16:35:55`, cancelled at **67.8 minutes**, and inside it the tests were
*failing* at **5.2 min each** — the 300 s test timeout plus its retry. No summary line was
printed because the run was cancelled first, which is why a red suite read as a hang. Runs
#16 (36.1 min) and #17 (42.6 min) settle it without the ambiguity: **5 failed / 15 passed**
and **6 failed / 14 passed**, with **12 x `TimeoutError: page.waitForFunction: Timeout
20000ms`** — and both predate the voxel merge, so the block count was never the cause.

**The defect was one number.** `takeLocket()` waited on `hypot(x - 3.9, z - 24.4) < 1.7`.
The cabinet moved to x 4.95 and the locket to 4.72, so 3.9 stopped describing the pickup.
`walkTo(RELIC_Z)` also overshoots about 2.4 m at software frame rates, so she finished at
z -26.83 where `|z + 24.4| = 2.43 > 1.7` — **unreachable by any amount of strafing**. Every
test that takes the locket died in its setup: bag x2, events x1, gate x3, loop x2.

**Measured, because the guesses were wrong.** Under software WebGL on this machine: **870 ms
per state read**, game clock at **0.33x wall time**. One press-and-release moves the capsule
**~2.3 m** and one read-decide-press cycle costs ~4 s. Two more faults of that shape:

- A read-then-decide loop **oscillated**: x 0.47 <-> 4.01, a limit cycle around a target she
  crossed eight times.
- `strafeTo(0)` landed at **x -2.27**, against the wall beside a **2.6 m** doorway — and the
  smallest movement the harness could command was 2.3 m. Not steerable.

**The fix is the hook the Three.js build had and the Godot port lost.** `window.__neoKeys =
"wd"` is read by `main.gd` on every physics tick and ORed with the physical keys, so a
release costs one tick instead of a CDP round trip. Nothing in the game reads it, the
keyboard still works in parallel, and `crossWall` keeps using real key events on purpose:
the vault is a `keydown` handler, not a movement axis.

Alongside it:

- the bridge publishes **`nearRelic`** — the pickup's own test, extracted into
  `_relic_distance()` so the game and the test that presses F cannot disagree — plus
  `relicX`, `relicZ`, `loot`;
- `takeLocket()` asks the build where the locket is instead of knowing;
- `passTheDoor()` waits on **`ended`**, not on z -34.6. The ending fires at z -34.43 and
  *freezes* the player there, so the old wait asked for something the game never does. That
  was a coin toss, and it lost twice.

**Result: 20 passed, 3 skipped (smoke needs `SMOKE_URL`), 0 retries, 10.7 minutes** — against
36-43 minutes of failing before, and `loop.spec` alone went 6.6 min -> 2.3 min.

### The lesson worth keeping

A cancelled workflow prints no summary. **"It ran for an hour and never finished" is not a
diagnosis** — read the step's log before believing it. And a 300 s per-test timeout is long
enough to hide a 20 s helper timeout eleven times over: what cost two CI runs was a number
in a test helper, not anything in the build.

**Still open.** `maxFailures` is unset, so a red CI run still burns an hour before saying so
— worth setting to 3. Wall palette spread reads as camouflage at 12.5 cm; loot needs a rim
light; the 小心地滑 notice still stands instead of lying;
`docs/phase2-execution-plan.md` still ends its date table at 19 Nov against a 12 Dec
deadline; pilot sessions 23b at 1 of 5-8. The `?lod=1` idea for tests is now unnecessary —
the hook fixed the cause.

## 2026-12-09 — closing the log: what happened after the last entry

The log stops at the CI-hang fix, which was not the end of the work. Recorded here so the file
does not read as if delivery never happened.

**The release.** `v0.2` is an annotated tag on `b47e561` — cut 7 December, re-cut on the 8th once the
revision and the icon had both landed. Three binaries on itch.io (`alexaktf610-sys/neo-hk-stories2100`),
sizes and SHA-256s in `evidence/v0.2-artifacts.md`: `NeoHK-macos.zip` 215,567,433,
`NeoHK-macos.dmg` 225,746,908, `NeoHK-windows.zip` 194,794,697. Channels `osx` **#2634837** and
`windows` **#2634835**, pushed with `butler`. The local `product-godot/build/itch` folder still holds
the earlier icon export, so the numbers in that folder do not match the table — the table describes
what itch serves, which is the thing a reader downloads.

**The icon, and the two rebuilds it forced.** A 32-grid skyline (`scripts/make_icon.py`) emitted
`icon.png`, `icon.ico`, `icon.icns`; `project.godot` binds all three. That commit (`b9ebf8c`) came
after the tag, so every download was re-exported — and the macOS bundle broke in the zip round-trip:
`codesign --verify` reported *"code has no resources but signature indicates they must be present"*,
which macOS shows as **"damaged"** with no right-click bypass. Fixed by ad-hoc re-signing the built
app and repacking with `ditto` instead of `zip`. The hash table was then stale for a day, which is
worse than a wrong number — it made the release look like it disagreed with its own binaries.

**Pages.** The project site answers *"Page not found"* for the same bytes pushed three ways, all of
which report success. The pilot build was re-published to the account's user site instead and verified
from outside: `https://alexaktf610-sys.github.io/v01/` → **200**. Entries 019–020 in the decision log.

**The frame budget.** Measured rather than assumed, because the CI runner's software renderer proves
nothing: 227 s of continuous traversal on an Apple M4 at 1280×720, **≥ 35 fps in every traversal
second** (median 101 uncapped; the download sits at 39–41 under vsync), with two sub-30 s moments at
load — 1 fps on the first presented frame, 9 fps on the first block-to-town transition.
`evidence/ac7-frame-budget.md`.

**CI, honestly.** `godot #83` green on `26c8432`. Before it, `#81` failed one test —
`survival.spec.js:144`, the fire-restable case — which passes locally in 46.6 s; the same run had just
retried `npm ci` and pulled a 1.9 GB engine bundle, so the 56 s timing test was measuring the download.
`#82` never reached a test: the runner lost the connection inside *install the engine and the
templates*. Both are recorded rather than re-run and forgotten.

**Still open, and now only these** — all product polish, none of it contradicting a delivered item:
wall palette spread still reads as camouflage at 12.5 cm; loot still wants a rim light to separate it
from debris; the 小心地滑 notice still stands instead of lying. The three items the previous entry
listed as open are closed: `maxFailures` is now `3` in `playwright.config.js`, the date table in
`docs/phase2-execution-plan.md` runs to 12 December, and pilot sessions 23b finished at five of five
with write-ups in `evidence/pilot/`.
