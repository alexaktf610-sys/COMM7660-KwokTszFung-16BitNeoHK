extends SceneTree
var r: Node3D
var frames := 0
var first_rot := {}
var changed := 0
func _initialize() -> void:
	r = (load("res://scenes/open_area.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 90:
		return false
	var walkers: Array = r.find_children("Walker*", "CharacterBody3D", true, false)
	var with_skel := 0
	for w in walkers:
		var b := w as CharacterBody3D
		if not b.has_meta("skel"):
			continue
		var path: String = str(b.get_meta("skel"))
		if path == "":
			continue
		var skel := b.get_node_or_null(NodePath(path)) as Skeleton3D
		if skel == null:
			continue
		with_skel += 1
		var idx := skel.find_bone("thigh_L")
		if idx >= 0:
			var q := skel.get_bone_pose_rotation(idx)
			if absf(q.x) > 0.02 or absf(q.w) < 0.999:
				changed += 1
	print("PW2 walkers ", walkers.size(), " with skeleton ", with_skel, " thigh rotated ", changed)
	quit(0)
	return true
