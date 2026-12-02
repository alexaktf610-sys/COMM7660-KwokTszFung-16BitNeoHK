extends SceneTree
## Everything tall within 8 m of a grid of points along the town's east end, where the character
## is standing in the screenshot. No shape filter: whatever this wall is, its name and texture
## will be in the list.
var m: Node
var frames := 0
func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 170:
		return false
	var pts := [Vector2(58.0, -55.0), Vector2(62.0, -55.0), Vector2(66.0, -55.0), Vector2(70.0, -55.0)]
	var seen := {}
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		if a.size.y < 2.0:
			continue
		var c := a.position + a.size * 0.5
		var near := false
		for p in pts:
			if Vector2(c.x - p.x, c.z - p.y).length() <= 8.0:
				near = true
				break
		if not near:
			continue
		var key := "%s|%.0f,%.0f" % [String(mi.name), c.x, c.z]
		if seen.has(key):
			continue
		seen[key] = true
		var tex := "(embedded)"
		if mi.material_override is StandardMaterial3D:
			var mm := mi.material_override as StandardMaterial3D
			if mm.albedo_texture != null and mm.albedo_texture.resource_path != "":
				tex = mm.albedo_texture.resource_path.get_file()
			elif mm.albedo_texture == null:
				tex = "(palette)"
		var parent_name := String(mi.get_parent().name) if mi.get_parent() != null else "-"
		print("PE %-14s p=%-10s %.1fx%.1fx%.1f c=%.1f,%.1f,%.1f rot=%.0f %s" % [
			String(mi.name).substr(0, 14), parent_name.substr(0, 10), a.size.x, a.size.y, a.size.z,
			c.x, c.y, c.z, mi.global_rotation_degrees.y, tex])
	quit(0)
	return true
