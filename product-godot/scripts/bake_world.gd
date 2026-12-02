extends SceneTree
## Bake the runtime world into a scene file.
##
## The town is generated in code, so nothing of it exists in any .tscn and the editor cannot show
## it. This runs the game's own builder, then writes the resulting tree out as plain, editable
## nodes: after this the town can be selected, moved and deleted in the editor like the woodland.
## The HUD canvas, the player and the cameras are skipped — they are runtime systems, not level.
var main_node: Node
var frames := 0
func _initialize() -> void:
	main_node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main_node)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 60:
		return false
	if frames == 60:
		# The town builds lazily, the first time she nears the gate, so a bake taken at boot
		# captured a world with no town floor in it — spawning there dropped her through. Force
		# the build, then give it a few frames to finish before copying.
		main_node.call("_ensure_garden")
		# The town's ground rises with the area, triggered by the player being near it. Put her
		# in the town before copying, or the bake captures buildings standing on nothing.
		var pl = main_node.get("player")
		if pl is Node3D:
			(pl as Node3D).global_position = Vector3(54.0, 1.2, -52.0)
			print("BW moved the player into the town")
		print("BW forced the town build")
		return false
	if frames < 200:
		return false
	var keep := Node3D.new()
	keep.name = "World"
	var copied := 0
	var skipped := 0
	for child in main_node.get_children():
		if child is CanvasLayer or child is Camera3D or child is AudioStreamPlayer:
			skipped += 1
			continue
		if String(child.name).to_lower().contains("player") or String(child.name).to_lower().contains("hud"):
			skipped += 1
			continue
		if not (child is Node3D):
			skipped += 1
			continue
		var dup := child.duplicate() as Node3D
		keep.add_child(dup)
		_set_owner(dup, keep)
		copied += 1
	print("BW copied ", copied, " top-level nodes, skipped ", skipped)
	print("BW total meshes in the bake: ", keep.find_children("*", "MeshInstance3D", true, false).size())
	var packed := PackedScene.new()
	print("BW pack ", packed.pack(keep))
	print("BW save ", ResourceSaver.save(packed, "res://scenes/world_baked.tscn"))
	quit(0)
	return true

func _set_owner(n: Node, owner_node: Node) -> void:
	n.owner = owner_node
	for c in n.get_children():
		_set_owner(c, owner_node)
