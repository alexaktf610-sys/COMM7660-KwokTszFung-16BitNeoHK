extends SceneTree
func _initialize() -> void:
	var r: Node3D = (load("res://scenes/open_area.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var old := r.get_node_or_null("TownNPCs")
	if old != null:
		r.remove_child(old)
	var n := Node3D.new()
	n.name = "TownNPCs"
	n.set_script(load("res://scripts/town_npcs.gd"))
	r.add_child(n)
	n.owner = r
	var packed := PackedScene.new()
	print("TN pack ", packed.pack(r))
	print("TN save ", ResourceSaver.save(packed, "res://scenes/open_area.tscn"))
	var again: Node3D = (load("res://scenes/open_area.tscn") as PackedScene).instantiate() as Node3D
	var n2 := again.get_node_or_null("TownNPCs")
	print("TN VERIFY node ", n2 != null, " script ", n2.get_script() != null if n2 != null else false)
	again.free()
	quit(0)
