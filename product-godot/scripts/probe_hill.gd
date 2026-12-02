extends SceneTree
## Where the hillside and cave actually sit in world space, so the highway can be placed on the
## far side of the sandy slope instead of in the void.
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
	if frames < 200:
		return false
	for want in ["NewHillside", "Cave", "HillSurface", "RopeBridge", "Woodland"]:
		var n := m.find_child(want, true, false)
		if n == null:
			print("PH7 ", want, " MISSING")
			continue
		var n3 := n as Node3D
		var a := AABB()
		var first := true
		for mi in n3.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			if first:
				a = b
				first = false
			else:
				a = a.merge(b)
		print("PH7 %-12s pos %s  world AABB %s  (x %.1f..%.1f  y %.1f..%.1f  z %.1f..%.1f)" % [
			want, str(n3.global_position), str(a.size),
			a.position.x, a.position.x + a.size.x,
			a.position.y, a.position.y + a.size.y,
			a.position.z, a.position.z + a.size.z])
	var pl = m.get("player")
	if pl is Node3D:
		print("PH7 player at ", (pl as Node3D).global_position)
	quit(0)
	return true
