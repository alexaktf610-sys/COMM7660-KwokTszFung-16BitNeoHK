extends SceneTree
## Does the game world now come from world_all.tscn, and is there floor at the town spawn?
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
	if frames < 150:
		return false
	var world := m.get_node_or_null("World")
	print("PW6 World node: ", world != null, " children: ", (world.get_child_count() if world != null else -1))
	var pl = m.get("player")
	if pl is Node3D:
		(pl as Node3D).global_position = Vector3(54.0, 1.2, -52.0)
	return false
