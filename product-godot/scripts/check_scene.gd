extends SceneTree
func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate()
	root.add_child(r)
	var terrain: MeshInstance3D = null
	var most := -1
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is ArrayMesh:
			var vc: int = (mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
			if vc > most:
				most = vc
				terrain = mi
	var col = (terrain.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var mat := terrain.material_override as StandardMaterial3D
	print("CK terrain verts=%d has_colour=%s vc_material=%s" % [most, str(col != null and col.size() > 0),
		str(mat != null and mat.vertex_color_use_as_albedo)])
	var treads := 0
	var with_tex := 0
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi2 := n as MeshInstance3D
		if mi2.mesh is BoxMesh:
			treads += 1
			var m2 := mi2.material_override as StandardMaterial3D
			if m2 != null and m2.albedo_texture != null:
				with_tex += 1
	print("CK treads=%d with_texture=%d" % [treads, with_tex])
	print("CK rock nodes=%d" % r.find_children("rock_*", "MeshInstance3D", true, false).size())
	quit(0)
