extends SceneTree
## Is the shopfront actually open? Cast rays from outside each store, through the front face,
## and report what (if anything) blocks the line of sight at eye and head height.

func _initialize() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.call("_build_garden")

	var space := root.world_3d.direct_space_state
	# (label, cx, front_z, facing) — facing points out of the shop
	var stores := [["north", 58.1, -60.5, 1.0], ["south", 50.4, -49.4, -1.0]]
	for st in stores:
		var label := String(st[0])
		var cx: float = st[1]
		var fz: float = st[2]
		var facing: float = st[3]
		for h in [1.0, 1.6, 2.2, 2.7]:
			var from := Vector3(cx, 0.9 + h, fz + facing * 3.0)
			var to := Vector3(cx, 0.9 + h, fz - facing * 3.0)
			var q := PhysicsRayQueryParameters3D.create(from, to)
			q.collide_with_areas = false
			var hit := space.intersect_ray(q)
			if hit.is_empty():
				print("%s y=%.1f CLEAR (no collider anywhere on the sightline)" % [label, 0.9 + h])
			else:
				var col = hit.get("collider")
				var nm := "?"
				if col != null:
					nm = String(col.name)
				print("%s y=%.1f blocked by %s at z=%.2f" % [label, 0.9 + h, nm,
					(hit.get("position") as Vector3).z])
	quit(0)
