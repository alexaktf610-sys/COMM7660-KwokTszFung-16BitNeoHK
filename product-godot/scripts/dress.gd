extends RefCounted
## The dressing pass — task 1 of the Godot port, second pass.
##
## v0.1's world.js is 608 lines, and most of it is not geometry: it is the block
## reading as a block. This mirrors that vocabulary rather than inventing a different
## place — same colours, same ceiling breaks, same shutter row, same laundry, same
## sodium lamps, same wardrobe on its back.
##
## The second pass answers six notes on the first:
##
##   1. too clean and simple        — debris, cables, AC units, rust, puddles, crates
##   2. windows read horizontal     — they did: a 0.92 x 1.15 quad against a 64x96
##                                    texture, set 2 cm inside the wall. Now 0.62 x
##                                    1.45 with a dark reveal, sill and lintel, proud
##                                    of the wall face.
##   3. no light from the sky       — the ceiling gaps had a spotlight and no sky.
##                                    Each gap now has a daylight panel, and the shaft
##                                    is brighter and cooler because of it.
##   4. fabric looked new           — the wash was solid-colour boxes. It is the
##                                    laundry texture now, tinted and tilted, with torn
##                                    single garments hanging lower.
##   5. no Chinese signage          — projecting shop banners (雜貨, 藥房, 五金, 士多),
##                                    a 小心地滑 floor sign and a 此路不通 notice.
##   6. no scraps on the floor      — planks, pipe, cans, bricks, sheet metal, a tyre,
##                                    crates and standing water, seeded so the layout
##                                    is identical every build.
##
## Everything is primitives deliberately. What the engine buys is shadows and a real
## floor, not models.

const TEAL := "5c8a80"
const TEAL_DARK := "3d6a62"
const TEAL_DEEP := "22403c"
const CONCRETE := "8f8471"
const CONCRETE_DARK := "736a5c"
const RUST := "8a4a2c"
const DARK := "1b2226"
const DIRT := "2a2f31"

const STREET_HALF := 5.5
## The wall's trim course (sills, lintels) protrudes one 12.5 cm voxel into the alley, so
## anything mounted on the wall has to clear that or the masonry punches through it.
const WALL_PROUD := 0.16
const Z_SOUTH := 2.0
const Z_DOOR := -33.0
const CEIL_Y := 9.2
const VOX := preload("res://scripts/voxel.gd")
const HOLES := VOX.HOLES

var root: Node3D
var rng := RandomNumberGenerator.new()
var flick: Node3D

func build(parent: Node3D) -> void:
	root = parent
	rng.seed = 20261109        # stable layout: the same alley on every build
	flick = preload("res://scripts/flicker.gd").new()
	flick.name = "Flicker"
	root.add_child(flick)
	# the shell is voxels now; dress keeps the signage, light, cloth and debris
	preload("res://scripts/voxel.gd").new().build(root)
	_ceiling_and_shafts()
	# the lane's own lights
	# the old neon boxes, dead: same boards, no light of their own
	# The big board split in two and came apart: 永利 is still bolted to the wall,
	# 電器 is on the road below it. Board and backing share one position — they were
	# drifting apart because the fragment had its own offset and tilt.
	var bx: float = STREET_HALF - WALL_PROUD
	box(Vector3(0.10, 0.62, 1.36), Vector3(bx + 0.06, 4.55, -8.6), "17181a", 1.0)
	textured("board_yung_lee.png", Vector2(1.30, 0.56), Vector3(bx - 0.06, 4.55, -8.6),
		-90.0, -4.0, Color(0.66, 0.64, 0.60, 1.0))
	# the other half, face up on the paving
	textured("board_electric.png", Vector2(1.30, 0.56), Vector3(bx - 0.55, 0.03, -10.1),
		38.0, 0.0, Color(0.58, 0.56, 0.52, 1.0), false, 0.0, 1.0, true)
	box(Vector3(0.10, 0.75, 1.55), Vector3(-STREET_HALF + WALL_PROUD + 0.05, 3.8, -19.4), "17181a", 1.0)
	textured("neon_pharm.png", Vector2(1.4, 0.6), Vector3(-STREET_HALF + WALL_PROUD + 0.11, 3.8, -19.4),
		90.0, 7.0, Color(0.62, 0.60, 0.58, 1.0))
	_signs_and_grime()
	_laundry()
	_lamps()
	_cables()
	_ground_detail()
	_scraps()
	_rags()
	_far_glow()

# ── helpers ──────────────────────────────────────────────────────────────────
## Textured, tinted by the level's own colour. The facades are built here, not in main, so the
## texture pass had to be repeated in this file or half the alley stayed flat colour.
##
## Specular stays near zero: concrete and brick in a dry alley have no sheen, and Godot's
## default 0.5 puts a pale grazing highlight on every large surface.
## loaded lazily, for the same clean-checkout reason as in main.gd
static var _hi_atlas: Texture2D
static var _hi_tiles := {}
static var _dress_cache := {}

func _hi_tile(name: String) -> ImageTexture:
	if _hi_tiles.has(name):
		return _hi_tiles[name]
	if _hi_atlas == null:
		_hi_atlas = load("res://assets/atlas_hi.png")
	if _hi_atlas == null:
		return ImageTexture.create_from_image(Image.create(2, 2, false, Image.FORMAT_RGB8))
	var img: Image = _hi_atlas.get_image()
	var half := Vector2i(img.get_width() / 2, img.get_height() / 2)
	var at := Vector2i.ZERO
	match name:
		"brick": at = Vector2i.ZERO
		"concrete": at = Vector2i(half.x, 0)
		"metal": at = Vector2i(0, half.y)
		"asphalt": at = Vector2i(half.x, half.y)
	var tex := ImageTexture.create_from_image(img.get_region(Rect2i(at, half)))
	_hi_tiles[name] = tex
	return tex


