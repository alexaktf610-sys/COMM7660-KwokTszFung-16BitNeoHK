extends SceneTree
## Overall footprint of the woodland scene, so its minimap is drawn from the level rather than
## guessed: the extents of every box collider, plus a coarse row of "where is the path".
var w: Node3D
var frames := 0


func _initialize() -> void:
	w = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(w)


func _process(_d: float) -> bool:
	frames += 1
	if frames < 30:
		return false

	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	var n := 0
	for node in w.find_children("*", "CollisionShape3D", true, false):
		var cs := node as CollisionShape3D
		if not (cs.shape is BoxShape3D):
			continue
		var b: Vector3 = (cs.shape as BoxShape3D).size * 0.5
		var c: Vector3 = cs.global_position
		lo = Vector3(minf(lo.x, c.x - b.x), minf(lo.y, c.y - b.y), minf(lo.z, c.z - b.z))
		hi = Vector3(maxf(hi.x, c.x + b.x), maxf(hi.y, c.y + b.y), maxf(hi.z, c.z + b.z))
		n += 1
	print("WOODB boxes=", n)
	print("WOODB x ", snappedf(lo.x, 0.1), "..", snappedf(hi.x, 0.1))
	print("WOODB y ", snappedf(lo.y, 0.1), "..", snappedf(hi.y, 0.1))
	print("WOODB z ", snappedf(lo.z, 0.1), "..", snappedf(hi.z, 0.1))

	# the highway node, if the scene names it
	for node in w.find_children("*Highway*", "Node3D", true, false):
		print("WOODB node ", node.get_path(), " at ", (node as Node3D).global_position)
	quit(0)
	return true
