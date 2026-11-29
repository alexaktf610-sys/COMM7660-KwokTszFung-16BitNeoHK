extends SceneTree
## Town walkable ground: a real .tres with the pebbles texture, triplanar so it tiles the same
## way across every slab, assigned to the open area's ground and the passage/garden floors.

func _initialize() -> void:
	var tex: Texture2D = load("res://assets/textures/pebbles_round_s42.png")
	print("TG texture: ", tex != null, " ", str(tex.get_size()) if tex else "")
	if tex == null:
		quit(1)
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.96
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	# triplanar in world space: no per-slab UV bookkeeping, no seams where slabs meet
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.45, 0.45, 0.45)
	print("TG tres saved: ", ResourceSaver.save(mat, "res://assets/materials/town_ground.tres"))
	# the open area scene
	var r: Node3D = (load("res://scenes/open_area.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var res: StandardMaterial3D = load("res://assets/materials/town_ground.tres")
	var n := 0
	for node in r.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh is BoxMesh:
			var bm := mi.mesh as BoxMesh
			# ground slabs: thin, wide, flat
			if bm.size.y <= 0.10 and bm.size.x >= 2.5 and bm.size.z >= 2.5:
				mi.material_override = res
				n += 1
	print("TG open-area slabs: ", n)
	var packed := PackedScene.new()
	print("TG pack err", packed.pack(r))
	print("TG save err", ResourceSaver.save(packed, "res://scenes/open_area.tscn"))
