extends SceneTree
## Build the roof geometry on its own and ray down the shaft, so "is there a floor over the
## opening" is a measurement of the built level rather than an inference from her altitude.
var m: Node
var frames := 0


func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)


func _process(_d: float) -> bool:
	frames += 1
	if frames == 90:
		m.set("_roof_stage", 9)
		m.set("_stage", 9)
		m.call("_build_roof")
		m.call("_bulkhead")
		return false
	if frames < 160:
		return false

	var space := (m as Node3D).get_world_3d().direct_space_state
	print("  z      x3.6     x2.8     x1.6")
	for zi in range(-1, -11, -1):
		var row := "  %3d " % zi
		for xi in [3.6, 2.8, 1.6]:
			var q := PhysicsRayQueryParameters3D.create(
				Vector3(float(xi), 11.6, float(zi)), Vector3(float(xi), 3.0, float(zi)))
			var h := space.intersect_ray(q)
			row += ("  %6.2f" % float(h["position"].y)) if not h.is_empty() else "   none"
		print(row)
	quit(0)
	return true
