extends SceneTree
## Capture what the game actually renders, from the player's own view, so a visible block can be
## looked at instead of inferred from scene files.
##
## Runs windowed (not --headless: there is no rendering in headless), waits for the world to
## build, puts the character where the screenshots were taken, then saves PNGs of the viewport.

var m: Node
var frames := 0
var shots := 0


func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)


func _process(_d: float) -> bool:
	frames += 1
	if frames == 80:
		m.call("_ensure_garden")
		return false
	if frames < 150:
		return false

	# the crossing, looking east down the street where the slab used to stand
	var pl = m.get("player")
	if pl is Node3D:
		(pl as Node3D).global_position = Vector3(54.0, 1.0, -52.0)

	if frames == 170 or frames == 210 or frames == 250:
		var img: Image = root.get_texture().get_image()
		if img != null:
			var path := "/tmp/shots/frame_%d.png" % shots
			img.save_png(path)
			print("SHOT saved ", path, " ", img.get_width(), "x", img.get_height())
			shots += 1
	if frames >= 260:
		quit(0)
		return true
	return false
