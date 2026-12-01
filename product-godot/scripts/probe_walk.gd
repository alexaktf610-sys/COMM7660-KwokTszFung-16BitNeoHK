extends SceneTree
## Drop a ray onto the hill from above at a grid of points: if every point returns ground,
## you can walk anywhere on it. Reports any gap.

var r: Node3D
var frames := 0


func _initialize() -> void:
	r = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)


func _process(_d: float) -> bool:
	frames += 1
	if frames < 4:
		return false
	var space: PhysicsDirectSpaceState3D = r.get_world_3d().direct_space_state
	var hits := 0
	var misses: Array = []
	var rows: Array = []
	for x in range(53, 98, 3):
		var row := ""
		for z in range(-32, 32, 6):
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, 30.0, z), Vector3(x, -30.0, z))
			var hit: Dictionary = space.intersect_ray(q)
			if hit.is_empty():
				row += "."
				misses.append(Vector2i(x, z))
			else:
				var y: float = (hit["position"] as Vector3).y
				hits += 1
				row += "+" if y > 4.0 else "x"
		rows.append("%d %s" % [x, row])
	for line in rows:
		print("PW ", line)
	print("PW ground hits ", hits, " misses ", misses.size(), " ", misses.slice(0, 12))
	quit(0)
	return true
