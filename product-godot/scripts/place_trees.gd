extends SceneTree
## 50-80 trees from the dist OBJ set, on the hillside, flattened into plain MeshInstance3D
## nodes so each keeps the OBJ's own material and texture without ownership problems.

const TREES := 70

var _root: Node3D
var _terrain: MeshInstance3D
var _treads: Array = []


func _initialize() -> void:
	_root = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(_root)
	var most := -1
	for n in _root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is ArrayMesh:
			var c: int = (mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
			if c > most:
				most = c
				_terrain = mi
	for n in _root.find_children("*", "MeshInstance3D", true, false):
		var mi2 := n as MeshInstance3D
		if mi2.mesh is BoxMesh:
			var bm := mi2.mesh as BoxMesh
			if absf(bm.size.x - 3.0) < 0.45 and bm.size.y < 0.2:
				_treads.append(mi2.position)
	var verts: PackedVector3Array = (_terrain.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	# the models
	var d := DirAccess.open("res://assets/woodglb")
	if d == null:
		print("PT obj_mtl folder missing")
		quit(1)
		return
	var models: Array = []
	for fn in d.get_files():
		if fn.ends_with(".glb"):
			var ps: PackedScene = load("res://assets/woodglb/" + fn)
			if ps != null:
				models.append([fn, ps])
	print("PT models: ", models.size())
	if models.is_empty():
		quit(1)
		return
	var holder := Node3D.new()
	holder.name = "Trees"
	_root.add_child(holder)
	holder.owner = _root
	var rng := RandomNumberGenerator.new()
	rng.seed = 5511
	var placed := 0
	var tries := 0
	while placed < TREES and tries < 900:
		tries += 1
		var lx: float = rng.randf_range(-14.0, 30.0)
		var lz: float = rng.randf_range(-30.0, 32.0)
		var dmin := 1e9
		for t in _treads:
			dmin = minf(dmin, Vector2(lx - (t as Vector3).x, lz - (t as Vector3).z).length())
		if dmin < 5.5:
			continue                      # keep the trail corridor open
		var wx: float = lx - _terrain.position.x
		var wz: float = lz - _terrain.position.z
		var best := 1e9
		var hy := 0.0
		for v in verts:
			var dd: float = Vector2(v.x - wx, v.z - wz).length()
			if dd < best:
				best = dd
				hy = v.y + _terrain.position.y
		var pick: Array = models[placed % models.size()]
		var inst: Node3D = (pick[1] as PackedScene).instantiate()
		root.add_child(inst)
		var sc: float = rng.randf_range(0.8, 1.6)
		var yaw: float = rng.randf_range(0, 360)
		var made := 0
		for m in inst.find_children("*", "MeshInstance3D", true, false):
			var src := m as MeshInstance3D
			if src.mesh == null:
				continue
			var flat := MeshInstance3D.new()
			flat.name = "%s_%d" % [String(pick[0]).get_basename(), placed]
			flat.mesh = src.mesh                     # shares the mesh, keeps its OBJ material
			flat.position = Vector3(lx, hy, lz) + src.position * sc
			flat.rotation_degrees.y = yaw
			flat.scale = Vector3.ONE * sc
			holder.add_child(flat)
			flat.owner = _root
			made += 1
		inst.free()
		if made > 0:
			placed += 1
	print("PT trees placed ", placed, " of ", TREES)
	var packed := PackedScene.new()
	print("PT pack err", packed.pack(_root))
	print("PT save err", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	print("PT nodes ", packed.get_state().get_node_count())
