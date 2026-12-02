extends SceneTree
## The second slab beside the first: 4.5 x 2.5 x 6.5 at (68.0, 1.2, -47.0), palette material,
## present twice in the baked scene. Matched by geometry and position, not by texture — the
## palette material is why the texture probes never saw it.
func _initialize() -> void:
	var r: Node3D = (load("res://scenes/world_baked.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var doomed: Array[Node] = []
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var a: AABB = mi.transform * mi.get_aabb()
		var c := a.position + a.size * 0.5
		if absf(c.x - 68.0) > 1.5 or absf(c.z + 47.0) > 1.5:
			continue
		if a.size.y < 2.0 or a.size.y > 3.0:
			continue
		print("DB2 removing ", mi.get_path(), " size ", a.size, " at ", c)
		doomed.append(mi)
		var par := mi.get_parent()
		if par != null:
			for sib in par.get_children():
				if sib is StaticBody3D and (sib as Node3D).position.distance_to(mi.position) < 1.0:
					doomed.append(sib)
					print("DB2   + collider ", (sib as Node).name)
	print("DB2 total ", doomed.size())
	for n in doomed:
		n.get_parent().remove_child(n)
		n.queue_free()
	var packed := PackedScene.new()
	print("DB2 pack ", packed.pack(r), " save ", ResourceSaver.save(packed, "res://scenes/world_baked.tscn"))
	quit(0)
