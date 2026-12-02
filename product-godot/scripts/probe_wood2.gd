extends SceneTree
## Every tall textured mesh anywhere in the woodland, with its texture — looked for a pebble-face
## block that stands where the town meets the trail.
var r: Node3D
var frames := 0
func _initialize() -> void:
	r = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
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
		if a.size.y < 2.5:
			continue
		var tex := ""
		var mt: Material = mi.material_override
		if mt == null and mi.mesh.get_surface_count() > 0:
			mt = mi.mesh.surface_get_material(0)
		if mt is StandardMaterial3D and (mt as StandardMaterial3D).albedo_texture != null:
			tex = (mt as StandardMaterial3D).albedo_texture.resource_path.get_file()
		if tex == "":
			continue
		var c := a.position + a.size * 0.5
		rows.append("%-10s %.1fx%.1fx%.1f c=%.1f,%.1f,%.1f rot=%.0f %s" % [
			String(mi.name).substr(0, 10), a.size.x, a.size.y, a.size.z, c.x, c.y, c.z,
			mi.global_rotation_degrees.y, tex])
	rows.sort()
	print("PW5 tall textured in woodland: ", rows.size())
	for l in rows:
		print("PW5  ", l)
	quit(0)
	return true
