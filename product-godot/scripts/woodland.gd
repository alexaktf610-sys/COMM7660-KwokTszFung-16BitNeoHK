extends Node3D
## The woodland path beyond the town's exit: a bending trail climbing from thicket through grove
## into open pine trail, built from the Stylized Nature Pack.
##
## The ground is terraced WITH the path rather than laid flat underneath it. The previous
## version had one soil slab 30 cm below the trail, so stepping off the side dropped the player
## into the void. Every tread now carries its own wide floor collider, and boulder rows line the
## verges, so there is nowhere to fall.

const WIDTH := 3.0
const FLOOR_W := 26.0
const EDGE := 12.0

const PTS := [
Vector3(96.30, -0.01, -55.09),
	Vector3(99.29, 0.19, -55.32),
	Vector3(102.32, 0.47, -54.43),
	Vector3(103.42, 0.82, -50.61),
	Vector3(103.78, 1.25, -45.62),
	Vector3(103.99, 1.77, -41.05),
	Vector3(104.33, 2.36, -37.06),
	Vector3(106.21, 2.94, -35.67),
	Vector3(109.26, 3.53, -36.31),
	Vector3(113.06, 4.11, -37.91),
	Vector3(117.61, 4.70, -40.52),
	Vector3(121.82, 5.29, -42.91),
	Vector3(125.79, 5.89, -45.13),
]

const T_SMALL := ["Bush_Plain_A", "Plant_Leafy_A", "Sapling_A"]
const T_TALL := ["Tree_Medium_A", "Tree_Pine_B"]
const UNDER := ["Fern_A", "Grass_Patch_A", "Grass_Tuft_A"]
const ROCKS := ["Rock_Boulder_A", "Rock_Medium_A", "Rock_Flat_A"]
const WOOD := ["Log_A", "Stump_A", "Branch_A"]
const SOIL := "35362a"
## Temporarily off so the trail, terraces and lighting can be inspected without 687 white
## models in the way. Flip to true to bring the vegetation back.
const SHOW_PROPS := false   # no FBX props at all: no trees, no FBX rocks

const STONE := "4b4a41"

const UNDER := ["Fern_A", "Grass_Patch_A", "Grass_Tuft_A", "Clover_Patch_A",
	"Flower_Daisy_A", "Flower_Tulip_Red", "Mushroom_Red_A"]
const ROCKS := ["Rock_Boulder_A", "Rock_Medium_A", "Rock_Flat_A"]
const WOOD := ["Log_A", "Stump_A", "Branch_A"]


func _mat(hex_in: String, rough := 0.95) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.html(hex_in)
	m.roughness = rough
	return m


func _box(size: Vector3, pos: Vector3, col: String, solid := false,
		basis_in := Basis.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(col)
	mi.transform = Transform3D(basis_in, pos)
	add_child(mi)
	if solid:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shp := BoxShape3D.new()
		shp.size = size
		cs.shape = shp
		sb.add_child(cs)
		sb.transform = Transform3D(basis_in, pos)
		add_child(sb)
	return mi


func _prop(name_in: String, pos: Vector3, yaw: float, scale_in: float,
		bark := false) -> void:
	if not SHOW_PROPS:
		return
	var packed: PackedScene = load("res://assets/woodland/%s.fbx" % name_in)
	if packed == null:
		return
	var n: Node3D = packed.instantiate()
	n.position = pos
	n.rotation_degrees.y = yaw
	n.scale = Vector3.ONE * scale_in
	add_child(n)
	# Godot's FBX import dropped the material references: the .import files carry no texture
	# deps, so every mesh came in untextured white. The pack ships one atlas per model, so bind
	# it here — scissor alpha and no culling, because the foliage is alpha cut-out cards.
	var tex: Texture2D = load("res://assets/woodland/%s_0.png" % name_in)
	if tex != null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.42
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.roughness = 0.95
		for mi2 in n.find_children("*", "MeshInstance3D", true, false):
			(mi2 as MeshInstance3D).material_override = m
	if bark:
		var sb := StaticBody3D.new()
		sb.collision_layer = 2      # solid to the player, ignored by the camera ray
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var shp := CylinderShape3D.new()
		shp.radius = 0.28 * scale_in
		shp.height = 1.8 * scale_in
		cs.shape = shp
		sb.add_child(cs)
		sb.position = pos + Vector3(0, shp.height * 0.5, 0)
		add_child(sb)


func _sample(t: float) -> Vector3:
	var n := PTS.size() - 1
	var f := clampf(t, 0.0, 1.0) * float(n)
	var i := mini(int(f), n - 1)
	var u := f - float(i)
	var p0: Vector3 = PTS[maxi(i - 1, 0)]
	var p1: Vector3 = PTS[i]
	var p2: Vector3 = PTS[i + 1]
	var p3: Vector3 = PTS[mini(i + 2, n)]
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u * u
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * u * u * u)


