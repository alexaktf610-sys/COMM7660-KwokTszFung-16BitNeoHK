extends SceneTree
## Tall textured meshes inside the alley band, with the texture each one wears. These are the
## "tall container" objects: they exist in code, and this names what they are.
var r: Node3D
var frames := 0
func _initialize() -> void:
	r = (load("res://scenes/alley_only.tscn") as PackedScene).instantiate() as Node3D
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
		var c := a.position + a.size * 0.5
		if a.size.y < 1.0:
			continue
		if absf(c.x) > 14.0 or c.z > 8.0 or c.z < -40.0:
			continue
		var tex := "(palette)"
		var mt: Material = mi.material_override
		if mt == null and mi.mesh.get_surface_count() > 0:
			mt = mi.mesh.surface_get_material(0)
		if mt is StandardMaterial3D:
			var sm := mt as StandardMaterial3D
			if sm.albedo_texture != null:
				tex = sm.albedo_texture.resource_path.get_file()
				if tex == "":
					tex = "(embedded)"
		rows.append("%-9s %.1fx%.1fx%.1f at %.1f,%.1f,%.1f  %s" % [
			String(mi.name).substr(0, 9), a.size.x, a.size.y, a.size.z, c.x, c.y, c.z, tex])
	rows.sort()
	print("PAL tall textured meshes in the alley: ", rows.size())
	for l in rows:
		print("PAL  ", l)
	quit(0)
	return true
