extends SceneTree
## Put a collider under every plank, as its sibling, using the plank's own transform. No
## separate coordinate space, no shared parent, nothing to misalign.

func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	# remove the old collider set
	var killed := 0
	for n in r.find_children("*", "StaticBody3D", true, false):
		var nm := String((n as Node).name)
		if nm == "Deck" or nm == "Landing" or nm == "Approach":
			(n as Node).get_parent().remove_child(n)
			killed += 1
	print("DF removed ", killed)
	# every plank gets a body at its own transform
	var made := 0
	var lowest := 1e9
	var farthest := -1e9
	var far_pos := Vector3.ZERO
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not (mi.mesh is BoxMesh):
			continue
		var bm := mi.mesh as BoxMesh
		# deck planks: wide in X, thin in Y, short in Z
		if bm.size.x > 2.0 and bm.size.y < 0.2 and bm.size.z < 0.6:
			var sb := StaticBody3D.new()
			var col := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = Vector3(bm.size.x, bm.size.y + 0.06, bm.size.z + 0.30)
			col.shape = sh
			sb.add_child(col)
			sb.position = mi.position
			sb.rotation = mi.rotation
			sb.scale = mi.scale
			sb.name = "PlankBody"
			mi.get_parent().add_child(sb)
			sb.owner = r
			made += 1
			if mi.position.z > farthest:
				farthest = mi.position.z
				far_pos = mi.global_position if mi.is_inside_tree() else mi.position
			lowest = minf(lowest, mi.position.y)
	print("DF plank bodies ", made, " lowest y ", lowest)
	# a landing past the last plank so the far end is not a cliff
	if made > 0:
		var sb2 := StaticBody3D.new()
		var c2 := CollisionShape3D.new()
		var s2 := BoxShape3D.new()
		s2.size = Vector3(7.0, 0.4, 10.0)
		c2.shape = s2
		sb2.add_child(c2)
		sb2.position = Vector3(0.0, lowest - 0.05, farthest + 5.0)
		sb2.name = "FarLanding"
		r.add_child(sb2)
		sb2.owner = r
		print("DF far landing at z ", farthest + 5.0)
	var packed := PackedScene.new()
	print("DF pack ", packed.pack(r))
	print("DF save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)
