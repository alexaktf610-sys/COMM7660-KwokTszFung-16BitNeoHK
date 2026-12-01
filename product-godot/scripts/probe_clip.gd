extends SceneTree
## What is actually inside the civilian walk clip: which node paths, which types, how many keys
## and how much the thigh actually moves.
func _initialize() -> void:
	var ps: PackedScene = load("res://assets/npc/civ01.glb")
	var art: Node3D = ps.instantiate() as Node3D
	root.add_child(art)
	var ap := art.find_child("*AnimationPlayer*", true, false) as AnimationPlayer
	if ap == null:
		print("PC no player"); quit(0); return
	print("PC clips: ", ap.get_animation_list())
	for nm in ap.get_animation_list():
		var a := ap.get_animation(nm)
		print("PC --- ", nm, " length ", a.length, " tracks ", a.get_track_count())
		for t in a.get_track_count():
			var path := str(a.track_get_path(t))
			var ty := a.track_get_type(t)
			if path.contains("thigh") or path.contains("shin") or path.contains("hips") or not path.contains(":"):
				var keys := a.track_get_key_count(t)
				print("PC   ", ty, " ", path, " keys ", keys)
		# swing range of thigh_L rotation, and of its position
		var ti := -1
		var pi := -1
		for t in a.get_track_count():
			var p2 := str(a.track_get_path(t))
			if p2.contains("thigh_L"):
				if a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
					ti = t
				elif a.track_get_type(t) == Animation.TYPE_POSITION_3D:
					pi = t
		if ti >= 0:
			var maxang := 0.0
			var base: Quaternion = a.rotation_track_interpolate(ti, 0.0)
			for k in range(1, a.track_get_key_count(ti)):
				var q: Quaternion = a.rotation_track_interpolate(ti, a.track_get_key_time(ti, k))
				maxang = maxf(maxang, absf(q.angle_to(base)))
			print("PC thigh_L rotation swing: ", snappedf(maxang, 0.001), " rad")
		else:
			print("PC thigh_L has NO rotation track")
		if pi >= 0:
			var maxd := 0.0
			var basep: Vector3 = a.position_track_interpolate(pi, 0.0)
			for k in range(1, a.track_get_key_count(pi)):
				var v: Vector3 = a.position_track_interpolate(pi, a.track_get_key_time(pi, k))
				maxd = maxf(maxd, basep.distance_to(v))
			print("PC thigh_L position travel: ", snappedf(maxd, 0.001), " units")
		quit(0)
		return
	quit(0)
