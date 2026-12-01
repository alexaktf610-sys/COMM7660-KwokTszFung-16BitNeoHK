extends SceneTree
## Rebuild only the hill's mesh and collider, leaving every node transform alone: the edge
## that faces the bridge gets no wall, so you can walk straight off the deck onto the ground.

const X0 := 52.0
const X1 := 118.0
const Z_HALF := 21.75
const Z_MID := 4.73
const NX := 44
const NZ := 29
const BAND_Z := -80.0
const BAND_HALF := 18.0
const DEPTH := 10.0
const RAMP_X0 := -17.0
const RAMP_X1 := 27.0
const BASE := -18.0     # deep enough that the skirt meets the slab under the bridge
const EDGE_LIP := 0.02  # the edge wall starts at the surface, closing the slot


func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/woodland.tscn")
	var r: Node3D = scene.instantiate() as Node3D
	root.add_child(r)
	var holder := r.get_node_or_null("NewHillside") as Node3D
	if holder == null:
		print("HO no NewHillside"); quit(1); return
	var mi := holder.get_node_or_null("HillSurface") as MeshInstance3D
	var body := holder.get_node_or_null("HillBody") as StaticBody3D
	if mi == null or body == null:
		print("HO missing surface or body"); quit(1); return
	print("HO holder at ", holder.position, " rot ", holder.rotation_degrees)
	# ---- reuse the colours already baked into the current mesh, so nothing changes but the shape
	var old_arrays: Array = []
	if mi.mesh is ArrayMesh:
		old_arrays = (mi.mesh as ArrayMesh).surface_get_arrays(0)
	var old_verts: PackedVector3Array = old_arrays[Mesh.ARRAY_VERTEX] if old_arrays.size() > 0 else PackedVector3Array()
	var old_cols: PackedColorArray = old_arrays[Mesh.ARRAY_COLOR] if old_arrays.size() > 0 and old_arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	# ---- rebuild
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in NX:
		for j in NZ:
			var x0: float = X0 + float(i) / float(NX) * (X1 - X0)
			var x1: float = X0 + float(i + 1) / float(NX) * (X1 - X0)
			var z0: float = (Z_MID - Z_HALF) + float(j) / float(NZ) * (Z_HALF * 2.0)
			var z1: float = (Z_MID - Z_HALF) + float(j + 1) / float(NZ) * (Z_HALF * 2.0)
			_tri(st, Vector3(x0, _h(x0, z0), z0), Vector3(x0, _h(x0, z1), z1), Vector3(x1, _h(x1, z0), z0), old_verts, old_cols)
			_tri(st, Vector3(x1, _h(x1, z0), z0), Vector3(x0, _h(x0, z1), z1), Vector3(x1, _h(x1, z1), z1), old_verts, old_cols)
	# the edge facing the bridge: walled underneath the lip only, so you can still walk on
	for i in NX:
		var xa2: float = X0 + float(i) / float(NX) * (X1 - X0)
		var xb2: float = X0 + float(i + 1) / float(NX) * (X1 - X0)
		var zn2: float = Z_MID - Z_HALF
		_wall(st, Vector3(xa2, minf(_h(xa2, zn2), EDGE_LIP), zn2),
			Vector3(xb2, minf(_h(xb2, zn2), EDGE_LIP), zn2), false, old_verts, old_cols)
	# the other three edges, full height
	for i in NX:
		var xa: float = X0 + float(i) / float(NX) * (X1 - X0)
		var xb: float = X0 + float(i + 1) / float(NX) * (X1 - X0)
		var zs: float = Z_MID + Z_HALF
		_wall(st, Vector3(xa, _h(xa, zs), zs), Vector3(xb, _h(xb, zs), zs), true, old_verts, old_cols)
	for j in NZ:
		var za: float = (Z_MID - Z_HALF) + float(j) / float(NZ) * (Z_HALF * 2.0)
		var zb: float = (Z_MID - Z_HALF) + float(j + 1) / float(NZ) * (Z_HALF * 2.0)
		_wall(st, Vector3(X0, _h(X0, za), za), Vector3(X0, _h(X0, zb), zb), false, old_verts, old_cols)
		_wall(st, Vector3(X1, _h(X1, za), za), Vector3(X1, _h(X1, zb), zb), true, old_verts, old_cols)
	_quad(st, Vector3(X0, BASE, Z_MID - Z_HALF), Vector3(X1, BASE, Z_MID - Z_HALF),
		Vector3(X1, BASE, Z_MID + Z_HALF), Vector3(X0, BASE, Z_MID + Z_HALF), old_verts, old_cols)
	st.index()
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, mi.material_override if mi.material_override != null else StandardMaterial3D.new())
	mi.mesh = mesh
	# A heightmap collider, not a trimesh: uniform 1.5 m spacing in both axes, so the shape
	# maps one-to-one onto the grid and cannot have holes or inverted faces.
	var hm := HeightMapShape3D.new()
	var w: int = NX + 1
	var d: int = NZ + 1
	hm.map_width = w
	hm.map_depth = d
	var heights := PackedFloat32Array()
	heights.resize(w * d)
	for i in w:
		for j in d:
			var x: float = X0 + float(i) / float(NX) * (X1 - X0)
			var z: float = (Z_MID - Z_HALF) + float(j) / float(NZ) * (Z_HALF * 2.0)
			heights[j * w + i] = _h(x, z)
	hm.map_data = heights
	var col := body.get_node_or_null("Shape") as CollisionShape3D
	if col == null:
		col = CollisionShape3D.new(); col.name = "Shape"; body.add_child(col); col.owner = r
	col.shape = hm
	# HeightMapShape3D centres its samples on the node origin, so put the body at the
	# grid's CENTRE, not its corner.
	body.position = Vector3((X0 + X1) * 0.5, 0.0, Z_MID)
	body.rotation = Vector3.ZERO
	var sc := Vector3.ZERO
	sc.x = (X1 - X0) / float(NX) - 1.5      # HeightMapShape3D spaces samples 1 m apart
	sc.y = 1.0
	sc.z = (Z_HALF * 2.0) / float(NZ) - 1.5
	col.scale = Vector3(1.5, 1.0, 1.5)
	print("HO rebuilt tris ", mesh.get_faces().size() / 3, " heightmap ", hm.map_width, "x", hm.map_depth)
	var packed := PackedScene.new()
	print("HO pack ", packed.pack(r))
	print("HO save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	var again: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	var hv := again.get_node_or_null("NewHillside") as Node3D
	var cv := hv.get_node("HillBody/Shape") as CollisionShape3D
	var bv := hv.get_node("HillBody") as Node3D
	var kind := "none"
	if cv.shape is HeightMapShape3D:
		var hmm := cv.shape as HeightMapShape3D
		kind = "heightmap %dx%d" % [hmm.map_width, hmm.map_depth]
	elif cv.shape is ConcavePolygonShape3D:
		kind = "trimesh %d" % ((cv.shape as ConcavePolygonShape3D).get_faces().size() / 3)
	print("HO VERIFY holder ", hv.position, " rot ", hv.rotation_degrees,
		" body ", bv.position, " collider ", kind, " scale ", cv.scale)
	again.free()
	quit(0)


func _h(x: float, z: float) -> float:
	var wx: float = z
	var wz: float = -x
	var band: float = smoothstep(0.0, 1.0, 1.0 - absf(wz - BAND_Z) / BAND_HALF)
	var ramp: float = smoothstep(0.0, 1.0, (wx - RAMP_X0) / (RAMP_X1 - RAMP_X0))
	# keep the first 10 m level where the bridge lands, so stepping off the deck is flat ground
	var landing: float = smoothstep(0.0, 10.0, z - (Z_MID - Z_HALF))
	return -DEPTH * band * ramp * landing


## nearest colour from the previous mesh, so the rebuild keeps exactly the colours on screen
func _col(v: Vector3, old_verts: PackedVector3Array, old_cols: PackedColorArray) -> Color:
	if old_cols.is_empty():
		return Color("#4e5b3c")
	var best := 0
	var bd := INF
	for i in old_verts.size():
		var d: float = (v.x - old_verts[i].x) * (v.x - old_verts[i].x) + (v.z - old_verts[i].z) * (v.z - old_verts[i].z)
		if d < bd:
			bd = d
			best = i
	return old_cols[best]


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ov: PackedVector3Array, oc: PackedColorArray) -> void:
	for v in [a, b, c]:
		st.set_color(_col(v, ov, oc))
		st.add_vertex(v)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ov: PackedVector3Array, oc: PackedColorArray) -> void:
	_tri(st, a, b, c, ov, oc)
	_tri(st, a, c, d, ov, oc)


func _wall(st: SurfaceTool, a: Vector3, b: Vector3, flip: bool, ov: PackedVector3Array, oc: PackedColorArray) -> void:
	var a2: Vector3 = Vector3(a.x, BASE, a.z)
	var b2: Vector3 = Vector3(b.x, BASE, b.z)
	if flip:
		_quad(st, a, b, b2, a2, ov, oc)
	else:
		_quad(st, b, a, a2, b2, ov, oc)
