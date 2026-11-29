extends SceneTree
## Triplanar trail material: world-space mapping on every face, immune to bad UVs, and drawn
## double-sided so it cannot vanish if the winding is odd.

func _initialize() -> void:
	var tex: Texture2D = load("res://assets/textures/forest_real_s403_seamless.png")
	if tex == null:
		print("TF texture missing")
		quit(1)
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.96
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.6, 0.6, 0.6)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_receive_shadows = false
	print("TF tres ", ResourceSaver.save(mat, "res://assets/materials/trail_treads.tres"))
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
				# lift the tread 3 cm so it is not co-planar with the hillside
				mi.position.y += 0.03
				n += 1
	print("TF treads: ", n)
	var packed := PackedScene.new()
	print("TF pack ", packed.pack(r))
	print("TF save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
