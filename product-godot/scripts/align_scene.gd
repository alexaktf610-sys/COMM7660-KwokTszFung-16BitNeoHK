extends SceneTree
## The scene is mixed-space: the trail treads are local (x -15..12) while the terrain mesh's
## vertices and the rocks are world (x 96..142). main.gd offsets the whole node by (111, 0, -55),
## so terrain and rocks ended up 111 m east of the trail — off screen, which is why neither the
## rocks nor the hillside paint were visible. Shift the world-space data into local space.

func _initialize() -> void:
	var rootn: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(rootn)
	var off := Vector3(111.0, 0.0, -55.0)
	var terrain: MeshInstance3D = null
	var most := -1
	for n in rootn.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is ArrayMesh:
			var c: int = (mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
			if c > most:
				most = c
				terrain = mi
	if terrain == null:
		print("AL no terrain")
		quit(1)
		return
	# terrain: shift the vertices, not the node
	var src: ArrayMesh = terrain.mesh
	var out := ArrayMesh.new()
	for si in src.get_surface_count():
		var arr: Array = src.surface_get_arrays(si)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nv := PackedVector3Array()
		nv.resize(vs.size())
		for i in vs.size():
			nv[i] = vs[i] - off
		arr[Mesh.ARRAY_VERTEX] = nv
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(si, src.surface_get_material(si))
	terrain.mesh = out
	terrain.position = Vector3.ZERO
	print("AL terrain shifted; verts ", most)
	# rocks: shift their positions
	var moved := 0
	for n in rootn.find_children("*", "MeshInstance3D", true, false):
		var mi2 := n as MeshInstance3D
		if mi2 == terrain:
			continue
		if not String(mi2.name).begins_with("rock_"):
			continue
		mi2.position -= off
		moved += 1
	print("AL rocks shifted: ", moved)
	# rebuild the terrain collider
	for n in rootn.find_children("*", "CollisionShape3D", true, false):
		var cs := n as CollisionShape3D
		if cs.shape is ConcavePolygonShape3D:
			var sh := ConcavePolygonShape3D.new()
			sh.set_faces(out.get_faces())
			sh.backface_collision = true
			cs.shape = sh
	var packed := PackedScene.new()
	print("AL pack err", packed.pack(rootn))
	print("AL save err", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
