extends SceneTree
## Open ground around the hill's south and west edges, to place the highway where the sandy slope
## actually meets something flat.
var m: Node
var frames := 0
func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 90:
		return false
	m.call("_ensure_garden")
	if frames < 190:
		return false
	var space: PhysicsDirectSpaceState3D = (m as Node3D).get_world_3d().direct_space_state
	for z in [10.0, 0.0, -10.0, -20.0, -30.0]:
		var line := PackedStringArray()
		for x in [150.0, 165.0, 186.0, 205.0, 220.0]:
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, 50.0, z), Vector3(x, -30.0, z))
			var hit: Dictionary = space.intersect_ray(q)
			if hit.is_empty():
				line.append("%.0f:none" % x)
			else:
				var col: Node = hit.get("collider")
				var nm := String(col.get_path()).split("/")[-1] if col != null else "?"
				line.append("%.0f:%.1f@%s" % [x, hit.position.y, nm.substr(0, 10)])
		print("PG2 z=", z, "  ", " | ".join(line))
	quit(0)
	return true