func _hi_tile_for(c: Color) -> String:
	var mx: float = maxf(c.r, maxf(c.g, c.b))
	var mn: float = minf(c.r, minf(c.g, c.b))
	if mx < 0.18:
		return "asphalt"
	if c.r > c.g + 0.06 and c.r > c.b + 0.06:
		return "brick"
	if c.b > c.r + 0.04:
		return "metal"
	if mx - mn < 0.05 and mx > 0.35 and mx < 0.62:
		return "metal"
	return "concrete"


func _mat(col: String, rough := 0.95, emit := 0.0) -> StandardMaterial3D:
	var ck := "%s|%.2f|%.2f" % [col, rough, emit]
	if _dress_cache.has(ck):
		return _dress_cache[ck]
	var m := StandardMaterial3D.new()
	var c := Color(col)
	m.albedo_texture = _hi_tile(_hi_tile_for(c))
	m.albedo_color = c.lerp(Color(1, 1, 1, 1), 0.32)
	m.uv1_scale = Vector3(2.5, 2.5, 2.5)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = rough
	m.metallic_specular = 0.05
	_dress_cache[ck] = m
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = Color(col)
		m.emission_energy_multiplier = emit * 1.9
	return m

func box(size: Vector3, pos: Vector3, col: String, rough := 0.95, rot_y := 0.0, rot_z := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(col, rough)
	mi.position = pos
	mi.rotation_degrees = Vector3(0, rot_y, rot_z)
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

## A length of reinforcement bar. Two of these end to end make a kink; three make a
## bend that reads as bent rather than drawn.
func _rod(a: Vector3, b: Vector3, r: float, col: String) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = a.distance_to(b)
	cm.radial_segments = 6
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = _mat(col, 0.8)
	mi.position = (a + b) * 0.5
	mi.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	root.add_child(mi)

## A texture on a quad. ALPHA_SCISSOR, not ALPHA: cut-outs want a hard edge, and
## sorting many overlapping transparent quads is where artefacts come from.
func textured(tex_name: String, size: Vector2, pos: Vector3, yaw_deg := 0.0,
		roll_deg := 0.0, tint := Color(1, 1, 1, 1), unshaded := false, emit := 0.0,
		repeat_x := 1.0, flat := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	# PlaneMesh defaults to FACE_Y — a floor. Without this every decal, pane,
	# banner and cloth in the alley lies flat on the ground, and a vertical
	# "wall" of texture stands where the sky panel should be.
	pm.orientation = PlaneMesh.FACE_Y if flat else PlaneMesh.FACE_Z
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/" + tex_name)
	m.albedo_color = tint
	# NEAREST alone shimmers: a 2.1 m sign holding a 256 px texture is minified hard at
	# distance, and per-pixel nearest sampling with no mip chain makes the image crawl
	# as the camera moves — which reads as "the wall graphic flickers when the character
	# walks". Nearest *with* mipmaps keeps the hard pixel edges close up and settles the
	# distance case.
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 1.0
	m.metallic_specular = 0.0
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	# A wall graphic sits a couple of centimetres off a wall and the wall's own trim
	# course pokes 12.5 cm past the same plane, so the quad and the masonry are close
	# enough to swap depth order as the camera moves: the graphic disappears and comes
	# back while the player walks. Writing depth and taking a later priority makes the
	# decal behave like the surface it is painted on instead of a sheet over it.
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	m.render_priority = 1
	if repeat_x != 1.0:
		# one 256x48 strip across nine metres gives metre-wide garments, which read
		# as a row of flags. Tile it instead.
		m.uv1_scale = Vector3(repeat_x, 1, 1)
	if emit > 0.0:
		# a little self-light for cloth seen against the sky: at nil it goes pure
		# black and the wash reads as a row of blocky symbols hung over the alley
		m.emission_enabled = true
		m.emission = tint
		m.emission_energy_multiplier = emit * 1.9
	if unshaded:
		# window panes are the one thing in the alley that must stay legible in the
		# dark. v0.1 drew them with MeshBasicMaterial for exactly this reason; under
		# scene lighting they collapse into black rectangles and the wall loses its
		# only texture.
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = Vector3(0, yaw_deg, roll_deg)
	root.add_child(mi)
	return mi

## A shop banner as it survives in a place like this: a bracket out of the wall, a wire
## over it, and a board hanging off that. The bracket has to be metal-bright and reach the
## wall, or the board reads as floating. No emission: it is lit by whatever is behind it.
func _banner(tex: String, side: float, z: float, y: float, h := 1.6,
		tilt := 0.0, fallen := false) -> void:
	var x: float = side * (STREET_HALF - 1.05)
	var w := 0.62

	if fallen:
		textured(tex, Vector2(w, h), Vector3(side * (STREET_HALF - 0.42), 0.30, z),
			18.0, 74.0, Color(0.62, 0.62, 0.62, 1.0))
		return

	# the arm, from the wall to over the board, plus its wall plate
	box(Vector3(1.05, 0.08, 0.08), Vector3(side * (STREET_HALF - 0.52), y + h * 0.5 + 0.22, z),
		"6b6a62", 0.9)
	box(Vector3(0.10, 0.34, 0.10), Vector3(side * (STREET_HALF - 0.05), y + h * 0.5 + 0.10, z),
		"5a594f", 0.9)
	# the wire over the arm, kinked where the board has dropped on one side
	box(Vector3(0.05, 0.30, 0.05), Vector3(x, y + h * 0.5 + 0.10, z), "2a2622", 1.0, 0.0, tilt * 0.5)

	# one face. A back copy 2 cm behind read as a second board once the sign was tilted.
	textured(tex, Vector2(w, h), Vector3(x, y, z), 0.0, tilt, Color(0.72, 0.72, 0.72, 1.0))

# ── the two blocks ───────────────────────────────────────────────────────────
func _facades() -> void:
	var z_mid := (Z_SOUTH + Z_DOOR) * 0.5
	var z_len := abs(Z_DOOR - Z_SOUTH) + 6.0

	for side in [-1.0, 1.0]:
		# the inner face of the block is at STREET_HALF; everything below stands a
		# few centimetres proud of it, or it is buried inside the wall
		var face: float = side * (STREET_HALF - 0.02)

		# window bays: tall, with a dark reveal behind the pane.
		#
		# The first pass drew these 0.92 wide by 1.15 tall — near square against a
		# 64x96 texture — so a window that should read as a slot in a wall read as a
		# horizontal letterbox. 0.62 x 1.45 now, and the reveal is a larger dark box
		# behind the pane, which is what actually sells the depth.
		for row in [[3.95, 1.45], [7.05, 1.45]]:
			var y: float = row[0]
			var h: float = row[1]
			var z := Z_SOUTH - 0.4
			while z > Z_DOOR - 1.0:
				var wins: Array = ["win_junk", "win_boarded", "win_barred", "win_lit"]
				var wname: String = wins[int(abs(z) * 5.0) % wins.size()]
				# toward the alley is *minus* side, not plus: for the west wall the
				# alley is at a larger x. Adding side*offset buried the pane six
				# centimetres inside the render and left only the reveal showing,
				# which is why every window read as a black hole.
				box(Vector3(0.10, h + 0.22, 0.80), Vector3(face - side * 0.03, y, z), "12171a", 1.0)
				textured(wname + ".png", Vector2(0.62, h), Vector3(face - side * 0.09, y, z),
					side * 90.0, 0.0, Color(0.61, 0.63, 0.65, 1.0), true)
				box(Vector3(0.16, 0.07, 0.86), Vector3(face - side * 0.08, y - h * 0.5 - 0.05, z), CONCRETE_DARK, 0.95)
				box(Vector3(0.10, 0.06, 0.80), Vector3(face - side * 0.07, y + h * 0.5 + 0.09, z), "3a3a33", 0.95)
				z -= 2.15

		# balcony ledges between the rows, with a rail so they are not shelves
		for y in [3.15, 6.25]:
			box(Vector3(0.95, 0.22, z_len), Vector3(side * (STREET_HALF - 0.42), y, z_mid), CONCRETE_DARK, 0.98)
			box(Vector3(0.06, 0.55, z_len), Vector3(side * (STREET_HALF - 0.84), y + 0.38, z_mid), "3c4a44", 0.95)

		# parapet at the top
		box(Vector3(0.55, 0.5, z_len), Vector3(side * (STREET_HALF - 0.18), CEIL_Y + 0.1, z_mid), TEAL_DEEP, 0.98)

		# water tanks on the roofline
		for i in range(3):
			var tz := -28.0 + float(i) * 9.0
			box(Vector3(0.9, 1.0, 0.9), Vector3(side * (STREET_HALF - 1.4), CEIL_Y + 0.75, tz), "6e6a62", 0.9)

		# drainpipes, full height, catching the light
		for pz in [-9.5, -22.5]:
			box(Vector3(0.12, CEIL_Y, 0.12), Vector3(side * (STREET_HALF - 0.08), CEIL_Y * 0.5, pz), RUST, 0.95)

		# rust bleeding down the render — thin strips, not decals
		for i in range(9):
			var rz := rng.randf_range(Z_DOOR + 2.0, Z_SOUTH)
			var rh := rng.randf_range(1.1, 3.6)
			var rw := rng.randf_range(0.08, 0.22)
			var ry := rng.randf_range(2.5, 6.0)
			box(Vector3(0.03, rh, rw), Vector3(face - side * 0.01, ry, rz), "5a3a24", 1.0)

		# air conditioners bolted to the wall, with their drip stains
		for i in range(7):
			var az := rng.randf_range(Z_DOOR + 3.0, Z_SOUTH - 1.0)
			var ay := rng.randf_range(4.4, 7.4)
			box(Vector3(0.42, 0.34, 0.5), Vector3(side * (STREET_HALF - 0.24), ay, az), "6b6a62", 0.9)
			box(Vector3(0.06, 0.28, 0.42), Vector3(side * (STREET_HALF - 0.45), ay - 0.01, az), "3f443f", 0.95)
			box(Vector3(0.03, 1.2, 0.03), Vector3(side * (STREET_HALF - 0.26), ay - 0.8, az), "4a5a52", 1.0)

# ── the broken beam you vault ────────────────────────────────────────────────
## The vault obstacle. It was a beige countertop; it is now a beam that has failed:
## cover spalled off the top, aggregate showing at the break, reinforcement bent out
## of it, and rubble under the face. The colour is the wall's own, because a beam in
## a different stone reads like furniture someone left in the street.
func _barrier() -> void:
	var bz := -14.0

	# the top edge, chipped and raked, with a whole length of cover missing
	var chips := [
		[-5.00, 0.94, 0.95, -2.0], [-3.70, 1.03, 1.15, 1.5], [-2.60, 0.89, 0.75, -3.0],
		[0.60, 1.07, 1.25, 2.5], [1.90, 0.96, 1.00, -1.0], [3.30, 1.03, 1.10, 3.0],
		[4.70, 0.91, 0.85, -2.5]
	]
	for c in chips:
		var cx: float = c[0]
		var cy: float = c[1]
		var cl: float = c[2]
		var cr: float = c[3]
		var col: String = ["4d6f66", "3a5c54", "587a70"][int(abs(cx) * 3.0) % 3]
		box(Vector3(cl, 0.20, 0.40), Vector3(cx, cy, bz), col, 0.98, cr)

	# the break: cover gone, a channel of dark aggregate where the steel is exposed
	box(Vector3(1.55, 0.36, 0.36), Vector3(-1.45, 0.87, bz), "16292a", 1.0, -6.0)
	for i in range(10):
		var gx := rng.randf_range(-2.10, -0.80)
		var gy := rng.randf_range(0.92, 1.09)
		var gs := rng.randf_range(0.07, 0.16)
		var gc: String = ["6b7a6f", "7d8a7c", "55645c"][i % 3]
		box(Vector3(gs, gs * 0.75, gs * 0.9),
			Vector3(gx, gy, bz + rng.randf_range(-0.14, 0.14)), gc, 1.0,
			rng.randf_range(0.0, 180.0))

	# the bars: out of the break, bent up and over, one hanging down the face
	_rod(Vector3(-1.95, 1.02, bz - 0.06), Vector3(-1.72, 1.38, bz - 0.02), 0.030, "6b3623")
	_rod(Vector3(-1.72, 1.38, bz - 0.02), Vector3(-1.46, 1.55, bz + 0.06), 0.030, "59301e")
	_rod(Vector3(-1.30, 1.00, bz + 0.08), Vector3(-1.12, 1.30, bz + 0.12), 0.028, "6b3623")
	_rod(Vector3(-1.12, 1.30, bz + 0.12), Vector3(-1.26, 1.50, bz + 0.16), 0.028, "59301e")
	_rod(Vector3(-1.60, 0.96, bz - 0.15), Vector3(-1.90, 1.22, bz - 0.21), 0.026, "6b3623")
	_rod(Vector3(-1.90, 1.22, bz - 0.21), Vector3(-2.04, 1.16, bz - 0.25), 0.026, "59301e")
	_rod(Vector3(-0.98, 0.99, bz - 0.02), Vector3(-0.80, 1.24, bz - 0.06), 0.026, "6b3623")
	_rod(Vector3(-0.80, 1.24, bz - 0.06), Vector3(-0.86, 1.44, bz - 0.10), 0.026, "59301e")
	_rod(Vector3(-2.20, 0.97, bz + 0.10), Vector3(-2.44, 1.19, bz + 0.16), 0.024, "6b3623")
	_rod(Vector3(2.55, 1.04, bz), Vector3(2.78, 1.26, bz + 0.02), 0.028, "6b3623")
	_rod(Vector3(2.78, 1.26, bz + 0.02), Vector3(2.96, 1.08, bz + 0.11), 0.028, "59301e")

	# rubble fallen off the face, and the dust it left
	for i in range(8):
		var rx := rng.randf_range(-4.7, 4.7)
		var rs := rng.randf_range(0.12, 0.30)
		var rc: String = ["35564f", "2c4a44", "55645c"][i % 3]
		box(Vector3(rs, rs * 0.8, rs * 0.9),
			Vector3(rx, rs * 0.4, bz + rng.randf_range(0.20, 0.58)), rc, 1.0,
			rng.randf_range(0.0, 180.0))
	box(Vector3(STREET_HALF * 2.0, 0.02, 0.55), Vector3(0, 0.012, bz + 0.30), "1c2523", 1.0)


# ── the ceiling and the light that comes through it ──────────────────────────
func _ceiling_and_shafts() -> void:
	# The sky sits two metres above the slab, not on it.
	#
	# At CEIL_Y + 0.3 the panels were as close to the roof as to anything else and read as
	# lit ceiling tiles — which is what "the sky is too low and too close to the ceiling"
	# means. Air between the slab and the sky is what makes an opening read as a hole in a
	# roof: you see the thickness of the broken edge, then depth, then sky.
	#
	# Each panel is cut to its own hole and larger than it, so no edge of the panel is ever
	# visible through the opening, and no two openings are the same shape.
	for h in HOLES:
		var hx: float = (h["x0"] + h["x1"]) * 0.5
		var hw: float = h["x1"] - h["x0"]
		var hz: float = h["z"]
		var hd: float = h["hz"]

		var sky := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(hw + 2.4, hd * 2.0 + 2.4)
		pm.orientation = PlaneMesh.FACE_Y
		sky.mesh = pm
		var sm := StandardMaterial3D.new()
		sm.albedo_texture = load("res://assets/sky_stars.png")
		sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		# 0.85 rendered the panel as a lit teal tile when seen at a grazing angle — which is
		# every angle a player sees it from. Night sky is dark with points in it; the stars
		# carry the detail, not the sheet they are painted on.
		sm.albedo_color = Color(0.42, 0.48, 0.62)
		sm.emission_enabled = true
		sm.emission = Color("14203a")
		sm.emission_energy_multiplier = 0.06
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		sky.material_override = sm
		# 1.1 m above the ceiling, not 2.4: A1 puts a roof deck at 9.6, and a sky panel at
		# 10.4 sat *above* it — from the rooftop the whole view was a starfield sheet.
		# A1's stairwell occupies x 1.1..4.5, z -9.1..-2.8. Any panel that OVERLAPS it hangs
		# in the stairwell mouth as a starry sheet; testing the centre alone let the
		# neighbouring panels through, because each is cut larger than its hole.
		var px0: float = hx - (hw + 2.4) * 0.5
		var px1: float = hx + (hw + 2.4) * 0.5
		var pz0: float = hz - (hd + 2.4) * 0.5
		var pz1: float = hz + (hd + 2.4) * 0.5
		if px1 > 1.1 and px0 < 4.5 and pz1 > -9.1 and pz0 < -2.8:
			continue
		sky.position = Vector3(hx, CEIL_Y + 0.12, hz)
		root.add_child(sky)

		# Light under a tear big enough to be worth one; a dropped slab gets none, which is
		# most of why the openings stop looking interchangeable.
		if hd < 1.0:
			continue

		for ang in [0.0, 90.0]:
			var col := MeshInstance3D.new()
			var cp := PlaneMesh.new()
			cp.size = Vector2(minf(hw, 4.6) + 0.4, 7.2)
			cp.orientation = PlaneMesh.FACE_Z
			col.mesh = cp
			var cm := StandardMaterial3D.new()
			cm.albedo_texture = load("res://assets/shaft_gradient.png")
			cm.albedo_color = Color(0.30, 0.36, 0.48, 0.55)
			cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			cm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			cm.cull_mode = BaseMaterial3D.CULL_DISABLED
			cm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			col.material_override = cm
			col.position = Vector3(hx, CEIL_Y - 0.35 - 3.6, hz)
			col.rotation_degrees = Vector3(0, ang, 0)
			root.add_child(col)

		var spot := SpotLight3D.new()
		spot.light_color = Color("dce8f5")
		spot.light_energy = 1.30
		spot.spot_range = 16.0
		spot.spot_angle = 40.0
		spot.spot_angle_attenuation = 1.7
		spot.position = Vector3(hx, CEIL_Y - 0.15, hz)
		spot.rotation_degrees = Vector3(-90, 0, 0)
		spot.shadow_enabled = false
		root.add_child(spot)
		flick.items.append({"kind": "light", "node": spot, "base": 1.30,
			"phase": rng.randf_range(0.0, 6.28), "broken": false})

		var fill := OmniLight3D.new()
		fill.light_color = Color("b9cde0")
		fill.light_energy = 0.52
		fill.omni_range = 9.0
		fill.position = Vector3(hx, 2.6, hz)
		root.add_child(fill)

# ── ground-floor shops ───────────────────────────────────────────────────────
func _shopfronts() -> void:
	# the west side carries the row of shutters, as in the web build
	var z := -5.5
	var i := 0
	while z > Z_DOOR + 2.0:
		var ribs: String = [CONCRETE_DARK, "6b6250", CONCRETE, "5d5648"][i % 4]
		box(Vector3(0.18, 2.45, 2.55), Vector3(-STREET_HALF + 0.10, 1.25, z), "22292e", 0.9)
		var y := 0.15
		while y < 2.35:
			box(Vector3(0.10, 0.12, 2.45), Vector3(-STREET_HALF + 0.015, y, z), ribs, 0.95)
			y += 0.22
		box(Vector3(0.14, 0.55, 2.6), Vector3(-STREET_HALF + 0.02, 2.85, z), "3a3630", 0.9)
		box(Vector3(0.5, 0.08, 2.6), Vector3(-STREET_HALF + 0.28, 3.2, z), RUST, 0.95)
		# a bent lower panel on every other shutter
		if i % 2 == 1:
			box(Vector3(0.07, 0.5, 2.2), Vector3(-STREET_HALF + 0.02, 0.35, z), "2a3238", 0.95,
				rng.randf_range(-4.0, 4.0))
		z -= 3.35
		i += 1

	# fewer on the east side, so the alley is uneven like the real block
	for zz in [-9.0, -17.5, -28.0]:
		box(Vector3(0.18, 2.45, 2.4), Vector3(STREET_HALF - 0.10, 1.25, zz), "22292e", 0.9)
		var y2 := 0.15
		while y2 < 2.35:
			box(Vector3(0.10, 0.12, 2.3), Vector3(STREET_HALF - 0.015, y2, zz), "57503f", 0.95)
			y2 += 0.24

# ── signs, moss, grime ───────────────────────────────────────────────────────
func _signs_and_grime() -> void:
	# the block's own signage
	textured("sign_estate.png", Vector2(2.1, 1.05), Vector3(-STREET_HALF + WALL_PROUD, 7.35, -12.0),
		90.0, 0.0, Color(0.88, 0.88, 0.88, 1.0), true)
	textured("sign_shop.png", Vector2(1.7, 0.55), Vector3(-STREET_HALF + WALL_PROUD, 2.92, -10.2),
		90.0, 0.0, Color(0.88, 0.88, 0.88, 1.0), true)

	# the shop banners that make the lane Cantonese rather than generically Asian
	_banner("sign_banner_1.png", -1.0, -6.8, 4.05, 1.85, 13.0)             # 雜貨, hanging
	_banner("sign_banner_2.png", 1.0, -15.4, 3.95, 1.85, -9.0)             # 藥房, hanging
	_banner("sign_banner_3.png", -1.0, -20.9, 4.10, 1.65, 0.0, true)       # 五金, fallen
	_banner("sign_banner_4.png", 1.0, -26.6, 4.10, 1.65, 5.0)              # 士多, hanging

	# a wet-floor sign standing out from the kerb
	textured("sign_floor.png", Vector2(0.62, 0.42), Vector3(-3.55, 0.025, -12.4), 26.0,
		0.0, Color(0.72, 0.58, 0.46, 1.0), false, 0.0, 1.0, true)

	# and the notice on the barrier
	textured("sign_wall.png", Vector2(0.86, 0.34), Vector3(1.9, 0.62, -13.78), 0.0,
		0.0, Color(0.70, 0.56, 0.44, 1.0), false)

## A line across the alley that reads as rope rather than as a drawn line.
##
## These were single 10.3 m boxes 2 cm thick. At ten metres a 2 cm box is one pixel wide, so
## the line crawls and blinks as the camera moves — the wall looks like it is flickering, and
## the flicker is a clothesline. Three segments, 4.5 cm thick and 12 cm of sag: thick enough
## to hold an edge, and no longer a ruler-straight line across the frame.
func _wire(y: float, z: float, col := "2a2622") -> void:
	var half: float = STREET_HALF - 0.35
	var third: float = half / 3.0
	var sag := 0.12
	box(Vector3(third * 2.0, 0.045, 0.045), Vector3(-half + third, y, z), col, 1.0)
	box(Vector3(third * 2.0, 0.045, 0.045), Vector3(0.0, y - sag, z), col, 1.0)
	box(Vector3(third * 2.0, 0.045, 0.045), Vector3(half - third, y, z), col, 1.0)

# ── laundry across the alley ─────────────────────────────────────────────────
func _laundry() -> void:
	# The first pass drew the wash as solid-colour boxes, which read as new flags.
	# A whole line is one strip of the laundry texture now, dimmed; the singles below
	# hang lower, askew and darker, the way a forgotten sheet does after a week.
	var lines := [[-11.5, 4.50], [-24.0, 4.55]]
	for line in lines:
		var lz: float = line[0]
		var ly: float = line[1]
		_wire(ly, lz)
		# three runs with gaps between them. A single strip across eleven metres
		# reads as a hedge, not as somebody's washing.
		for run in [[-3.60, 2.10]]:
			var rx: float = run[0]
			var rw: float = run[1]
			textured("laundry.png", Vector2(rw, 0.54),
				Vector3(rx, ly - 0.27, lz + 0.01), 0.0, 0.0,
				Color(0.62, 0.58, 0.53, 1.0), false, 0.16, 1.7)

	# torn singles
	for spec in [[2.6, -15.2, 4.3], [-3.9, -25.5, 3.8]]:
		var gx: float = spec[0]
		var gz: float = spec[1]
		var gy: float = spec[2]
		textured("laundry.png", Vector2(0.9, 0.6), Vector3(gx, gy, gz + 0.02), 0.0,
			rng.randf_range(-8.0, 8.0), Color(0.55, 0.52, 0.48, 1.0), false, 0.2)

# ── sodium lamps on brackets ─────────────────────────────────────────────────
func _lamps() -> void:
	for spec in [[-8.5, 1.0], [-15.6, -1.0], [-20.5, -1.0], [-30.0, 1.0]]:
		var lz: float = spec[0]
		var side: float = spec[1]
		box(Vector3(0.7, 0.07, 0.07), Vector3(side * (STREET_HALF - 0.35), 5.4, lz), RUST, 0.95)
		box(Vector3(0.35, 0.16, 0.22), Vector3(side * (STREET_HALF - 0.7), 5.32, lz), "3a342c", 0.8)
		glow_box(Vector3(0.3, 0.06, 0.18), Vector3(side * (STREET_HALF - 0.7), 5.24, lz), "ffcf8a", 3.0)

		var lamp := OmniLight3D.new()
		lamp.light_color = Color("ffc47a")
		lamp.light_energy = 3.4
		lamp.omni_range = 9.5
		lamp.position = Vector3(side * (STREET_HALF - 0.7), 5.1, lz)
		root.add_child(lamp)
		flick.items.append({"kind": "light", "node": lamp, "base": 3.4,
			"phase": rng.randf_range(0.0, 6.28), "broken": lz < -25.0})

# ── cables sagging across the lane ───────────────────────────────────────────
func _cables() -> void:
	for spec in [[-3.0, 6.4], [-12.5, 6.9], [-23.0, 6.2], [-29.0, 6.6]]:
		_wire(float(spec[1]), float(spec[0]), "1a1a18")

# ── ground detail ────────────────────────────────────────────────────────────
func _ground_detail() -> void:
	# weeds and spills moved to the voxel builder; nothing left here
	pass

# ── cloth on the ground ─────────────────────────────────────────────────────
## Torn washing that came off a line and stayed where it fell: flat on the paving, each
## at its own angle, some folded over on itself.
func _rags() -> void:
	for i in range(16):
		var x := rng.randf_range(-STREET_HALF + 0.5, STREET_HALF - 0.5)
		var z := rng.randf_range(Z_DOOR + 2.0, Z_SOUTH - 1.0)
		var w := rng.randf_range(0.35, 0.75)
		var h := rng.randf_range(0.22, 0.5)
		var tint := Color(0.52, 0.48, 0.42, 1.0) if i % 3 else Color(0.44, 0.46, 0.5, 1.0)
		textured("laundry.png", Vector2(w, h), Vector3(x, 0.035, z),
			rng.randf_range(0.0, 360.0), 0.0, tint, false, 0.0, 1.0, true)
		if i % 4 == 0:
			textured("laundry.png", Vector2(w * 0.6, h * 0.7), Vector3(x + 0.12, 0.045, z + 0.08),
				rng.randf_range(0.0, 360.0), 0.0, tint * 0.85, false, 0.0, 1.0, true)

# ── scraps ───────────────────────────────────────────────────────────────────
## What a lane like this actually has on the ground: broken planks, offcuts, pipe,
## cans, bricks, sheet metal, a tyre, crates by the wall, standing water and paper.
func _scraps() -> void:
	# a tyre, leaning against the kerb
	var tyre := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.20
	torus.outer_radius = 0.34
	torus.rings = 12
	torus.ring_segments = 10
	tyre.mesh = torus
	tyre.material_override = _mat("1c1c1a", 1.0)
	tyre.position = Vector3(-4.2, 0.34, -18.4)
	tyre.rotation_degrees = Vector3(80, 12, 0)
	root.add_child(tyre)

	# crates by the shutters
	box(Vector3(0.62, 0.52, 0.62), Vector3(-4.55, 0.26, -9.2), "4a3c2c", 0.95, 8.0)
	box(Vector3(0.55, 0.44, 0.55), Vector3(-4.5, 0.70, -9.15), "51412f", 0.95, -14.0)

	# puddles: thin dark boxes, for the same reason the spills are not planes
	for spec in [[-1.4, -11.0, 1.1, 0.7], [2.2, -20.5, 0.9, 1.0]]:
		var px: float = spec[0]
		var pz: float = spec[1]
		var pw: float = spec[2]
		var pd: float = spec[3]
		box(Vector3(pw, 0.010, pd), Vector3(px, 0.008, pz), "2c3236", 0.10)
		box(Vector3(pw * 0.6, 0.010, pd * 0.5),
			Vector3(px + pw * 0.45, 0.008, pz - pd * 0.35), "2c3236", 0.10)

	var kinds := ["plank", "pipe", "can", "brick", "sheet"]
	for i in range(64):
		var x := rng.randf_range(-STREET_HALF + 0.45, STREET_HALF - 0.45)
		var z := rng.randf_range(Z_DOOR + 2.0, Z_SOUTH - 0.5)
		var kind: String = kinds[rng.randi_range(0, kinds.size() - 1)]
		var ry := rng.randf_range(0.0, 180.0)
		match kind:
			"plank":
				var wood: String = ["4a3a28", "3f3222", "55432c"][i % 3]
				box(Vector3(rng.randf_range(0.7, 1.7), 0.06, rng.randf_range(0.12, 0.2)),
					Vector3(x, 0.035, z), wood, 1.0, ry)
			"pipe":
				var metal: String = ["5a4a3a", "6b5a45"][i % 2]
				box(Vector3(rng.randf_range(0.8, 2.0), 0.09, 0.09),
					Vector3(x, 0.05, z), metal, 0.9, ry)
			"can":
				var tin: String = ["8a7a52", "6f6f66", "8a5a3a"][i % 3]
				box(Vector3(0.13, 0.18, 0.13), Vector3(x, 0.09, z), tin, 0.85, ry)
			"brick":
				var clay: String = ["7a4a36", "6b4432", "835240"][i % 3]
				box(Vector3(0.24, 0.12, 0.12), Vector3(x, 0.06, z), clay, 1.0, ry)
			"sheet":
				box(Vector3(rng.randf_range(0.5, 1.1), 0.03, rng.randf_range(0.5, 1.0)),
					Vector3(x, 0.02, z), "4a4c48", 0.85, ry)

	# newspaper blown into the corners
	for i in range(18):
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var paper: String = ["b8b2a0", "9a9484"][i % 2]
		box(Vector3(0.26, 0.01, 0.2),
			Vector3(side * rng.randf_range(STREET_HALF - 0.9, STREET_HALF - 0.3), 0.012,
				rng.randf_range(Z_DOOR + 3.0, Z_SOUTH - 1.0)),
			paper, 1.0, rng.randf_range(0.0, 180.0))

# ── neon ─────────────────────────────────────────────────────────────────────
## A night version of the lane: the sign, the light it throws, and the smear it leaves
## on wet asphalt. The smear is a flat additive quad with the sign painted down it —
## there is no reflection probe in the web renderer, and a faked streak is what the
## reference art is doing anyway.
func _neon(tex: String, pos: Vector3, size: Vector2, yaw: float, tint: Color) -> void:
	var board := textured(tex, size, pos, yaw, 0.0, Color(1, 1, 1, 1), true)
	flick.items.append({"kind": "albedo", "node": board, "base_color": Color(1, 1, 1, 1),
		"phase": rng.randf_range(0.0, 6.28), "broken": false})

	var halo := MeshInstance3D.new()
	var hp := PlaneMesh.new()
	hp.size = size * 1.55
	hp.orientation = PlaneMesh.FACE_Z
	halo.mesh = hp
	var hm := StandardMaterial3D.new()
	hm.albedo_texture = load("res://assets/bloom.png")
	hm.albedo_color = Color(tint.r * 0.55, tint.g * 0.55, tint.b * 0.55, 0.7)
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.cull_mode = BaseMaterial3D.CULL_DISABLED
	hm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	halo.material_override = hm
	halo.position = pos
	halo.rotation_degrees = Vector3(0, yaw, 0)
	root.add_child(halo)
	flick.items.append({"kind": "albedo", "node": halo,
		"base_color": Color(tint.r * 0.55, tint.g * 0.55, tint.b * 0.55, 0.7),
		"phase": rng.randf_range(0.0, 6.28), "broken": false})

	var refl := MeshInstance3D.new()
	var rp := PlaneMesh.new()
	rp.size = Vector2(size.x * 0.85, size.y * 5.2)
	rp.orientation = PlaneMesh.FACE_Y
	refl.mesh = rp
	var rm := StandardMaterial3D.new()
	rm.albedo_texture = load("res://assets/" + tex)
	rm.albedo_color = Color(tint.r, tint.g, tint.b, 0.16)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	refl.material_override = rm
	refl.position = Vector3(pos.x * 0.92, 0.014, pos.z + 0.6)
	root.add_child(refl)

# ── the door leaf ────────────────────────────────────────────────────────────
## Called with the door node from main.gd so the boards move with the leaf when it
## opens. It was a single grey box 7.4 m wide: the flattest thing in the alley and
## the one surface you look at for the last ten seconds of the run.
func dress_door(leaf_root: Node3D, width: float, dir: float) -> void:
	var prev := root
	root = leaf_root

	# four boards per leaf, one broken out low down so the dark behind shows through
	var boards := 4
	var bw := (width - 0.08) / float(boards)
	for i in range(boards):
		var bx: float = dir * (0.04 + bw * (float(i) + 0.5))
		var col: String = ["5c5850", "534f47", "635f56"][i % 3]
		if i == 1:
			box(Vector3(bw - 0.02, 1.86, 0.06), Vector3(bx, 1.79, 0.075), col, 0.95)
			# the piece that came away, hanging off one nail
			box(Vector3(bw - 0.05, 0.64, 0.05),
				Vector3(bx + dir * 0.04, 0.47, 0.12), col, 0.95, 0.0, 15.0 * dir)
		else:
			box(Vector3(bw - 0.02, 2.68, 0.06), Vector3(bx, 1.375, 0.075), col, 0.95)

	# the meeting stile: the edge that meets the other leaf
	box(Vector3(0.05, 2.66, 0.07), Vector3(dir * (width - 0.03), 1.375, 0.09), "3d3934", 0.9)
	# rails
	box(Vector3(width - 0.08, 0.16, 0.07), Vector3(dir * width * 0.5, 0.60, 0.09), "4a463f", 0.92)
	box(Vector3(width - 0.08, 0.16, 0.07), Vector3(dir * width * 0.5, 2.48, 0.09), "4a463f", 0.92)

	# glazing: one pane intact and dark, one smashed
	for spec in [[0.30, false], [0.72, true]]:
		var gx: float = dir * width * float(spec[0])
		var smashed: bool = spec[1]
		box(Vector3(width * 0.34, 0.72, 0.03), Vector3(gx, 1.98, 0.10), "141a1c", 0.7)
		if smashed:
			for k in range(3):
				box(Vector3(0.14, 0.09, 0.02),
					Vector3(gx - 0.18 + float(k) * 0.16, 1.68 + float(k % 2) * 0.58, 0.12),
					"2a3c40", 0.6, 0.0, rng.randf_range(-25.0, 25.0) * dir)
		else:
			glow_box(Vector3(width * 0.32, 0.70, 0.02), Vector3(gx, 1.98, 0.11), "3a4a44", 0.35)

	# steel kick plate worn along the bottom
	box(Vector3(width - 0.08, 0.34, 0.05), Vector3(dir * width * 0.5, 0.20, 0.10), "4d4b46", 0.55)
	# a handle on the meeting edge
	box(Vector3(0.08, 0.24, 0.08), Vector3(dir * (width - 0.14), 1.12, 0.13), "2b2925", 0.5)
	box(Vector3(0.24, 0.04, 0.05), Vector3(dir * (width - 0.24), 1.12, 0.16), "3a3833", 0.5)
	# hinges on the jamb edge
	for hy in [0.55, 1.38, 2.20]:
		box(Vector3(0.14, 0.14, 0.06), Vector3(dir * 0.06, hy, 0.13), "2e2c28", 0.6)
	# rust running down from them
	box(Vector3(0.05, rng.randf_range(0.5, 1.1), 0.02),
		Vector3(dir * 0.10, 0.92, 0.115), "5a3a24", 1.0)
	# the light under the door
	box(Vector3(width - 0.10, 0.03, 0.03), Vector3(dir * width * 0.5, 0.03, 0.13), "0d0f10", 1.0)
	root = prev

# ── the lobby wall the door sits in ──────────────────────────────────────────
## Without this the door hung in open air: a gate standing at the end of the alley
## with nothing around it. Masonry across the full width, a dressed surround, a
## threshold, the building's name, and a barred window with the glass long gone.
func _door_wall() -> void:
	var wz := Z_DOOR - 0.30
	box(Vector3(4.20, 9.00, 0.60), Vector3(-3.40, 4.50, wz), "2f4f4a", 0.95)
	box(Vector3(4.20, 9.00, 0.60), Vector3(3.40, 4.50, wz), "2f4f4a", 0.95)
	box(Vector3(2.60, 6.25, 0.60), Vector3(0, 5.875, wz), "2f4f4a", 0.95)

	# a dressed surround, standing 6 cm proud of the render
	box(Vector3(3.16, 0.24, 0.12), Vector3(0, 2.87, wz + 0.33), "3a5c54", 0.95)
	box(Vector3(0.28, 2.98, 0.12), Vector3(-1.56, 1.44, wz + 0.33), "3a5c54", 0.95)
	box(Vector3(0.28, 2.98, 0.12), Vector3(1.56, 1.44, wz + 0.33), "3a5c54", 0.95)

	# threshold, worn in the middle where forty years of feet went over it
	box(Vector3(3.16, 0.12, 0.90), Vector3(0, 0.06, wz + 0.72), "3b3a34", 0.95)
	box(Vector3(3.30, 0.06, 1.15), Vector3(0, 0.03, wz + 0.95), "33322c", 0.95)

	# the building's name
	textured("sign_lobby.png", Vector2(1.24, 0.37), Vector3(0, 3.30, wz + 0.31), 0.0, 2.0,
		Color(0.8, 0.8, 0.8, 1.0))

	# a dead lamp over the entrance
	box(Vector3(0.34, 0.06, 0.06), Vector3(-1.52, 3.16, wz + 0.40), RUST, 0.95, 0.0, -22.0)
	box(Vector3(0.06, 0.30, 0.06), Vector3(-1.40, 3.02, wz + 0.40), RUST, 0.95)
	box(Vector3(0.30, 0.10, 0.22), Vector3(-1.40, 2.86, wz + 0.40), "3a342c", 0.85)
	box(Vector3(0.22, 0.04, 0.16), Vector3(-1.40, 2.80, wz + 0.40), "55402a", 1.0)

	# barred window above the lintel, glass gone
	box(Vector3(1.70, 1.00, 0.06), Vector3(1.62, 4.35, wz + 0.31), "12181a", 1.0)
	for i in range(4):
		box(Vector3(0.04, 1.00, 0.05), Vector3(0.97 + float(i) * 0.43, 4.35, wz + 0.35), "4a4a44", 0.9)

	# tile dado along the base of both returns
	box(Vector3(4.20, 1.05, 0.04), Vector3(-3.40, 0.52, wz + 0.31), "26413d", 0.95)
	box(Vector3(4.20, 1.05, 0.04), Vector3(3.40, 0.52, wz + 0.31), "26413d", 0.95)

	# render come off the corners, and what fell
	for i in range(6):
		var rx := rng.randf_range(-5.0, 5.0)
		var rs := rng.randf_range(0.10, 0.26)
		var rc: String = ["35564f", "2c4a44", "55645c"][i % 3]
		box(Vector3(rs, rs * 0.7, rs * 0.8),
			Vector3(rx, rs * 0.35, wz + rng.randf_range(0.55, 1.05)), rc, 1.0,
			rng.randf_range(0.0, 180.0))

# ── the way out ──────────────────────────────────────────────────────────────
## The street beyond the door. It was one flat grey card, which read as a wall that
## happened to be lit. Three depths now: the bright core, a warm wash over it, and
## dark silhouettes in front — plus the light the opening throws back into the alley.
func _far_glow() -> void:
	var z0 := Z_DOOR - 3.6

	# the street itself
	var vista := MeshInstance3D.new()
	var vp := PlaneMesh.new()
	vp.size = Vector2(3.8, 2.7)
	vp.orientation = PlaneMesh.FACE_Z
	vista.mesh = vp
	var vm := StandardMaterial3D.new()
	vm.albedo_texture = load("res://assets/vista.png")
	vm.albedo_color = Color(0.52, 0.50, 0.47, 1.0)
	vm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vm.cull_mode = BaseMaterial3D.CULL_DISABLED
	vm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	vista.material_override = vm
	vista.position = Vector3(0, 1.45, z0)
	root.add_child(vista)

	# what the opening is behind: a wall end, a kerb, a cable across the gap
	box(Vector3(0.75, 3.2, 0.5), Vector3(-2.05, 1.6, z0 - 0.9), "14191b", 1.0)
	box(Vector3(0.55, 2.7, 0.5), Vector3(2.25, 1.35, z0 - 0.9), "14191b", 1.0)
	box(Vector3(4.4, 0.05, 0.05), Vector3(0, 2.72, z0 - 0.7), "121618", 1.0, 4.0)
	box(Vector3(3.2, 0.16, 0.3), Vector3(0, 0.08, z0 - 0.2), "3a3630", 1.0)

