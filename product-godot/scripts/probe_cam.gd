extends SceneTree
## Teleport the player to the woodland and report where the camera ends up. If the alley lane
## clamp is still applied, the camera x stays near 0 while the player is at 78.

var main: Node = null
var f := 0

func _initialize() -> void:
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.call("_ensure_garden")
		return false
	if f == 40:
		var p: Node3D = main.get("player")
		p.set("position", Vector3(78.0, 0.2, -56.0))
		main.set("_spawn_at", Vector3(78.0, 0.2, -56.0))
		return false
	if f < 120:
		return false
	var p2: Node3D = main.get("player")
	var cam: Camera3D = main.get("camera")
	print("PROBE player x %.1f z %.1f  camera x %.1f z %.1f" % [
		p2.position.x, p2.position.z, cam.position.x, cam.position.z])
	var gap: float = Vector2(cam.position.x - p2.position.x, cam.position.z - p2.position.z).length()
	print("PROBE camera distance %.1f m" % gap)
	return true
