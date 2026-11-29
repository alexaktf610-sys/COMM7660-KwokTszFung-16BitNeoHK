extends SceneTree
## Rebuild the scene's terrain so it follows the trail wherever the artist moved it, without
## touching the treads, the meshes' transforms or anything else.

var _root: Node3D
var _terrain: MeshInstance3D
var _body: StaticBody3D
var _poly: Array = []

const CELL := 2.0
const FLAT := 3.2
const BLEND := 12.0


func _initialize() -> void:
	var ps: PackedScene = load("res://scenes/woodland.tscn")
	_root = ps.instantiate() as Node3D
	root.add_child(_root)
	for c in _root.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is ArrayMesh:
			_terrain = c as MeshInstance3D
		if c is StaticBody3D:
			var sb := c as StaticBody3D
			for k in sb.get_children():
				if k is CollisionShape3D and (k as CollisionShape3D).shape is ConcavePolygonShape3D:
					_body = sb
	if _terrain == null:
		print("FIT no terrain")
		quit(1)
		return
	# gather treads and chain them into a polyline
	var pts: Array = []
	for c in _root.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			if mi.mesh is BoxMesh:
				var bm := mi.mesh as BoxMesh
				if absf(bm.size.x - 3.0) < 0.45 and bm.size.y < 0.2:
					pts.append(mi.position)
	print("FIT treads: ", pts.size())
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
	for i in order:
		_poly.append(pts[i] - _root.position - _terrain.position)
	print("FIT chain %d -> %d, x %.1f..%.1f y %.1f..%.1f" % [order[0], order[-1],
		_poly[0].x, _poly[-1].x, _poly[0].y, _poly[-1].y])
	_rebuild()
	quit(0)


func _nearest(x: float, z: float) -> Array:
	var best := 1e9
	var by := 0.0
	for i in _poly.size() - 1:
		var p0: Vector3 = _poly[i]
		var p1: Vector3 = _poly[i + 1]
		var ax: float = p1.x - p0.x
		var az: float = p1.z - p0.z
		var l2: float = ax * ax + az * az
		var t: float = 0.0
		if l2 > 0.0001:
			t = clampf(((x - p0.x) * ax + (z - p0.z) * az) / l2, 0.0, 1.0)
		var cx: float = p0.x + ax * t
		var cz: float = p0.z + az * t
		var d: float = Vector2(x - cx, z - cz).length()
		if d < best:
			best = d
			by = lerpf(p0.y, p1.y, t)
	return [by, best]


## Plane through the trail, in case a point is far from it.
func _plane(x: float, z: float) -> float:
	var a: Vector3 = _poly[0]
	var b: Vector3 = _poly[_poly.size() / 2]
	var c: Vector3 = _poly[-1]
	var u: Vector3 = b - a
	var v: Vector3 = c - a
	var nrm: Vector3 = u.cross(v).normalized()
	if absf(nrm.y) < 0.001:
		return a.y
	return a.y - (nrm.x * (x - a.x) + nrm.z * (z - a.z)) / nrm.y


func _noise(x: float, z: float) -> float:
	return sin(x * 0.27 + z * 0.11) * 0.18 + sin(x * 0.09 - z * 0.21) * 0.28


func _height(x: float, z: float) -> float:
	var n: Array = _nearest(x, z)
	var ty: float = float(n[0])
	var d: float = float(n[1])
	var blend: float = clampf((d - FLAT) / (BLEND - FLAT), 0.0, 1.0)
	blend = blend * blend * (3.0 - 2.0 * blend)
	return lerpf(ty - 0.06, _plane(x, z) + _noise(x, z), blend)


func _rebuild() -> void:
	var old: ArrayMesh = _terrain.mesh
	var arr: Array = old.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nv := PackedVector3Array()
	nv.resize(verts.size())
	for i in verts.size():
		var v: Vector3 = verts[i]
		# only the top surface (above the skirt base) follows the trail
		if v.y > -7.0:
			nv[i] = Vector3(v.x, _height(v.x, v.z) + _terrain.position.y, v.z)
		else:
			nv[i] = v
	var new_arr: Array = arr.duplicate()
	new_arr[Mesh.ARRAY_VERTEX] = nv
	var nm := ArrayMesh.new()
	nm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, new_arr)
	nm.surface_set_material(0, old.surface_get_material(0))
	_terrain.mesh = nm
	if _body != null:
		for k in _body.get_children():
			if k is CollisionShape3D:
				var shape := ConcavePolygonShape3D.new()
				shape.set_faces(nm.get_faces())
				shape.backface_collision = true
				(k as CollisionShape3D).shape = shape
	var packed := PackedScene.new()
	print("FIT pack err", packed.pack(_root))
	print("FIT save err", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
