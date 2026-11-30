extends SceneTree
## Strip every StaticBody3D, then give each tread exactly one collider sized to it. One pass,
## one rule: no leftover bodies, no missing ones.

func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var killed := 0
	for n in r.find_children("*", "StaticBody3D", true, false):
		n.get_parent().remove_child(n)
		killed += 1
	print("CR removed all bodies: ", killed)
	var made := 0
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not (mi.mesh is BoxMesh):
			continue
		var bm := mi.mesh as BoxMesh
		# trail treads: 3 m wide, very thin, 1-2 m deep
		if absf(bm.size.x - 3.0) < 0.5 and bm.size.y < 0.2 and bm.size.z < 2.4:
			var sb := StaticBody3D.new()
			var col := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = Vector3(bm.size.x, 0.28, bm.size.z)
			col.shape = sh
			sb.add_child(col)
			sb.position = mi.position + Vector3(0.0, -0.14, 0.0)
			sb.rotation = mi.rotation
			sb.name = "TreadBody"
			mi.get_parent().add_child(sb)
			sb.owner = r
			made += 1
	print("CR tread colliders: ", made)
	var packed := PackedScene.new()
	print("CR pack ", packed.pack(r))
	print("CR save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	print("CR bodies in scene ", packed.get_state().get_node_count())
	quit(0)
