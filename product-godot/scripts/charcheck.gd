extends Node3D

## Renders both character exports on a light background, at rest and mid-stride. This scene is the
## reason the character bugs were eventually found: judging her in the game meant judging a
## 30-pixel figure in a dark alley, often behind a waist-high wall.
const SHOTS := [
	["res://assets/character.glb", "/Users/alexkwok/.hermes/cache/scratch/cc_nocoat.png"],
	["res://assets/character_coat.glb", "/Users/alexkwok/.hermes/cache/scratch/cc_coat.png"],
]

var skel: Skeleton3D
var bones := {}

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.86, 0.88, 0.9)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.92, 0.94, 0.97)
	e.ambient_light_energy = 1.0
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 40, 0)
	sun.light_energy = 1.0
	add_child(sun)

	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0.4, 1.05, 3.0)
	cam.look_at(Vector3(0, 0.9, 0))

	for pair in SHOTS:
		skel = null
		bones.clear()
		var path: String = pair[0]
		if not ResourceLoader.exists(path):
			print("MISSING ", path)
			continue
		var m = load(path).instantiate()
		add_child(m)
		skel = _find_skel(m)
		if skel == null:
			print("NO_SKELETON ", path)
			continue
		for i in skel.get_bone_count():
			bones[skel.get_bone_name(i)] = i
		print("LOADED %s bones=%d height=%.3f" % [path.split("/")[-1], bones.size(), _h(m)])
		await get_tree().create_timer(0.6).timeout
		var ap := _find_anim(m)
		if ap != null:
			for n in ap.get_animation_list():
				ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR if n in ["Walk", "Run"] else Animation.LOOP_NONE
			for clip in ["Idle", "Walk", "Run", "Jump", "Sleep"]:
				if not ap.has_animation(clip):
					print("MISSING_CLIP ", clip)
					continue
				ap.paused = false      # play() cannot resume a paused player
				ap.play(clip)
				ap.seek(0.5 if clip in ["Walk", "Run"] else 0.35, true)
				# freeze it: these clips are short, and a player that has run to the end resets the
				# skeleton, so every screenshot came back identical
				ap.paused = true
				await get_tree().create_timer(0.45).timeout
				var out: String = "/Users/alexkwok/.hermes/cache/scratch/cc_%s_%s.png" % [path.split("/")[-1].replace(".glb", ""), clip.to_lower()]
				get_viewport().get_texture().get_image().save_png(out)
				print("SHOT ", out.split("/")[-1])
		print("SHOT ", pair[1].split("/")[-1])
		cam.position = Vector3(3.0, 1.05, 0.0)
		cam.look_at(Vector3(0, 0.9, 0))
		await get_tree().create_timer(0.4).timeout
		get_viewport().get_texture().get_image().save_png(String(pair[1]).replace(".png", "_side.png"))
		print("SHOT_SIDE ", String(pair[1]).split("/")[-1].replace(".png", "_side.png"))
		cam.position = Vector3(0.4, 1.05, 3.0)
		cam.look_at(Vector3(0, 0.9, 0))
		m.queue_free()
		await get_tree().create_timer(0.3).timeout

	print("DONE")
	get_tree().quit()

func pose_dir(name: String, target: Vector3) -> void:
	if not bones.has(name):
		print("MISSING_BONE ", name)
		return
	var idx: int = bones[name]
	var rest_dir: Vector3 = (skel.get_bone_global_rest(idx).basis * Vector3.UP).normalized()
	var t := target.normalized()
	if rest_dir.dot(t) > 0.9999:
		return
	var axis: Vector3 = rest_dir.cross(t)
	if axis.length() < 0.0001:
		return
	var q := Quaternion(axis.normalized(), rest_dir.angle_to(t))
	var rl: Basis = skel.get_bone_rest(idx).basis
	var local := rl.inverse() * Basis(q) * rl
	var cur: Quaternion = skel.get_bone_pose_rotation(idx)
	skel.set_bone_pose_rotation(idx, (local.get_rotation_quaternion() * cur).normalized())

func pose(name: String, axis: Vector3, deg: float) -> void:
	if not bones.has(name):
		print("MISSING_BONE ", name)
		return
	var idx: int = bones[name]
	var rest: Basis = skel.get_bone_rest(idx).basis
	var local := rest.inverse() * Basis(Quaternion(axis, deg_to_rad(deg))) * rest
	var cur: Quaternion = skel.get_bone_pose_rotation(idx)
	skel.set_bone_pose_rotation(idx, (local.get_rotation_quaternion() * cur).normalized())

func _h(n: Node) -> float:
	var out := AABB()
	var first := true
	for mi in _meshes(n):
		var b: AABB = mi.global_transform * mi.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out.size.y

func _meshes(n: Node) -> Array[MeshInstance3D]:
	var a: Array[MeshInstance3D] = []
	if n is MeshInstance3D:
		a.append(n)
	for c in n.get_children():
		a.append_array(_meshes(c))
	return a

func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var a := _find_anim(c)
		if a != null:
			return a
	return null

func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _find_skel(c)
		if s != null:
			return s
	return null
