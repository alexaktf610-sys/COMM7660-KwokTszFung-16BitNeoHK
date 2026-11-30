extends SceneTree
## The far hillside, seated on the bridge landing: a copy of the woodland terrain, scaled up,
## with a trimesh collider, trees and rocks on it.

func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var offs := Vector3(111.0, 0.0, -55.0)
	var b := r.get_node_or_null("SwingingBridge") as Node3D
	if b == null:
		print("FH no bridge"); quit(1); return
	var land := b.get_node_or_null("Landing") as Node3D
	var deck_y: float = (land.position.y if land != null else 0.0) + b.position.y
	var yaw := b.rotation.y
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var deck_end: float = (land.position.z + 4.0) if land != null else 34.0
	# terrain mesh to copy
	var terrain: MeshInstance3D = null
	var most := -1
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is ArrayMesh:
			var c: int = (mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
			if c > most:
				most = c
				terrain = mi
	# where it goes: just past the landing, along the bridge direction
	var seat := b.position + fwd * (deck_end + 2.0)
	print("FH landing deck y ", deck_y, " seat ", seat + offs)
	var hold := Node3D.new()
	hold.name = "FarHill2"
	hold.position = seat
	hold.rotation.y = yaw
	r.add_child(hold)
	hold.owner = r
	if terrain != null:
		var dup := ArrayMesh.new()
		for si in (terrain.mesh as ArrayMesh).get_surface_count():
			dup.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, (terrain.mesh as ArrayMesh).surface_get_arrays(si))
		var t2 := MeshInstance3D.new()
		t2.mesh = dup
		t2.scale = Vector3(1.6, 1.0, 1.6)
		# drop it so its top sits at the landing height
		var aabb := dup.get_aabb()
		t2.position = Vector3(-aabb.position.x * 1.6 - aabb.size.x * 0.8, deck_y - b.position.y - aabb.end.y, -aabb.position.z * 1.6 - aabb.size.z * 0.8)
		hold.add_child(t2)
		t2.owner = r
		var sb := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var sh := ConcavePolygonShape3D.new()
		sh.set_faces(dup.get_faces())
		col.shape = sh
		sb.add_child(col)
		sb.position = t2.position
		sb.scale = t2.scale
		hold.add_child(sb)
		sb.owner = r
		print("FH terrain seated, aabb top ", aabb.end.y)
	# trees and rocks
	var trees: Array = []
	var rocks: Array = []
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi3 := n as MeshInstance3D
		if String(mi3.name).begins_with("tree-"):
			trees.append(mi3.mesh)
		elif String(mi3.name).begins_with("rock"):
			rocks.append(mi3.mesh)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in 16:
		if trees.is_empty():
			break
		var tm := MeshInstance3D.new()
		tm.mesh = trees[rng.randi() % trees.size()]
		tm.position = Vector3(rng.randf_range(-16, 16), 0.5, rng.randf_range(-16, 16))
		tm.rotation_degrees.y = rng.randf_range(0, 360)
		tm.scale = Vector3.ONE * rng.randf_range(0.9, 1.6)
		hold.add_child(tm)
		tm.owner = r
	for i in 12:
		if rocks.is_empty():
			break
		var rm := MeshInstance3D.new()
		rm.mesh = rocks[rng.randi() % rocks.size()]
		rm.position = Vector3(rng.randf_range(-17, 17), 0.4, rng.randf_range(-17, 17))
		rm.rotation_degrees.y = rng.randf_range(0, 360)
		rm.scale = Vector3.ONE * rng.randf_range(0.7, 1.5)
		hold.add_child(rm)
		rm.owner = r
	print("FH trees ", 16, " rocks ", 12)
	var packed := PackedScene.new()
	print("FH pack ", packed.pack(r))
	print("FH save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)
