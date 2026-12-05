extends SceneTree
## Where is the woodland in the world that main.gd actually loads, and what does it look like?
var m: Node
var frames := 0


func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)


func _process(_d: float) -> bool:
	frames += 1
	if frames < 120:
		return false
	var w = m.get("woodland")
	print("MMW woodland=", w)
	if w is Node3D:
		print("MMW at=", (w as Node3D).global_position)
		var lo := Vector3(INF, INF, INF)
		var hi := Vector3(-INF, -INF, -INF)
		var n := 0
		for node in (w as Node3D).find_children("*", "CollisionShape3D", true, false):
			var cs := node as CollisionShape3D
			if cs.shape is BoxShape3D:
				var b: Vector3 = (cs.shape as BoxShape3D).size * 0.5
				var c: Vector3 = cs.global_position
				lo = Vector3(minf(lo.x, c.x - b.x), minf(lo.y, c.y - b.y), minf(lo.z, c.z - b.z))
				hi = Vector3(maxf(hi.x, c.x + b.x), maxf(hi.y, c.y + b.y), maxf(hi.z, c.z + b.z))
				n += 1
		print("MMW boxes=", n, " x ", snappedf(lo.x, 0.1), "..", snappedf(hi.x, 0.1),
			" z ", snappedf(lo.z, 0.1), "..", snappedf(hi.z, 0.1),
			" y ", snappedf(lo.y, 0.1), "..", snappedf(hi.y, 0.1))
	quit(0)
	return true