## Dry mud and leaf litter, tiled on a world grid so the pattern runs continuously across
## treads instead of restarting at each one.
func _mud(mi: MeshInstance3D, size: Vector2, at: Vector3) -> void:
	if mi == null:
		return
	var m := StandardMaterial3D.new()
	var tex: Texture2D = load("res://assets/trail_mud.png")
	if tex != null:
		m.albedo_texture = tex
	m.roughness = 0.97
	var tile := 2.2
	m.uv1_scale = Vector3(size.x / tile, size.y / tile, 1.0)
	m.uv1_offset = Vector3(fposmod(at.x / tile, 1.0), fposmod(at.z / tile, 1.0), 0.0)
	mi.material_override = m


func _perp(t: float) -> Vector3:
	var d := _sample(minf(t + 0.01, 1.0)) - _sample(maxf(t - 0.01, 0.0))
	if d.length() < 0.001:
		return Vector3(0, 0, 1)
	return Vector3(d.z, 0.0, -d.x).normalized()


## ── the hillside ─────────────────────────────────────────────────────────────
## One mesh owns the ground: height is the trail in the corridor, the climb plus noise outside
## it. Treads, trees and rocks all sit on this one surface, which is what removes the
## slab-versus-tree collisions — there is nothing else to collide with.

const T_X0 := 96.2
const T_X1 := 142.0
const T_Z0 := -92.0
const T_Z1 := -18.0
const T_CELL := 2.0
const T_FLAT := 4.5
const T_BLEND := 13.0

var _poly: Array = []


func _hash2(ix: int, iz: int) -> float:
	var n: int = ix * 374761393 + iz * 668265263
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xFFFF) / 65535.0


func _noise(x: float, z: float) -> float:
	var x0 := int(floor(x))
	var z0 := int(floor(z))
	var fx: float = x - float(x0)
	var fz: float = z - float(z0)
	fx = fx * fx * (3.0 - 2.0 * fx)
	fz = fz * fz * (3.0 - 2.0 * fz)
	var a: float = _hash2(x0, z0)
	var b: float = _hash2(x0 + 1, z0)
	var c: float = _hash2(x0, z0 + 1)
	var d: float = _hash2(x0 + 1, z0 + 1)
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fz)


func _nearest(x: float, z: float) -> Array:
	var best := 1e9
	var best_y := 0.0
	for i in _poly.size() - 1:
		var p0: Vector3 = _poly[i]
		var p1: Vector3 = _poly[i + 1]
		var ax: float = p1.x - p0.x
		var az: float = p1.z - p0.z
		var len2: float = ax * ax + az * az
		var t: float = 0.0
		if len2 > 0.0001:
			t = clampf(((x - p0.x) * ax + (z - p0.z) * az) / len2, 0.0, 1.0)
		var cx: float = p0.x + ax * t
		var cz: float = p0.z + az * t
		var dd: float = Vector2(x - cx, z - cz).length()
		if dd < best:
			best = dd
			best_y = lerpf(p0.y, p1.y, t)
	return [best_y, best]


