extends SceneTree
## Every trail tread gets a collider under it. Without these the player falls through the
## trail wherever the terrain does not happen to be underneath.

func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	# existing colliders, so we do not double up
	var covered: Array = []
	for n in r.find_children("*", "StaticBody3D", true, false):
		covered.append((n as Node3D).position)
	var made := 0
	for node in r.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh is BoxMesh:
			var bm := mi.mesh as BoxMesh
			if absf(bm.size.x - 3.0) < 0.45 and bm.size.y < 0.2:
				var near := false
				for c in covered:
					if (c as Vector3).distance_to(mi.position) < 1.2:
						near = true
						break
				if near:
					continue
				var sb := StaticBody3D.new()
				var col := CollisionShape3D.new()
				var shape := BoxShape3D.new()
				shape.size = Vector3(bm.size.x, 0.3, bm.size.z)
				col.shape = shape
				sb.add_child(col)
				sb.position = mi.position + Vector3(0.0, -0.15, 0.0)
				sb.name = "TreadCollider"
				r.add_child(sb)
				sb.owner = r
				made += 1
	print("TC colliders added: ", made)
	var packed := PackedScene.new()
	print("TC pack ", packed.pack(r))
	print("TC save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)
