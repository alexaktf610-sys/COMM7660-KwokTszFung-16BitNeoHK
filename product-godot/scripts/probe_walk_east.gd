extends SceneTree
## Is there ground east of the town? The court ends around x 70 and the woodland node sits at
## x 111. Walk a probe east along z -55 and report the first surface under it at each step.
var m: Node
var frames := 0


func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)


func _process(_d: float) -> bool:
	frames += 1
	if frames < 150:
		return false
	var space := (m as Node3D).get_world_3d().direct_space_state
	for x in range(64, 136, 4):
		var q := PhysicsRayQueryParameters3D.create(Vector3(float(x), 8.0, -55.0), Vector3(float(x), -6.0, -55.0))
		q.collide_with_areas = false
		var h: Dictionary = space.intersect_ray(q)
		if h.is_empty():
			print("G x=%d  NO GROUND" % x)
		else:
			print("G x=%d  floor_y=%.2f  %s" % [x, float(h["position"].y), String(h["collider"].name)])
	quit(0)
	return true
