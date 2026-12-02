extends SceneTree
## The baked passage froze four corridor walls from a layout that no longer exists: two at
## z = -51, one at z = -60, one at z = -67, each 7 m tall and 0.4-0.5 m thick. They stand in
## the open now, and one of them is the textured block across the character's path. Remove the
## panels and their StaticBody colliders together, or the wall would remain as invisible geometry.
func _initialize() -> void:
	var r: Node3D = (load("res://scenes/passage_level.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var doomed: Array[Node] = []
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var a: AABB = mi.transform * mi.get_aabb()
		var flat := (a.size.x > 10.0 and a.size.z > 0.25 and a.size.z < 1.2) or (a.size.z > 10.0 and a.size.x > 0.25 and a.size.x < 1.2)
		if not flat or a.size.y < 5.0:
			continue
		doomed.append(mi)
		print("DW mesh ", mi.name, " size ", a.size, " pos ", mi.position)
		# its collider, if it sits beside it in the same parent
		var par := mi.get_parent()
		if par != null:
			for sib in par.get_children():
				if sib is StaticBody3D and (sib as Node3D).position.distance_to(mi.position) < 0.6:
					doomed.append(sib)
					print("DW   + collider ", (sib as Node).name)
	print("DW removing ", doomed.size(), " nodes")
	for n in doomed:
		n.get_parent().remove_child(n)
		n.queue_free()
	var packed := PackedScene.new()
	print("DW pack ", packed.pack(r), " save ", ResourceSaver.save(packed, "res://scenes/passage_level.tscn"))
	quit(0)
