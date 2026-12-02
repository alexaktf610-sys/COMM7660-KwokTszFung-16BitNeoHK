extends SceneTree
## Anything near the playground crossing that is dark and big enough to read as a black block.
func _initialize() -> void:
	var r: Node3D = (load("res://scenes/open_area.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var centre := Vector3(54.0, 0.0, -55.5)
	var out: Array = []
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		var c := a.position + a.size * 0.5
		if Vector2(c.x - centre.x, c.z - centre.z).length() > 14.0:
			continue
		var col := Color(-1, -1, -1)
		var shaded := "-"
		if mi.material_override is StandardMaterial3D:
			var m := mi.material_override as StandardMaterial3D
			col = m.albedo_color
			shaded = "ovr"
		else:
			for i in mi.mesh.get_surface_count():
				var mm = mi.mesh.surface_get_material(i)
				if mm is StandardMaterial3D:
					col = (mm as StandardMaterial3D).albedo_color
					shaded = "surf"
					break
		out.append("%-22s %s a=%.1fx%.1fx%.1f c=%.1f,%.1f,%.1f col=%s" % [
			String(mi.name).substr(0, 22), shaded, a.size.x, a.size.y, a.size.z, c.x, c.y, c.z, col])
	out.sort()
	print("PB meshes within 14 m of the playground: ", out.size())
	for line in out:
		print("PB  ", line)
	quit(0)
