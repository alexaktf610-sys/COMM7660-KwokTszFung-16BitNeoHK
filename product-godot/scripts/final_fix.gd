extends SceneTree
## Three repairs: stand the trees up, give the terrain a vertex-colour material it actually
## renders with, and put the mud texture back on the treads.

func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var terrain: MeshInstance3D = null
	var most := -1
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is ArrayMesh:
			var c: int = (mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
			if c > most:
				most = c
				terrain = mi
	# 1. terrain: explicit vertex-colour material, both on the surface and as an override
	var vmat := StandardMaterial3D.new()
	vmat.vertex_color_use_as_albedo = true
	vmat.albedo_color = Color.WHITE
	vmat.roughness = 0.97
	# the hill's triangles are wound inward, so from outside you saw back faces only. Render
	# both sides rather than re-authoring the winding.
	vmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if terrain != null:
		for si in (terrain.mesh as ArrayMesh).get_surface_count():
			(terrain.mesh as ArrayMesh).surface_set_material(si, vmat)
		terrain.material_override = vmat
	# 2. trees: stand them upright, keeping their yaw
	var stood := 0
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi2 := n as MeshInstance3D
		if String(mi2.name).begins_with("tree-"):
			mi2.rotation_degrees = Vector3(0.0, mi2.rotation_degrees.y, 0.0)
			stood += 1
	# 3. treads: mud texture back
	var mud := StandardMaterial3D.new()
	var tex: Texture2D = load("res://assets/trail_mud.png")
	if tex != null:
		mud.albedo_texture = tex
	mud.roughness = 0.97
	var treads := 0
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi3 := n as MeshInstance3D
		if mi3.mesh is BoxMesh:
			var bm := mi3.mesh as BoxMesh
			if absf(bm.size.x - 3.0) < 0.45 and bm.size.y < 0.2:
				var m2 := mud.duplicate() as StandardMaterial3D
				if tex != null:
					m2.uv1_scale = Vector3(bm.size.x / 2.2, bm.size.z / 2.2, 1.0)
				mi3.material_override = m2
				treads += 1
	print("FF terrain=", terrain != null, " trees_stood=", stood, " treads=", treads)
	var packed := PackedScene.new()
	print("FF pack err", packed.pack(r))
	print("FF save err", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
