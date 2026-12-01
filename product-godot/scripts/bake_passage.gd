extends SceneTree
## Bake the passage AND the lamp-lit courtyard past the right turn into one editable scene.
##
## The old version only called _build_passage(), so it captured 30 nodes and the courtyard
## never appeared. This builds the passage plus the town area, then keeps only the nodes whose
## position falls in the region that holds both.

const X_MIN := 0.0
const X_MAX := 72.0
const Z_MIN := -72.0
const Z_MAX := -38.0

var main: Node3D
var holder: Node3D
var step := 0


func _initialize() -> void:
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(main)
	main.call("_build_passage")
	# the town/garden area is what holds the lamps and paving in the circled spot
	if main.has_method("_ensure_garden"):
		main.call("_ensure_garden")
	print("BP built children before filtering: ", main.get_child_count())


func _process(_d: float) -> bool:
	step += 1
	# let deferred builds finish before harvesting
	if step < 6:
		return false
	holder = Node3D.new()
	holder.name = "PassageAndYard"
	root.add_child(holder)
	var kept := 0
	var dropped := 0
	for c in main.get_children():
		var n := c as Node
		var keep := false
		if n is Node3D:
			var p: Vector3 = (n as Node3D).global_position
			keep = p.x >= X_MIN and p.x <= X_MAX and p.z >= Z_MIN and p.z <= Z_MAX
		else:
			keep = true
		main.remove_child(n)
		if keep:
			holder.add_child(n)
			kept += 1
		else:
			n.free()
			dropped += 1
	main.free()
	_own(holder, holder)
	print("BP kept ", kept, " dropped ", dropped)
	var packed := PackedScene.new()
	print("BP pack ", packed.pack(holder))
	print("BP nodes ", packed.get_state().get_node_count())
	print("BP save ", ResourceSaver.save(packed, "res://scenes/passage_level.tscn"))
	quit(0)
	return true


func _own(n: Node, o: Node) -> void:
	for c in n.get_children():
		(c as Node).owner = o
		_own(c, o)
