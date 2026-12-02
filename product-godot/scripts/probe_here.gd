extends SceneTree
## Everything tall within 9 m of (62, -71) — the spot read off the minimap — with names, sizes,
## positions and texture, so the block in front of the character names itself.
var m: Node
var frames := 0
func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 200:
		return false
	var centre := Vector2(62.0, -71.0)
	var rows: Array = []
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		var c := a.position + a.size * 0.5
		if Vector2(c.x - centre.x, c.z - centre.y).length() > 9.0:
			continue
		if a.size.y < 1.0:
			continue
		var tex := "(palette)"
		var mt: Material = mi.material_override
		if mt == null and mi.mesh.get_surface_count() > 0:
			mt = mi.mesh.surface_get_material(0)
		if mt is StandardMaterial3D:
			var s := mt as StandardMaterial3D
			if s.albedo_texture == null:
				tex = "(palette)"
			elif s.albedo_texture.resource_path == "":
				tex = "(embedded)"
			else:
				tex = s.albedo_texture.resource_path.get_file()
		var pname := String(mi.get_parent().name) if mi.get_parent() != null else "-"
		rows.append("%-12s p=%-10s %.1fx%.1fx%.1f c=%.1f,%.1f,%.1f %s" % [
			String(mi.name).substr(0, 12), pname.substr(0, 10), a.size.x, a.size.y, a.size.z,
			c.x, c.y, c.z, tex])
	rows.sort()
	print("PH meshes near (62,-71): ", rows.size())
	for l in rows:
		print("PH  ", l)
	quit(0)
	return true
