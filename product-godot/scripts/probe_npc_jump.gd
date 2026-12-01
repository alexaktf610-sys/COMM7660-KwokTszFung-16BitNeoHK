extends SceneTree
## Watch the walkers for a couple of seconds and report the largest single-frame movement
## and rotation. A jump is either a position snap or a yaw flip; this says which.

var r: Node3D
var frames := 0
var last := {}
var max_move := {}
var max_turn := {}


func _initialize() -> void:
	r = (load("res://scenes/open_area.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)


func _process(_d: float) -> bool:
	frames += 1
	if frames < 6:
		return false
	var holders: Array = r.find_children("Walker*", "CharacterBody3D", true, false)
	if holders.is_empty():
		return false
	for h in holders:
		var b := h as CharacterBody3D
		var key: String = b.name
		if last.has(key):
			var prev: Vector3 = last[key]
			var mv: float = prev.distance_to(b.global_position)
			max_move[key] = maxf(max_move.get(key, 0.0), mv)
		last[key] = b.global_position
		var prev_yaw: float = last.get(key + "_yaw", b.rotation.y)
		var turn: float = absf(angle_difference(prev_yaw, b.rotation.y))
		max_turn[key] = maxf(max_turn.get(key, 0.0), turn)
		last[key + "_yaw"] = b.rotation.y
	if frames < 180:
		return false
	var worst := 0.0
	var worst_key := ""
	var worst_turn := 0.0
	for k in max_move:
		if max_move[k] > worst:
			worst = max_move[k]
			worst_key = k
	for k in max_turn:
		if max_turn[k] > worst_turn:
			worst_turn = max_turn[k]
	print("PJ walkers ", holders.size(), " frames ", frames)
	print("PJ worst single-frame move ", worst, " m on ", worst_key)
	print("PJ worst single-frame turn ", worst_turn, " rad")
	for k in max_move:
		print("PJ ", k, " move ", max_move[k], " turn ", max_turn.get(k, 0.0))
	quit(0)
	return true
