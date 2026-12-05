extends SceneTree
## Does the torch light exist, follow her head, and turn with her? Headless, no rendering.
var m: Node
var frames := 0
var said := false


func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)


func _process(_d: float) -> bool:
	frames += 1
	if frames == 90:
		m.set("_spawn_at", Vector3(0.0, 0.9, -6.0))
		return false
	if frames < 150:
		return false
	if said:
		quit(0)
		return true
	said = true

	var inv = m.get("inventory")
	inv.add_n("torch", 1)
	print("TORCH count=", inv.count_of("torch"), " on_before=", m.get("_torch") != null)
	m.call("_set_torch", true)
	var light: Node3D = m.get("_torch")
	var p: Node3D = m.get("player")
	print("TORCH lit=", light.visible if light else "no light",
		" at=", light.global_position if light else Vector3.ZERO,
		" head=", p.global_position + Vector3(0, 1.35, 0))
	print("TORCH state torchOn=", m.call("_state")["torchOn"] if m.has_method("_state") else m.call("_publish_state", true))

	# walk east: the beam should swing to point east (x+)
	p.velocity = Vector3(2.0, 0.0, 0.0)
	for i in 12:
		m.call("_tick_torch", 0.05)
	print("TORCH dir=", m.get("_torch_dir"), " (want ~ (1, 0, 0))")

	# and off again
	m.call("_set_torch", false)
	print("TORCH off=", light.visible, " dir keeps=", m.get("_torch_dir"))
	quit(0)
	return true
