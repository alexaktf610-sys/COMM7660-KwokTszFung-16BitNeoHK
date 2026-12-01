extends SceneTree
## Is the drift the body travelling, or the model sliding inside its body? Compare the body's
## own speed with the model's offset from its parent.
var r: Node3D
var frames := 0
var last := {}
var moved := {}
var off_first := {}
var off_last := {}
func _initialize() -> void:
	r = (load("res://scenes/open_area.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 10:
		return false
	for w in r.find_children("Walker*", "CharacterBody3D", true, false):
		var b := w as CharacterBody3D
		var k: String = b.name
		var art := b.get_child(0) as Node3D
		if art != null:
			if not off_first.has(k):
				off_first[k] = art.position
			off_last[k] = art.position
		if last.has(k):
			moved[k] = float(moved.get(k, 0.0)) + (b.global_position - last[k]).length()
		last[k] = b.global_position
	if frames < 300:
		return false
	var worst_move := 0.0
	var worst_off := 0.0
	var worst_name := ""
	for k in moved:
		if moved[k] > worst_move:
			worst_move = moved[k]
			worst_name = k
	for k in off_first:
		var d: float = (off_last[k] - off_first[k]).length()
		worst_off = maxf(worst_off, d)
	print("PS over ", frames, " frames: max body travel ", worst_move, " m on ", worst_name)
	print("PS max model offset drift inside its body: ", worst_off, " m")
	var spd := 0.0
	for w in r.find_children("Walker*", "CharacterBody3D", true, false):
		var b := w as CharacterBody3D
		if b.name == worst_name:
			spd = Vector2(b.velocity.x, b.velocity.z).length()
	print("PS that walker's current ground speed: ", spd, " m/s")
	quit(0)
	return true
