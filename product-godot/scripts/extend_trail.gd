extends SceneTree
## Carry the trail on from its last tread to the edge of the hillside, following the ground
## height so it neither floats nor buries itself, with a collider on every new tread.

func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	# terrain: the biggest ArrayMesh, and its vertices in local space
	var terrain: MeshInstance3D = null
	var most := -1
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is ArrayMesh:
			var c: int = (mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
			if c > most:
				most = c
				terrain = mi
	if terrain == null:
		print("ET no terrain"); quit(1); return
	var verts: PackedVector3Array = (terrain.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var tpos := terrain.position
	var aabb := (terrain.mesh as ArrayMesh).get_aabb()
	print("ET terrain verts ", verts.size(), " aabb ", aabb)
	# the trail's last tread and its direction
	var treads: Array = []
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is BoxMesh:
			var bm := mi.mesh as BoxMesh
			if absf(bm.size.x - 3.0) < 0.45 and bm.size.y < 0.2:
				treads.append(mi)
	treads.sort_custom(func(a, b): return (a as Node3D).position.x < (b as Node3D).position.x)
	if treads.size() < 2:
		print("ET not enough treads"); quit(1); return
	var last: Node3D = treads[treads.size() - 1]
	var prev: Node3D = treads[treads.size() - 2]
	var dir := (last.position - prev.position)
	dir.y = 0.0
	dir = dir.normalized()
	var run: float = maxf(Vector2(last.position.x - prev.position.x, last.position.z - prev.position.z).length(), 1.2)
	print("ET last ", last.position, " dir ", dir, " run ", run)
	# march forward, sampling the terrain, until the ground runs out
	var pos := last.position
	var made := 0
	var wood: StandardMaterial3D = load("res://assets/materials/trail_treads.tres")
	for i in 40:
		pos += dir * run
		var h = _height(verts, tpos, Vector3(pos.x, 0.0, pos.z))
		if h == null:
			print("ET ground ran out after ", made, " treads at ", pos)
			break
		var y: float = float(h)
		if absf(y - pos.y) > 1.2:
			print("ET height jump ", y - pos.y, " at ", pos)
		pos.y = y
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.0, 0.06, run * 1.06)
		mi.mesh = bm
		if wood != null:
			mi.material_override = wood
		mi.position = pos
		mi.rotation.y = atan2(dir.x, dir.z)
		mi.name = "TrailTread"
		r.add_child(mi)
		mi.owner = r
		var sb := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(3.0, 0.3, run * 1.06)
		col.shape = sh
		sb.add_child(col)
		sb.position = pos + Vector3(0.0, -0.15, 0.0)
		sb.name = "TrailBody"
		r.add_child(sb)
		sb.owner = r
		made += 1
	print("ET treads added ", made, " ending ", pos)
	var packed := PackedScene.new()
	print("ET pack ", packed.pack(r))
	print("ET save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)


## Nearest-vertex height lookup; returns null when the point is off the terrain.
func _height(verts: PackedVector3Array, off: Vector3, p: Vector3):
	var best := 1e9
	var y := 0.0
	for v in verts:
		var d: float = (v.x - (p.x - off.x)) * (v.x - (p.x - off.x)) + (v.z - (p.z - off.z)) * (v.z - (p.z - off.z))
		if d < best:
			best = d
			y = v.y + off.y
	if best > 36.0:
		return null      # more than 6 m from any vertex: off the hill
	return y
