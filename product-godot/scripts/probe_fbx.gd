extends SceneTree
## Why is a tree white? Report what the imported FBX actually contains.

func _initialize() -> void:
	var ps: PackedScene = load("res://assets/woodland/Tree_Pine_B.fbx")
	if ps == null:
		print("PROBE fbx failed to load")
		quit(1)
		return
	var n: Node = ps.instantiate()
	root.add_child(n)
	var meshes := n.find_children("*", "MeshInstance3D", true, false)
	print("PROBE mesh instances: ", meshes.size())
	for m in meshes.slice(0, 4):
		var mi := m as MeshInstance3D
		print("  node=%s mesh=%s surfaces=%d override=%s" % [
			mi.name, str(mi.mesh != null), mi.mesh.get_surface_count() if mi.mesh else -1,
			str(mi.material_override != null)])
		if mi.mesh != null:
			for si in mi.mesh.get_surface_count():
				var mat: Material = mi.mesh.surface_get_material(si)
				print("    surface %d material=%s" % [si, str(mat)])
	var tex: Texture2D = load("res://assets/woodland/Tree_Pine_B_0.png")
	print("PROBE atlas loaded: ", tex != null, " ", str(tex.get_size()) if tex else "")
	quit(0)
