extends SceneTree
## Tall, flat, thick, textured panels in the LIVE world (the town is built in code, so a baked
## scene never contains them). One of these is the block standing across the character's path.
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
		var thin_x := a.size.x > 4.0 and a.size.x < 26.0 and a.size.z > 0.2 and a.size.z < 1.2
		var thin_z := a.size.z > 4.0 and a.size.z < 26.0 and a.size.x > 0.2 and a.size.x < 1.2
		if not (thin_x or thin_z) or a.size.y < 3.0:
			continue
		var tex := ""
		if mi.material_override is StandardMaterial3D:
			var mm := mi.material_override as StandardMaterial3D
			if mm.albedo_texture != null:
				tex = mm.albedo_texture.resource_path.get_file()
		else:
			for i in mi.mesh.get_surface_count():
				var s = mi.mesh.surface_get_material(i)
				if s is StandardMaterial3D and (s as StandardMaterial3D).albedo_texture != null:
					tex = (s as StandardMaterial3D).albedo_texture.resource_path.get_file()
					break
		if tex == "":
			continue
		var c := a.position + a.size * 0.5
		# only the passage/town band, where the character is
		if c.x < -5.0 or c.x > 40.0 or c.z > -40.0 or c.z < -75.0:
			continue
		rows.append("%-6s %.1fx%.1fx%.1f c=%.1f,%.1f,%.1f %s" % [
			String(mi.name).substr(0, 6), a.size.x, a.size.y, a.size.z, c.x, c.y, c.z, tex])
	rows.sort()
	print("PW4 thick textured walls in the corridor band: ", rows.size())
	for l in rows:
		print("PW4  ", l)
	quit(0)
	return true
