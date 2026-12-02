extends SceneTree
## Big flat textured panels in the baked passage scene: a wall across the corridor reads as a
## textured block in front of the character.
func _initialize() -> void:
	var r: Node3D = (load("res://scenes/passage_level.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var rows: Array = []
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		var c := a.position + a.size * 0.5
		var flat := a.size.x > 5.0 or a.size.z > 5.0
		if not flat or a.size.y < 3.0:
			continue
		var tex := ""
		if mi.material_override is StandardMaterial3D:
			var m := mi.material_override as StandardMaterial3D
			if m.albedo_texture != null:
				tex = m.albedo_texture.resource_path
		else:
			for i in mi.mesh.get_surface_count():
				var s = mi.mesh.surface_get_material(i)
				if s is StandardMaterial3D and (s as StandardMaterial3D).albedo_texture != null:
					tex = (s as StandardMaterial3D).albedo_texture.resource_path
					break
		if tex == "":
			continue
		rows.append("%-12s a=%.1fx%.1fx%.1f c=%.1f,%.1f,%.1f tex=%s" % [
			String(mi.name).substr(0, 12), a.size.x, a.size.y, a.size.z, c.x, c.y, c.z, tex.get_file()])
	print("PW large textured panels: ", rows.size())
	for l in rows:
		print("PW  ", l)
	quit(0)
