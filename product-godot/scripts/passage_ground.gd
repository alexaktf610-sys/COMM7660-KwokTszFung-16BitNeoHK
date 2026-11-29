extends SceneTree
## Passage ground material: cobble stone, triplanar, as a real resource file.

func _initialize() -> void:
	var tex: Texture2D = load("res://assets/textures/stone_cobble_s42.png")
	print("PG texture ", tex != null, " ", str(tex.get_size()) if tex else "")
	if tex == null:
		quit(1)
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.95
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.5, 0.5, 0.5)
	print("PG tres ", ResourceSaver.save(mat, "res://assets/materials/passage_ground.tres"))
