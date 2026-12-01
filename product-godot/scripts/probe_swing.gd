extends SceneTree
## Does the thigh actually swing in the live scene, and at what clip rate?
var r: Node3D
var frames := 0
var lo := {}
var hi := {}
func _initialize() -> void:
	r = (load("res://scenes/open_area.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 20:
		return false
	for w in r.find_children("Walker*", "CharacterBody3D", true, false):
		var b := w as CharacterBody3D
		var skel := b.find_child("*Skeleton3D*", true, false) as Skeleton3D
		if skel == null:
			continue
		var i := skel.find_bone("thigh_L")
		if i < 0:
			continue
		var ang: float = skel.get_bone_pose_rotation(i).get_euler().x
		if not lo.has(b.name):
			lo[b.name] = ang
			hi[b.name] = ang
		lo[b.name] = minf(lo[b.name], ang)
		hi[b.name] = maxf(hi[b.name], ang)
	if frames < 150:
		return false
	var k: String = lo.keys()[0]
	var ap := (r.find_child(k, true, false) as Node).get_node_or_null(NodePath(str((r.find_child(k, true, false) as Node).get_meta("anim")))) as AnimationPlayer
	print("PSW ", k, " thigh_L swing over 2.5 s: ", snappedf(hi[k] - lo[k], 0.001), " rad, clip rate ",
		(ap.speed_scale if ap != null else -1.0), " m/s speed ", (r.find_child(k, true, false) as Node).get_meta("speed"))
	var total := 0.0
	for kk in lo:
		total += (hi[kk] - lo[kk])
	print("PSW mean thigh swing across ", lo.size(), " walkers: ", snappedf(total / maxf(float(lo.size()), 1.0), 0.001), " rad")
	quit(0)
	return true
