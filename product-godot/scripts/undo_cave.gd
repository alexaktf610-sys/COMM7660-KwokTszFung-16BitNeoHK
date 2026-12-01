extends SceneTree
func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var c := r.get_node_or_null("Cave")
	if c != null:
		r.remove_child(c)
		print("UC cave removed")
	else:
		print("UC no cave found")
	var packed := PackedScene.new()
	print("UC pack ", packed.pack(r))
	print("UC save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	var again: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	print("UC VERIFY cave present ", again.get_node_or_null("Cave") != null,
		" hillside ", again.get_node_or_null("NewHillside") != null,
		" bridge ", again.get_node_or_null("RopeBridge") != null)
	again.free()
	quit(0)
