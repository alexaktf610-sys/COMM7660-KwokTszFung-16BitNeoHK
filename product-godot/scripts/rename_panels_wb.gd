extends SceneTree
## Same pass, run over world_baked.tscn -- the level the game actually loads. Give the painted scenery panels real names so they can be found in the editor's Filter Nodes
## box and deleted one by one.
##
## They are the large textured meshes with no collider: the same test the ?nobg=1 switch uses at
## runtime. Renaming is safe — a mesh keeps its position, material and shape — and it turns an
## unreadable tree of @MeshInstance3D@1873 into BG_gradient_01, BG_wall_02 and so on.

var r: Node3D
var frames := 0


func _initialize() -> void:
	r = (load("res://scenes/world_baked.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)


func _process(_d: float) -> bool:
	frames += 1
	if frames < 30:
		return false      # transforms are not valid until the scene has been in the tree

	var bodies: Array = r.find_children("*", "StaticBody3D", true, false)
	var renamed := 0
	var counters := {}
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var tex_name := ""
		var mt: Material = mi.material_override
		if mt == null and mi.mesh.get_surface_count() > 0:
			mt = mi.mesh.surface_get_material(0)
		if mt is StandardMaterial3D and (mt as StandardMaterial3D).albedo_texture != null:
			tex_name = (mt as StandardMaterial3D).albedo_texture.resource_path.get_file()
			if tex_name == "":
				tex_name = String((mt as StandardMaterial3D).albedo_texture.resource_name)
		if tex_name == "":
			tex_name = "embedded"      # sub-resource texture: no path, still a painted panel
		var a: AABB = mi.global_transform * mi.get_aabb()
		var area: float = maxf(a.size.x * a.size.y, maxf(a.size.y * a.size.z, a.size.x * a.size.z))
		if area < 12.0:
			continue
		var c := a.position + a.size * 0.5
		var has_col := false
		for b in bodies:
			if (b as Node3D).global_position.distance_to(c) < 2.5:
				has_col = true
				break
		if has_col:
			continue

		# a short, readable tag from the texture: "GradientTexture2D_rimlq" -> "gradient"
		var tag := "panel"
		var low := tex_name.to_lower()
		if low.contains("gradient"):
			tag = "gradient"
		elif low.contains("image") or low.contains("texture"):
			tag = "wall"
		elif low.contains("cobble") or low.contains("stone"):
			tag = "floor"
		var count: int = int(counters.get(tag, 0)) + 1
		counters[tag] = count
		var new_name := "BG_%s_%02d" % [tag, count]
		print("RWB %-28s -> %s   %.1fx%.1fx%.1f at %.1f,%.1f,%.1f" % [
			String(mi.name).substr(0, 28), new_name, a.size.x, a.size.y, a.size.z, c.x, c.y, c.z])
		mi.name = new_name
		renamed += 1

	print("RWB renamed ", renamed, " panels ", counters)
	var packed := PackedScene.new()
	print("RWB pack ", packed.pack(r))
	print("RWB save ", ResourceSaver.save(packed, "res://scenes/world_baked.tscn"))
	quit(0)
	return true
