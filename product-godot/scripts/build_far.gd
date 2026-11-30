extends SceneTree
## Far hillside built from the woodland's own terrain mesh, so it matches shape and colour.
## Plus trees and rocks on it, the pixel waterfall, and a check on the bridge's colliders.

func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var g := r.get_node_or_null("Gorge") as Node3D
	print("BF gorge ", g != null)
	var b := r.get_node_or_null("SwingingBridge") as Node3D
	if b == null:
		print("BF no bridge"); quit(1); return
	# terrain: biggest ArrayMesh
	var terrain: MeshInstance3D = null
	var most := -1
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is ArrayMesh:
			var c: int = (mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
			if c > most:
				most = c
				terrain = mi
	# plank colliders present?
	var planks := 0
	for n in b.find_children("*", "MeshInstance3D", true, false):
		if (n as MeshInstance3D).mesh is BoxMesh:
			planks += 1
	var cols := 0
	for n in b.find_children("*", "StaticBody3D", true, false):
		cols += 1
	print("BF bridge planks=", planks, " colliders=", cols)
	if cols < planks - 2:
		for n in b.get_children():
			if n is MeshInstance3D and (n as MeshInstance3D).mesh is BoxMesh:
				var mi2 := n as MeshInstance3D
				var bm := mi2.mesh as BoxMesh
				if bm.size.x > 2.0 and bm.size.y < 0.2:
					var sb := StaticBody3D.new()
					var col := CollisionShape3D.new()
					var sh := BoxShape3D.new()
					sh.size = bm.size + Vector3(0.0, 0.1, 0.34)
					col.shape = sh
					sb.add_child(col)
					sb.position = mi2.position
					b.add_child(sb)
					sb.owner = r
		var after := 0
		for n in b.find_children("*", "StaticBody3D", true, false):
			after += 1
		print("BF planks given colliders, now ", after)
	# far hillside: a copy of the terrain mesh
	var hold := Node3D.new()
	hold.name = "FarSide"
	r.add_child(hold)
	hold.owner = r
	var yaw := b.rotation.y
	hold.rotation.y = yaw
	hold.position = b.position + Vector3(sin(yaw), 0.0, cos(yaw)) * 44.0 + Vector3(0.0, -1.2, 0.0)
	if terrain != null:
		var t2 := MeshInstance3D.new()
		var dup := ArrayMesh.new()
		for si in (terrain.mesh as ArrayMesh).get_surface_count():
			dup.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, (terrain.mesh as ArrayMesh).surface_get_arrays(si))
		t2.mesh = dup
		t2.material_override = null
		hold.add_child(t2)
		t2.owner = r
		var sb2 := StaticBody3D.new()
		var col2 := CollisionShape3D.new()
		var sh2 := ConcavePolygonShape3D.new()
		sh2.set_faces((terrain.mesh as ArrayMesh).get_faces())
		col2.shape = sh2
		sb2.add_child(col2)
		hold.add_child(sb2)
		sb2.owner = r
		print("BF far terrain copied, verts ", most)
	# a few trees and rocks on the new hillside
	var trees: Array = []
	var rocks: Array = []
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi3 := n as MeshInstance3D
		if String(mi3.name).begins_with("tree-"):
			trees.append(mi3.mesh)
		elif String(mi3.name).begins_with("rock"):
			rocks.append(mi3.mesh)
	print("BF donor meshes trees=", trees.size(), " rocks=", rocks.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = 8811
	for i in 14:
		if trees.is_empty():
			break
		var tm := MeshInstance3D.new()
		tm.mesh = trees[rng.randi() % trees.size()]
		tm.position = Vector3(rng.randf_range(-12, 12), 1.0, rng.randf_range(-14, 14))
		tm.rotation_degrees.y = rng.randf_range(0, 360)
		tm.scale = Vector3.ONE * rng.randf_range(0.9, 1.5)
		hold.add_child(tm)
		tm.owner = r
	for i in 10:
		if rocks.is_empty():
			break
		var rm := MeshInstance3D.new()
		rm.mesh = rocks[rng.randi() % rocks.size()]
		rm.position = Vector3(rng.randf_range(-13, 13), 0.8, rng.randf_range(-15, 15))
		rm.rotation_degrees.y = rng.randf_range(0, 360)
		rm.scale = Vector3.ONE * rng.randf_range(0.7, 1.4)
		hold.add_child(rm)
		rm.owner = r
	# the pixel waterfall asset, beside the bridge
	var wfscene: PackedScene = load("res://assets/waterfall/PixelWaterfall3D.tscn")
	if wfscene != null:
		var wf: Node3D = wfscene.instantiate() as Node3D
		var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
		wf.position = b.position + fwd * 40.0 + Vector3(0.0, 8.0, 0.0)
		wf.scale = Vector3.ONE * 2.0
		r.add_child(wf)
		wf.owner = r
		print("BF waterfall placed ", wf.get_child_count(), " children")
	else:
		print("BF waterfall scene missing")
	var packed := PackedScene.new()
	print("BF pack ", packed.pack(r))
	print("BF save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)
