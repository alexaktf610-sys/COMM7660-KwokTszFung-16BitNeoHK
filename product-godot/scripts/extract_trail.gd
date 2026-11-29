extends SceneTree
## Read the hand-adjusted trail out of the scene so it survives a rebuild.

func _initialize() -> void:
	var rootn: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate()
	root.add_child(rootn)
	var off := Vector3.ZERO
	var pts: Array = []
	for n in rootn.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() > 3000:
			off = -mi.position          # terrain carries the world offset
		if mi.mesh is BoxMesh:
			var bm := mi.mesh as BoxMesh
			if absf(bm.size.x - 3.0) < 0.45 and bm.size.y < 0.2:
				pts.append(mi.position + off)
	print("TRAIL count ", pts.size())
	# chain them
	var start := 0
	for i in pts.size():
		if (pts[i] as Vector3).x < (pts[start] as Vector3).x:
			start = i
	var order: Array = [start]
	var used := {start: true}
	while order.size() < pts.size():
		var last: Vector3 = pts[order[-1]]
		var best := -1
		var bd := 1e9
		for i in pts.size():
			if used.has(i):
				continue
			var d: float = (pts[i] as Vector3).distance_to(last)
			if d < bd:
				bd = d
				best = i
		if best < 0:
			break
		order.append(best)
		used[best] = true
	var out := PackedStringArray()
	for i in order:
		var v: Vector3 = pts[i]
		out.append("\tVector3(%.2f, %.2f, %.2f)," % [v.x, v.y, v.z])
	var f := FileAccess.open("res://trail_pts.txt", FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
	print("TRAIL wrote ", order.size(), " points")
	quit(0)
