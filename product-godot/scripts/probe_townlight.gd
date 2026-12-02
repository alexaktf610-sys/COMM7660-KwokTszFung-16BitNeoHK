extends SceneTree
## Does the key rise in the town and stay down in the alley?
var m: Node
var frames := 0
var stage := 0
func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
func _process(_d: float) -> bool:
	frames += 1
	if frames == 80:
		m.call("_ensure_garden")
		return false
	if frames < 140:
		return false
	var pl = m.get("player")
	var sun = m.get("_sun")
	if pl is Node3D and stage == 0:
		(pl as Node3D).global_position = Vector3(-3.0, 2.0, -18.0)   # in the alley
		stage = 1
		return false
	if stage == 1 and frames == 230:
		print("PTL alley: sun ", snappedf((sun as DirectionalLight3D).light_energy, 0.01))
		(pl as Node3D).global_position = Vector3(54.0, 1.2, -52.0)   # in the town
		stage = 2
		return false
	if stage == 2 and frames == 340:
		print("PTL town:  sun ", snappedf((sun as DirectionalLight3D).light_energy, 0.01))
		var we = m.get("_world_env")
		if we != null and (we as WorldEnvironment).environment != null:
			print("PTL town:  ambient ", snappedf((we as WorldEnvironment).environment.ambient_light_energy, 0.01))
		quit(0)
		return true
	return false
