extends SceneTree
## Find every plank-like mesh in the woodland scene and report which node owns it.

func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var by_parent: Dictionary = {}
	var total := 0
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not (mi.mesh is BoxMesh):
			continue
		var s := (mi.mesh as BoxMesh).size
		# bridge planks: thin, narrow along the span, wide across
		if s.y < 0.15 and s.z > 2.0 and s.z < 4.0 and s.x < 1.0:
			total += 1
			var pn := String(mi.get_parent().name)
			by_parent[pn] = int(by_parent.get(pn, 0)) + 1
	print("FP plank-like meshes ", total)
	for k in by_parent.keys():
		print("FP parent ", k, " -> ", by_parent[k])
	quit(0)
