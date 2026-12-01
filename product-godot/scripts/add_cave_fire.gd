extends SceneTree
## Put the campfire node inside the cave and wire it up.

func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var old := r.get_node_or_null("CaveFire")
	if old != null:
		r.remove_child(old)
	var fire := Node3D.new()
	fire.name = "CaveFire"
	fire.set_script(load("res://scripts/cave_fire.gd"))
	# inside the cave, a little behind the mouth (cave is at 72.8, 8.73, -17.3, mouth faces +z)
	fire.position = Vector3(72.8, 8.73, -16.6)
	r.add_child(fire)
	fire.owner = r
	var packed := PackedScene.new()
	print("AF pack ", packed.pack(r))
	print("AF save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	var again: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	var f2 := again.get_node_or_null("CaveFire")
	print("AF VERIFY fire ", f2 != null, " script ", f2.get_script() != null if f2 != null else false,
		" at ", f2.position if f2 != null else Vector3.ZERO)
	again.free()
	quit(0)
