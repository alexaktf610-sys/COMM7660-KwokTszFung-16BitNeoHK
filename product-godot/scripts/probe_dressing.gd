extends SceneTree
## Count what actually stands inside each store, so the dressing can be verified without a
## screenshot: shelves, stock blocks, crates, the clothes rack, rust sheets and bricks.

func _initialize() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.call("_build_garden")

	var meshes: Array = []
	_collect(main, meshes)
	print("total meshes: ", meshes.size())
	for st in [["north", 54.6, 61.6, -66.0, -60.5], ["south", 46.8, 54.0, -49.4, -44.0]]:
		var label := String(st[0])
		var x0: float = st[1]
		var x1: float = st[2]
		var z0: float = st[3]      # far
		var z1: float = st[4]      # front
		var lo := minf(z0, z1)
		var hi := maxf(z0, z1)
		var inside := 0
		var tallest := 0.0
		for m in meshes:
			var mi := m as MeshInstance3D
			if mi.mesh == null:
				continue
			var a: AABB = mi.global_transform * mi.get_aabb()
			var c := a.position + a.size * 0.5
			if c.x < x0 - 0.3 or c.x > x1 + 0.3 or c.z < lo - 0.3 or c.z > hi + 0.3:
				continue
			inside += 1
			if inside <= 3:
				print("  sample %.1f,%.1f,%.1f" % [c.x, c.y, c.z])
			tallest = maxf(tallest, a.position.y + a.size.y)
		print("%s: %d meshes inside, tallest top y=%.2f" % [label, inside, tallest])
	quit(0)


func _collect(node: Node, out: Array) -> void:
	for n in node.get_children():
		if n is MeshInstance3D:
			out.append(n)
		_collect(n, out)
