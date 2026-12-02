extends SceneTree
## Every tall mesh in BOTH baked scenes, unfiltered by shape, with the texture it uses. The block
## has a fine repeating dot pattern like the town's pebble ground, so it may be a wall wearing
## the ground texture.
var rows: Array = []
var frames := 0
func _initialize() -> void:
	for path in ["res://scenes/passage_level.tscn", "res://scenes/open_area.tscn", "res://scenes/woodland.tscn"]:
		var ps := load(path) as PackedScene
		if ps == null:
			continue
		var r: Node3D = ps.instantiate() as Node3D
		r.name = path.get_file().get_basename()
		root.add_child(r)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 25:
		return false
	for root_node in root.get_children():
		if not (root_node is Node3D):
			continue
		for n in root_node.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			var a: AABB = mi.global_transform * mi.get_aabb()
			if a.size.y < 3.0 or a.size.x * a.size.z < 3.0:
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
			if not tex.contains("pebble") and not tex.contains("brick") and not tex.contains("concrete") and not tex.contains("wall"):
				continue
			var c := a.position + a.size * 0.5
			rows.append("%-22s %-12s %.1fx%.1fx%.1f c=%.1f,%.1f,%.1f %s" % [
				String(root_node.name), String(mi.name).substr(0, 12), a.size.x, a.size.y, a.size.z,
				c.x, c.y, c.z, tex])
	rows.sort()
	print("PA tall meshes wearing a wall/ground texture: ", rows.size())
	for l in rows:
		print("PA  ", l)
	quit(0)
	return true
