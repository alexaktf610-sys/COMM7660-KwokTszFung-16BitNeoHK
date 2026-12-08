# Asset Inventory — Phase 2

**Product:** 16-Bit Neo HK · **Phase:** 2 · **Started:** 30 October 2026

Every asset used in the prototype is listed here with its source, licence and the part of the
product it covers. Nothing enters `product/assets/` without a row in this table.

> **Scope: this file records the Three.js build (`v0.1`) only.** The Godot build (`v0.2`) imports
> seventeen itch.io packs — buildings, the minimarket props, trees, rocks, the weather toolkit, the
> waterfall shader — and those are recorded in [`../LICENSES.md`](../LICENSES.md) § *Phase 2 packs*,
> not here. Keeping two lists with different rules is worse than one list with a scope note, so the
> licences live in one place and this file says where they are. Five of those packs state no licence;
> that is flagged there rather than assumed away.
>
> Read the sentence above literally: **the Kenney position below describes `v0.1`.** `v0.2` is not
> Kenney-only, and a reader who took this page as the whole rights record would be misled.

---

## Licence position

All game art in this project comes from **Kenney** (Kenney Vleugels), released under
**Creative Commons Zero (CC0 1.0)** — public domain.

Kenney's own statement, retrieved 30 October 2026 from <https://kenney.nl/support>:

> *"Yes, all game assets on the asset pages are public domain licensed (CC0). You're free to use
> them, even in commercial projects."*
>
> *"Attribution is not required, but if you choose to give credit you can do so by mentioning
> 'Kenney'. Do not use our logo, as it is reserved for official projects by our studio."*

CC0 imposes no attribution or share-alike condition, so no licence conflict arises with a graded
academic submission. Credit is given anyway, below, because the source should be traceable.

**Two packs, not ten.** Both are 16 × 16 and by the same artist, so tiles align and the palette is
consistent. Mixing packs with different tile grids is the fastest way to make a pixel-art build
look incoherent.

---

## Sourced assets

| # | Pack | Source | Licence | Tile size | Files | Covers |
|---|---|---|---|---|---|---|
| A1 | **RPG Urban Pack** (v1.0, 2019) | <https://kenney.nl/assets/rpg-urban-pack> | CC0 1.0 | 16 × 16 | 480 | The ruin district — road and pavement tiles, building exteriors, vehicles, urban props |
| A2 | **Roguelike/RPG Pack** (v1.0, 2015) | <https://kenney.nl/assets/roguelike-rpg-pack> | CC0 1.0 | 16 × 16 | 1,700 | Character sprites, item and loot sprites (the relic), furniture, UI panels for the memory overlay |

Both downloaded 30 October 2026. Original archives are kept outside the repository to avoid
committing multi-megabyte packs; only the individual tiles actually used are copied into
`product/assets/`, each recorded below as it is added.

---

## Assets actually used

*Filled in as tiles are added to the build. An asset not listed here is not in the product.*

| Asset file in `product/public/assets/` | From | Used for |
|---|---|---|
| `asphalt.png` | A1, tile `441` (mean 91, 97, 119) | The road surface, tiled across the alley floor |
| `paving.png` | A1, tile `109` (mean 195, 184, 157) | Kerbside paving strips |
| `relic.png` | **Drawn in-house** at 16 × 16 | The locket: gold rectangle, chain loop, faded photo |
| `player.png` | **Drawn in-house** at 32 × 48, 4 directions × 3 frames | The scavenger: dark tied-back hair, dirty scarf, patched olive field jacket, stained shirt, black cargo trousers, gloves, canvas pack |

Tile indices were chosen by measuring each tile's colour variance rather than by eye — the
flattest tiles are the seamless grounds. Earlier guesses `36` and `110` turned out to be a wall
and a shopfront, which is why the first 2D build looked striped.

**The brick tile is not used.** `45` is a corrugated horizontal stripe that reads as sheet metal at
any tiling scale; the building walls in the 3D build are plain concrete massing with lit windows
instead. Recorded so it is not tried again.

---

## Drawn in-house · 30 October 2026

Generated with PIL (`~/.hermes/cache/scratch/gen_hk_assets.py`, outside the repo) to match the PM's
reference: a public-housing estate at sunset.

| File | What it is | Why in-house |
|---|---|---|
| `sky.png` | 1024 × 512 sunset gradient — violet → coral → orange, with a sun disc and warm cloud bands | No CC0 sky matched the reference's palette |
| `sign_estate.png` | Vertical 華輝樓, red on dark, weathered | Signage is the signature of the setting; it had to be specific |
| `sign_warning.png` | Vertical 小心墜物 ("beware falling objects") | Same |
| `sign_shop.png` | Vertical 茶餐廳 ("cha chaan teng") on a red ground | Same |
| `vine.png` | 64 × 256 hanging vine strip with alpha | Pack had no overgrowth |
| `laundry.png` | 256 × 48 washing line with five garments | Pack had no laundry |
| `relic.png` | 16 × 16 locket: gold rectangle, chain loop, faded photo | Nothing in any pack is a rectangle locket |

Glyphs are rendered with `STHeiti Medium` from macOS, so they are real characters rather than
shapes standing in for text.

---

## Not sourced — built in-house

| Item | Why in-house |
|---|---|
| Memory-sequence text | Written for this project; the relic lore is original |
| Level layout | Authored in Tiled / the engine's tilemap, not from a pack |
| Colour grading and palette shifts | Applied in the engine to place the district in a night-rain palette |

---

## Rules for adding an asset

1. Confirm the source page states a licence that permits academic, non-commercial redistribution. For
   `v0.1` that was CC0 throughout; for the Godot build read the terms recorded in
   [`../LICENSES.md`](../LICENSES.md) — several of those packs are *not* CC0, and five state no licence
   at all.
2. Add the row above **before** the file lands in `product/assets/`.
3. Keep the original archive name and download date.
4. Never add an asset whose licence is unclear — a placeholder is better than an unclear right.

---

## Attribution

Art: **Kenney** (<https://kenney.nl>) — CC0 1.0. Credit offered voluntarily.

## Audio

| File | Source | Licence | Notes |
|---|---|---|---|
| `retro-dreamscape.mp3` | *Retro Dreamscape* — Twin Musicom | CC BY 4.0 | 3:16, 7.5 MB, unaltered. Looped at 34 % volume, faded in over 2.2 s. Full attribution in `LICENSES.md` |

The track does not preload: it is 7.5 MB, and a pilot participant should see the game before the
browser downloads a song. It starts on the first keypress or click, because browsers refuse audio
until the page has been interacted with.
