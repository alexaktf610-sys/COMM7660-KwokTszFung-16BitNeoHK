extends SceneTree
## Where does the woodland's ground sit along the join with the town? The woodland owns one
## generated terrain mesh, so its height at x 84..130 (world) decides whether a player leaving
## the court at y 1.8 is walking ON it or UNDER it.
var w: Node3D
var frames := 0


func _initialize() -> void:
	var ps: PackedScene = load("res://scenes/woodland.tscn")
	w = ps.instantiate() as Node3D
	w.position = Vector3(111, 0, -55)
	root.add_child(w)


func _process(_d: float) -> bool:
	frames += 1
	if frames < 90:
		return false
	var space := w.get_world_3d().direct_space_state
	print("H woodland children=", w.get_child_count())
	for z in range(-46, -67, -4):
		var row := "H z=%d " % z
		for x in range(96, 124, 4):
			var q := PhysicsRayQueryParameters3D.create(Vector3(float(x), 60.0, float(z)), Vector3(float(x), -20.0, float(z)))
			q.collide_with_areas = false
			var h: Dictionary = space.intersect_ray(q)
			row += " %s" % ("%.1f" % float(h["position"].y) if not h.is_empty() else " -- ")
		print(row)
	quit(0)
	return true
