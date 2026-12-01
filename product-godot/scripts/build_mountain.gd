extends SceneTree
## Mountain with a waterfall feeding a river that runs under the rope bridge, following the
## layout sketch: bridge across the gap, river beneath it, mountain and fall beyond.

const RIVER_Y := 1.2
const RIVER_X := 41.0
const RIVER_W := 8.0
const Z_FAR := -96.0
const Z_NEAR := 34.0
const MTN_CX := 41.0
const MTN_CZ := -68.0
const MTN_HALF_X := 30.0
const MTN_HALF_Z := 26.0
const MTN_TOP := 26.0
const NX := 26
const NZ := 22


func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	for nm in ["MountainGorge"]:
		var old := r.get_node_or_null(nm)
		if old != null:
			r.remove_child(old)
	var g := Node3D.new()
	g.name = "MountainGorge"
	r.add_child(g)
	g.owner = r
	_river(g, r)
	_mountain(g, r)
	_fall(g, r)
	var packed := PackedScene.new()
	print("MG pack ", packed.pack(r))
	print("MG save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	var again: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	var g2 := again.get_node_or_null("MountainGorge")
	print("MG VERIFY group ", g2 != null, " children ", g2.get_child_count() if g2 != null else 0)
	again.free()
	quit(0)


## height of the mountain at a point, in local space
func _h(x: float, z: float) -> float:
	var u: float = (x - (MTN_CX - MTN_HALF_X)) / (MTN_HALF_X * 2.0)
	var v: float = (z - (MTN_CZ - MTN_HALF_Z)) / (MTN_HALF_Z * 2.0)
	# a rounded ridge: high in the middle, falling away to nothing at the edges
	var dome: float = (1.0 - pow(absf(u - 0.5) * 2.0, 1.7)) * (1.0 - pow(absf(v - 0.5) * 2.0, 1.5))
	dome = clampf(dome, 0.0, 1.0)
	var ridge: float = sin(u * 8.0) * 0.12 + sin(v * 6.0) * 0.10
	var h: float = MTN_TOP * (dome + dome * ridge)
	# carve the river channel through the southern flank
	var chan: float = exp(-pow((x - RIVER_X) / 9.0, 2.0)) * clampf((z + 34.0) / 40.0, 0.0, 1.0)
	return maxf(h * (1.0 - chan * 0.85) - 2.0, RIVER_Y - 1.0)


func _mountain(g: Node3D, r: Node3D) -> void:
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
	for i in NX:
		for j in NZ:
			var x0: float = (MTN_CX - MTN_HALF_X) + float(i) / float(NX) * MTN_HALF_X * 2.0
			var x1: float = (MTN_CX - MTN_HALF_X) + float(i + 1) / float(NX) * MTN_HALF_X * 2.0
			var z0: float = (MTN_CZ - MTN_HALF_Z) + float(j) / float(NZ) * MTN_HALF_Z * 2.0
			var z1: float = (MTN_CZ - MTN_HALF_Z) + float(j + 1) / float(NZ) * MTN_HALF_Z * 2.0
			for tri in [[Vector3(x0, _h(x0, z0), z0), Vector3(x0, _h(x0, z1), z1), Vector3(x1, _h(x1, z0), z0)],
					[Vector3(x1, _h(x1, z0), z0), Vector3(x0, _h(x0, z1), z1), Vector3(x1, _h(x1, z1), z1)]]:
				for v in tri:
					var t: float = clampf((v.y - RIVER_Y) / MTN_TOP, 0.0, 1.0)
					var col: Color = c_moss.lerp(c_rock, clampf(t * 1.6, 0.0, 1.0))
					if t > 0.82:
						col = col.lerp(c_snow, (t - 0.82) / 0.18 * 0.7)
					st.set_color(col)
					st.add_vertex(v)
	st.index()
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = "MountainSurface"
	mi.mesh = mesh
	mi.material_override = mat
	g.add_child(mi)
	mi.owner = r
	# heightmap collider, centred on the node origin like the hill's
	var hm := HeightMapShape3D.new()
	hm.map_width = NX + 1
	hm.map_depth = NZ + 1
	var heights := PackedFloat32Array()
	heights.resize((NX + 1) * (NZ + 1))
	for i in NX + 1:
		for j in NZ + 1:
			var x: float = (MTN_CX - MTN_HALF_X) + float(i) / float(NX) * MTN_HALF_X * 2.0
			var z: float = (MTN_CZ - MTN_HALF_Z) + float(j) / float(NZ) * MTN_HALF_Z * 2.0
			heights[j * (NX + 1) + i] = _h(x, z)
	hm.map_data = heights
	var sb := StaticBody3D.new()
	sb.name = "MountainBody"
	sb.position = Vector3(MTN_CX, 0.0, MTN_CZ)
	g.add_child(sb)
	sb.owner = r
	var col := CollisionShape3D.new()
	col.name = "Shape"
	col.shape = hm
	col.scale = Vector3(MTN_HALF_X * 2.0 / float(NX), 1.0, MTN_HALF_Z * 2.0 / float(NZ))
	sb.add_child(col)
	col.owner = r
	print("MG mountain tris ", mesh.get_faces().size() / 3, " heightmap ", hm.map_width, "x", hm.map_depth)


func _river(g: Node3D, r: Node3D) -> void:
	var q := MeshInstance3D.new()
	q.name = "River"
	var qm := PlaneMesh.new()
	qm.size = Vector2(RIVER_W * 2.0, Z_NEAR - Z_FAR)
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#2f6b7a")
	m.roughness = 0.25
	m.metallic = 0.15
	q.material_override = m
	q.position = Vector3(RIVER_X, RIVER_Y, (Z_FAR + Z_NEAR) * 0.5)
	g.add_child(q)
	q.owner = r
	# banks, so the water does not look painted on nothing
	for side in [-1.0, 1.0]:
		var b := MeshInstance3D.new()
		b.name = "RiverBank%s" % ("L" if side < 0.0 else "R")
		var bm := BoxMesh.new()
		bm.size = Vector3(3.0, 10.0, Z_NEAR - Z_FAR)
		b.mesh = bm
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color("#3c4038")
		b.material_override = bmat
		b.position = Vector3(RIVER_X + side * (RIVER_W + 1.2), RIVER_Y - 4.0, (Z_FAR + Z_NEAR) * 0.5)
		g.add_child(b)
		b.owner = r


func _fall(g: Node3D, r: Node3D) -> void:
	var ps := load("res://addons/pixel_waterfall/PixelWaterfall3D.tscn") as PackedScene
	if ps == null:
		print("MG waterfall scene missing")
		return
	var fall: Node3D = ps.instantiate() as Node3D
	fall.name = "Waterfall"
	# root sits at the TOP of the fall: on the mountain's southern face, above the river
	fall.position = Vector3(RIVER_X, MTN_TOP - 2.0, MTN_CZ + MTN_HALF_Z * 0.35)
	# the fall reaches from the lip down to the water
	fall.scale = Vector3(6.0, MTN_TOP - 2.0 - RIVER_Y, 1.0)
	g.add_child(fall)
	fall.owner = r
	print("MG waterfall at ", fall.position, " scale ", fall.scale)
