# Asset Inventory — Phase 2

**Product:** 16-Bit Neo HK · **Phase:** 2 · **Started:** 30 October 2026

Every asset used in the prototype is listed here with its source, licence and the part of the
product it covers. Nothing enters `product/assets/` without a row in this table.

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

| Asset file in `product/assets/` | From | Used for |
|---|---|---|
| _(pending first build)_ | | |

---

## Not sourced — built in-house

| Item | Why in-house |
|---|---|
| Memory-sequence text | Written for this project; the relic lore is original |
| Level layout | Authored in Tiled / the engine's tilemap, not from a pack |
| Colour grading and palette shifts | Applied in the engine to place the district in a night-rain palette |

---

## Rules for adding an asset

1. Confirm the source page states **CC0** (or a licence that permits academic, non-commercial
   redistribution).
2. Add the row above **before** the file lands in `product/assets/`.
3. Keep the original archive name and download date.
4. Never add an asset whose licence is unclear — a placeholder is better than an unclear right.

---

## Attribution

Art: **Kenney** (<https://kenney.nl>) — CC0 1.0. Credit offered voluntarily.
