extends SceneTree
func _initialize() -> void:
	var f := DirAccess.open("res://assets/woodtrees")
	var hit := 0
	for fn in f.get_files():
		if not fn.ends_with(".obj"):
			continue
		var ps: PackedScene = load("res://assets/woodtrees/" + fn)
		if ps == null:
			print("OBJ ", fn, " FAILED")
			continue
		var n: Node = ps.instantiate()
		root.add_child(n)
		var meshes := n.find_children("*", "MeshInstance3D", true, false)
		var with_tex := 0
		for m in meshes:
			var mi := m as MeshInstance3D
			var mat := mi.get_active_material(0) as StandardMaterial3D
			if mat != null and mat.albedo_texture != null:
				with_tex += 1
		print("OBJ ", fn, " meshes=", meshes.size(), " textured=", with_tex)
		n.free()
		hit += 1
		if hit >= 6:
			break
	quit(0)
