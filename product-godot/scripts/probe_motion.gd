extends SceneTree
## Does the clip actually move the bones, or only the object the clip lives on?
var r: Node3D
var frames := 0
var first := {}
func _initialize() -> void:
	r = (load("res://scenes/open_area.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 20:
		return false
	if first.is_empty():
		for w in r.find_children("Walker*", "CharacterBody3D", true, false):
			var b := w as CharacterBody3D
			var skel := b.find_child("*Skeleton3D*", true, false) as Skeleton3D
			if skel == null:
				continue
			var i := skel.find_bone("hips")
			if i < 0:
				i = 0
			first[b.name] = skel.get_bone_pose_rotation(i)
		return false
	if frames < 60:
		return false
	var moved := 0
	var still := 0
	var sample := ""
	for w in r.find_children("Walker*", "CharacterBody3D", true, false):
		var b := w as CharacterBody3D
		if not first.has(b.name):
			continue
		var skel := b.find_child("*Skeleton3D*", true, false) as Skeleton3D
		if skel == null:
			continue
		var i := skel.find_bone("hips")
		if i < 0:
			i = 0
		var q: Quaternion = skel.get_bone_pose_rotation(i)
		var d: float = absf(q.angle_to(first[b.name]))
		if d > 0.002:
			moved += 1
		else:
			still += 1
		if sample == "":
			sample = "%s delta %.5f rad" % [b.name, d]
	print("PM bones moving: ", moved, "  frozen: ", still, "  (", sample, ")")
	quit(0)
	return true
