extends SceneTree
## Remove any mesh still holding the sand colour, and the bodies that went with them.

func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var killed := 0
	for n in _all(r):
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var mat := mi.material_override as StandardMaterial3D
			if mat != null and mat.albedo_color.is_equal_approx(Color("#E2CA76")):
				n.get_parent().remove_child(n)
				killed += 1
	print("RS planks removed ", killed)
	# orphan bodies left near the corridor
	var dead := 0
	for n in _all(r):
		if n is StaticBody3D and (n as Node3D).position.x > 15.0 and (n as Node3D).position.x < 40.0:
			n.get_parent().remove_child(n)
			dead += 1
	print("RS stray bodies ", dead)
	var packed := PackedScene.new()
	print("RS pack ", packed.pack(r))
	print("RS save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)


func _all(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		out.append(c)
		out.append_array(_all(c))
	return out
