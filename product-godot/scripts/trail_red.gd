extends SceneTree
## Diagnostic: flat red, no texture. Tells us whether the treads receive the material at all.

func _initialize() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.1, 0.1)
	mat.vertex_color_use_as_albedo = false
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED   # ignores lighting entirely
	print("RD tres ", ResourceSaver.save(mat, "res://assets/materials/trail_treads.tres"))
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var res: StandardMaterial3D = load("res://assets/materials/trail_treads.tres")
	var n := 0
	for node in r.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh is BoxMesh:
			var bm := mi.mesh as BoxMesh
			if absf(bm.size.x - 3.0) < 0.45 and bm.size.y < 0.2:
				mi.material_override = res
				n += 1
	print("RD treads ", n)
	var packed := PackedScene.new()
	print("RD pack ", packed.pack(r))
	print("RD save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
