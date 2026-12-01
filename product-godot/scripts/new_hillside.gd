extends SceneTree
## A second hillside beyond the bridge. Different geometry from the first: a stepped ridge of
## broad terraces with a plateau behind, built from its own grid rather than copied. Same
## palette and the same tree/rock meshes as the woodland.

const X0 := 56.0
const X1 := 116.0
const Z0 := -18.0
const Z1 := 26.0
const NX := 26
const NZ := 18
const DECK_Y := 8.73          # the bridge deck at its FAR end (sag is zero there)

var r: Node3D
var holder: Node3D


func _initialize() -> void:
	r = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var old := r.get_node_or_null("NewHillside")
	if old != null:
		r.remove_child(old)
	holder = Node3D.new()
	holder.name = "NewHillside"
	holder.position = Vector3(X0, DECK_Y, 0.0)     # local origin at the bridge landing
	r.add_child(holder)
	holder.owner = r
	_landing()
	_build_ground()
	_scatter()
	var packed := PackedScene.new()
	print("NH pack ", packed.pack(r))
	print("NH save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)


## A flat pad at deck height from the bridge's last plank out onto the hill.
func _landing() -> void:
	var mi := MeshInstance3D.new()
	mi.name = "LandingPad"
	var bm := BoxMesh.new()
	bm.size = Vector3(6.0, 0.5, 7.0)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#6b7a3f")
	mat.roughness = 0.97
	mi.material_override = mat
	# world 49.5 .. 58.5 in x, centred on the bridge's z, top at deck height
	mi.position = Vector3(55.0 - X0, -0.25, 4.73)
	holder.add_child(mi)
	mi.owner = r
	var sb := StaticBody3D.new()
	sb.name = "LandingBody"
	sb.position = mi.position
	var col := CollisionShape3D.new()
	col.name = "Shape"
	var sh := BoxShape3D.new()
	sh.size = bm.size
	col.shape = sh
	sb.add_child(col)
	col.owner = r
	holder.add_child(sb)
	sb.owner = r
	print("NH landing pad at world 54, deck ", DECK_Y)


## A real hill: rises from the bridge landing in a continuous slope, with two rounded
## shoulders and sideways undulation, deepening toward the back. No steps, no flat slab.
func _height(x: float, z: float) -> float:
	var u: float = clampf((x - X0) / (X1 - X0), 0.0, 1.0)     # 0 at the bridge, 1 far east
	# main rise: slow at the foot, steeper through the middle, easing onto a top
	var rise: float = smoothstep(0.0, 0.75, u) * 11.0
	# two rounded shoulders running away from the bridge
	var shoulder: float = exp(-pow((z - 3.0) / 14.0, 2.0)) * 3.0 + exp(-pow((z + 14.0) / 11.0, 2.0)) * 1.6
	# broad undulation so the surface is not a smooth ramp
	var undulate: float = sin(x * 0.18) * 1.1 + sin(z * 0.22) * 0.9
	# fine roughness
	var detail: float = sin(x * 0.9 + z * 0.4) * 0.28 + cos(x * 0.5 - z * 0.8) * 0.22
	var h: float = rise + shoulder * u + undulate * (0.35 + u * 0.65) + detail
	# fall away at the outer edges so it reads as a hill and not a cut block
	var edge: float = minf(minf(z - Z0, Z1 - z), minf(x - X0, X1 - x))
	h -= clampf(3.0 - edge * 0.6, 0.0, 3.0)
	return maxf(h, -1.5)


## A flat pad at deck height from the bridge's last plank out onto the hill.
func _colour(x: float, z: float, h: float) -> Color:
	var base := Color("#4e5b3c")
	if h > 5.0:
		base = Color("#5c6136")
	elif h > 2.5:
		base = Color("#6b7a3f")
	var wob: float = sin(x * 1.3) * sin(z * 1.1) * 0.05
	return Color(clampf(base.r + wob, 0, 1), clampf(base.g + wob, 0, 1), clampf(base.b + wob * 0.7, 0, 1))


func _build_ground() -> void:
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in NX + 1:
		var fx := float(i) / float(NX)
		var x: float = X0 + fx * (X1 - X0)
		for j in NZ + 1:
			var fz := float(j) / float(NZ)
			var z: float = Z0 + fz * (Z1 - Z0)
			var h: float = _height(x, z)
			verts.append(Vector3(x, h, z))
			cols.append(_colour(x, z, h))
			# normal from the height field's gradient
			var e := 0.6
			var hx: float = _height(x + e, z) - _height(x - e, z)
			var hz: float = _height(x, z + e) - _height(x, z - e)
			var n := Vector3(-hx, 2.0 * e, -hz).normalized()
			norms.append(n)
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
	mi.position = -holder.position              # undo the holder offset: vertices are world-space
	holder.add_child(mi)
	mi.owner = r
	var sb := StaticBody3D.new()
	sb.name = "HillBody"
	sb.position = mi.position
	var col := CollisionShape3D.new()
	col.name = "Shape"
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(mesh.get_faces())
	col.shape = sh
	sb.add_child(col)
	col.owner = r
	holder.add_child(sb)
	sb.owner = r
	print("NH verts ", verts.size(), " tris ", idx.size() / 3)


## Trees and rocks, copied from the woodland's own meshes, scattered on the terraces.
func _scatter() -> void:
	var trees: Array = []
	var rocks: Array = []
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.mesh.resource_path.contains("Hillside"):
			continue
		var nm := String(mi.name)
		if nm.begins_with("tree-") or nm.begins_with("Tree"):
			trees.append(mi.mesh)
		elif nm.begins_with("rock") or nm.begins_with("Rock"):
			rocks.append(mi.mesh)
	print("NH donors trees ", trees.size(), " rocks ", rocks.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var tcount := 0
	var rcount := 0
	for i in 520:
		if tcount >= 48 and rcount >= 26:
			break
		var x: float = rng.randf_range(X0 + 6.0, X1 - 6.0)
		var z: float = rng.randf_range(Z0 + 5.0, Z1 - 5.0)
		var h: float = _height(x, z)
		if h < 0.6:
			continue
		var is_tree := rng.randf() < 0.65
		if is_tree and trees.is_empty():
			continue
		if not is_tree and rocks.is_empty():
			continue
		if is_tree and tcount >= 48:
			continue
		if not is_tree and rcount >= 26:
			continue
		var mi2 := MeshInstance3D.new()
		mi2.mesh = trees[rng.randi() % trees.size()] if is_tree else rocks[rng.randi() % rocks.size()]
		mi2.position = Vector3(x - X0, h - DECK_Y + (0.2 if is_tree else 0.0), z)
		mi2.rotation_degrees.y = rng.randf_range(0, 360)
		mi2.scale = Vector3.ONE * rng.randf_range(0.85, 1.5)
		mi2.name = ("Tree%d" % tcount) if is_tree else ("Rock%d" % rcount)
		holder.add_child(mi2)
		mi2.owner = r
		if is_tree:
			tcount += 1
		else:
			rcount += 1
	print("NH scattered trees ", tcount, " rocks ", rcount)
