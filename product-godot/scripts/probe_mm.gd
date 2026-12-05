extends SceneTree
## Does the minimap switch plan per space, and does the raster come out non-empty?
var m: Node
var frames := 0


func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)


func _process(_d: float) -> bool:
	frames += 1
	if frames < 120:
		return false
	var p: Node3D = m.get("player")
	var space = (m as Node3D).get_world_3d().direct_space_state
	for spot in [
		["roof", Vector3(0.0, 10.45, -20.0)],
		["stair", Vector3(3.0, 7.4, -5.0)],
		["first", Vector3(0.0, 6.55, -20.0)],
		["passage", Vector3(54.0, 0.9, -55.5)],
		["woodland", Vector3(150.0, 0.9, -55.0)],
	]:
		p.global_position = spot[1]
		# stand her on whatever is under the point, so the woodland test is not measuring air
		if spot[0] == "woodland":
			var drop := PhysicsRayQueryParameters3D.create(
				Vector3(spot[1].x, 40.0, spot[1].z), Vector3(spot[1].x, -30.0, spot[1].z))
			var dh: Dictionary = space.intersect_ray(drop)
			print("MM wood ground=", dh.get("position", "none"))
			if not dh.is_empty():
				p.global_position = Vector3(spot[1].x, float(dh["position"].y) + 0.9, spot[1].z)
		m.set("_mm_area_now", "")
		for _k in 6:
			m.call("_tick_minimap")
		var area = m.get("_mm_area_now")
		var tex: TextureRect = m.get("_mm_tex")
		var lit := 0
		if tex != null and tex.visible and tex.texture != null:
			var img: Image = tex.texture.get_image()
			for y in img.get_height():
				for x in img.get_width():
					if img.get_pixel(x, y).g > 0.2:
						lit += 1
			print("MM want=%s got=%s raster=%dx%d floor_px=%d" % [
				spot[0], area, img.get_width(), img.get_height(), lit])
		else:
			print("MM want=%s got=%s raster=off (drawn plan)" % [spot[0], area])
	quit(0)
	return true
