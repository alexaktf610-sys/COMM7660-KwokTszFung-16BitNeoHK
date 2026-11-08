extends RefCounted
## The dressing pass — task 1 of the Godot port.
##
## v0.1's world.js is 608 lines, and most of it is not geometry: it is the block
## reading as a block. This mirrors that vocabulary rather than inventing a
## different place — same colours, same ceiling breaks, same shopfront strip, same
## laundry, same sodium lamps, same wardrobe on its back.
##
## Everything is built from primitives deliberately. The 3D build already
## established that plain coloured boxes read correctly once the light is right;
## the engine's job here is shadows and shafts, not models.

const TEAL := "5c8a80"
const TEAL_DARK := "3d6a62"
const TEAL_DEEP := "22403c"
const CONCRETE := "8f8471"
const CONCRETE_DARK := "736a5c"
const RUST := "8a4a2c"
const FRAME := "5f5648"
const DARK := "1b2226"
const DIRT := "2a2f31"

const STREET_HALF := 5.5
const Z_SOUTH := 2.0
const Z_DOOR := -33.0
const CEIL_Y := 8.2
const HOLE_Z := [-4.0, -11.0, -19.0, -24.0]
const HOLE_HALF := 1.9

var root: Node3D

func build(parent: Node3D) -> void:
	root = parent
	_facades()
	_ceiling_and_shafts()
	_shopfronts()
	_laundry()
	_lamps()
	_ground_detail()
	_far_glow()

# ── helpers ──────────────────────────────────────────────────────────────────
func _mat(col: String, rough := 0.95, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col)
	m.roughness = rough
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = Color(col)
		m.emission_energy_multiplier = emit
	return m

