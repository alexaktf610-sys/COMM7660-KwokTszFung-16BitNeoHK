extends SceneTree
## Render the game from several candidate viewpoints so a block that only shows from one angle
## can be seen, rather than inferred.

var m: Node
var frames := 0
var idx := 0
var spots := [
	["east_edge", Vector3(66.0, 1.2, -55.0)],
	["east_wall", Vector3(66.0, 1.2, -47.0)],
	["south_east", Vector3(62.0, 1.2, -62.0)],
	["playground", Vector3(58.0, 1.2, -55.5)],
	["alley_end", Vector3(70.0, 1.2, -52.0)],
]
var settle := 0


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

	if idx >= spots.size():
		quit(0)
		return true

	var pl = m.get("player")
	if settle == 0 and pl is Node3D:
		(pl as Node3D).global_position = spots[idx][1]
	settle += 1
	if settle == 26:
		var img: Image = root.get_texture().get_image()
		if img != null:
			var path := "/tmp/shots2/%s.png" % spots[idx][0]
			img.save_png(path)
			print("SHOT2 ", spots[idx][0], " at ", spots[idx][1])
		idx += 1
		settle = 0
	return false
