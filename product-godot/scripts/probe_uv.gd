extends SceneTree
func _initialize() -> void:
	var ps: PackedScene = load("res://assets/woodland/Tree_Pine_B.fbx")
	var n: Node = ps.instantiate()
	root.add_child(n)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var a: Array = m.mesh.surface_get_arrays(0)
		var uv = a[Mesh.ARRAY_TEX_UV]
		print("PROBE %s uv=%s" % [m.name, ("yes " + str(uv.size())) if uv != null else "NONE"])
	quit(0)
