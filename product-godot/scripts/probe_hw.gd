extends SceneTree
## Is the new highway solid, and does it meet the hill plateau's edge?
var r: Node3D
var frames := 0
func _initialize() -> void:
	r = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	r.position = Vector3(111.0, 0.0, -55.0)     # where the game puts it
	root.add_child(r)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 30:
		return false
	var hw := r.get_node_or_null("Highway")
	print("PHW Highway node: ", hw != null, " children ", (hw.get_child_count() if hw != null else 0))
	var space: PhysicsDirectSpaceState3D = r.get_world_3d().direct_space_state
	# world positions on the road: scene (75, ., 39) -> world (186, ., -16)
	for p in [Vector3(186, 8.73, -20.0), Vector3(186, 8.73, -16.0), Vector3(170, 8.73, -16.0),
			Vector3(200, 8.73, -16.0), Vector3(186, 8.73, -8.0)]:
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 6, 0), p + Vector3(0, -6, 0))
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			print("PHW no ground at ", p)
		else:
			print("PHW ground at ", p, " y=", snappedf(hit.position.y, 0.01))
	quit(0)
	return true
