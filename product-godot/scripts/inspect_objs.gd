extends SceneTree

func _init() -> void:
	var dir := DirAccess.open("res://assets/buildings")
	if dir == null:
		print("NO DIR")
		quit()
		return
	dir.list_dir_begin()
	var f := dir.get_next()
	while f != "":
		if f.ends_with(".obj"):
			var m = load("res://assets/buildings/" + f)
			if m is Mesh:
				var a: AABB = (m as Mesh).get_aabb()
				print("OBJ %-28s size=%.2f,%.2f,%.2f  pos=%.2f,%.2f,%.2f  surf=%d" % [f, a.size.x, a.size.y, a.size.z, a.position.x, a.position.y, a.position.z, (m as Mesh).get_surface_count()])
			else:
				print("OBJ ", f, " NOT A MESH: ", m)
		f = dir.get_next()
	quit()
