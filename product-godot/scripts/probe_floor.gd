extends SceneTree
## Is there floor under the town spawn points in the baked scene itself?
var r: Node3D
var frames := 0
func _initialize() -> void:
	r = (load("res://scenes/world_baked.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 30:
		return false
	var space := r.get_world_3d().direct_space_state if r.is_inside_tree() else null
	var hits := 0
	var tries := 0
	for p in [Vector2(54, -52), Vector2(54, -55), Vector2(58, -63), Vector2(20, -55), Vector2(0, -49)]:
		tries += 1
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, 12.0, p.y), Vector3(p.x, -6.0, p.y))
		var res := space.intersect_ray(q)
		if res.is_empty():
			print("PF no floor at ", p)
		else:
			hits += 1
			print("PF floor at ", p, " y=", snappedf(res.position.y, 0.01))
	print("PF floor hits ", hits, " / ", tries)
	quit(0)
	return true
