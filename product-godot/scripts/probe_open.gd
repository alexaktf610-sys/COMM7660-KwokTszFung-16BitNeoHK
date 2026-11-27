extends SceneTree
## What is actually built east of the door: ground slab, play facility parts, store shells.

func _initialize() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.call("_build_garden")
	main.call("_build_open_area")
	print("called _build_open_area")

	var meshes: Array = []
	_collect(main, meshes)
	var area: Array = []
	for m in meshes:
		var mi := m as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		var c := a.position + a.size * 0.5
		if c.x > 36.0:
			area.append([mi.name, a, c])
	print("open-area meshes: ", area.size())

	# flat slabs near ground level: the thing that should be the floor
	var flats := 0
	for e in area:
		var a: AABB = e[1]
		if a.size.x > 6.0 and a.size.z > 6.0 and a.size.y < 1.2 and a.position.y < 1.5:
			flats += 1
			print("  FLOOR %s %.1f x %.1f at y=%.2f centre %.1f,%.1f" % [e[0],
				a.size.x, a.size.z, a.position.y, e[2].x, e[2].z])
	print("floor-like slabs: ", flats)

	# biggest objects in the area, by footprint
	var order: Array = []
	for i in area.size():
		var a0: AABB = area[i][1]
		order.append([a0.size.x * a0.size.z, i])
	order.sort()
	var shown := 0
	for j in range(order.size() - 1, -1, -1):
		if shown >= 10:
			break
		var e: Array = area[order[j][1]]
		var a: AABB = e[1]
		print("  BIG %s  %.1f x %.1f x %.1f  at %.1f,%.1f,%.1f" % [e[0],
			a.size.x, a.size.y, a.size.z, a.position.x, a.position.y, a.position.z])
		shown += 1

	# store shells: anything tall and wide near the two footprints
	for st in [["north", 54.6, 61.6, -66.0, -60.5], ["south", 46.8, 54.0, -49.4, -44.0]]:
		var n := 0
		var walls := 0
		for e in area:
			var a: AABB = e[1]
			var c: AABB = AABB(a.position, a.size)
			var cc := c.position + c.size * 0.5
			if cc.x < st[1] - 1 or cc.x > st[2] + 1:
				continue
			if cc.z < minf(st[3], st[4]) - 1 or cc.z > maxf(st[3], st[4]) + 1:
				continue
			n += 1
			if a.size.y > 2.4:
				walls += 1
		print("%s: %d meshes, %d tall (wall-like)" % [st[0], n, walls])
	quit(0)


func _collect(node: Node, out: Array) -> void:
	for n in node.get_children():
		if n is MeshInstance3D:
			out.append(n)
		_collect(n, out)