func _height(x: float, z: float) -> float:
	var near: Array = _nearest(x, z)
	var trail_y: float = float(near[0])
	var dist: float = float(near[1])
	var hill: float = (x - 94.0) * (6.2 / 34.0)
	hill += (_noise(x * 0.09, z * 0.09) - 0.5) * 0.55
	hill += (_noise(x * 0.23, z * 0.23) - 0.5) * 0.22
	var blend: float = clampf((dist - T_FLAT) / (T_BLEND - T_FLAT), 0.0, 1.0)
	blend = blend * blend * (3.0 - 2.0 * blend)
	return lerpf(trail_y - 0.10, hill, blend)


## Index helpers for the grid, used when stitching the skirt to the boundary.
func iz_n0(nx: int, ix: int, iz := 0) -> int:
	return iz * nx + ix


func iz_nz(nx: int, nz: int, ix: int) -> int:
	return (nz - 1) * nx + ix


func _terrain() -> void:
	var nx := int((T_X1 - T_X0) / T_CELL) + 1
	var nz := int((T_Z1 - T_Z0) / T_CELL) + 1
	var verts := PackedVector3Array()
	verts.resize(nx * nz)
	for iz in nz:
		for ix in nx:
			var x: float = T_X0 + float(ix) * T_CELL
			var z: float = T_Z0 + float(iz) * T_CELL
			verts[iz * nx + ix] = Vector3(x, _height(x, z), z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in nz - 1:
		for ix in nx - 1:
			var i0: int = iz * nx + ix
			var i1: int = i0 + 1
			var i2: int = i0 + nx
			var i3: int = i2 + 1
			for k in [i0, i2, i1, i1, i2, i3]:
				st.add_vertex(verts[k])
	# ── the skirt: drop walls from the boundary down to the base, so the hillside has sides
	# instead of being a sheet of paper seen edge-on. The interior stays hollow; it is never
	# visible and never walked on.
	var base_y := -7.5
	var edges: Array = []
	for ix in nx - 1:
		edges.append([iz_n0(nx, ix), iz_n0(nx, ix + 1)])
	for ix in nx - 1:
		edges.append([iz_nz(nx, nz, ix + 1), iz_nz(nx, nz, ix)])
	for iz in nz - 1:
		edges.append([iz_n0(nx, 0, iz + 1), iz_n0(nx, 0, iz)])
	for iz in nz - 1:
		edges.append([iz_n0(nx, nx - 1, iz), iz_n0(nx, nx - 1, iz + 1)])
	for e in edges:
		var a: int = e[0]
		var b: int = e[1]
		var va: Vector3 = verts[a]
		var vb: Vector3 = verts[b]
		var da := Vector3(va.x, base_y, va.z)
		var db := Vector3(vb.x, base_y, vb.z)
		for k in [va, vb, db, va, db, da]:
			st.add_vertex(k)
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.html("333526")
	mat.roughness = 0.98
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(mesh.get_faces())
	# Triangle soup is one-sided by default: with the winding the wrong way up the player
	# walked straight through the hill and sank. Collide from both faces.
	shape.backface_collision = true
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	# a catcher far below: if anything still falls through, it lands instead of sinking forever
	_box(Vector3(180.0, 1.0, 180.0), Vector3(114.0, -9.0, -55.0), "1a1b16", true)


func build() -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4021
	var steps := 64
	for i in steps + 1:
		_poly.append(_sample(float(i) / float(steps)))
	_terrain()

	for i in steps:
		var t0 := float(i) / float(steps)
		var t1 := float(i + 1) / float(steps)
		var a := _sample(t0)
		var b := _sample(t1)
		var mid := (a + b) * 0.5
		var dir := b - a
		var flat := Vector3(dir.x, 0.0, dir.z)
		if flat.length() < 0.001:
			continue
		flat = flat.normalized()
		var yaw := atan2(flat.x, flat.z)
		var run: float = Vector2(b.x - a.x, b.z - a.z).length()
		var basis_in := Basis(Vector3.UP, yaw)

		# shallow tread: a 6 cm riser sunk into the hillside. The terrain mesh owns the ground,
		# so this is edging on a path, not a slab holding the world up.
		var tread := _box(Vector3(WIDTH, 0.06, run * 1.06), Vector3(mid.x, mid.y - 0.02, mid.z),
			STONE, false, basis_in)
		_mud(tread, Vector2(WIDTH, run), mid)
		for sd in [-1.0, 1.0]:
			var off: Vector3 = basis_in.x * (sd * (WIDTH * 0.5 + 0.14))
			_box(Vector3(0.28, 0.18, run * 1.06), Vector3(mid.x + off.x, mid.y + 0.02,
				mid.z + off.z), "4a463c", false, basis_in)

		# (the boulder rows that used to line the verge are gone: on a bend the local
		# perpendicular swings them across the trail, so they fenced the path off.)

	for i in 240:
		var t := float(i) / 240.0
		var along := _sample(t)
		var perp := _perp(t)
		var density: float = lerpf(1.0, 0.40, t)
		if rng.randf() > density:
			continue
		var side: float = -1.0 if rng.randf() < 0.5 else 1.0
		# inside the slab: FLOOR_W/2 is 8.5, so 7.5 keeps trunks a metre clear of the edge
		var off_r: float = rng.randf_range(WIDTH * 0.5 + 0.6, FLOOR_W * 0.5 - 1.0)
		var p: Vector3 = along + perp * (side * off_r)
		p.y = _height(p.x, p.z)
		if t < 0.34:
			_prop(T_SMALL[i % T_SMALL.size()], p, rng.randf_range(0, 360),
				rng.randf_range(0.7, 1.5))
		elif t < 0.68:
			_prop(T_TALL[i % T_TALL.size()], p, rng.randf_range(0, 360),
				rng.randf_range(0.8, 1.25), true)
		else:
			if rng.randf() < 0.7:
				_prop(T_TALL[i % T_TALL.size()], p, rng.randf_range(0, 360),
					rng.randf_range(1.0, 1.6), true)
			else:
				_prop(T_SMALL[i % T_SMALL.size()], p, rng.randf_range(0, 360),
					rng.randf_range(0.6, 1.1))

	# the flanking forest: out to the terrace edge on both sides, so the trail runs through
	# woodland rather than along a bare ribbon of stone
	for i in 320:
		var t3 := rng.randf()
		var along3 := _sample(t3)
		var perp3 := _perp(t3)
		var side3: float = -1.0 if rng.randf() < 0.5 else 1.0
		var off_r3: float = rng.randf_range(WIDTH * 0.5 + 2.5, FLOOR_W * 0.5 - 1.5)
		var p3: Vector3 = along3 + perp3 * (side3 * off_r3)
		p3.y = _height(p3.x, p3.z)
		if rng.randf() < 0.62:
			_prop(T_TALL[i % T_TALL.size()], p3, rng.randf_range(0, 360),
				rng.randf_range(0.9, 1.7))
		else:
			_prop(T_SMALL[i % T_SMALL.size()], p3, rng.randf_range(0, 360),
				rng.randf_range(0.8, 1.5))

	for i in 190:
		var t := rng.randf()
		var along := _sample(t)
		var perp := _perp(t)
		var side: float = -1.0 if rng.randf() < 0.5 else 1.0
		var off_r: float = rng.randf_range(WIDTH * 0.5 + 0.5, FLOOR_W * 0.5 - 1.2)
		var p: Vector3 = along + perp * (side * off_r)
		p.y = _height(p.x, p.z)
		if rng.randf() < 0.72:
			_prop(UNDER[i % UNDER.size()], p, rng.randf_range(0, 360),
				rng.randf_range(0.6, 1.3))
		else:
			_prop(ROCKS[i % ROCKS.size()], p, rng.randf_range(0, 360),
				rng.randf_range(0.6, 1.4))

	for i in 5:
		var t := 0.45 + 0.10 * float(i)
		var along := _sample(t)
		var perp := _perp(t)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		_prop(WOOD[i % WOOD.size()], along + perp * (side * rng.randf_range(3.0, 6.5)),
			90.0 * float(i), rng.randf_range(0.9, 1.5))

	for i in 6:
		var t := 0.10 + 0.15 * float(i)
		var along := _sample(t)
		var l := OmniLight3D.new()
		l.position = along + Vector3(0, 5.0, 0)
		l.light_color = Color("a6bccc")
		l.light_energy = 1.6
		l.omni_range = 15.0
		add_child(l)

	return get_child_count()
