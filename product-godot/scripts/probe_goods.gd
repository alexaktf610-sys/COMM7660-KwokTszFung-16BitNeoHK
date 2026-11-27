extends SceneTree
## Measure every shelf item: does it sit inside its store, on a shelf, and within a sane size?

func _initialize() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.call("_build_garden")

	var meshes: Array = []
	_collect(main, meshes)
	print("total meshes ", meshes.size())
	var lox := 1e9; var hix := -1e9; var loz := 1e9; var hiz := -1e9; var n := 0
	for m in meshes:
		var mi0 := m as MeshInstance3D
		if mi0 == null or mi0.mesh == null:
			continue
		var a0: AABB = mi0.global_transform * mi0.get_aabb()
		if maxf(a0.size.x, maxf(a0.size.y, a0.size.z)) >= 0.9:
			continue
		var c0 := a0.position + a0.size * 0.5
		lox = minf(lox, c0.x); hix = maxf(hix, c0.x)
		loz = minf(loz, c0.z); hiz = maxf(hiz, c0.z)
		n += 1
	var shown := 0
	for m in meshes:
		var mi1 := m as MeshInstance3D
		if mi1 == null or mi1.mesh == null:
			continue
		var a1: AABB = mi1.global_transform * mi1.get_aabb()
		if maxf(a1.size.x, maxf(a1.size.y, a1.size.z)) >= 0.9:
			continue
		if shown < 6:
			print("  ITEM %s parent=%s at %.2f,%.2f,%.2f" % [mi1.name,
				String(mi1.get_parent().name), a1.position.x, a1.position.y, a1.position.z])
			shown += 1
	print("small item extent x %.1f..%.1f  z %.1f..%.1f  count %d" % [lox, hix, loz, hiz, n])

	for st in [["north", 54.6, 61.6, -66.0, -60.5], ["south", 46.8, 54.0, -49.4, -44.0]]:
		var label := String(st[0])
		var x0: float = st[1]
		var x1: float = st[2]
		var z0: float = st[3]
		var z1: float = st[4]
		var lo := minf(z0, z1)
		var hi := maxf(z0, z1)
		var inside := 0
		var outside := 0
		var floating := 0
		var oversize := 0
		var samples := PackedStringArray()
		for m in meshes:
			var mi := m as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			var a: AABB = mi.global_transform * mi.get_aabb()
			var c := a.position + a.size * 0.5
			var in_store: bool = c.x > x0 - 0.6 and c.x < x1 + 0.6 and c.z > lo - 0.6 and c.z < hi + 0.6
			# shelf goods are the small items; the shelving itself is metres across
			var small: bool = maxf(a.size.x, maxf(a.size.y, a.size.z)) < 0.9
			if not small:
				continue
			if in_store:
				inside += 1
				if a.position.y > 0.9 and a.position.y < 1.2 and a.size.y > 0.2:
					floating += 1
				if maxf(a.size.x, maxf(a.size.y, a.size.z)) > 0.5:
					oversize += 1
				if samples.size() < 4:
					samples.append("%.2f,%.2f,%.2f s=%.2f" % [c.x, c.y, c.z,
						maxf(a.size.x, maxf(a.size.y, a.size.z))])
			else:
				outside += 1
		print("%s: small items inside=%d outside=%d samples %s" % [label, inside, outside,
			" | ".join(samples)])
	quit(0)


func _collect(node: Node, out: Array) -> void:
	for n in node.get_children():
		if n is MeshInstance3D:
			out.append(n)
		_collect(n, out)
