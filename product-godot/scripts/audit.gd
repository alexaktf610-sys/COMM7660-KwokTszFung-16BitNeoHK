extends SceneTree
func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var terrain: MeshInstance3D = null
	var most := -1
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is ArrayMesh:
			var c: int = (mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
			if c > most:
				most = c
				terrain = mi
	var surf_mat = (terrain.mesh as ArrayMesh).surface_get_material(0)
	print("AU terrain: verts=%d surface_mat=%s override=%s" % [most, str(surf_mat != null),
		str(terrain.material_override != null)])
	var col = (terrain.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	print("AU terrain colours: ", col != null and col.size() > 0)
	var trees := 0
	var sideways := 0
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi2 := n as MeshInstance3D
		if String(mi2.name).begins_with("tree-"):
			trees += 1
			if absf(mi2.rotation_degrees.x) > 5.0 or absf(mi2.rotation_degrees.z) > 5.0:
				sideways += 1
	print("AU trees=%d sideways=%d" % [trees, sideways])
	var treads := 0
	var textured := 0
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi3 := n as MeshInstance3D
		if mi3.mesh is BoxMesh:
			var bm := mi3.mesh as BoxMesh
			if absf(bm.size.x - 3.0) < 0.45 and bm.size.y < 0.2:
				treads += 1
				var m := mi3.material_override as StandardMaterial3D
				if m != null and m.albedo_texture != null:
					textured += 1
	print("AU treads=%d textured=%d" % [treads, textured])
	quit(0)