func box(size: Vector3, pos: Vector3, col: String, rough := 0.95, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(col, rough)
	mi.position = pos
	if rot != Vector3.ZERO:
		mi.rotation = rot
	root.add_child(mi)
	return mi

func glow_box(size: Vector3, pos: Vector3, col: String, energy := 2.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(col, 0.4, energy)
	mi.position = pos
	root.add_child(mi)
	return mi

# ── the two blocks ───────────────────────────────────────────────────────────
func _facades() -> void:
	var z_mid := (Z_SOUTH + Z_DOOR) * 0.5
	var z_len := abs(Z_DOOR - Z_SOUTH) + 6.0

	for side in [-1.0, 1.0]:
		var face: float = side * (STREET_HALF + 0.02)

		# window rows, dark recesses in the teal
		for row in [[3.7, 1.15], [6.85, 1.15]]:
			var y: float = row[0]
			var h: float = row[1]
			var z := Z_SOUTH + 1.0
			while z > Z_DOOR - 2.0:
				box(Vector3(0.10, h, 0.92), Vector3(face, y, z), DARK, 0.85)
				# the mullion, so it reads as a window and not a hole
				box(Vector3(0.12, h, 0.07), Vector3(face, y, z), FRAME, 0.9)
				box(Vector3(0.12, 0.07, 0.92), Vector3(face, y, z), FRAME, 0.9)
				z -= 2.35

		# balcony ledges under each row
		for y in [3.05, 6.2]:
			box(Vector3(0.95, 0.22, z_len), Vector3(side * (STREET_HALF - 0.42), y, z_mid), CONCRETE_DARK, 0.98)

		# parapet at the top
		box(Vector3(0.55, 0.5, z_len), Vector3(side * (STREET_HALF - 0.18), CEIL_Y + 0.1, z_mid), TEAL_DEEP, 0.98)

		# water tanks on the roofline
		for i in range(3):
			var tz := -28.0 + float(i) * 9.0
			box(Vector3(0.9, 1.0, 0.9), Vector3(side * (STREET_HALF - 1.4), CEIL_Y + 0.75, tz), "6e6a62", 0.9)

		# drainpipe, full height, catching the light
		for pz in [-9.5, -22.5]:
			box(Vector3(0.12, CEIL_Y, 0.12), Vector3(side * (STREET_HALF - 0.08), CEIL_Y * 0.5, pz), RUST, 0.95)

		# staining down the wall below the balconies
		for sz in [-7.0, -16.0, -25.0]:
			box(Vector3(0.04, 2.2, 0.7), Vector3(side * (STREET_HALF - 0.02), 1.6, sz), "4a5a52", 1.0)

# ── the ceiling and the light that comes through it ──────────────────────────
func _ceiling_and_shafts() -> void:
	var z_start := Z_SOUTH + 2.0
	var z_end := Z_DOOR - 1.0
	var seg_start := z_start

	# the slab, broken into segments so the holes are real gaps
	var cuts: Array = []
	for hz in HOLE_Z:
		cuts.append([hz - HOLE_HALF, hz + HOLE_HALF])

	var cursor := z_start
	for cut in cuts:
		var a: float = cut[0]
		var b: float = cut[1]
		if a < cursor:
			continue
		box(Vector3(STREET_HALF * 2.0 + 1.0, 0.35, cursor - a), Vector3(0, CEIL_Y, (cursor + a) * 0.5), "1f2b2c", 1.0)
		cursor = b
	box(Vector3(STREET_HALF * 2.0 + 1.0, 0.35, cursor - z_end), Vector3(0, CEIL_Y, (cursor + z_end) * 0.5), "1f2b2c", 1.0)

	# a shaft under each break: a spot for the light, a cone for the visible beam
	for hz in HOLE_Z:
		var spot := SpotLight3D.new()
		spot.light_color = Color("ffe3b8")
		spot.light_energy = 1.9
		spot.spot_range = 12.0
		spot.spot_angle = 26.0
		spot.position = Vector3(0, CEIL_Y - 0.2, hz)
		spot.rotation_degrees = Vector3(-90, 0, 0)
		spot.shadow_enabled = false
		root.add_child(spot)


# ── ground-floor shops ───────────────────────────────────────────────────────
func _shopfronts() -> void:
	# west side carries the row of shutters, as in the web build
	var z := -5.5
	var i := 0
	while z > Z_DOOR + 2.0:
		var col: String = [CONCRETE_DARK, "6b6250", CONCRETE, "5d5648"][i % 4]
		# shutter recess
		box(Vector3(0.18, 2.45, 2.55), Vector3(-STREET_HALF + 0.10, 1.25, z), DARK, 0.9)
		# ribs
		var y := 0.15
		while y < 2.35:
			box(Vector3(0.10, 0.12, 2.45), Vector3(-STREET_HALF + 0.015, y, z), col, 0.95)
			y += 0.22
		# signboard above
		box(Vector3(0.14, 0.55, 2.6), Vector3(-STREET_HALF + 0.02, 2.85, z), "3a3630", 0.9)
		# the awning bracket
		box(Vector3(0.5, 0.08, 2.6), Vector3(-STREET_HALF + 0.28, 3.2, z), RUST, 0.95)
		z -= 3.35
		i += 1

	# a few on the east side, fewer, so the alley is uneven like the real block
	for zz in [-9.0, -17.5, -28.0]:
		box(Vector3(0.18, 2.45, 2.4), Vector3(STREET_HALF - 0.10, 1.25, zz), DARK, 0.9)
		var y2 := 0.15
		while y2 < 2.35:
			box(Vector3(0.10, 0.12, 2.3), Vector3(STREET_HALF - 0.015, y2, zz), "57503f", 0.95)
			y2 += 0.24

# ── laundry across the alley ─────────────────────────────────────────────────
func _laundry() -> void:
	var lines := [[-6.5, 5.15], [-25.5, 5.0]]
	var cloth := ["7a3f34", "8e8878", "3b5566", "8a7136", "55604a"]
	for line in lines:
		var lz: float = line[0]
		var ly: float = line[1]
		# the cord
		box(Vector3(STREET_HALF * 2.0 - 0.6, 0.02, 0.02), Vector3(0, ly, lz), "2a2622", 1.0)
		var n := 0
		var x := -STREET_HALF + 1.0
		while x < STREET_HALF - 1.0:
			var w := 0.45 + fmod(float(n) * 0.17, 0.35)
			box(Vector3(w * 0.7, 0.42, 0.02), Vector3(x, ly - 0.21, lz), cloth[n % cloth.size()], 1.0)
			x += w + 0.55
			n += 1

# ── sodium lamps on brackets ─────────────────────────────────────────────────
func _lamps() -> void:
	for spec in [[-8.5, 1.0], [-20.5, -1.0], [-30.0, 1.0]]:
		var lz: float = spec[0]
		var side: float = spec[1]
		# bracket
		box(Vector3(0.7, 0.07, 0.07), Vector3(side * (STREET_HALF - 0.35), 5.4, lz), RUST, 0.95)
		# housing
		box(Vector3(0.35, 0.16, 0.22), Vector3(side * (STREET_HALF - 0.7), 5.32, lz), "3a342c", 0.8)
		# the lamp itself — small, warm, and the only light down here
		glow_box(Vector3(0.3, 0.06, 0.18), Vector3(side * (STREET_HALF - 0.7), 5.24, lz), "ffcf8a", 3.0)

		var lamp := OmniLight3D.new()
		lamp.light_color = Color("ffc47a")
		lamp.light_energy = 1.6
		lamp.omni_range = 7.5
		lamp.position = Vector3(side * (STREET_HALF - 0.7), 5.1, lz)
		root.add_child(lamp)

# ── ground detail ────────────────────────────────────────────────────────────
func _ground_detail() -> void:
	# weeds against the kerbs
	var z := Z_SOUTH
	var i := 0
	while z > Z_DOOR:
		for side in [-1.0, 1.0]:
			if (i + int(side)) % 3 == 0:
				box(Vector3(0.20, 0.22, 0.26),
					Vector3(side * (STREET_HALF - 0.28), 0.11, z),
					"4a5c30", 1.0)
		z -= 2.1
		i += 1

	# old spills, flat on the road
	for spec in [[1.2, -9.0, 1.8, 2.6], [-2.6, -16.0, 1.4, 3.2], [0.4, -27.0, 2.2, 2.0]]:
		var stain := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(spec[2], spec[3])
		stain.mesh = pm
		stain.material_override = _mat(DIRT, 1.0)
		stain.position = Vector3(spec[0], 0.012, spec[1])
		stain.rotation_degrees = Vector3(-90, 0, 0)
		root.add_child(stain)

# ── the way out ──────────────────────────────────────────────────────────────
func _far_glow() -> void:
	# the overexposed street beyond the door, only visible once the leaf swings
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3.4, 2.4)
	g.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("ffe9c8")
	m.emission_enabled = true
	m.emission = Color("ffe9c8")
	m.emission_energy_multiplier = 0.85
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	g.material_override = m
	g.position = Vector3(0, 1.35, Z_DOOR - 3.4)
	root.add_child(g)
