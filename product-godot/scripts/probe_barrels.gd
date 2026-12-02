extends SceneTree
## Count the barrel fires the game actually created, and where each one stands.
var m: Node
var frames := 0
func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 170:
		return false
	var list: Array = m.get("_barrels")
	print("PB barrel fires: ", list.size())
	for b in list:
		var n := b["node"] as Node3D
		var l := b["light"] as OmniLight3D
		print("PB   barrel at %.1f,%.1f,%.1f  light %.2f" % [
			n.global_position.x, n.global_position.y, n.global_position.z, l.light_energy])
	quit(0)
	return true
