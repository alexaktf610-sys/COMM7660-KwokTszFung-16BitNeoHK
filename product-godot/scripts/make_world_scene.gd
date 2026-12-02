extends SceneTree
## One tab holding every baked scene the game loads, at the transforms main.gd gives them, so
## what the editor shows is what the game shows.
func _initialize() -> void:
	var root_node := Node3D.new()
	root_node.name = "World"
	for spec in [
		["res://scenes/open_area.tscn", "OpenArea", Vector3.ZERO],
		["res://scenes/woodland.tscn", "Woodland", Vector3.ZERO],
		["res://scenes/passage_level.tscn", "Passage", Vector3.ZERO],
	]:
		var ps := load(spec[0]) as PackedScene
		if ps == null:
			print("MW missing ", spec[0])
			continue
		var inst: Node3D = ps.instantiate() as Node3D
		inst.name = spec[1]
		inst.position = spec[2]
		root_node.add_child(inst)
		inst.owner = root_node      # owner must be set AFTER the child is in the tree
		print("MW added ", spec[1], " from ", spec[0])
	var packed := PackedScene.new()
	print("MW pack ", packed.pack(root_node))
	print("MW save ", ResourceSaver.save(packed, "res://scenes/world_all.tscn"))
	quit(0)
