extends SceneTree
## The props' material overrides were being lost on save.
##
## `pack()` only serialises nodes whose owner is the scene root. The FBX instances' mesh
## children are owned by the FBX root, so every material_override I set on them was dropped
## when the scene was written — which is why the editor showed colour (it resolves the FBX's
## own materials) and the exported build showed white (those materials reference textures the
## export never sees). Re-own those children and set the override again.

var _root: Node3D


func _mat_for(name_in: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var tex: Texture2D = load("res://assets/woodland/%s_0.png" % name_in)
	if tex != null:
		m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.40
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 0.95
	return m


func _initialize() -> void:
	var ps: PackedScene = load("res://scenes/woodland.tscn")
	_root = ps.instantiate() as Node3D
	root.add_child(_root)
	var fixed := 0
	var mats := {}
	for c in _root.get_children():
		var child_name := String(c.name)
		# props are the imported FBX instances; the terrain and treads are plain boxes
		if not (c is Node3D) or c is MeshInstance3D or c is StaticBody3D or c is OmniLight3D:
			continue
		var base := child_name
		if base.begins_with("@"):
			# unnamed instance: find the model by its first mesh child's name
			var kids := c.find_children("*", "MeshInstance3D", true, false)
			if kids.is_empty():
				continue
			var mn := String((kids[0] as Node).name)
			for m in ["Tree_Pine_B", "Tree_Medium_A", "Bush_Plain_A", "Plant_Leafy_A",
					"Sapling_A", "Rock_Boulder_A", "Rock_Medium_A", "Rock_Flat_A"]:
				if mn.begins_with(m):
					base = m
					break
		if not mats.has(base):
			mats[base] = _mat_for(base)
		var mat: StandardMaterial3D = mats[base]
		for mi in c.find_children("*", "MeshInstance3D", true, false):
			var m2 := mi as MeshInstance3D
			m2.material_override = mat
			m2.owner = _root          # <-- the part that was missing
			fixed += 1
		c.owner = _root
	print("PM mesh nodes re-owned and re-materialled:", fixed)
	var packed := PackedScene.new()
	print("PM pack err", packed.pack(_root))
	print("PM save err", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
