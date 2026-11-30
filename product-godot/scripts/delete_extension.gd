extends SceneTree
## Remove the extended stretch: every tread and body past the original trail end at x 14.5.

func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var killed := 0
	for n in _all(r):
		var p := (n as Node3D).position if n is Node3D else Vector3.ZERO
		var is_tread := false
		if n is MeshInstance3D and (n as MeshInstance3D).mesh is BoxMesh:
			var bm := (n as MeshInstance3D).mesh as BoxMesh
			is_tread = absf(bm.size.x - 3.0) < 0.5 and bm.size.y < 0.2 and bm.size.z < 2.4
		if (is_tread or n is StaticBody3D) and p.x > 15.5:
			n.get_parent().remove_child(n)
			killed += 1
	print("DE removed ", killed)
	var packed := PackedScene.new()
	print("DE pack ", packed.pack(r))
	print("DE save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)


func _all(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		out.append(c)
		out.append_array(_all(c))
	return out
