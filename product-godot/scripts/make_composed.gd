extends SceneTree
## A scene that shows the passage AND the courtyard together, without copying the town:
## it instances passage_level.tscn and open_area.tscn side by side.
func _initialize() -> void:
	var root_node := Node3D.new()
	root_node.name = "PassageAndYard"
	root.add_child(root_node)
	var p := Node3D.new()
	p.name = "Corridor"
	p.set_script(null)
	root_node.add_child(p)
	p.owner = root_node
	var pps := load("res://scenes/passage_level.tscn") as PackedScene
	if pps != null:
		var inst := pps.instantiate() as Node3D
		inst.name = "PassageLevel"
		p.add_child(inst)
		inst.owner = root_node
	var ops := load("res://scenes/open_area.tscn") as PackedScene
	if ops != null:
		var town := ops.instantiate() as Node3D
		town.name = "OpenArea"
		root_node.add_child(town)
		town.owner = root_node
	var packed := PackedScene.new()
	print("MC pack ", packed.pack(root_node))
	print("MC save ", ResourceSaver.save(packed, "res://scenes/passage_and_yard.tscn"))
	var again := (load("res://scenes/passage_and_yard.tscn") as PackedScene).instantiate() as Node3D
	print("MC VERIFY children ", again.get_child_count())
	for c in again.get_children():
		print("MC   ", c.name, " -> ", (c as Node).get_child_count(), " children")
	again.free()
	quit(0)
