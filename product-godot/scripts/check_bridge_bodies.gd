extends SceneTree
func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var br := r.get_node_or_null("RopeBridge") as Node3D
	if br == null:
		print("BB no bridge"); quit(0); return
	print("BB bridge at ", br.position, " rot ", br.rotation_degrees)
	var bodies := br.find_children("*", "StaticBody3D", true, false)
	print("BB bodies ", bodies.size())
	# only the ones near the far end of the deck (world x > 50)
	for b in bodies:
		var sb := b as StaticBody3D
		var col := sb.get_child(0) as CollisionShape3D if sb.get_child_count() > 0 else null
		if col == null:
			continue
		var wp: Vector3 = sb.to_global(Vector3.ZERO)
		if wp.x < 50.0:
			continue
		var sh := col.shape
		var dim := "?"
		if sh is BoxShape3D:
			dim = str((sh as BoxShape3D).size)
		print("BB ", sb.name, " world ", wp, " shape ", dim)
	quit(0)
