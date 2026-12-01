extends SceneTree
## The plateau from before, but with a slope falling away in the middle: level at the bridge
## edge, a smooth dip through the centre of the hill, rising again behind it.

const TOP_Y := 8.73
const X0 := 52.0
const X1 := 118.0
const Z_HALF := 22.0
const Z_MID := 4.73
const NX := 44
const NZ := 28
const DIP := 3.2            # how far the middle falls


func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	for nm in ["NewHillside", "NewHillside2"]:
		var old := r.get_node_or_null(nm)
		if old != null:
			r.remove_child(old)
	var holder := Node3D.new()
	holder.name = "NewHillside"
	holder.position = Vector3(0.0, TOP_Y, 0.0)
	r.add_child(holder)
	holder.owner = r
	_build(holder, r)
	var packed := PackedScene.new()
	print("HV pack ", packed.pack(r))
	print("HV save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	# verify from the file
	var again: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	var h := again.get_node_or_null("NewHillside")
	var surf := h.get_node_or_null("HillSurface") as MeshInstance3D if h != null else null
	var body := h.get_node_or_null("HillBody")
	var shape := body.get_node_or_null("Shape") as CollisionShape3D if body != null else null
	var ok: bool = shape != null and shape.shape is ConcavePolygonShape3D
	var faces: int = (shape.shape as ConcavePolygonShape3D).get_faces().size() / 3 if ok else 0
	print("HV VERIFY mesh ", surf != null, " collider ", ok, " faces ", faces)
	again.free()
	quit(0)


## Height: level at the west edge, dipping through the middle, back up toward the east.
func _h(x: float, z: float) -> float:
	var u: float = (x - X0) / (X1 - X0)                 # 0 west, 1 east
	# the dip: centred just past midway, smooth, and strongest across the middle of the width
	var dip: float = exp(-pow((u - 0.52) / 0.19, 2.0))
	var across: float = 1.0 - pow(absf(z - Z_MID) / Z_HALF, 2.0) * 0.45
	return -DIP * dip * across


func _build(holder: Node3D, r: Node3D) -> void:
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in NX + 1:
		var x: float = X0 + float(i) / float(NX) * (X1 - X0)
		for j in NZ + 1:
			var z: float = (Z_MID - Z_HALF) + float(j) / float(NZ) * (Z_HALF * 2.0)
			var hh: float = _h(x, z)
			verts.append(Vector3(x, hh, z))
			# greener low, browner on the slope, like the original palette
			var c := Color("#4e5b3c") if hh > -0.8 else Color("#6b7a3f")
			var wob: float = sin(x * 1.3) * sin(z * 1.1) * 0.04
			cols.append(Color(clampf(c.r + wob, 0, 1), clampf(c.g + wob, 0, 1), clampf(c.b + wob, 0, 1)))
			var e := 0.7
			var hx: float = _h(x + e, z) - _h(x - e, z)
			var hz: float = _h(x, z + e) - _h(x, z - e)
			norms.append(Vector3(-hx, 2.0 * e, -hz).normalized())
	for i in NX:
		for j in NZ:
			var a: int = i * (NZ + 1) + j
			var b: int = (i + 1) * (NZ + 1) + j
			idx.append_array([a, a + 1, b, b, a + 1, b + 1])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.98
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = "HillSurface"
	mi.mesh = mesh
	mi.material_override = mat
	holder.add_child(mi)
	mi.owner = r
	var sb := StaticBody3D.new()
	sb.name = "HillBody"
	holder.add_child(sb)
	sb.owner = r
	var col := CollisionShape3D.new()
	col.name = "Shape"
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(mesh.get_faces())
	col.shape = sh
	sb.add_child(col)
	col.owner = r
	# keep the thin sides so it does not read as a floating sheet
	var wall := MeshInstance3D.new()
	wall.name = "HillSkirt"
	var wbm := BoxMesh.new()
	wbm.size = Vector3(X1 - X0, 4.0, Z_HALF * 2.0)
	wall.mesh = wbm
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color("#3f4a3a")
	wall.material_override = wmat
	wall.position = Vector3((X0 + X1) * 0.5, -DIP - 2.0, Z_MID)
	holder.add_child(wall)
	wall.owner = r
	print("HV verts ", verts.size(), " tris ", idx.size() / 3)
