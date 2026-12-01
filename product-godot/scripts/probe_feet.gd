extends SceneTree
var r: Node3D
var frames := 0
func _initialize() -> void:
	r = (load("res://scenes/open_area.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 120:
		return false
	var lowest := 1e9
	var highest := -1e9
	for w in r.find_children("Walker*", "CharacterBody3D", true, false):
		var b := w as CharacterBody3D
		if not b.has_meta("skel"):
			continue
		var skel := b.get_node_or_null(NodePath(str(b.get_meta("skel")))) as Skeleton3D
		if skel == null:
			continue
		for nm in ["foot_L", "foot_R"]:
			var i := skel.find_bone(nm)
			if i < 0:
				continue
			var y: float = (skel.get_bone_global_pose(i).origin).y
			lowest = minf(lowest, y)
			highest = maxf(highest, y)
	print("PF foot bone local y range over the sample: ", lowest, " .. ", highest)
	quit(0)
	return true
