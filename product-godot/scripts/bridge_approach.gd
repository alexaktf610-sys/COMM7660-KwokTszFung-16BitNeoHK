extends SceneTree
## The bridge no longer meets the trail: a causeway from the last tread up to the mouth,
## solid, so the join cannot be stepped past.

func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var b := r.get_node_or_null("SwingingBridge") as Node3D
	if b == null:
		print("BA no bridge"); quit(1); return
	var offs := Vector3(111.0, 0.0, -55.0)
	# the last tread of the trail, in world space
	var last := Vector3.ZERO
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is BoxMesh:
			var bm := mi.mesh as BoxMesh
			if absf(bm.size.x - 3.0) < 0.45 and bm.size.y < 0.2:
				if mi.position.x > last.x:
					last = mi.position
	var trail := last + offs
	var mouth := b.position + offs
	print("BA trail end ", trail)
	print("BA bridge mouth ", mouth)
	var gap := mouth - trail
	print("BA gap ", gap, " length ", gap.length())
	# a solid ramp: from the trail end to the mouth, at the slope between them
	var mid := (trail + mouth) * 0.5
	var length := Vector2(gap.x, gap.z).length()
	var pitch := atan2(gap.y, length)
	var sb := StaticBody3D.new()
	sb.name = "Approach"
	sb.position = mid + Vector3(0.0, -0.12, 0.0)
	sb.rotation.y = atan2(gap.x, gap.z)
	sb.rotation.x = -pitch
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(3.0, 0.24, length + 1.2)
	col.shape = sh
	sb.add_child(col)
	r.add_child(sb)
	sb.owner = r
	var mi := MeshInstance3D.new()
	var bm2 := BoxMesh.new()
	bm2.size = sh.size
	mi.mesh = bm2
	var wood: StandardMaterial3D = load("res://assets/materials/bridge_wood.tres")
	if wood != null:
		mi.material_override = wood
	mi.position = sb.position
	mi.rotation = sb.rotation
	mi.name = "ApproachDeck"
	r.add_child(mi)
	mi.owner = r
	print("BA approach built, length ", length, " pitch deg ", rad_to_deg(pitch))
	var packed := PackedScene.new()
	print("BA pack ", packed.pack(r))
	print("BA save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)
