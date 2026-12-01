extends SceneTree
var r: Node3D
var frames := 0
func _initialize() -> void:
	r = (load("res://scenes/open_area.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 60:
		return false
	var playing := 0
	var names := {}
	for w in r.find_children("Walker*", "CharacterBody3D", true, false):
		var b := w as CharacterBody3D
		if not b.has_meta("anim"):
			continue
		var ap := b.get_node_or_null(NodePath(str(b.get_meta("anim")))) as AnimationPlayer
		if ap == null:
			continue
		if ap.is_playing():
			playing += 1
		names[ap.current_animation] = int(names.get(ap.current_animation, 0)) + 1
	print("PW3 walkers playing: ", playing, " clips: ", names)
	quit(0)
	return true
