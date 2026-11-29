extends SceneTree
## Instantiate the woodland alone: does it build, and do the pack models actually load?

func _initialize() -> void:
	var mod: Node3D = (load("res://scripts/woodland.gd") as GDScript).new()
	root.add_child(mod)
	var n: int = mod.call("build")
	print("woodland children:", n)
	var models := 0
	var meshes := 0
	var lo := Vector3(1e9, 1e9, 1e9)
	var hi := Vector3(-1e9, -1e9, -1e9)
	for c in mod.get_children():
		if c is Node3D and not (c is MeshInstance3D) and not (c is StaticBody3D) \
				and not (c is OmniLight3D):
			models += 1
		if c is MeshInstance3D:
			meshes += 1
			var mi := c as MeshInstance3D
			if mi.mesh is BoxMesh:
				lo = lo.min(mi.position)
				hi = hi.max(mi.position)
	print("pack model instances:", models)
	print("raw box meshes:", meshes)
	print("box x %.1f..%.1f  y %.1f..%.1f" % [lo.x, hi.x, lo.y, hi.y])
	quit(0)
