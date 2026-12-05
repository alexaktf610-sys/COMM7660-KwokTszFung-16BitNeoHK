extends SceneTree
## Where is the town's floor? Spawning on a guess dropped the player into nothing, so map the
## actual ground in open_area.tscn: ray down on a grid, print the floor height per cell.
var a: Node3D
var frames := 0


func _initialize() -> void:
	var ps: PackedScene = load("res://scenes/world_baked.tscn")
	a = ps.instantiate() as Node3D
	root.add_child(a)


func _process(_d: float) -> bool:
	frames += 1
	if frames < 90:
		return false
	var space := a.get_world_3d().direct_space_state
	print("F children=", a.get_child_count())
	for z in range(-52, -67, 3):
		var row := "F z=%d " % z
		for x in range(50, 66, 2):
			var q := PhysicsRayQueryParameters3D.create(Vector3(float(x), 30.0, float(z)), Vector3(float(x), -10.0, float(z)))
			q.collide_with_areas = false
			var h: Dictionary = space.intersect_ray(q)
			row += " %s" % ("%.1f" % float(h["position"].y) if not h.is_empty() else " -- ")
		print(row)
	quit(0)
	return true
