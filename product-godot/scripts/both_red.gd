extends SceneTree
## Both ground materials red, different hues, so we can tell which one the white floor uses.

func _initialize() -> void:
	var a := StandardMaterial3D.new()
	a.albedo_color = Color(0.9, 0.1, 0.1)          # bright red  = passage_ground
	a.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	a.cull_mode = BaseMaterial3D.CULL_DISABLED
	print("BR passage ", ResourceSaver.save(a, "res://assets/materials/passage_ground.tres"))
	var b := StandardMaterial3D.new()
	b.albedo_color = Color(0.1, 0.9, 0.1)          # bright green = town_ground
	b.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	b.cull_mode = BaseMaterial3D.CULL_DISABLED
	print("BR town ", ResourceSaver.save(b, "res://assets/materials/town_ground.tres"))
