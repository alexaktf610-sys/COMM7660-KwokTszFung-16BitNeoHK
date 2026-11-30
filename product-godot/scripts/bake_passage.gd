extends SceneTree
## Bake _build_passage() into a real scene: floor with the cobble material, walls, lamps.

func _initialize() -> void:
	var main: Node3D = (load("res://scenes/main.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(main)
	main.call("_build_passage")
	var made := main.get_child_count()
	print("BP left over children: ", made)
	var holder := Node3D.new()
	holder.name = "Passage"
	root.add_child(holder)
	var moved := 0
	for c in main.get_children():
		var n := c as Node
		main.remove_child(n)
		holder.add_child(n)
		moved += 1
	main.free()
	_own(holder, holder)
	print("BP moved: ", moved)
	var packed := PackedScene.new()
	print("BP pack ", packed.pack(holder))
	print("BP nodes ", packed.get_state().get_node_count())
	print("BP save ", ResourceSaver.save(packed, "res://scenes/passage_level.tscn"))
	quit(0)


func _own(n: Node, o: Node) -> void:
	for c in n.get_children():
		(c as Node).owner = o
		_own(c, o)
