extends SceneTree
## The pebble-facing block at (66.8, 1.2, -47.0), 2.3 x 2.5 x 5.6, lying at 22 degrees. Identified
## by its texture and position rather than by shape, which is what the earlier passes got wrong.
func _initialize() -> void:
	var r: Node3D = (load("res://scenes/open_area.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var doomed: Array[Node] = []
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var a: AABB = mi.transform * mi.get_aabb()
		var c := a.position + a.size * 0.5
		if absf(c.x - 66.8) > 1.0 or absf(c.z + 47.0) > 1.0:
			continue
		var tex := ""
		var mt: Material = mi.material_override
		if mt == null and mi.mesh.get_surface_count() > 0:
			mt = mi.mesh.surface_get_material(0)
		if mt is StandardMaterial3D and (mt as StandardMaterial3D).albedo_texture != null:
			tex = (mt as StandardMaterial3D).albedo_texture.resource_path.get_file()
		print("DB candidate ", mi.name, " size ", a.size, " tex ", tex)
		if tex.contains("pebbles_round"):
			doomed.append(mi)
			var par := mi.get_parent()
			if par != null:
				for sib in par.get_children():
					if sib is StaticBody3D and (sib as Node3D).position.distance_to(mi.position) < 0.8:
						doomed.append(sib)
						print("DB   + collider ", (sib as Node).name)
	print("DB removing ", doomed.size())
	for n in doomed:
		n.get_parent().remove_child(n)
		n.queue_free()
	var packed := PackedScene.new()
	print("DB pack ", packed.pack(r), " save ", ResourceSaver.save(packed, "res://scenes/open_area.tscn"))
	quit(0)
