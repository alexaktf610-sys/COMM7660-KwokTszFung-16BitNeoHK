extends SceneTree
## Drive both finale triggers for real: stand the player in each Area3D and see where the fade
## leaves her. This exercises the wiring, not just the geometry.
var m: Node
var frames := 0
var stage := 0
func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
func _process(_d: float) -> bool:
	frames += 1
	if frames == 90:
		m.call("_ensure_garden")
		return false
	if frames == 190:
		var f := m.get_node_or_null("Finale")
		var hw := f.find_child("Trigger_highway", true, false) as Node3D
		var pl = m.get("player")
		if pl is Node3D and hw != null:
			(pl as Node3D).global_position = hw.global_position
			print("PT stood on the highway at ", (pl as Node3D).global_position)
		stage = 1
		return false
	if stage == 1 and frames == 340:
		var pl2 = m.get("player")
		print("PT after highway fade: ", (pl2 as Node3D).global_position if pl2 is Node3D else "?")
		var f2 := m.get_node_or_null("Finale")
		var st := f2.find_child("Trigger_stairs", true, false) as Node3D
		if pl2 is Node3D and st != null:
			(pl2 as Node3D).global_position = st.global_position
			print("PT stood at the stairs at ", (pl2 as Node3D).global_position)
		stage = 2
		return false
	if stage == 2 and frames == 500:
		var pl3 = m.get("player")
		print("PT after stairs fade: ", (pl3 as Node3D).global_position if pl3 is Node3D else "?")
		quit(0)
		return true
	return false
