extends SceneTree
## Build the trail material as a REAL resource file, with the texture bound to the imported
## handle rather than the source path, then assign it to the treads.

func _initialize() -> void:
	var tex: Texture2D = load("res://assets/textures/forest_real_s403_seamless.png")
	print("TM texture loaded: ", tex != null, " ", str(tex.get_size()) if tex else "")
	if tex == null:
		quit(1)
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.vertex_color_use_as_albedo = false        # old vertex paint ignored
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.96
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	# treads are ~3 m wide, ~1.5 m long: about one tile per 2.2 m
	mat.uv1_scale = Vector3(1.36, 0.68, 1.0)
	var save_err := ResourceSaver.save(mat, "res://assets/materials/trail_treads.tres")
	print("TM tres saved: ", save_err)
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var res: StandardMaterial3D = load("res://assets/materials/trail_treads.tres")
	var n := 0
	for node in r.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh is BoxMesh:
			var bm := mi.mesh as BoxMesh
			if absf(bm.size.x - 3.0) < 0.45 and bm.size.y < 0.2:
				mi.material_override = res
				n += 1
	print("TM treads assigned: ", n)
	var packed := PackedScene.new()
	print("TM pack err", packed.pack(r))
	print("TM save err", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
