extends SceneTree

## Where the woodland actually belongs in the level. main.gd sets the node here.
const WOOD_ORIGIN := Vector3(111.0, 0.0, -55.0)
## Bake the script-built woodland into a real .tscn so it can be edited by hand.
## Run: Godot --headless --path . --script scripts/bake_woodland.gd

func _own(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		c.owner = owner_node
		_own(c, owner_node)


func _initialize() -> void:
	# GUARD: scenes/woodland.tscn is hand-edited and authoritative. Baking over it silently
	# discards those adjustments, so refuse unless the file is missing or --force is passed.
	if FileAccess.file_exists("res://scenes/woodland.tscn") and not "--force" in OS.get_cmdline_args():
		print("REFUSING: scenes/woodland.tscn is hand-edited. Pass --force only if you mean to")
		print("discard those edits and regenerate from scripts/woodland.gd.")
		quit(1)
		return
	var mod: Node3D = (load("res://scripts/woodland.gd") as GDScript).new()
	mod.name = "Woodland"
	root.add_child(mod)
	print("built", mod.call("build"), "nodes")
	# Shift the whole build to the origin so it is centred in the editor, and let main.gd
	# place the node at ORIGIN. Same world result, usable viewport.
	for c in mod.get_children():
		if c is Node3D:
			(c as Node3D).position -= WOOD_ORIGIN
	_own(mod, mod)
	root.remove_child(mod)
	var packed := PackedScene.new()
	print("pack err", packed.pack(mod))
	print("save err", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	print("scene has", packed.get_state().get_node_count(), "nodes")
	mod.free()
	quit(0)
