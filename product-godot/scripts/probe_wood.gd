extends SceneTree
## Textured meshes at the western edge of the woodland, where the town meets it.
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
		var c := a.position + a.size * 0.5
		if c.x < 55.0 or c.x > 95.0 or c.z < -80.0 or c.z > -30.0:
			continue
		if a.size.y < 1.5:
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
		rows.append("%-10s %.1fx%.1fx%.1f c=%.1f,%.1f,%.1f tex=%s" % [
			String(mi.name).substr(0, 10), a.size.x, a.size.y, a.size.z, c.x, c.y, c.z,
			tex if tex != "" else "(embedded)"])
	rows.sort()
	print("PWO meshes at the woodland's west edge: ", rows.size())
	for l in rows:
		print("PWO  ", l)
	quit(0)
	return true
