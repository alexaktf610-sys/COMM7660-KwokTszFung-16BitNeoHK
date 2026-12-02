extends SceneTree
## Bake ONLY the boot-time code geometry: the roof, the alley detail and the gate floor.
##
## _ensure_garden() is deliberately NOT called, so the garden and the loaded world are absent —
## that is what made the previous bake unusable as a replacement: loading it would have duplicated
## the garden. This file is meant to be loaded instead of the three builders at main.gd:430/448/457.

var m: Node
var frames := 0
var done := false


func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)


func _process(_d: float) -> bool:
	frames += 1
	if frames < 140 or done:
		return false
	done = true

	var keep := Node3D.new()
	keep.name = "AlleyOnly"
	var copied := 0
	var skipped := 0
	for child in m.get_children():
		var cname := String(child.name).to_lower()
		if child is CanvasLayer or child is Camera3D or child is AudioStreamPlayer:
			skipped += 1
			continue
		if child.name == "World" or cname.contains("player") or cname.contains("hud") \
				or cname.contains("guidance"):
			skipped += 1
			continue
		if not (child is Node3D):
			skipped += 1
			continue
		var dup := child.duplicate() as Node3D
		keep.add_child(dup)
		_set_owner(dup, keep)
		copied += 1

	print("BAO copied ", copied, " nodes, skipped ", skipped,
		", meshes ", keep.find_children("*", "MeshInstance3D", true, false).size())
	var packed := PackedScene.new()
	print("BAO pack ", packed.pack(keep))
	print("BAO save ", ResourceSaver.save(packed, "res://scenes/alley_only.tscn"))
	quit(0)
	return true


func _set_owner(n: Node, owner_node: Node) -> void:
	n.owner = owner_node
	for c in n.get_children():
		_set_owner(c, owner_node)
