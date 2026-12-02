extends SceneTree
## Walkability of the three finale places, probed from just above each floor rather than from
## thirty metres up, which was hitting ceilings.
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
		print("PF2 Finale MISSING"); quit(0); return true
	var space: PhysicsDirectSpaceState3D = (m as Node3D).get_world_3d().direct_space_state
	var hw: Node3D = f.find_child("Trigger_highway", true, false)
	var hw_y: float = hw.global_position.y - 2.0 if hw != null else 0.0
	for spec in [["highway", Vector3(186.0, hw_y, -46.0)],
			["lobby", Vector3(430.0, 0.5, 120.0)],
			["flat", Vector3(430.0, 3.4, 121.0)]]:
		var p: Vector3 = spec[1]
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.2, 0), p + Vector3(0, -2.0, 0))
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			print("PF2 ", spec[0], " NO GROUND")
		else:
			print("PF2 ", spec[0], " ground y=", snappedf(hit.position.y, 0.01), "  (probe y ", snappedf(p.y, 0.01), ")")
	for a in f.find_children("Trigger_*", "Area3D", true, false):
		print("PF2 trigger ", (a as Node).name, " at ", (a as Node3D).global_position)
	quit(0)
	return true
