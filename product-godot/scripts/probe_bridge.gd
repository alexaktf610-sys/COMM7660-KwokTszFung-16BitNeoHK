extends SceneTree
func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var offs := Vector3(111.0, 0.0, -55.0)
	var treads: Array = []
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is BoxMesh:
			var bm := mi.mesh as BoxMesh
			if absf(bm.size.x - 3.0) < 0.45 and bm.size.y < 0.2:
				treads.append(mi.position)
	treads.sort_custom(func(a, b): return a.x < b.x)
	var n2: int = treads.size()
	print("PB treads ", n2)
	for i in range(maxi(0, n2 - 4), n2):
		var p: Vector3 = treads[i] + offs
		print("PB tread world x %.1f y %.2f z %.1f" % [p.x, p.y, p.z])
	var b := r.get_node_or_null("SwingingBridge")
	if b != null:
		print("PB bridge at ", (b as Node3D).position + offs, " children ", b.get_child_count())
	else:
		print("PB bridge MISSING")
	quit(0)
