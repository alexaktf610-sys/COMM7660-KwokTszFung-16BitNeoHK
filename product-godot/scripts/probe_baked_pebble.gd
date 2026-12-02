extends SceneTree
## Does the file on disk still contain an upright pebble-textured slab near (66.8, -47)?
var r: Node3D
var frames := 0
func _initialize() -> void:
	r = (load("res://scenes/world_baked.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 30:
		return false
	var found := 0
	for n in r.find_children("*", "MeshInstance3D", true, false):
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
		if a.size.y < 0.5:
			continue
		found += 1
		print("PBP UPRIGHT pebble slab: ", mi.get_path(), " size ", a.size, " at ", c)
	print("PBP upright pebble slabs in world_baked.tscn: ", found)
	quit(0)
	return true
