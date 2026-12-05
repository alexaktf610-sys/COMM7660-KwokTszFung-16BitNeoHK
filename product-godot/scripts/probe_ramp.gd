extends SceneTree
## Verify the junction treads themselves: build them on a live main scene and measure the ramp.
var m: Node
var frames := 0
var built := false


func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)


func _process(_d: float) -> bool:
	frames += 1
	if frames == 60:
		m.call("_build_passage_ramp")
		built = true
		return false
	if frames < 80 or not built:
		return false
	var space := (m as Node3D).get_world_3d().direct_space_state
	print("P ramp probe")
	for x in [26, 27, 28, 29, 30, 31, 32, 33]:
		var q := PhysicsRayQueryParameters3D.new()
		q.from = Vector3(float(x) + 0.0, 12.0, -55.7)
		q.to = Vector3(float(x) + 0.0, -4.0, -55.7)
		q.collide_with_areas = false
		var h: Dictionary = space.intersect_ray(q)
		print("P x=%d  top=%s" % [x, ("%.2f" % float(h["position"].y)) if h.has("position") else "none"])
	quit(0)
	return true
