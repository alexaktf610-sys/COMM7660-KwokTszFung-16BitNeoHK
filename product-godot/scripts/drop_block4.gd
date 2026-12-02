extends SceneTree
## The underscore-named duplicate lives in world_baked.tscn as an override on the OpenArea
## instance. Remove it and confirm against the FILE, not the live world.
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
		print("DB4 mesh ", mi.get_path(), " owner ", (mi.owner.name if mi.owner != null else "null"))
		doomed.append(mi)
		var par := mi.get_parent()
		if par != null:
			for sib in par.get_children():
				if sib is StaticBody3D and (sib as Node3D).position.distance_to(mi.position) < 1.0:
					doomed.append(sib)
					print("DB4   + collider ", (sib as Node).name)
	print("DB4 total ", doomed.size())
	for n in doomed:
		var par := n.get_parent()
		if par == null:
			continue
		par.remove_child(n)
		n.queue_free()
	var packed := PackedScene.new()
	print("DB4 pack ", packed.pack(r), " save ", ResourceSaver.save(packed, "res://scenes/world_baked.tscn"))
	quit(0)
