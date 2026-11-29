extends SceneTree
## Rebuild the terrain to follow the artist's trail, then scatter trees and rocks on it.
## The trail's own nodes are never touched: only the terrain mesh and newly added props.

const T_TALL := ["Tree_Pine_B", "Tree_Medium_A"]
const T_SMALL := ["Bush_Plain_A", "Plant_Leafy_A", "Sapling_A"]
const ROCKS := ["Rock_Boulder_A", "Rock_Medium_A", "Rock_Flat_A"]
const TREES := 300
const STONES := 120

var _root: Node3D
var _terrain: MeshInstance3D
var _body: StaticBody3D
var _poly: Array = []
var _verts: PackedVector3Array


func _initialize() -> void:
	var ps: PackedScene = load("res://scenes/woodland.tscn")
	_root = ps.instantiate() as Node3D
	root.add_child(_root)
	for c in _root.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is ArrayMesh:
			_terrain = c as MeshInstance3D
		if c is StaticBody3D:
			for k in c.get_children():
				if k is CollisionShape3D and (k as CollisionShape3D).shape is ConcavePolygonShape3D:
					_body = c as StaticBody3D
	if _terrain == null:
		print("FIX no terrain")
		quit(1)
		return
	# the terrain's vertices are in WORLD space; its node carries the offset back
	var to_world: Vector3 = -_terrain.position
	var pts: Array = []
	for c in _root.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			if mi.mesh is BoxMesh:
				var bm := mi.mesh as BoxMesh
				if absf(bm.size.x - 3.0) < 0.45 and bm.size.y < 0.2:
					pts.append(mi.position + to_world)
	print("FIX treads=%d offset=%s" % [pts.size(), str(to_world)])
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
		_poly.append(pts[i])
	print("FIX chain x %.1f..%.1f y %.1f..%.1f" % [_poly[0].x, _poly[-1].x, _poly[0].y, _poly[-1].y])
	_rebuild()
	_scatter()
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
		var d: float = Vector2(x - (p0.x + ax * t), z - (p0.z + az * t)).length()
		if d < best:
			best = d
			by = lerpf(p0.y, p1.y, t)
	return [by, best]


func _plane(x: float, z: float) -> float:
	var a: Vector3 = _poly[0]
	var b: Vector3 = _poly[_poly.size() / 2]
	var c: Vector3 = _poly[-1]
	var nrm: Vector3 = (b - a).cross(c - a).normalized()
	if absf(nrm.y) < 0.001:
		return a.y
	return a.y - (nrm.x * (x - a.x) + nrm.z * (z - a.z)) / nrm.y


func _noise(x: float, z: float) -> float:
	return sin(x * 0.27 + z * 0.11) * 0.16 + sin(x * 0.09 - z * 0.21) * 0.26


func _height(x: float, z: float) -> float:
	var n: Array = _nearest(x, z)
	var d: float = float(n[1])
	var b: float = clampf((d - 3.4) / 9.0, 0.0, 1.0)
	b = b * b * (3.0 - 2.0 * b)
	return lerpf(float(n[0]) - 0.08, _plane(x, z) + _noise(x, z), b)


func _rebuild() -> void:
	var old: ArrayMesh = _terrain.mesh
	var arr: Array = old.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	_verts = vs
	var nv := PackedVector3Array()
	nv.resize(vs.size())
	for i in vs.size():
		var v: Vector3 = vs[i]
		nv[i] = Vector3(v.x, _height(v.x, v.z), v.z) if v.y > -7.0 else v
	var na: Array = arr.duplicate()
	na[Mesh.ARRAY_VERTEX] = nv
	var nm := ArrayMesh.new()
	nm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na)
	nm.surface_set_material(0, old.surface_get_material(0))
	_terrain.mesh = nm
	if _body != null:
		for k in _body.get_children():
			if k is CollisionShape3D:
				var sh := ConcavePolygonShape3D.new()
				sh.set_faces(nm.get_faces())
				sh.backface_collision = true
				(k as CollisionShape3D).shape = sh
	print("FIX terrain rebuilt, %d verts" % nv.size())


func _mat_for(name_in: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var tex: Texture2D = load("res://assets/woodland/%s_0.png" % name_in)
	if tex != null:
		m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.40
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 0.95
	return m


func _place(name_in: String, world: Vector3, s_in: float, yaw: float) -> void:
	var ps: PackedScene = load("res://assets/woodland/%s.fbx" % name_in)
	if ps == null:
		return
	var n: Node3D = ps.instantiate()
	# props are children of the terrain's sibling space: convert world back through the offset
	n.position = Vector3(world.x + _terrain.position.x, _height(world.x, world.z),
		world.z + _terrain.position.z)
	n.rotation_degrees.y = yaw
	n.scale = Vector3.ONE * s_in
	_root.add_child(n)
	n.owner = _root
	var mat := _mat_for(name_in)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat


func _scatter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 771
	var lo := Vector3(1e9, 0, 1e9)
	var hi := Vector3(-1e9, 0, -1e9)
	for v in _verts:
		lo = Vector3(minf(lo.x, v.x), 0, minf(lo.z, v.z))
		hi = Vector3(maxf(hi.x, v.x), 0, maxf(hi.z, v.z))
	lo += Vector3(6, 0, 6)
	hi -= Vector3(6, 0, 6)
	var trees := 0
	for i in TREES:
		var x: float = rng.randf_range(lo.x, hi.x)
		var z: float = rng.randf_range(lo.z, hi.z)
		if float(_nearest(x, z)[1]) < 5.0:
			continue        # keep the walking line clear
		if rng.randf() < 0.68:
			_place(T_TALL[i % T_TALL.size()], Vector3(x, 0, z), rng.randf_range(0.9, 1.7),
				rng.randf_range(0, 360))
		else:
			_place(T_SMALL[i % T_SMALL.size()], Vector3(x, 0, z), rng.randf_range(0.7, 1.3),
				rng.randf_range(0, 360))
		trees += 1
	var stones := 0
	for i in STONES:
		var x: float = rng.randf_range(lo.x, hi.x)
		var z: float = rng.randf_range(lo.z, hi.z)
		if float(_nearest(x, z)[1]) < 3.0:
			continue
		_place(ROCKS[i % ROCKS.size()], Vector3(x, 0, z), rng.randf_range(0.7, 1.7),
			rng.randf_range(0, 360))
		stones += 1
	print("FIX scatter trees=%d stones=%d" % [trees, stones])
	var packed := PackedScene.new()
	print("FIX pack err", packed.pack(_root))
	print("FIX save err", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	print("FIX nodes", packed.get_state().get_node_count())
