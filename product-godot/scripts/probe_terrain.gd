extends SceneTree
## Compare the scene's terrain surface with its trail treads: where does the ground sit
## relative to the path the artist moved?

func _initialize() -> void:
	var ps: PackedScene = load("res://scenes/woodland.tscn")
	var rootn: Node3D = ps.instantiate() as Node3D
	root.add_child(rootn)
	var terrain: MeshInstance3D = null
	var treads: Array = []
	for c in rootn.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			if mi.mesh is ArrayMesh:
				terrain = mi
			elif mi.mesh is BoxMesh:
				var bm := mi.mesh as BoxMesh
				if absf(bm.size.x - 3.0) < 0.4 and bm.size.y < 0.2:
					treads.append(mi)
	print("PROBE terrain found: ", terrain != null, "  treads: ", treads.size())
	if terrain == null or treads.is_empty():
		quit(0)
		return
	var arr: Array = (terrain.mesh as ArrayMesh).surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var to_world: Vector3 = -terrain.position
	print("PROBE terrain verts: ", verts.size(), "  offset ", str(to_world))
	var w := 0
	for i in range(0, treads.size(), maxi(treads.size() / 8, 1)):
		var t := treads[i] as MeshInstance3D
		var tp: Vector3 = t.position + to_world
		# nearest terrain vertex to this tread
		var best := 1e9
		var by := 0.0
		for v in verts:
			var d: float = Vector2(v.x - tp.x, v.z - tp.z).length()
			if d < best:
				best = d
				by = v.y
		print("PROBE tread at (%.1f, %.2f, %.1f)  ground %.2f  diff %+.2f" % [
			tp.x, tp.y, tp.z, by, by - tp.y])
		w += 1
	quit(0)
