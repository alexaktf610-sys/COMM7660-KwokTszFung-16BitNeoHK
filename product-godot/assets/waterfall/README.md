# Pixel Waterfall 3D

**Pixel Waterfall 3D** is a stylized Godot 4.4+ asset for creating pixelated 3D waterfall effects.

It uses a shader-driven waterfall sheet, layered color patterns, edge tinting, and simple splash particles to create a charming low-res waterfall look for stylized 3D games.

The asset is designed to be easy to drag into a scene, customize from the Inspector, and reuse across different environments.

---

## Features

- Reusable `PixelWaterfall3D.tscn` scene
- Pixelated animated waterfall shader
- Adjustable waterfall width and height
- Custom base, inner streak, highlight, and edge colors
- Flow speed control
- Pixel resolution control
- Detail scale control for denser or simpler waterfall patterns
- Big and small splash particle systems
- Splash color, amount, width, and size controls
- Render priority controls for transparent scene conflicts
- Built-in visual presets:
  - Default
  - Small
  - Wide
  - Magic
  - Toxic
- Example scenes included

---

## Quick Start

1. Copy the `pixel_waterfall` folder into your Godot project.
2. Drag `PixelWaterfall3D.tscn` into a 3D scene.
3. Select the root `PixelWaterfall3D` node.
4. Choose a preset or customize the Inspector values manually.
5. Position the root node where the top of the waterfall should begin.

The root `PixelWaterfall3D` node acts as the waterfall’s top anchor. The waterfall drops downward from that point.

You should usually customize the root node, not the internal child nodes.

## Folder Structure

```text
pixel_waterfall/
├── docs/
│   └── README.md
├── examples/
│   ├── Example_BasicWaterfall.tscn
│   └── Example_PresetGallery.tscn
├── materials/
├── particles/
├── scripts/
├── shaders/
└── PixelWaterfall3D.tscn
```
---

## Main Scene

Use this scene as the main asset:

```text
pixel_waterfall/PixelWaterfall3D.tscn
```

Drag or instance this scene into your own 3D scene.

## Example Scenes

### `Example_BasicWaterfall.tscn`

A simple test scene showing one waterfall in a basic environment.

### `Example_PresetGallery.tscn`

A gallery scene showing the included presets side by side.

These scenes are meant to demonstrate usage and provide starting examples. They are intentionally simple.

---

## Inspector Controls

### Preset

The `Preset` dropdown applies a complete starting look.

Available presets:

- `Custom`: Does not automatically apply a preset.
- `Default`: Standard blue pixel waterfall.
- `Small`: Smaller waterfall with reduced splash.
- `Wide`: Larger waterfall with more detail and splash.
- `Magic`: Blue/purple magical waterfall style.
- `Toxic`: Bright green acidic waterfall style.

After choosing a preset, you can still manually adjust the other Inspector values.

---

### Shape

#### `Width`

Controls the width of the waterfall sheet in 3D units.

#### `Height`

Controls how far the waterfall drops downward from the root node.

---

### Layering

#### `Back Layer Offset`

Offsets the rear water layer slightly behind the front layer.

This helps create a subtle sense of depth.

#### `Splash Z Offset`

Moves the splash particles slightly forward or backward.

This can help with visual layering depending on your camera angle or scene setup.

---

### Water Style

#### `Base Color`

The main body color of the waterfall.

#### `Inner Streak Color`

The color of larger internal falling streak shapes.

This usually works best as a slightly darker or more saturated version of the base color.

#### `Bright Streak Color`

The color of bright falling highlight streaks.

For natural water, this is usually white or pale blue. For magical or toxic effects, it can be more stylized.

#### `Edge Color`

The color used for the side tint or glow along the waterfall edges.

#### `Edge Brightness`

Controls how strong the edge tint appears.

Higher values make the waterfall edges brighter and more noticeable.

#### `Edge Width`

Controls how far the edge tint reaches inward from the waterfall sides.

