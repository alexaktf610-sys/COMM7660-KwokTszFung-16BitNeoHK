extends SceneTree
## Did the finale build, and are its three places walkable?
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
	var f := m.get_node_or_null("Finale")
	if f == null:
		print("PFN Finale MISSING")
		quit(0)
		return true
	var meshes: Array = f.find_children("*", "MeshInstance3D", true, false)
	var areas: Array = f.find_children("Trigger_*", "Area3D", true, false)
	print("PFN Finale present: meshes ", meshes.size(), " triggers ", areas.size())
	for a in areas:
		print("PFN  trigger ", (a as Node).name, " at ", (a as Node3D).global_position)
	var space: PhysicsDirectSpaceState3D = (m as Node3D).get_world_3d().direct_space_state
	var probes := {
		"highway": Vector3(186.0, 0.0, -104.0),
		"lobby": Vector3(430.0, 0.0, 120.0),
		"flat": Vector3(430.0, 3.2, 122.0),
	}
	for k in probes:
		var p: Vector3 = probes[k]
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 30, 0), p + Vector3(0, -30, 0))
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			print("PFN  ", k, " NO GROUND")
		else:
			print("PFN  ", k, " ground at y=", snappedf(hit.position.y, 0.01))
	quit(0)
	return true
