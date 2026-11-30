extends SceneTree
## Bake the world geometry into one scene. Builders run one at a time so a failure in one
## does not cost the rest, and each is reported with how many nodes it produced.

const BUILDERS := [
	"_build_environment",
	"_build_street",
	"_build_roof",
	"_build_alley_detail",
	"_build_props",
	"_build_backdrop",
	"_build_gate_floor",
	"_build_gate_veil",
	"_build_garden",
]


func _initialize() -> void:
	var main: Node3D = (load("res://scenes/main.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(main)
	var holder := Node3D.new()
	holder.name = "Level"
	root.add_child(holder)
	var total := 0
	for b in BUILDERS:
		var before := main.get_child_count()
		if main.has_method(b):
			main.call(b)
		else:
			print("BL ", b, " MISSING")
			continue
		var added := main.get_child_count() - before
		print("BL ", b, " -> ", added)
		var made: Array = []
		for i in range(before, main.get_child_count()):
			made.append(main.get_child(i))
		for n in made:
			main.remove_child(n)
			holder.add_child(n)
			total += 1
	main.free()
	_own(holder, holder)
	print("BL total world nodes: ", total)
	var packed := PackedScene.new()
	print("BL pack ", packed.pack(holder))
	print("BL nodes ", packed.get_state().get_node_count())
	print("BL save ", ResourceSaver.save(packed, "res://scenes/level.tscn"))
	quit(0)


func _own(n: Node, o: Node) -> void:
	for c in n.get_children():
		(c as Node).owner = o
		_own(c, o)
