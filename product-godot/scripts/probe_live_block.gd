extends SceneTree
## Upright pebble slabs near the crossing in the LIVE world, i.e. what the game will show.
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
	if frames < 170:
		return false
	var found := 0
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
		if a.size.y < 1.2:
			continue
		var c := a.position + a.size * 0.5
		found += 1
		print("PLB ", mi.get_path(), " size ", a.size, " at ", c)
	print("PLB upright pebble slabs in the live world: ", found)
	quit(0)
	return true
