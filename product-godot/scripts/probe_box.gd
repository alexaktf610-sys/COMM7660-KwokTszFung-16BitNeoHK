extends SceneTree
## Big textured boxes in the town scene — no thin-wall assumption this time. A block that stands
## in the open is thick in both horizontal axes, which the earlier probes excluded by design.
var r: Node3D
var frames := 0
func _initialize() -> void:
	r = (load("res://scenes/open_area.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 30:
		return false
	var rows: Array = []
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		if a.size.y < 2.0 or a.size.x < 1.2 or a.size.z < 1.2:
			continue
		var tex := "(palette)"
		var mt: Material = mi.material_override
		if mt == null and mi.mesh.get_surface_count() > 0:
			mt = mi.mesh.surface_get_material(0)
		if mt is StandardMaterial3D:
			var s := mt as StandardMaterial3D
			if s.albedo_texture != null:
				tex = s.albedo_texture.resource_path.get_file() if s.albedo_texture.resource_path != "" else "(embedded)"
		var c := a.position + a.size * 0.5
		rows.append("%-10s %.1fx%.1fx%.1f c=%.1f,%.1f,%.1f rot=%.0f %s" % [
			String(mi.name).substr(0, 10), a.size.x, a.size.y, a.size.z, c.x, c.y, c.z,
			mi.global_rotation_degrees.y, tex])
	rows.sort()
	print("PBX big textured boxes in the town scene: ", rows.size())
	for l in rows:
		print("PBX  ", l)
	quit(0)
	return true