Higher values make the side tint wider.

#### `Flow Speed`

Controls the speed of the falling water animation.

#### `Pixel Resolution`

Controls how chunky or fine the pixel grid appears.

Lower values create larger, chunkier pixels. Higher values create finer pixel detail.

#### `Detail Scale`

Controls how dense the internal waterfall pattern is.

Higher values create more streaks and pattern detail. This is useful for larger waterfalls that need more visual density.

#### `Opacity`

Controls the overall transparency of the waterfall sheet.

---

### Splash

#### `Splash Enabled`

Turns the splash particle systems on or off.

#### `Big Splash Amount`

Controls the number of larger foam-like splash particles.

#### `Small Splash Amount`

Controls the number of smaller spray particles.

#### `Big Splash Color`

Controls the color of the larger splash particles.

#### `Small Splash Color`

Controls the color of the smaller spray particles.

#### `Splash Width Multiplier`

Controls how wide the splash emission area is compared to the waterfall width.

A value of `1.0` roughly matches the waterfall width. Higher values make the splash spread wider.

#### `Big Splash Size`

Visual size multiplier for the larger splash particles.

This changes the drawn particle size without changing the emitter’s movement.

#### `Small Splash Size`

Visual size multiplier for the smaller splash particles.

This changes the drawn particle size without changing the emitter’s movement.

---

### Rendering

Because Pixel Waterfall 3D uses transparent materials, render priority can matter when the waterfall overlaps with other transparent objects.

#### `Water Render Priority`

Controls the render priority for the waterfall sheet materials.

Default: `-1`

#### `Big Splash Render Priority`

Controls the render priority for larger splash particle materials.

Default: `1`

#### `Small Splash Render Priority`

Controls the render priority for smaller splash particle materials.

Default: `2`

A useful default order is:

```text
Background transparent planes: -10
Waterfall sheet: -1
Big splash particles: 1
Small splash particles: 2
```

---

## Transparency Notes

Pixel Waterfall 3D uses transparent shader and particle materials.

If another transparent object appears incorrectly in front of the waterfall, try adjusting render priorities.

For example, large transparent background planes, cloud layers, fog cards, or sky effects may need lower render priority values, such as:

```text
-10
```

The waterfall and splash particles should generally use higher render priorities than large background transparency effects.

---

## Recommended Workflow

1. Instance `PixelWaterfall3D.tscn`.
2. Choose the closest preset.
3. Adjust `Width` and `Height`.
4. Tune `Pixel Resolution` and `Detail Scale`.
5. Adjust splash amount, width, and size.
6. If transparent objects overlap incorrectly, adjust render priority.

---

## Current Limitations

This MVP version focuses on vertical waterfall sheets.

Currently not included:

- Fountain arcs
- Curved waterfall meshes
- River or stream cards
- Pipe pour variants
- Audio hooks
- Collision
- Realistic water simulation

These may be added in future versions.

---

## Compatibility

Made for **Godot 4.4+**.

The asset was developed in Godot 4 using a stylized 3D workflow.

---

## Suggested Use Cases

Pixel Waterfall 3D is best suited for:

- Stylized 3D games
- Pixelated 3D worlds
- Cozy adventure games
- Retro-inspired environments
- Fantasy waterfalls
- Magical liquid effects
- Toxic or sci-fi liquid effects

It is not intended to be physically realistic water.

---

## Notes for Editing

The root `PixelWaterfall3D` script is designed to act as the public control panel.

The internal nodes include:

- `WaterPlane`
- `BackWaterPlane`
- `FoamPlane`
- `SplashBigParticles`
- `SplashSmallParticles`
- `ImpactMarker`

For most use cases, customize the exported Inspector controls on the root node instead of editing internal child nodes directly.

---

## Credits

Created for the **Sospeero** project.

Pixel Waterfall 3D was designed as a reusable stylized waterfall asset for Godot.
