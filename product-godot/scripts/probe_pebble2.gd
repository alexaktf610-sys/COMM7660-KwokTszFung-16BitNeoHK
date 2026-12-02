extends SceneTree
## Every pebble-textured mesh, split into floors (flat, keep) and slabs (thick, blocking the view).
## Read this before deleting: it is the whole set, so nothing is removed blind.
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
	var floors := 0
	var slabs := 0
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
		if not tex.contains("pebble"):
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		var c := a.position + a.size * 0.5
		if a.size.y <= 0.6:
			floors += 1
		else:
			slabs += 1
			print("PBD SLAB %.2fx%.2fx%.2f at %.1f,%.1f,%.1f  %s" % [
				a.size.x, a.size.y, a.size.z, c.x, c.y, c.z, String(mi.get_path())])
	print("PBD pebble floors ", floors, " | pebble slabs ", slabs)
	quit(0)
	return true
