extends SceneTree
## Which meshes in the scene would still render with no vertex colour applied?

func _initialize() -> void:
	var rootn: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate()
	root.add_child(rootn)
	var total := 0
	var unpainted: Array = []
	for n in rootn.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.mesh is BoxMesh:
			continue
		total += 1
		var arr: Array = (mi.mesh as ArrayMesh).surface_get_arrays(0)
		var col = arr[Mesh.ARRAY_COLOR]
		var mat := mi.material_override as StandardMaterial3D
		var has_vc: bool = mat != null and mat.vertex_color_use_as_albedo
		if col == null or col.size() == 0 or not has_vc:
			unpainted.append("%s (verts=%d colour=%s vc_mat=%s)" % [
				mi.name, (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(),
				str(col != null and col.size() > 0), str(has_vc)])
	print("UI total prop meshes: ", total)
	print("UI unpainted: ", unpainted.size())
	for u in unpainted.slice(0, 12):
		print("   ", u)
	quit(0)
