extends SceneTree
## Bake the CODE-BUILT part of the level into its own scene: the roof, the first floor, the alley
## and its dressing. Everything produced by main.gd and belonging to no .tscn.
##
## The world scenes (World/*) are deliberately excluded — they already exist as open_area,
## woodland and passage_level — so what lands here is exactly the geometry that until now could
## only be changed by editing GDScript.

var m: Node
var frames := 0
var done := false


func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)


func _process(_d: float) -> bool:
	frames += 1
	if frames == 90:
		m.call("_ensure_garden")
		return false
	if frames < 200 or done:
		return false
	done = true

	var keep := Node3D.new()
	keep.name = "AlleyAndRoof"
	var copied := 0
	var skipped := 0
	for child in m.get_children():
		var cname := String(child.name).to_lower()
		if child is CanvasLayer or child is Camera3D or child is AudioStreamPlayer:
			skipped += 1
			continue
		if child.name == "World" or cname.contains("player") or cname.contains("hud"):
			skipped += 1
			continue
		if not (child is Node3D):
			skipped += 1
			continue
		var dup := child.duplicate() as Node3D
		keep.add_child(dup)
		_set_owner(dup, keep)
		copied += 1

	print("BA copied ", copied, " top-level nodes, skipped ", skipped)
	print("BA meshes in this bake: ", keep.find_children("*", "MeshInstance3D", true, false).size())
	var packed := PackedScene.new()
	print("BA pack ", packed.pack(keep))
	print("BA save ", ResourceSaver.save(packed, "res://scenes/alley_and_roof.tscn"))
	quit(0)
	return true


func _set_owner(n: Node, owner_node: Node) -> void:
	n.owner = owner_node
	for c in n.get_children():
		_set_owner(c, owner_node)
