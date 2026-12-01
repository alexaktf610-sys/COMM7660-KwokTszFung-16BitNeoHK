extends SceneTree
## Rebuild the mountain to fit the waterfall: summit at the fall's top (y 56.06), cliff face
## at the fall's plane (z -32.5). Same construction as the hillsides: grid mesh, vertex
## colours, HeightMapShape3D collider centred on its own origin. Waterfall and River untouched.

const TOP_Y := 56.06          # the waterfall's root = its top
const FACE_Z := -32.5         # the waterfall's plane
const CX := 40.2              # the waterfall's x
const HALF_X := 56.0        # wide enough to meet both hills' outer edges
const BACK_Z := -74.0
const BASE_Y := -1.3          # just under the river surface
const SKIRT_Y := -20.0       # how far down the sides hang, so nothing shows under the rock
const NX := 40
const NZ := 26


func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var g := r.get_node_or_null("MountainGorge") as Node3D
	if g == null:
		print("RM no MountainGorge"); quit(1); return
	var mi := g.get_node_or_null("MountainSurface") as MeshInstance3D
	var body := g.get_node_or_null("MountainBody") as StaticBody3D
	if mi == null or body == null:
		print("RM missing surface or body"); quit(1); return
	# ---- mesh: same technique as both hillsides
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.98
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var c_rock := Color("#5d6058")
	var c_moss := Color("#4a5a3a")
	var c_snow := Color("#c9cfc6")
	var x0: float = CX - HALF_X
	var x1: float = CX + HALF_X
	for i in NX:
		for j in NZ:
			var ax: float = x0 + float(i) / float(NX) * (x1 - x0)
			var bx: float = x0 + float(i + 1) / float(NX) * (x1 - x0)
			var az: float = BACK_Z + float(j) / float(NZ) * (FACE_Z - BACK_Z)
			var bz: float = BACK_Z + float(j + 1) / float(NZ) * (FACE_Z - BACK_Z)
			for tri in [[Vector3(ax, _h(ax, az), az), Vector3(ax, _h(ax, bz), bz), Vector3(bx, _h(bx, az), az)],
					[Vector3(bx, _h(bx, az), az), Vector3(ax, _h(ax, bz), bz), Vector3(bx, _h(bx, bz), bz)]]:
				for v in tri:
					var t: float = clampf((v.y - BASE_Y) / (TOP_Y - BASE_Y), 0.0, 1.0)
					var col: Color = c_moss.lerp(c_rock, clampf(t * 1.5, 0.0, 1.0))
					if t > 0.86:
						col = col.lerp(c_snow, (t - 0.86) / 0.14 * 0.85)
					st.set_color(col)
					st.add_vertex(v)
	# ---- sides: the mountain is a surface, so wall it down to a base like the hills
	var x_lo: float = CX - HALF_X
	var x_hi: float = CX + HALF_X
	for i in NX:
		var a: float = x_lo + float(i) / float(NX) * (x_hi - x_lo)
		var b: float = x_lo + float(i + 1) / float(NX) * (x_hi - x_lo)
		_wall(st, Vector3(a, _h(a, FACE_Z), FACE_Z), Vector3(b, _h(b, FACE_Z), FACE_Z), true, c_rock)
		_wall(st, Vector3(a, _h(a, BACK_Z), BACK_Z), Vector3(b, _h(b, BACK_Z), BACK_Z), false, c_rock)
	for j in NZ:
		var za: float = BACK_Z + float(j) / float(NZ) * (FACE_Z - BACK_Z)
		var zb: float = BACK_Z + float(j + 1) / float(NZ) * (FACE_Z - BACK_Z)
		_wall(st, Vector3(x_lo, _h(x_lo, za), za), Vector3(x_lo, _h(x_lo, zb), zb), false, c_rock)
		_wall(st, Vector3(x_hi, _h(x_hi, za), za), Vector3(x_hi, _h(x_hi, zb), zb), true, c_rock)
	# underside
	_quad(st, Vector3(x_lo, SKIRT_Y, BACK_Z), Vector3(x_hi, SKIRT_Y, BACK_Z),
		Vector3(x_hi, SKIRT_Y, FACE_Z), Vector3(x_lo, SKIRT_Y, FACE_Z), c_rock)
	st.index()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, mat)
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = Vector3.ZERO
	# ---- collider: heightmap centred on its own origin, matching the grid
	var hm := HeightMapShape3D.new()
	hm.map_width = NX + 1
	hm.map_depth = NZ + 1
	var heights := PackedFloat32Array()
	heights.resize((NX + 1) * (NZ + 1))
	for i in NX + 1:
		for j in NZ + 1:
			var x: float = x0 + float(i) / float(NX) * (x1 - x0)
			var z: float = BACK_Z + float(j) / float(NZ) * (FACE_Z - BACK_Z)
			heights[j * (NX + 1) + i] = _h(x, z)
	hm.map_data = heights
	var col := body.get_node_or_null("Shape") as CollisionShape3D
	if col == null:
		col = CollisionShape3D.new(); col.name = "Shape"; body.add_child(col); col.owner = r
	col.shape = hm
	body.position = Vector3(CX, 0.0, (BACK_Z + FACE_Z) * 0.5)
	body.rotation = Vector3.ZERO
	col.scale = Vector3((x1 - x0) / float(NX), 1.0, (FACE_Z - BACK_Z) / float(NZ))
	print("RM mesh tris ", mesh.get_faces().size() / 3, " heightmap ", hm.map_width, "x", hm.map_depth,
		" body ", body.position, " scale ", col.scale)
	var packed := PackedScene.new()
	print("RM pack ", packed.pack(r))
	print("RM save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	var again: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	var g2 := again.get_node("MountainGorge")
	var cv := (g2.get_node("MountainBody/Shape") as CollisionShape3D)
	var wf := g2.get_node_or_null("Waterfall") as Node3D
	var wf2 := g2.get_node_or_null("Waterfall2") as Node3D
	var rv := g2.get_node_or_null("River") as Node3D
	var kind := "none"
	if cv.shape is HeightMapShape3D:
		var h2 := cv.shape as HeightMapShape3D
		kind = "heightmap %dx%d" % [h2.map_width, h2.map_depth]
	print("RM VERIFY collider ", kind, " waterfall ", wf.position if wf != null else Vector3.ZERO,
		" waterfall2 ", wf2.position if wf2 != null else Vector3.ZERO, " river ", rv.position if rv != null else Vector3.ZERO)
	again.free()
	quit(0)


## The mountain: a cliff at the fall's plane rising to the fall's top, with rock buttresses
## either side of the fall so the water sits in a channel instead of on a flat face.
func _h(x: float, z: float) -> float:
	var lateral: float = absf(x - CX)
	# the fall is 6 m wide, so inside 3.2 m nothing may come forward of its plane
	var outside: float = clampf((lateral - 3.2) / 2.6, 0.0, 1.0)
	# rock either side of the fall pushes toward the viewer and up
	var bulge: float = outside * 2.6
	# the effective face is the fall's plane, brought forward beside the water
	var face: float = FACE_Z + bulge
	var d: float = face - z
	if d < 0.0:
		d = 0.0
	var rise: float = smoothstep(0.0, 9.0, d) * 0.82 + smoothstep(9.0, 34.0, d) * 0.18
	var across: float = 1.0 - pow(absf(x - CX) / HALF_X, 2.3)
	across = clampf(across, 0.0, 1.0)
	var h: float = BASE_Y + (TOP_Y - BASE_Y) * rise * across
	# the shoulders beside the fall reach full height sooner, closing the gap up the face
	h += outside * 5.5 * smoothstep(0.0, 6.0, d) * across
	# broken rock
	h += sin(x * 0.32) * sin(z * 0.29) * 1.9 * across
	h += sin(x * 1.1 + z * 0.7) * 0.6 * across
	return maxf(h, BASE_Y)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	for v in [a, b, c]:
		st.set_color(col)
		st.add_vertex(v)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	_tri(st, a, b, c, col)
	_tri(st, a, c, d, col)


func _wall(st: SurfaceTool, a: Vector3, b: Vector3, flip: bool, col: Color) -> void:
	var a2: Vector3 = Vector3(a.x, SKIRT_Y, a.z)
	var b2: Vector3 = Vector3(b.x, SKIRT_Y, b.z)
	if flip:
		_quad(st, a, b, b2, a2, col)
	else:
		_quad(st, b, a, a2, b2, col)
