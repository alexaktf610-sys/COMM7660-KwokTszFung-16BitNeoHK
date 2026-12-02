extends SceneTree
## Bird's-eye renders of the live town, so any stray slab in the street is visible in one frame
## instead of depending on which way the character happens to face.

var m: Node
var frames := 0
var cam: Camera3D
var shot := 0
var views := [
	["top_town", Vector3(54.0, 46.0, -46.0), Vector3(54.0, 0.0, -56.0)],
	["top_east", Vector3(72.0, 34.0, -40.0), Vector3(64.0, 0.0, -54.0)],
	["street_level", Vector3(56.0, 3.0, -44.0), Vector3(66.0, 2.0, -50.0)],
]


func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)


func _process(_d: float) -> bool:
	frames += 1
	if frames == 80:
		m.call("_ensure_garden")
		return false
	if frames < 160:
		return false

	if cam == null:
		cam = Camera3D.new()
		cam.fov = 70.0
		m.add_child(cam)
		cam.current = true

	if shot >= views.size():
		quit(0)
		return true

	var v = views[shot]
	cam.global_position = v[1]
	cam.look_at(v[2], Vector3.UP)
	if frames % 20 == 0:
		var img: Image = root.get_texture().get_image()
		if img != null:
			img.save_png("/tmp/shots3/%s.png" % v[0])
			print("SHOT3 ", v[0])
		shot += 1
	return false
