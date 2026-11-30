extends SceneTree
func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var offs := Vector3(111.0, 0.0, -55.0)
	var t: Array = []
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is BoxMesh:
			var bm := mi.mesh as BoxMesh
			if absf(bm.size.x - 3.0) < 0.45 and bm.size.y < 0.2:
				t.append(mi.position + offs)
	t.sort_custom(func(a, b): return a.x < b.x)
	for i in mini(3, t.size()):
		var p: Vector3 = t[i]
		print("PS start x %.1f y %.2f z %.1f" % [p.x, p.y, p.z])
	quit(0)
