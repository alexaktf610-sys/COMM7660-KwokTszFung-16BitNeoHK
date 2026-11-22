extends RefCounted
## The alley built as voxels.
##
## Everything here is a block on a 0.25 m grid, batched into one MultiMesh per colour so
## the whole street is twenty draw calls rather than four thousand. That is the point of
## the exercise: the pixel-art look in the reference comes from the *geometry* being made
## of cubes at a fixed size, rendered crisp — not from a filter laid over smooth walls.
##
## Collision is untouched. main.gd still builds the boxes the player stands on and walks
## into; this only draws.

const V := 0.125
const STREET_HALF := 5.5
const Z_SOUTH := 2.0
const Z_DOOR := -33.0
# The ceiling blocks are V tall and are placed at CEIL_Y + V*0.5, so their TOP face is at
# CEIL_Y + V (10.2 for V = 1.0). At 9.2 that put a metre of voxel above the roof deck at 9.6,
# which is what cut the character off at the chest and read as a slab lying on the floor.
# 8.2 keeps the top at 9.2, safely under the deck at 9.4.
const CEIL_Y := 8.2
## Roof failures, each its own footprint.
##
## These were four identical full-width slots, 3.8 m deep, every seven metres — a module,
## which reads as a patterned ceiling with skylights in it rather than a roof that fell in.
## A roof does not fail to a module: one tear runs four metres along the lane, the next is a
## single dropped slab, the next is a long crack hugging one wall, and none of them is
## centred. x runs -5.5..5.5 across the lane, z down it.
const HOLES := [
	{"z": -3.6, "hz": 1.15, "x0": -5.2, "x1": 3.4},     # wide tear, open to the west
	{"z": -9.8, "hz": 2.55, "x0": -2.6, "x1": 4.9},     # the long one over the middle
	{"z": -13.4, "hz": 0.85, "x0": 1.8, "x1": 5.3},     # a single slab down, east side
	{"z": -18.6, "hz": 1.95, "x0": -5.4, "x1": 0.9},    # west edge gone, east still roofed
	{"z": -23.2, "hz": 0.7, "x0": -3.4, "x1": -0.6},    # small square
	{"z": -27.8, "hz": 1.5, "x0": 0.4, "x1": 5.4},      # last one, against the far wall
]

# A fixed palette. Voxel art carries its identity in a small set of colours; picking hex
# per object is what made the old street look like a 3D render with a night grade.
const P := {
	"a": "57322a", "b": "4f2d26", "c": "60382e", "d": "472a24",
	"trim": "6d4c3c", "dark": "1b2724", "glass": "16262b", "lit": "d8b06a",
	"rust": "5e4030", "rust_d": "4a3226", "stone": "43564f", "metal": "4a4c48",
	# wet asphalt, not a black hole. The road is the one surface that covers the whole alley, so
	# at the old values it swallowed the frame and every lamp pool sat on nothing.
	"road_a": "6f7783", "road_b": "6a727e", "road_c": "74808c", "road_d": "646c78",
	"weed": "4a6636", "weed_d": "33472a", "moss": "2f4530", "moss_d": "24362a", "wood": "6b5334", "wood_d": "4e3d27",
	"shut": "6b6e70", "shut_d": "585c5f", "shut_l": "82868a",
}

var root: Node3D
var rng := RandomNumberGenerator.new()
var batches := {}

func build(parent: Node3D) -> void:
	root = parent
	rng.seed = 20261109
	_floor()
	_walls()
	_ceiling()
	_wall_objects()
	_shutters()
	_barrier()
	_lobby()
	_moss_band()
	_weeds()
	_furniture()
	_flush()

# ── batching ─────────────────────────────────────────────────────────────────
## Overlap every block by a hair.
##
## Blocks are laid on an exact 0.25 m lattice, so neighbours touch rather than merge, and
## float rounding leaves a sub-pixel gap that renders as a dark seam. A wall of them is a
## dense grid of one-pixel dark lines, and a grid of one-pixel lines is the worst thing a
## moving camera can be shown: it crawls and flashes on both walls and no mipmap can help,
## because the seams are geometry, not texture. Widening each block by 1.5 mm closes the
## gap. Adjacent blocks then interpenetrate slightly instead of abutting, which also means
## no two faces are coplanar, so the fix cannot reintroduce z-fighting.
const BLOCK_OVERLAP := 1.006

