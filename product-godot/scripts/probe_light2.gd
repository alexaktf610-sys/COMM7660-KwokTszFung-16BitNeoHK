extends SceneTree
## Every light and the environment, with energies and colours, to explain why the town reads dark.
var m: Node
var frames := 0
func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 90:
		return false
	m.call("_ensure_garden")
	if frames < 200:
		return false
	for n in m.find_children("*", "DirectionalLight3D", true, false):
		var l := n as DirectionalLight3D
		print("PL2 sun  ", l.name, " energy ", l.light_energy, " colour ", l.light_color,
			" shadow ", l.shadow_enabled, " rot ", l.rotation_degrees)
	for n in m.find_children("*", "WorldEnvironment", true, false):
		var e := (n as WorldEnvironment).environment
		if e == null:
			continue
		print("PL2 env  ambient_src ", e.ambient_light_source, " ambient ", e.ambient_light_color,
			" energy ", e.ambient_light_energy, " bg ", e.background_mode,
			" sky_energy ", (e.sky.sky_material as ProceduralSkyMaterial).sky_energy_multiplier if e.sky != null and e.sky.sky_material is ProceduralSkyMaterial else -1.0)
		print("PL2 env  tonemap ", e.tonemap_mode, " exposure ", e.tonemap_exposure, " white ", e.tonemap_white)
	var omni := 0
	var energy := 0.0
	for n in m.find_children("*", "OmniLight3D", true, false):
		omni += 1
		energy += (n as OmniLight3D).light_energy
	print("PL2 omni lights ", omni, " combined energy ", snappedf(energy, 0.1))
	quit(0)
	return true
