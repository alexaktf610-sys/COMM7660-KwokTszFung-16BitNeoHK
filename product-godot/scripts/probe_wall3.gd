extends SceneTree
## Tall, flat, THICK, textured panels anywhere in the baked open area — the kind of thing that
## stands in the open as a block. Billboard textures are excluded by the depth floor.
var r: Node3D
var frames := 0
func _initialize() -> void:
	r = (load("res://scenes/open_area.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 25:
		return false
	var rows: Array = []
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		var thin_x := a.size.x > 3.0 and a.size.x < 30.0 and a.size.z > 0.2 and a.size.z < 1.5
		var thin_z := a.size.z > 3.0 and a.size.z < 30.0 and a.size.x > 0.2 and a.size.x < 1.5
		if not (thin_x or thin_z) or a.size.y < 2.5:
			continue
		var tex := ""
		if mi.material_override is StandardMaterial3D:
			var m := mi.material_override as StandardMaterial3D
			if m.albedo_texture != null:
				tex = m.albedo_texture.resource_path.get_file()
		else:
			for i in mi.mesh.get_surface_count():
				var s = mi.mesh.surface_get_material(i)
				if s is StandardMaterial3D and (s as StandardMaterial3D).albedo_texture != null:
					tex = (s as StandardMaterial3D).albedo_texture.resource_path.get_file()
					break
		if tex == "":
			continue
		var c := a.position + a.size * 0.5
		rows.append("%-6s %.2fx%.2fx%.2f c=%.1f,%.1f,%.1f %s" % [
			String(mi.name).substr(0, 6), a.size.x, a.size.y, a.size.z, c.x, c.y, c.z, tex])
	print("PW3 thick tall textured panels: ", rows.size())
	for l in rows:
		print("PW3  ", l)
	quit(0)
	return true
