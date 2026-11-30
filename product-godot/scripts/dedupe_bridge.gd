extends SceneTree
## Keep one RopeBridge, remove any duplicates (engine-generated @RopeBridge@N names included).

func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var found: Array = []
	for n in _all(r):
		if String(n.name).contains("RopeBridge"):
			found.append(n)
	print("DB found ", found.size())
	for i in range(1, found.size()):
		var n := found[i] as Node
		n.get_parent().remove_child(n)
		print("DB removed ", n.name)
	# give the survivor a clean name
	if found.size() > 0:
		(found[0] as Node).name = "RopeBridge"
	var packed := PackedScene.new()
	print("DB pack ", packed.pack(r))
	print("DB save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)


func _all(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		out.append(c)
		out.append_array(_all(c))
	return out
