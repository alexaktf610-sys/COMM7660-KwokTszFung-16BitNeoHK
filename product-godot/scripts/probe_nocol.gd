extends SceneTree
## Large textured meshes that have NO collider anywhere near them — the painted scenery panels.
## Level geometry always comes with a StaticBody; these do not, which is what separates them.
var m: Node
var frames := 0
func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 90:
		return false
	m.call("_ensure_garden")
	if frames < 200:
		return false
	var bodies: Array = m.find_children("*", "StaticBody3D", true, false)
	var rows: Array = []
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var tex := ""
		var mt: Material = mi.material_override
		if mt == null and mi.mesh.get_surface_count() > 0:
			mt = mi.mesh.surface_get_material(0)
		if mt is StandardMaterial3D and (mt as StandardMaterial3D).albedo_texture != null:
			tex = (mt as StandardMaterial3D).albedo_texture.resource_path.get_file()
		if tex == "":
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		var area: float = maxf(a.size.x * a.size.y, maxf(a.size.y * a.size.z, a.size.x * a.size.z))
		if area < 12.0:
			continue
		var c := a.position + a.size * 0.5
		var has_col := false
		for b in bodies:
			if (b as Node3D).global_position.distance_to(c) < 2.5:
				has_col = true
				break
		if has_col:
			continue
		rows.append("%-10s %.1fx%.1fx%.1f at %.1f,%.1f,%.1f  %s" % [
			String(mi.name).substr(0, 10), a.size.x, a.size.y, a.size.z, c.x, c.y, c.z,
			tex if tex != "" else "(embedded)"])
	rows.sort()
	print("PNC big textured meshes with NO collider: ", rows.size())
	for l in rows:
		print("PNC  ", l)
	quit(0)
	return true
