extends SceneTree
## Diagnostic: the passage ground as unshaded red. If this shows, the floor mesh and its
## material are fine and the problem is lighting or the texture. If it does not, the floor
## is not being built at all.

func _initialize() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.1, 0.1)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	print("PR tres ", ResourceSaver.save(mat, "res://assets/materials/passage_ground.tres"))
