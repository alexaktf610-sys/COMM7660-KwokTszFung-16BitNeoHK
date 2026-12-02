extends SceneTree
## Everything tall within 12 m of the spot the character stands at in the screenshot, split into
## "came from the loaded world scene" and "built by code" — the second group is invisible in the
## editor, which is the whole question here.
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
	var from_world := 0
	var from_code := 0
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		if a.size.y < 1.5:
			continue
		var c := a.position + a.size * 0.5
		if Vector2(c.x - 66.8, c.z + 47.0).length() > 12.0:
			continue
		var path := String(mi.get_path())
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
		var origin := "CODE" if not path.contains("/World/") else "world"
		if origin == "CODE":
			from_code += 1
		else:
			from_world += 1
		print("PH2 %-5s %-46s %.1fx%.1fx%.1f at %.1f,%.1f,%.1f %s" % [
			origin, path.substr(0, 46), a.size.x, a.size.y, a.size.z, c.x, c.y, c.z, tex])
	print("PH2 from world ", from_world, " | from code ", from_code)
	quit(0)
	return true
