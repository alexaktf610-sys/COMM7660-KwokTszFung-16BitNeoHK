extends SceneTree
var m: Node
var frames := 0
func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 150:
		return false
	for n in m.find_children("*", "DirectionalLight3D", true, false):
		var l := n as DirectionalLight3D
		print("PL sun ", l.name, " energy ", l.light_energy, " shadow ", l.shadow_enabled,
			" visible ", l.visible, " rot ", l.rotation_degrees)
	var envs := 0
	for n in m.find_children("*", "WorldEnvironment", true, false):
		envs += 1
		var we := n as WorldEnvironment
		if we.environment == null:
			print("PL WorldEnvironment with NO environment")
			continue
		var e := we.environment
		print("PL env ambient ", e.ambient_light_source, " colour ", e.ambient_light_color,
			" energy ", e.ambient_light_energy, " sky ", e.sky != null,
			" bgm ", e.background_mode, " tonemap ", e.tonemap_mode)
	print("PL environments ", envs)
	var lights := 0
	for n in m.find_children("*", "OmniLight3D", true, false):
		lights += 1
	print("PL omni lights ", lights)
	quit(0)
	return true
