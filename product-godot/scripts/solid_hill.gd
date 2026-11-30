extends SceneTree
## The hillside itself as a solid: a trimesh collider from the terrain mesh. Also tops up any
## tread that the previous pass skipped for being a little longer than 2.4 m.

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
	if terrain == null:
		print("SH no terrain"); quit(1); return
	# existing terrain collider?
	var have_hill := false
	for n in r.find_children("*", "StaticBody3D", true, false):
		if String(n.name) == "HillBody":
			have_hill = true
	if not have_hill:
		var sb := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var sh := ConcavePolygonShape3D.new()
		sh.set_faces((terrain.mesh as ArrayMesh).get_faces())
		col.shape = sh
		sb.add_child(col)
		sb.position = terrain.position
		sb.scale = terrain.scale
		sb.name = "HillBody"
		r.add_child(sb)
		sb.owner = r
		print("SH hill collider added, faces ", (terrain.mesh as ArrayMesh).get_faces().size() / 3)
	# top up treads
	var covered := 0
	var bodies: Array = []
	for n in r.find_children("*", "StaticBody3D", true, false):
		bodies.append((n as Node3D).position)
	var made := 0
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not (mi.mesh is BoxMesh):
			continue
		var bm := mi.mesh as BoxMesh
		if absf(bm.size.x - 3.0) < 0.5 and bm.size.y < 0.2 and bm.size.z < 4.0:
			var near := false
			for b in bodies:
				if (b as Vector3).distance_to(mi.position) < 1.0:
					near = true
					break
			if near:
				covered += 1
				continue
			var sb2 := StaticBody3D.new()
			var c2 := CollisionShape3D.new()
			var s2 := BoxShape3D.new()
			s2.size = Vector3(bm.size.x, 0.28, bm.size.z)
			c2.shape = s2
			sb2.add_child(c2)
			sb2.position = mi.position + Vector3(0.0, -0.14, 0.0)
			sb2.rotation = mi.rotation
			sb2.name = "TreadBody"
			mi.get_parent().add_child(sb2)
			sb2.owner = r
			made += 1
	print("SH treads already covered ", covered, " added ", made)
	var packed := PackedScene.new()
	print("SH pack ", packed.pack(r))
	print("SH save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)
