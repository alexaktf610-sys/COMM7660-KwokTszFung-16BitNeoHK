extends SceneTree
## Render the crowd rig in isolation, on a plain background, because a 1.7 m figure in a dark
## 540p corridor is about 30 px and every "broken rig" call made from those frames was wrong.
## Front and side, at rest and mid-stride.
var frames := 0
var shots := 0
var cam: Camera3D
var subjects: Array = []
var plan: Array = []


func _initialize() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.86, 0.86, 0.88)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 1, 1)
	e.ambient_light_energy = 1.0
	env.environment = e
	root.add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 1.2
	root.add_child(sun)

	cam = Camera3D.new()
	root.add_child(cam)
	cam.position = Vector3(0, 0.95, 3.1)

	var civ := (load("res://assets/npc/civ01.glb") as PackedScene).instantiate() as Node3D
	civ.position = Vector3(-0.7, 0, 0)
	root.add_child(civ)
	var mer := (load("res://assets/npc/m01.glb") as PackedScene).instantiate() as Node3D
	mer.position = Vector3(0.7, 0, 0)
	root.add_child(mer)

	for pair in [[civ, "NPC_civ01_rig_walk"], [mer, "NPC_merchant_rig_idle"]]:
		var ap := (pair[0] as Node).find_child("*AnimationPlayer*", true, false) as AnimationPlayer
		var skel := (pair[0] as Node).find_child("*Skeleton3D*", true, false) as Skeleton3D
		if ap != null:
			ap.play(String(pair[1]))
		subjects.append({"node": pair[0], "ap": ap, "skel": skel, "clip": String(pair[1])})

	# front, then side, then mid-stride from the side
	plan = [
		{"pos": Vector3(0, 0.95, 3.1), "t": 0.0},
		{"pos": Vector3(3.1, 0.95, 0.0), "t": 0.0},
		{"pos": Vector3(3.1, 0.95, 0.0), "t": 0.25},
	]


func _process(_d: float) -> bool:
	frames += 1
	if frames < 40:
		return false
	if shots >= plan.size():
		quit(0)
		return true
	if frames % 20 != 0:
		return false
	var step: Dictionary = plan[shots]
	cam.position = step["pos"]
	cam.look_at(Vector3(0, 0.9, 0))
	for s in subjects:
		if s["ap"] != null:
			s["ap"].seek(float(step["t"]), true)
	var img := root.get_viewport().get_texture().get_image()
	var path := "/tmp/rig_%d.png" % shots
	img.save_png(path)
	print("RIG saved ", path, " ", img.get_width(), "x", img.get_height())
	shots += 1
	return false
