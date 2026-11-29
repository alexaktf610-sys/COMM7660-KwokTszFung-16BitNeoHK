extends SceneTree
## Scatter the Rocks pack over the hillside as flat meshes with the pack's own atlas bound.
## Local offsets only: reading global_position before an instance is live in the tree returns
## the identity transform, which is what crashed the previous attempt.

var _root: Node3D


func _initialize() -> void:
	# GUARD: the rock layout is hand-tuned and saved in scenes/woodland.tscn. Re-running this
	# would rewrite the whole scene and throw those counts away. --force only if you mean it.
	if FileAccess.file_exists("res://scenes/woodland.tscn") and not "--force" in OS.get_cmdline_args():
		print("REFUSING: rock layout is hand-tuned in scenes/woodland.tscn. Pass --force to")
		print("discard it and re-scatter from this script.")
		quit(1)
		return
	_root = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(_root)
	var src: PackedScene = load("res://assets/trocks/rocks.fbx")
	if src == null:
		print("AR rocks.fbx failed to load")
		quit(1)
		return
	var probe: Node3D = src.instantiate()
	root.add_child(probe)
	var meshes: Array = []
	for mi in probe.find_children("*", "MeshInstance3D", true, false):
		meshes.append((mi as MeshInstance3D).mesh)
	print("AR rock meshes available: ", meshes.size())
	probe.free()
	if meshes.is_empty():
		quit(1)
		return
	var holder := Node3D.new()
	holder.name = "Rocks"
	_root.add_child(holder)
	holder.owner = _root
	var tex: Texture2D = load("res://assets/trocks/color_atlas.png")
	print("AR atlas: ", tex != null)
	var mat := StandardMaterial3D.new()
	if tex != null:
		mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.95
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var made := 0
	for i in 260:
		var x: float = rng.randf_range(-13.0, 29.0)
		var z: float = rng.randf_range(-31.0, 33.0)
		if absf(z) < 6.0 and x < 11.0:
			continue                      # leave the walking line clear
		var y: float = maxf(0.0, x + 13.0) * (6.2 / 34.0) - 0.1
		var mi2 := MeshInstance3D.new()
		mi2.name = "rock_%d" % i
		mi2.mesh = meshes[i % meshes.size()]
		mi2.material_override = mat
		mi2.position = Vector3(x, y - 0.1, z)
		mi2.rotation_degrees.y = rng.randf_range(0, 360)
		var s: float = rng.randf_range(0.35, 1.5)
		mi2.scale = Vector3.ONE * s
		holder.add_child(mi2)
		mi2.owner = _root
		made += 1
	print("AR rocks placed: ", made)
	var packed := PackedScene.new()
	print("AR pack err", packed.pack(_root))
	print("AR save err", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	print("AR nodes", packed.get_state().get_node_count())
