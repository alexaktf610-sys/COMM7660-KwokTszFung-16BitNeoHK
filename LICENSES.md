# Asset licences

Every third-party asset in this project, its licence, and what that licence requires. The project
itself is student coursework for COMM7660 at HKBU.

---

## Retro Dreamscape — Twin Musicom

Used as the game's looping soundtrack.

> **Retro Dreamscape** by **Twin Musicom** is licensed under a
> [Creative Commons Attribution 4.0 International licence](https://creativecommons.org/licenses/by/4.0/).

| | |
|---|---|
| **Title** | Retro Dreamscape |
| **Artist** | Twin Musicom — [twinmusicom.org](http://www.twinmusicom.org) |
| **Licence** | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| **Source** | `http://www.twinmusicom.org/song/283/retro-dreamscape` |
| **File** | `product/public/assets/retro-dreamscape.mp3` |
| **Duration** | 3:16 (196 s) |
| **Modifications** | None. The file is unaltered. Played at 34 % volume, looped, faded in over 2.2 s |

### What CC BY 4.0 requires

1. **Attribution** — credit the creator, name the licence, link to it. Done above, and in the game's
   [`README.md`](README.md).
2. **Link to the material** — the Source link is supplied above.
3. **Indicate changes** — none were made; the file is byte-identical to the download.
4. **No additional restrictions** — nothing in this project adds legal or technical terms to the track.

The licence permits commercial use and adaptation. It is irrevocable: once granted, a later change of
heart by the licensor does not withdraw it.

### Note on the source link — read this before citing it

**The artist's domain no longer belongs to the artist.** As of 4 November 2026,
`http://www.twinmusicom.org/song/283/retro-dreamscape` returns `HTTP 200` after redirecting to
`https://xoilaczcl.tv/`, an unrelated Vietnamese sports-streaming site. `www.twinmusicom.org` returns
`301 Moved Permanently` to the same place.

The source URL is reproduced above exactly as it was supplied, because altering an attribution field
would be worse than reporting its state. But it is not a working link to the track, and a reader
following it will not find Retro Dreamscape.

**This does not invalidate the licence.** The work was published under CC BY 4.0 at the time, and that
grant is irrevocable. What it does mean is that the *provenance* of this particular file now rests on
the download itself rather than on a live source page. If the track's origin is ever questioned, the
honest answer is: it was obtained from the artist's site while that site was still the artist's, and
the domain has since lapsed.

If a citable copy is needed later, check the Internet Archive for a snapshot of
`twinmusicom.org/song/283/retro-dreamscape`, and record the snapshot URL here.

---

## Everything else

The rest of the project's assets — the alley textures, the character sheet, the locket illustrations,
the backpack — are listed with their provenance in [`media/asset-inventory.md`](media/asset-inventory.md).

**Kenney urban pack** — CC0 1.0, public domain. No attribution required; credited anyway.
**In-house art** — generated for this project (sky gradient, signage, shutters, moss, vines, laundry,
grime, stains, the character sheet). Not third-party.

---

## Fonts

The title menu uses **KenPixel** (`assets/fonts/kenpixel.ttf`), which is embedded in both the web
shell and the native build.

| | |
|---|---|
| **Font** | KenPixel, by Kenney |
| **Copyright** | Kenney, 2011 (from the font's own name table) |
| **Licence** | Creative Commons Attribution Share Alike 3.0 — <https://creativecommons.org/licenses/by-sa/3.0/> |
| **Condition** | The font must be credited wherever it is redistributed, and the font file itself stays under CC BY-SA. The game's own art and code are unaffected by the share-alike clause. |

Credit as it appears in the game: `Title font KenPixel — Kenney · CC BY-SA 3.0`.

The rest of the UI uses the engine's built-in font; no system stacks are relied on any more.

## Phase 2 packs — the Godot build

The Three.js build (`v0.1`) is Kenney CC0 throughout. The Godot build (`v0.2`) is not: it imports
seventeen itch.io packs. Each is listed below with its licence **as stated on its own page**, read on
8 December 2026. Five of them state no licence at all — that is recorded rather than smoothed over,
because "no licence" is not the same as "free", and a marker checking the rights record should see the
gap where it is.

| # | Pack | Author | Licence as stated | Conditions that matter | Note |
|---|---|---|---|---|---|
| P1 | [City Background](https://pixelando-art.itch.io/city-background) | pixelando_art | Commercial use allowed | Credit **required**; no resale or redistribution of the pack even modified | 5 parallax sprites, 512×128 |
| P2 | [Textures](https://piiixl.itch.io/textures) | piiixl | Free for commercial use | No resale/redistribution as-is; attribution not required | 16×16 seamless tiles |
| P3 | [Rocks — natural low-poly props](https://almighty-assets.itch.io/rocks-natural-3d-low-poly-props) | Almighty Assets | Free and commercial use, modification allowed | Credit appreciated, not required; no redistribution or resale | |
| P4 | [Metal Trash 3D Model](https://some-name.itch.io/metal-trash-3d-model) | Ivan P. | **None stated** | — | Uses Screaming Brain Studios textures (CC0, P15) |
| P5 | [LIMESTAIR — 500 PSX building assets](https://najjar320.itch.io/limestair-psx-buildings) | najjar320 | **Paid, US$8**, commercial use after purchase | No redistribution of the pack, including repackaged | Purchased; licence terms in the download |
| P6 | [In memory of Rain](https://vsigos.itch.io/in-memory-of-rain) | Vsigos | **None stated** | — | picoCAD jam entry |
| P7 | [Godot 4 Weather & Atmosphere Toolkit](https://rastalr.itch.io/godot-4-weather-atmosphere-toolkit) | RastalR | Commercial use and modification | No redistribution as a standalone toolkit or competing product | v1.0.1. Discloses AI-assisted production |
| P8 | [Buildings and Streets Pack](https://dream-search-repeat.itch.io/buildings-and-streets-pack) | dream-search-repeat | CC0 / public domain | None | Textures also CC0, per the author |
| P9 | [Pixel Speech Bubbles](https://aspecsgaming.itch.io/pixel-speech-bubbles) | Aspecs Gaming | **None stated** | — | 16 px tilemap, single- and multi-line |
| P10 | [sky](https://gamer247.itch.io/sky) | gamer247 | **None stated** | — | 5 images, ~6 KB each |
| P11 | [Low Poly Town Store](https://t-allen-studios.itch.io/low-poly-town-store-1) | T Allen Studios | Personal and commercial use | Credit not required; no redistribution | |
| P12 | [Retro 90s Convenience Store Props](https://kisworoo.itch.io/free-retro-90s-convenience-store-minimarket-props-12-assets) | Kisworo / Dell Create | Free for personal and commercial projects | Credit appreciated, not required; no resale or redistribution as standalone assets | 12 props + floor texture. Discloses AI-assisted (procedural Blender) |
| P13 | [Playground — low-poly assets](https://tapdig.itch.io/kids-park-low-poly-assets) | peste (tapdig) | **CC0 1.0** | None | 7 objects |
| P14 | [Forest Vol.1](https://tempisq.itch.io/forest-vol1) | tempisq | Royalty-free, commercial use allowed | Terms in `LICENSE.txt` in the download | Discloses AI-assisted |
| P15 | [Isometric Floor Tiles](https://screamingbrainstudios.itch.io/isotilepack) | Screaming Brain Studios | **CC0 1.0** | Credit welcome, never required | 1,008 tiles |
| P16 | [3D Trees Pack](https://mehrasaur.itch.io/trees-pack-3d) | mehrasaur | **CC0** | None | |
| P17 | [Pixel Waterfall 3D](https://sospeero.itch.io/pixel-waterfall-3d) | Sospeero | **None stated** | — | Godot 4.4+ shader asset, v0.1.0 |

### What the five "none stated" packs mean

P4, P6, P9, P10 and P17 carry no licence text on their pages. Under copyright that is the default
position: **no permission granted**, which is stricter than a restrictive licence, not looser. They are
inside the builds distributed on itch.io and attached to the release, so the options are to ask each
author for written permission, replace them, or accept the risk knowingly — and say so. Contacting an
author costs one message; guessing costs the whole submission. **Not resolved as of this list.**

Attribution as it should appear in the game's credits for the packs that require it: `pixelando_art`
(P1) is the only one where credit is a condition rather than a courtesy. The rest ask for nothing, and
are credited anyway in the title screen's `CREDIT` list.

---

*Last reviewed: 7 December 2026.*
