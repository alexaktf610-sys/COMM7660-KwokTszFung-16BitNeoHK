extends SceneTree
func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var names: Array = []
	for n in r.get_children():
		if String(n.name).contains("RopeBridge"):
			names.append("%s(%d)" % [n.name, n.get_child_count()])
	print("CN ", names)
	quit(0)
