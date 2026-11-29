extends SceneTree
## Rocks from the Rocks pack, graded by distance from the trail: small stones hug the path,
## medium and large boulders stand further out. No trees anywhere.

var _root: Node3D
var _terrain: MeshInstance3D
var _treads: Array = []


func _initialize() -> void:
	# GUARD: the rock layout is hand-tuned and saved in scenes/woodland.tscn. Re-running this
	# would rewrite the whole scene and throw those counts away. --force only if you mean it.
	if FileAccess.file_exists("res://scenes/woodland.tscn") and not "--force" in OS.get_cmdline_args():
		print("REFUSING: rock layout is hand-tuned in scenes/woodland.tscn. Pass --force to")
		print("discard it and re-scatter from this script.")
		quit(1)
		return
	_root = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(_root)
	# terrain = largest mesh; its vertices are in mesh space, its node carries the offset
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
	print("RG terrain ", most, " treads ", _treads.size(), " offset ", str(_terrain.position))
	var src: PackedScene = load("res://assets/trocks/rocks.fbx")
	if src == null:
		print("RG pack missing")
		quit(1)
		return
	var probe: Node3D = src.instantiate()
	root.add_child(probe)
	var meshes: Array = []
	for mi3 in probe.find_children("*", "MeshInstance3D", true, false):
		meshes.append((mi3 as MeshInstance3D).mesh)
	probe.free()
	var verts: PackedVector3Array = (_terrain.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var holder := Node3D.new()
	holder.name = "Rocks"
	_root.add_child(holder)
	holder.owner = _root
	var mat := StandardMaterial3D.new()
	var tex: Texture2D = load("res://assets/trocks/color_atlas.png")
	if tex != null:
		mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.95
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var placed := 0
	for i in 700:
		# local position, inside the hillside
		var lx: float = rng.randf_range(-14.0, 30.0)
		var lz: float = rng.randf_range(-30.0, 32.0)
		# distance to the trail, in local space
		var dmin := 1e9
		for t in _treads:
			dmin = minf(dmin, Vector2(lx - (t as Vector3).x, lz - (t as Vector3).z).length())
		if dmin < 2.2:
			continue
		# height from the terrain, whose vertices are in mesh space
		var wx: float = lx - _terrain.position.x
		var wz: float = lz - _terrain.position.z
		var best := 1e9
		var hy := 0.0
		for v in verts:
			var dd: float = Vector2(v.x - wx, v.z - wz).length()
			if dd < best:
				best = dd
				hy = v.y + _terrain.position.y
		var s: float
		if dmin < 9.0:
			s = rng.randf_range(0.22, 0.45)      # small stones near the trail
		elif dmin < 20.0:
			s = rng.randf_range(0.45, 1.0)       # medium
		else:
			s = rng.randf_range(1.0, 2.1)        # large, far out
		var mi4 := MeshInstance3D.new()
		mi4.name = "rock_%d" % i
		mi4.mesh = meshes[i % meshes.size()]
		mi4.material_override = mat
		mi4.position = Vector3(lx, hy - 0.05 * s, lz)
		mi4.rotation_degrees.y = rng.randf_range(0, 360)
		mi4.scale = Vector3.ONE * s
		holder.add_child(mi4)
		mi4.owner = _root
		placed += 1
	print("RG rocks placed ", placed)
	var packed := PackedScene.new()
	print("RG pack err", packed.pack(_root))
	print("RG save err", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	print("RG nodes ", packed.get_state().get_node_count())
