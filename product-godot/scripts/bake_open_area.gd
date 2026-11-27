extends SceneTree
## Bake the script-built open area into a real .tscn so it can be edited by hand in the editor.
## Run: Godot --headless --path . --script scripts/bake_open_area.gd

func _own(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		c.owner = owner_node
		_own(c, owner_node)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes"))
	var mod: Node3D = (load("res://scripts/open_area.gd") as GDScript).new()
	mod.name = "OpenArea"
	root.add_child(mod)
	var n: int = mod.call("build")
	print("built", n, "nodes")
	# pack() only serialises nodes OWNED by the root, so every generated child needs an owner
	_own(mod, mod)
	# detach from the running tree before packing, or the pack picks up the whole SceneTree
	root.remove_child(mod)
	var packed := PackedScene.new()
	var err: int = packed.pack(mod)
	print("pack err", err)
	var save: int = ResourceSaver.save(packed, "res://scenes/open_area.tscn")
	print("save err", save)
	print("scene has", packed.get_state().get_node_count(), "nodes")
	mod.free()
	quit(0)
