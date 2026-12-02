extends SceneTree
## Every textured mesh within 25 m of the corridor midline, with its texture name and extents.
## The block is angled, so its AABB is not thin — filtering by shape missed it. Listing by
## texture and position does not depend on the shape at all.
var m: Node
var frames := 0
func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 170:
		return false
	var rows: Array = []
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		if a.size.x * a.size.y * a.size.z < 6.0:
			continue
		var c := a.position + a.size * 0.5
		if Vector2(c.x - 12.0, c.z + 55.0).length() > 25.0:
			continue
		var tex := ""
		if mi.material_override is StandardMaterial3D:
			var mm := mi.material_override as StandardMaterial3D
			if mm.albedo_texture != null:
				tex = mm.albedo_texture.resource_path.get_file()
		if tex == "":
			for i in mi.mesh.get_surface_count():
				var s = mi.mesh.surface_get_material(i)
				if s is StandardMaterial3D and (s as StandardMaterial3D).albedo_texture != null:
					tex = (s as StandardMaterial3D).albedo_texture.resource_path.get_file()
					break
		rows.append("%-8s %.1fx%.1fx%.1f c=%.1f,%.1f,%.1f rot=%.0f tex=%s" % [
			String(mi.name).substr(0, 8), a.size.x, a.size.y, a.size.z, c.x, c.y, c.z,
			mi.global_rotation_degrees.y, tex])
	rows.sort()
	print("PT textured meshes near the corridor: ", rows.size())
	for l in rows:
		print("PT  ", l)
	quit(0)
	return true
