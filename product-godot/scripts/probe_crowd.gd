extends SceneTree
## Measure the crowd's walk clip: cycle length, how far a foot travels front-to-back relative to
## the body, and where the bones actually sit. Pace = distance per cycle / cycle length, which is
## the speed the walker must be given if the feet are not to skate.
var root_node: Node3D
var frames := 0
var skel: Skeleton3D
var ap: AnimationPlayer
var clip := "NPC_civ01_rig_walk"
var samples: Array = []


func _initialize() -> void:
	var ps := load("res://assets/npc/civ01.glb") as PackedScene
	root_node = ps.instantiate() as Node3D
	root.add_child(root_node)
	skel = root_node.find_child("*Skeleton3D*", true, false) as Skeleton3D
	ap = root_node.find_child("*AnimationPlayer*", true, false) as AnimationPlayer


func _process(_d: float) -> bool:
	frames += 1
	if frames < 20:
		return false
	if ap == null or skel == null:
		print("CROWD no skeleton/player: ", skel, " ", ap)
		quit(0)
		return true

	var anim := ap.get_animation(clip)
	if anim == null:
		print("CROWD clip missing; have ", ap.get_animation_list())
		quit(0)
		return true
	# drop the object-level position track, as the game does
	for t in range(anim.get_track_count() - 1, -1, -1):
		var p := str(anim.track_get_path(t))
		if anim.track_get_type(t) == Animation.TYPE_POSITION_3D and not p.contains(":"):
			anim.remove_track(t)
	anim.loop_mode = Animation.LOOP_LINEAR
	ap.play(clip)
	ap.active = true

	var length: float = anim.length
	var steps := 48
	for i in steps:
		ap.seek(length * float(i) / float(steps), true)
		var rec := {}
		for bone in ["hips", "foot_L", "foot_R", "arm_L", "arm_R", "clav_L", "thigh_L"]:
			var idx := skel.find_bone(bone)
			if idx < 0:
				continue
			var o: Vector3 = skel.get_bone_global_pose(idx).origin
			rec[bone] = o
		samples.append(rec)

	print("CROWD clip=", clip, " length=%.3f s tracks=%d" % [length, anim.get_track_count()])
	for bone in ["hips", "foot_L", "foot_R", "arm_L", "clav_L", "thigh_L"]:
		var xs: Array = []
		var ys: Array = []
		var zs: Array = []
		for rec in samples:
			if not rec.has(bone):
				continue
			var o: Vector3 = rec[bone]
			xs.append(o.x)
			ys.append(o.y)
			zs.append(o.z)
		if xs.is_empty():
			print("CROWD ", bone, " MISSING")
			continue
		print("CROWD %-8s x %.3f..%.3f (d %.3f)  y %.3f..%.3f (d %.3f)  z %.3f..%.3f (d %.3f)" % [
			bone, xs.min(), xs.max(), xs.max() - xs.min(),
			ys.min(), ys.max(), ys.max() - ys.min(),
			zs.min(), zs.max(), zs.max() - zs.min()])
	# the stance foot's backward speed relative to the hips IS the ground speed the clip was
	# authored for: while a foot is planted it moves back at exactly the body's speed
	var zs: Array = []
	for rec in samples:
		if rec.has("foot_L"):
			zs.append(rec["foot_L"].z)
	var dt: float = length / float(samples.size())
	var back: Array = []
	for i in range(1, zs.size()):
		var v: float = (float(zs[i]) - float(zs[i - 1])) / dt
		if v < -0.05:
			back.append(-v)
	back.sort()
	if not back.is_empty():
		var med: float = float(back[back.size() / 2])
		print("CROWD stance_median=%.2f m/s peak=%.2f (foot travels %.3f m per %.3f s cycle)" % [
			med, float(back[back.size() - 1]), absf(float(zs.max()) - float(zs.min())), length])
		# mean over the planted frames: total backward travel / time planted. That is the speed
		# the clip was authored for, and the number the walker's ground speed must equal.
		var travel := 0.0
		var planted := 0
		for i in range(1, zs.size()):
			var dz: float = float(zs[i]) - float(zs[i - 1])
			if dz < -0.001:
				travel += -dz
				planted += 1
		print("CROWD stance_mean=%.2f m/s over %d/%d frames, travel %.3f m" % [
			travel / (float(planted) * dt) if planted > 0 else 0.0, planted, zs.size() - 1, travel])
	quit(0)
	return true
