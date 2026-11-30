extends SceneTree
## Build the passage material exactly like the trail's, which is known to work in the build.

func _initialize() -> void:
	var tex: Texture2D = load("res://assets/textures/stone_cobble_s42.png")
	print("PD texture ", tex != null, " ", str(tex.get_size()) if tex else "")
	if tex == null:
		quit(1)
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.95
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.5, 0.5, 0.5)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	print("PD tres ", ResourceSaver.save(mat, "res://assets/materials/passage_ground.tres"))