func _blk(pos: Vector3, size: Vector3, key: String) -> void:
	if not batches.has(key):
		batches[key] = []
	batches[key].append(Transform3D(Basis().scaled(size * BLOCK_OVERLAP), pos))

func _blk_lean(pos: Vector3, size: Vector3, key: String, roll: float) -> void:
	if not batches.has(key):
		batches[key] = []
	var b := Basis(Vector3.BACK, deg_to_rad(roll))
	b = b.scaled(size)
	batches[key].append(Transform3D(b, pos))

func _flush() -> void:
	for key in batches.keys():
		var xf: Array = batches[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE
		mm.mesh = bm
		mm.instance_count = xf.size()
		for i in range(xf.size()):
			mm.set_instance_transform(i, xf[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _mat(P[key], key == "lit", key.begins_with("road"))
		mi.name = "Voxels_" + key
		root.add_child(mi)

func _mat(col: String, glow := false, road := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col)
	m.roughness = 1.0 if not road else 0.72
	m.metallic_specular = 0.0 if not road else 0.18
	if glow:
		m.emission_enabled = true
		m.emission = Color(col)
		m.emission_energy_multiplier = 0.55
	elif road:
		# Wet asphalt keeps a little of what it was given. Without this the road is pure black
		# wherever no lamp reaches it, and the alley reads as a walkway over a void.
		m.emission_enabled = true
		m.emission = Color(col)
		m.emission_energy_multiplier = 0.12
	return m

# ── the road ─────────────────────────────────────────────────────────────────
## Paving as blocks rather than one grey plane. Half-metre stones: smaller than that and
## the extra instances buy nothing at this camera height, larger and it stops reading as
## a made surface next to the wall.
func _floor() -> void:
	var z := Z_SOUTH
	while z > Z_DOOR:
		var x := -STREET_HALF
		while x < STREET_HALF:
			var roll := rng.randf()
			var key := "road_a"
			if roll > 0.86: key = "road_c"
			elif roll > 0.70: key = "road_b"
			elif roll < 0.06: key = "road_d"
			_blk(Vector3(x + 0.125, -0.05, z - 0.125), Vector3(0.25, 0.12, 0.25), key)
			x += 0.25
		z -= 0.25

# ── the two blocks ───────────────────────────────────────────────────────────
## Courses of 0.25 m blocks, two deep, with window openings punched out of the pattern
## rather than drawn onto a flat face. The reveal is one block deep, which is what gives
## a voxel wall its stepped shadow line.
func _walls() -> void:
	var rows := int(CEIL_Y / V)
	var z_start := Z_SOUTH
	var z_end := Z_DOOR
	var dz := 0.25

	for side in [-1.0, 1.0]:
		var x_face: float = side * STREET_HALF
		var z := z_start
		while z > z_end:
			for row in range(rows):
				var y: float = V * 0.5 + row * V
				if _is_window(y, z):
					# the reveal: one block set back, dark, sometimes lit
					var key := "glass"
					if int(abs(z) * 7.0 + row) % 17 == 0:
						key = "lit"
					_blk(Vector3(x_face + side * V * 1.5, y, z), Vector3(V, V, dz), key)
					continue
				if _is_sill(y, z) or _is_lintel(y, z):
					_blk(Vector3(x_face - side * V * 0.5, y, z), Vector3(V, V, dz), "trim")
					continue
				# Shade variation in clusters, not per block.
				#
				# A per-block roll made a 0.25 m noise field. At five to twenty metres those
				# blocks are one to three pixels wide, and MSAA smooths geometric edges, not
				# shading steps — so the wall crawled and flashed whenever the camera moved,
				# on both sides, and no amount of mipmapping helped because these blocks are
				# flat colour and have no texture to mip. Clustering the roll to 0.75 m keeps
				# the dirty-brick character at a frequency the eye reads as surface, not noise.
				# Both axes: clustering only along the wall left a fresh shade every 0.25 m
				# of height, which is the same crawling noise rotated ninety degrees.
				var cluster_z := int(floor(abs(z) / (V * 3.0)))
				var cluster_y := int(row / 3)
				var roll := _hash01(cluster_y, cluster_z)
				var key2: String = "a"
				if roll > 0.92: key2 = "d"
				elif roll > 0.80: key2 = "b"
				elif roll > 0.72: key2 = "c"
				# the odd missing brick: a voxel wall is never a clean grid
				if roll < 0.02 and row > 2:
					continue
				_blk(Vector3(x_face + side * V * 0.5, y, z), Vector3(V, V, dz), key2)
			z -= dz

		# balcony courses: one block proud, every fifth course
		for y in [3.05, 6.15]:
			var bz := z_start
			while bz > z_end:
				# Two courses deep, not one: a 12.5 cm ledge holding a 37 cm projection is a
				# hairline at ten metres, and it shimmers because there is nothing to
				# anti-alias against. Half the projection, twice the height, reads as a
				# ledge and survives the distance.
				_blk(Vector3(side * (STREET_HALF - V), y, bz), Vector3(V * 2.0, V * 2.0, 0.5), "trim")
				bz -= 0.5

## Deterministic hash to 0..1, so a clustered wall is identical on every run and every
## machine — `rng` is reseeded per level build, and a wall that changes between runs would
## make the flicker measurement unrepeatable.
func _hash01(a: int, b: int) -> float:
	var n: int = (a * 73856093) ^ (b * 19349663)
	n = (n ^ (n >> 13)) * 1274126177
	return float(absi(n) % 10007) / 10007.0

## Two rows of windows, 0.75 wide and 1.5 tall, every 2.4 m along the wall.
func _is_window(y: float, z: float) -> bool:
	if y < 3.75 or y > 5.25:
		if y < 6.75 or y > 8.25:
			return false
	var band := fmod(abs(z + 0.6), 2.4)
	return band > 0.9 and band < 1.65

func _is_sill(y: float, z: float) -> bool:
	return (_is_window(y + V, z) and not _is_window(y, z))

func _is_lintel(y: float, z: float) -> bool:
	return (_is_window(y - V, z) and not _is_window(y, z))

# ── what is bolted to the wall ───────────────────────────────────────────────
## Air conditioners, drainpipes, water tanks and rust, built from the same blocks as the
## wall so they sit in the same world. They were smooth boxes and cylinders before, which
## is what made the dressing look pasted onto a voxel wall.
func _wall_objects() -> void:
	for side in [-1.0, 1.0]:
		var face: float = side * (STREET_HALF - 0.06)

		# air conditioners: a two-block unit on a bracket, with a rust stain under it
		for i in range(6):
			var az := Z_SOUTH - 3.0 - float(i) * 5.2 + rng.randf_range(-0.8, 0.8)
			var ay := 4.4 + rng.randf_range(0.0, 1.6)
			for bx in range(2):
				for by in range(2):
					_blk(Vector3(face - side * 0.35, ay + float(by) * 0.25, az + float(bx) * 0.25),
						Vector3(0.35, 0.22, 0.24), "metal" if (bx + by) % 2 else "stone")
			_blk(Vector3(face - side * 0.18, ay - 0.14, az + 0.25), Vector3(0.12, 0.1, 0.5), "rust")

		# drainpipes: a column of blocks up the wall, banded at the joints
		for pz in [-9.5, -22.5]:
			var py := 0.25
			while py < CEIL_Y:
				_blk(Vector3(side * (STREET_HALF - 0.30), py, pz), Vector3(0.25, 0.25, 0.25),
					"rust" if int(py * 4.0) % 3 == 0 else "metal")
				py += 0.25

		# rust bleeding down the render
		for i in range(8):
			var rz := rng.randf_range(Z_DOOR + 2.0, Z_SOUTH)
			var ry := rng.randf_range(2.5, 6.0)
			_blk(Vector3(face, ry, rz), Vector3(0.06, rng.randf_range(0.6, 1.8), 0.12), "rust_d")

	# wall lamps: two dead, one still holding a wire and a faint glow
	for spec in [[-1.0, -11.5, true], [1.0, -17.5, false], [-1.0, -26.0, false]]:
		var side2: float = spec[0]
		var lz: float = spec[1]
		var working: bool = spec[2]
		var lx: float = side2 * (STREET_HALF - 0.45)
		_blk(Vector3(lx, 3.95, lz), Vector3(0.45, 0.12, 0.12), "metal")      # bracket arm
		_blk(Vector3(lx - side2 * 0.10, 3.78, lz), Vector3(0.30, 0.16, 0.28), "metal")  # shade
		if working:
			_blk(Vector3(lx - side2 * 0.10, 3.70, lz), Vector3(0.16, 0.06, 0.16), "lit")
			var lamp := OmniLight3D.new()
			lamp.light_color = Color("ffc98a")
			lamp.light_energy = 0.85
			lamp.omni_range = 4.2
			lamp.position = Vector3(lx - side2 * 0.10, 3.60, lz)
			root.add_child(lamp)
			var f := root.get_node_or_null("Flicker")
			if f:
				f.items.append({"kind": "light", "node": lamp, "base": 0.85,
					"phase": rng.randf_range(0.0, 6.28), "broken": lz < -20.0})
		else:
			# broken: the shade hangs open and the glass is gone
			_blk(Vector3(lx - side2 * 0.22, 3.72, lz), Vector3(0.18, 0.10, 0.22), "dark")

	# one more fitting on the west face, where nothing was lighting the courses
	var west := OmniLight3D.new()
	west.light_color = Color("ffc98a")
	west.light_energy = 0.85
	west.omni_range = 4.2
	west.position = Vector3(-STREET_HALF + 0.45, 3.6, -12.0)
	root.add_child(west)
	_blk(Vector3(-STREET_HALF + 0.30, 3.95, -12.0), Vector3(0.45, 0.12, 0.12), "metal")
	_blk(Vector3(-STREET_HALF + 0.40, 3.78, -12.0), Vector3(0.30, 0.16, 0.28), "metal")
	_blk(Vector3(-STREET_HALF + 0.40, 3.70, -12.0), Vector3(0.16, 0.06, 0.16), "lit")
	var fw := root.get_node_or_null("Flicker")
	if fw:
		fw.items.append({"kind": "light", "node": west, "base": 0.85,
			"phase": 1.9, "broken": false})

	# water tanks on the roofline, two blocks square
	for side in [-1.0, 1.0]:
		for i in range(3):
			var tz := -28.0 + float(i) * 9.0
			for bx in range(3):
				for by in range(3):
					_blk(Vector3(side * (STREET_HALF - 1.6) + float(bx) * 0.25,
						CEIL_Y + 0.4 + float(by) * 0.25, tz + float(bx) * 0.25),
						Vector3(0.25, 0.25, 0.25), "metal" if by < 2 else "stone")

# ── the roof ─────────────────────────────────────────────────────────────────
## Beams across the lane with gaps where the slabs have failed, so the sky reads through
## a structure rather than a hole cut in a ceiling.
## How far a point is from the nearest hole, 0 when it is inside one.
func _hole_gap(x: float, z: float) -> float:
	var best := 999.0
	for h in HOLES:
		var dx: float = maxf(maxf(h["x0"] - x, x - h["x1"]), 0.0)
		var dz: float = maxf(absf(z - h["z"]) - h["hz"], 0.0)
		best = minf(best, sqrt(dx * dx + dz * dz))
	return best

func _ceiling() -> void:
	var z := Z_SOUTH + 1.0
	while z > Z_DOOR - 1.0:
		var x := -STREET_HALF - 1.0
		while x < STREET_HALF + 1.0:
			# 3. no ceiling over A1's stairwell: its entrance is in that footprint, and the
			# slabs hung across the top of the flight. Handled downstream of the loop's own
			# increments — a `continue` here would skip the x step and never terminate.
			var stairwell: bool = x > 0.9 and x < 4.7 and z < -2.6 and z > -9.4
			var gap: float = 0.0 if stairwell else _hole_gap(x, z)
			if gap > 0.0:
				var key := "dark"
				var roll := rng.randf()
				if roll > 0.90: key = "road_d"
				elif roll > 0.78: key = "road_b"
				# Slabs come down around a failure as well as at it, so the border is
				# ragged rather than sawn: 55% of the blocks within three quarters of a
				# metre of a hole are simply gone.
				var keep := 1.0
				if gap < 0.75:
					keep = 0.55 + gap * 0.6
				if rng.randf() < keep:
					_blk(Vector3(x, CEIL_Y + V * 0.5, z), Vector3(0.25, V, 0.25), key)
			x += 0.25
		z -= 0.25

	# Joists under the slab, across the lane, irregularly spaced. The underside was one flat
	# unbroken plane, and that is most of why six different holes still read as a ceiling:
	# there was nothing to say "roof" except the holes themselves. Skip a joist where it
	# would cross a failure — half of them have come down with the slab.
	var jz := Z_SOUTH - 1.0
	while jz > Z_DOOR:
		jz -= rng.randf_range(0.9, 2.1)
		if _hole_gap(0.0, jz) < 1.2:
			continue
		var jx := -STREET_HALF - 0.5
		while jx < STREET_HALF + 0.5:
			if _hole_gap(jx, jz) > 0.0:
				_blk(Vector3(jx, CEIL_Y - V * 0.5, jz), Vector3(0.25, V * 0.8, 0.18), "dark")
			jx += 0.25

	# A joist that survived and still crosses the gap. Without one, every opening is a
	# clean rectangle of sky and the roof reads as a panel with holes punched in it.
	for h in HOLES:
		if h["hz"] < 1.3:
			continue
		var bz: float = h["z"] + h["hz"] - 0.15
		var bx: float = h["x0"]
		while bx < h["x1"]:
			_blk(Vector3(bx, CEIL_Y + V * 0.5, bz), Vector3(0.25, V * 1.6, 0.22), "dark")
			bx += 0.25

# ── ground-floor shutters ────────────────────────────────────────────────────
## Slats as alternating blocks, some bent out of line. A shutter drawn as a texture is
## flat; a shutter made of blocks has a silhouette.
func _shutters() -> void:
	# Real shutters are ribbed at about 6 cm, not 12.5 — the slats are half a voxel high
	# and alternate light and shadow so the ribs read as corrugation, the way the
	# reference photograph does. Rust collects at the foot and down one edge.
	var rib := V * 0.5
	var z := -5.5
	var bay := 0
	while z > Z_DOOR + 2.0:
		var y := rib * 0.5
		var row := 0
		while y < 2.55:
			var zz := z - 1.15
			while zz < z + 1.15:
				var key: String = "shut_l" if row % 2 == 0 else "shut_d"
				if y < 0.36 and rng.randf() < 0.5:
					key = "rust"
				elif bay % 2 == 1 and zz < z - 0.98 and rng.randf() < 0.35:
					key = "rust"
				var holed: bool = (bay == 2 and y < 0.42 and zz > z - 0.55 and zz < z + 0.05)
				if not holed:
					var lean: float = 0.06 if (bay % 3 == 0 and y < 0.30) else 0.0
					_blk(Vector3(-STREET_HALF + 0.14 + lean, y, zz), Vector3(0.16, rib, 0.24), key)
				zz += 0.25
			y += rib
			row += 1
		_blk(Vector3(-STREET_HALF + 0.16, 2.72, z), Vector3(0.22, 0.30, 2.4), "rust_d")
		z -= 3.35
		bay += 1

# ── damp at the wall base ────────────────────────────────────────────────────
func _moss_band() -> void:
	for side in [-1.0, 1.0]:
		var z := Z_SOUTH
		while z > Z_DOOR:
			if rng.randf() < 0.45:
				var h := rng.randf_range(0.12, 0.55)
				var n: int = max(1, int(h / V))
				for i in range(n):
					_blk(Vector3(side * (STREET_HALF - 0.03), V * 0.5 + float(i) * V, z - 0.125),
						Vector3(0.06, V, 0.25),
						"moss" if rng.randf() > 0.4 else "moss_d")
			z -= 0.25

# ── weeds along both wall bases ──────────────────────────────────────────────
func _weeds() -> void:
	for side in [-1.0, 1.0]:
		var z := Z_SOUTH - 1.0
		while z > Z_DOOR + 1.0:
			if rng.randf() < 0.5:
				var cx: float = side * (STREET_HALF - rng.randf_range(0.02, 0.35))
				for i in range(rng.randi_range(5, 9)):
					var h := rng.randf_range(0.16, 0.52)
					var w := rng.randf_range(0.012, 0.030)
					var key := "weed" if rng.randf() > 0.35 else "weed_d"
					_blk_lean(
						Vector3(cx + rng.randf_range(-0.10, 0.10), h * 0.5, z + rng.randf_range(-0.12, 0.12)),
						Vector3(w, h, w * 1.4), key, rng.randf_range(-16.0, 16.0))
			z -= rng.randf_range(0.4, 1.0)

# ── furniture that is finished ───────────────────────────────────────────────
func _furniture() -> void:
	for spec in [[-4.3, -10.2], [-4.5, -10.4], [4.2, -22.1], [-3.9, -27.5], [3.6, -15.2]]:
		var fx: float = spec[0]
		var fz: float = spec[1]
		for bx in range(2):
			for by in range(2):
				for bz2 in range(2):
					_blk(Vector3(fx + bx * 0.25, 0.125 + by * 0.25, fz + bz2 * 0.25),
						Vector3(0.24, 0.24, 0.24), "wood" if (bx + by + bz2) % 2 else "wood_d")
	_blk(Vector3(2.2, 0.12, -12.6), Vector3(0.42, 0.08, 0.42), "wood")
	_blk(Vector3(2.2, 0.30, -12.4), Vector3(0.42, 0.34, 0.06), "wood_d")
	_blk(Vector3(-2.4, 0.62, -19.6), Vector3(0.9, 0.06, 0.7), "wood")
	_blk(Vector3(-2.0, 0.32, -19.3), Vector3(0.08, 0.6, 0.08), "wood_d")
	for i in range(4):
		_blk(Vector3(4.1, 0.10 + i * 0.06, -26.4 + i * 0.12), Vector3(0.8, 0.05, 0.6), "wood_d")

# ── the broken beam ──────────────────────────────────────────────────────────
func _barrier() -> void:
	var bz := -14.0
	var x := -STREET_HALF
	while x < STREET_HALF:
		var top := 7
		if x > -2.2 and x < -0.6:
			top = 5                      # the break: two courses gone
		elif abs(x) > 4.2:
			top = 6
		for course in range(top):
			var roll := rng.randf()
			var key := "a"
			if roll > 0.88: key = "d"
			elif roll > 0.74: key = "b"
			elif roll > 0.66: key = "c"
			if roll < 0.03 and course > 3:
				continue
			_blk(Vector3(x + V * 0.5, V * 0.5 + course * V, bz),
				Vector3(V, V, 0.5), key)
		# ragged capping stones
		if rng.randf() > 0.6:
			_blk(Vector3(x + V * 0.5, V * float(top) + V * 0.5, bz), Vector3(V, V, 0.4), "trim")
		x += V

	# reinforcement: square bars, bent in two segments
	_rod(Vector3(-1.9, 0.80, bz), Vector3(-1.7, 1.15, bz), 0.05)
	_rod(Vector3(-1.7, 1.15, bz), Vector3(-1.5, 1.30, bz), 0.05)
	_rod(Vector3(-1.1, 0.78, bz), Vector3(-0.95, 1.05, bz), 0.05)
	_rod(Vector3(2.6, 0.80, bz), Vector3(2.8, 1.05, bz), 0.05)

func _rod(a: Vector3, b: Vector3, s: float) -> void:
	var mid := (a + b) * 0.5
	var len := a.distance_to(b)
	var dir := (b - a).normalized()
	var key = "rust"
	if not batches.has(key):
		batches[key] = []
	# a box aligned by building the basis from the direction
	var up := Vector3.UP if abs(dir.y) < 0.9 else Vector3.RIGHT
	var right := dir.cross(up).normalized()
	up = right.cross(dir).normalized()
	var basis := Basis(right * s, up * s, dir * len)
	batches[key].append(Transform3D(basis, mid))

# ── the lobby wall ───────────────────────────────────────────────────────────
func _lobby() -> void:
	var wz := Z_DOOR - 0.30
	var x := -STREET_HALF
	while x < STREET_HALF:
		for row in range(int(9.0 / V)):
			var y: float = V * 0.5 + row * V
			# the opening: 2.6 wide, 2.75 tall
			if abs(x) < 1.3 and y < 2.75:
				continue
			# stepped architrave around it
			if abs(x) < 1.55 and y < 3.0:
				_blk(Vector3(x + 0.25, y, wz + 0.15), Vector3(0.5, V, 0.30), "trim")
				continue
			var roll := rng.randf()
			_blk(Vector3(x + 0.25, y, wz), Vector3(0.5, V, 0.60),
				"a" if roll > 0.18 else "c")
		x += 0.5
