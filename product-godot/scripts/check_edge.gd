extends SceneTree
func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var h := r.get_node("NewHillside") as Node3D
	var col := h.get_node("HillBody/Shape") as CollisionShape3D
	var faces: PackedVector3Array = (col.shape as ConcavePolygonShape3D).get_faces()
	var mi := h.get_node("HillSurface") as MeshInstance3D
	var verts: PackedVector3Array = (mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	# world space
	var wall_tris := 0
	var near_tris := 0
	var lowest := 1e9
	var highest := -1e9
	for i in range(0, faces.size(), 3):
		var a: Vector3 = h.to_global(faces[i])
		var b: Vector3 = h.to_global(faces[i + 1])
		var c: Vector3 = h.to_global(faces[i + 2])
		var dy: float = maxf(a.y, maxf(b.y, c.y)) - minf(a.y, minf(b.y, c.y))
		var midx: float = (a.x + b.x + c.x) / 3.0
		lowest = minf(lowest, minf(a.y, minf(b.y, c.y)))
		highest = maxf(highest, maxf(a.y, maxf(b.y, c.y)))
		if dy > 1.0:
			wall_tris += 1
			if midx < 56.0:
				near_tris += 1
	print("CH faces ", faces.size() / 3, " vertical-wall tris ", wall_tris, " near the bridge (x<56) ", near_tris)
	print("CH y range world ", lowest, " to ", highest)
	print("CH mesh verts ", verts.size())
	quit(0)
