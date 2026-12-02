extends SceneTree
## Every mesh in the LIVE world wearing the pebble ground texture, with its full node path and
## the scene it came from — this ends the guessing about where the block lives.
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
	if frames < 160:
		return false
	var pl = m.get("player")
	if pl is Node3D:
		(pl as Node3D).global_position = Vector3(54.0, 1.2, -52.0)
	if frames < 220:
		return false
	var n := 0
	for node in m.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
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
		n += 1
		print("PPV %s  size %.2fx%.2fx%.2f  at %.1f,%.1f,%.1f" % [
			String(mi.get_path()), a.size.x, a.size.y, a.size.z,
			a.position.x + a.size.x * 0.5, a.position.y + a.size.y * 0.5, a.position.z + a.size.z * 0.5])
	print("PPV pebble meshes in the live world: ", n)
	quit(0)
	return true
