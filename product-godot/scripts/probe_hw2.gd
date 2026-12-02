extends SceneTree
var r: Node3D
var frames := 0
func _initialize() -> void:
	r = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	r.position = Vector3(111.0, 0.0, -55.0)
	root.add_child(r)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 60:
		return false
	var hw := r.get_node_or_null("Highway")
	var bodies: Array = hw.find_children("*", "StaticBody3D", true, false)
	print("PHW2 bodies under Highway: ", bodies.size())
	for i in mini(3, bodies.size()):
		var b := bodies[i] as StaticBody3D
		var has := false
		for ch in b.get_children():
			if ch is CollisionShape3D and (ch as CollisionShape3D).shape != null:
				has = true
		print("PHW2 body ", i, " global ", b.global_position, " shape ", has, " in_tree ", b.is_inside_tree())
	var space: PhysicsDirectSpaceState3D = r.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(186, 20, -16), Vector3(186, 4, -16))
	var hit: Dictionary = space.intersect_ray(q)
	print("PHW2 ray hit: ", hit)
	quit(0)
	return true
