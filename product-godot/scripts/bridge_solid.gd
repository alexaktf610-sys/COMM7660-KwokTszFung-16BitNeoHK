extends SceneTree
## Replace the per-plank colliders with a continuous walkable deck, plus a landing at the far
## end so there is no gap between the last plank and the hillside.

const SEGMENTS := 30
const DECK_W := 2.6


func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var b := r.get_node_or_null("SwingingBridge") as Node3D
	if b == null:
		print("BS bridge missing"); quit(1); return
	# clear previous colliders on the bridge
	var killed := 0
	for n in b.get_children():
		if n is StaticBody3D:
			b.remove_child(n)
			n.queue_free()
			killed += 1
	print("BS removed ", killed)
	# measure the deck from the planks themselves
	var zmin := 1e9
	var zmax := -1e9
	var ys: Array = []
	for n in b.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is BoxMesh:
			var bm := mi.mesh as BoxMesh
			if bm.size.x > 2.0 and bm.size.y < 0.2:
				zmin = minf(zmin, mi.position.z)
				zmax = maxf(zmax, mi.position.z)
				ys.append([mi.position.z, mi.position.y])
	print("BS deck z ", zmin, " .. ", zmax, " planks ", ys.size())
	if ys.size() < 3:
		print("BS deck not found"); quit(1); return
	ys.sort_custom(func(a, bb): return a[0] < bb[0])
	# one collider every ~1.5 m, sized to overlap its neighbour: no seams to fall through
	var span := zmax - zmin + 1.0
	var seg := span / float(SEGMENTS)
	for i in SEGMENTS:
		var t := (float(i) + 0.5) / float(SEGMENTS)
		var z := zmin - 0.5 + t * span
		var y := _y_at(ys, z)
		var sb := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(DECK_W, 0.22, seg * 1.25)
		col.shape = sh
		sb.add_child(col)
		sb.position = Vector3(0.0, y - 0.06, z)
		sb.name = "Deck"
		b.add_child(sb)
		sb.owner = r
	# landing platform past the last plank, reaching toward the hillside
	var last_y: float = _y_at(ys, zmax)
	var land := StaticBody3D.new()
	var lcol := CollisionShape3D.new()
	var lsh := BoxShape3D.new()
	lsh.size = Vector3(7.0, 0.3, 8.0)
	lcol.shape = lsh
	land.add_child(lcol)
	land.position = Vector3(0.0, last_y - 0.1, zmax + 4.0)
	land.name = "Landing"
	b.add_child(land)
	land.owner = r
	print("BS deck segments ", SEGMENTS, " landing at z ", zmax + 4.0)
	var packed := PackedScene.new()
	print("BS pack ", packed.pack(r))
	print("BS save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)


func _y_at(ys: Array, z: float) -> float:
	var best := 0.0
	var bd := 1e9
	for e in ys:
		var d: float = absf(float(e[0]) - z)
		if d < bd:
			bd = d
			best = float(e[1])
	return best
