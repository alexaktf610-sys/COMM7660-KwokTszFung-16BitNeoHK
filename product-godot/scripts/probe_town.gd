extends SceneTree
## Build the town crowd on its own and measure what the user complained about:
## how many bodies, whether each has a skeleton and a clip, where the feet sit, and whether the
## body's speed matches the rate its clip is being played at.
var town: Node3D
var frames := 0
var started := false
var t0 := 0
var start_pos: Array = []


func _initialize() -> void:
	var script := load("res://scripts/town_npcs.gd")
	town = Node3D.new()
	town.set_script(script)
	town.name = "TownNPCs"
	root.add_child(town)


func _process(_d: float) -> bool:
	frames += 1
	if frames == 30:
		var walkers := 0
		var merchants := 0
		var with_skel := 0
		var with_clip := 0
		for c in town.get_children():
			var nm := String(c.name)
			if nm.begins_with("Walker"):
				walkers += 1
			elif nm.begins_with("Merchant"):
				merchants += 1
			var skel := (c as Node).find_child("*Skeleton3D*", true, false) as Skeleton3D
			var ap := (c as Node).find_child("*AnimationPlayer*", true, false) as AnimationPlayer
			if skel != null:
				with_skel += 1
			if ap != null and ap.current_animation != "":
				with_clip += 1
		print("TOWN walkers=%d merchants=%d skeletons=%d playing=%d" % [
			walkers, merchants, with_skel, with_clip])

		# feet, thighs and scale, on the first walker
		for c in town.get_children():
			if not String(c.name).begins_with("Walker"):
				continue
			var skel := (c as Node).find_child("*Skeleton3D*", true, false) as Skeleton3D
			var art := (c as Node).get_child(0) as Node3D
			if skel == null:
				continue
			var fl := skel.find_bone("foot_L")
			var hp := skel.find_bone("hips")
			var fo: Vector3 = skel.get_bone_global_pose(fl).origin if fl >= 0 else Vector3.ZERO
			var ho: Vector3 = skel.get_bone_global_pose(hp).origin if hp >= 0 else Vector3.ZERO
			print("TOWN first %s art_scale=%s foot_y=%.3f hips_y=%.3f (foot under hips: %s)" % [
				c.name, str(art.scale), fo.y, ho.y, str(fo.y < ho.y and fo.y > -0.2)])
			var ap := (c as Node).find_child("*AnimationPlayer*", true, false) as AnimationPlayer
			print("TOWN clip=%s speed_scale=%.3f speed=%.2f" % [
				ap.current_animation if ap else "none", ap.speed_scale if ap else 0.0,
				float(c.get_meta("speed", 0.0))])
			break
		# baseline positions to measure travel over a second of game time
		started = true
		t0 = Time.get_ticks_msec()
		for c in town.get_children():
			start_pos.append((c as Node3D).global_position)
	elif started and Time.get_ticks_msec() - t0 > 1500:
		var i := 0
		var moved := 0.0
		for c in town.get_children():
			if String(c.name).begins_with("Walker") and i < start_pos.size():
				moved = maxf(moved, (c as Node3D).global_position.distance_to(start_pos[i]))
			i += 1
		print("TOWN travel over 1.5 s: worst walker %.2f m (%.2f m/s)" % [moved, moved / 1.5])
		quit(0)
		return true
	return false
