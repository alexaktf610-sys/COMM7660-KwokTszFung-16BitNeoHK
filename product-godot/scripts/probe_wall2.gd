extends SceneTree
## Large textured panels in the baked passage, measured a few frames in so the transforms exist.
var r: Node3D
var frames := 0
func _initialize() -> void:
	r = (load("res://scenes/passage_level.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 20:
		return false
	var rows: Array = []
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		var c := a.position + a.size * 0.5
		var flat := (a.size.x > 4.0 and a.size.z < 1.2) or (a.size.z > 4.0 and a.size.x < 1.2)
		if not flat or a.size.y < 2.5:
			continue
		rows.append("a=%.1fx%.1fx%.1f c=%.1f,%.1f,%.1f rotY=%.0f %s" % [
			a.size.x, a.size.y, a.size.z, c.x, c.y, c.z, mi.global_rotation_degrees.y, String(mi.name)])
	rows.sort()
	print("PW2 tall flat panels: ", rows.size())
	for l in rows:
		print("PW2  ", l)
	quit(0)
	return true
