extends SceneTree
## The court's real floor, in the scene the game actually loads (world_baked.tscn).
var a: Node3D
var frames := 0


func _initialize() -> void:
	var ps: PackedScene = load("res://scenes/world_baked.tscn")
	if ps == null:
		print("B world_baked missing")
		quit(1)
		return
	a = ps.instantiate() as Node3D
	root.add_child(a)


func _process(_d: float) -> bool:
	frames += 1
	if frames < 120:
		return false
	print("B children=", a.get_child_count())
	var space = a.get_world_3d().direct_space_state
	if space == null:
		print("B no space")
		quit(0)
		return true
	for z in [-55.7, -53.0, -58.0]:
		var row := "B z=%.1f " % z
		for x in range(10, 46, 2):
			var from := Vector3(float(x), 25.0, float(z))
			var to := Vector3(float(x), -10.0, float(z))
			var q := PhysicsRayQueryParameters3D.new()
			q.from = from
			q.to = to
			q.collide_with_areas = false
			var h: Dictionary = space.intersect_ray(q)
			row += "  %s" % ("%.1f" % float(h["position"].y) if h.has("position") else " --")
		print(row)
	quit(0)
	return true
