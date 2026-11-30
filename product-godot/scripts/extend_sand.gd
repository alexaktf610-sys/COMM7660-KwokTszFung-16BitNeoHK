extends SceneTree
## Continue the trail along the corridor marked in the editor, in #E2CA76, using the grid
## interpolation that is self-tested before it writes.

const DEPTH := 1.3
const WIDTH := 3.0
const MAX_DEG := 30.0
const DIR := Vector3(0.955, 0.0, -0.30)
const TREADS := 12

var _x0 := 0.0
var _z0 := 0.0
var _dx := 1.0
var _dz := 1.0
var _h: Dictionary = {}


func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var terrain: MeshInstance3D = null
	var most := -1
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is ArrayMesh:
			var c: int = (mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
			if c > most:
				most = c
				terrain = mi
	_build((terrain.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	if not _self_test():
		print("ES self test FAILED, nothing written")
		quit(1)
		return
	print("ES self test passed")
	# sand-coloured material as a real resource
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#E2CA76")
	mat.roughness = 0.95
	print("ES material ", ResourceSaver.save(mat, "res://assets/materials/trail_sand.tres"))
	# start from the trail's last tread
	var treads: Array = []
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi2 := n as MeshInstance3D
		if mi2.mesh is BoxMesh:
			var bm := mi2.mesh as BoxMesh
			if absf(bm.size.x - 3.0) < 0.45 and bm.size.y < 0.2 and bm.size.z < 2.4:
				treads.append(mi2)
	treads.sort_custom(func(a, b): return (a as Node3D).position.x < (b as Node3D).position.x)
	var last: Node3D = treads[treads.size() - 1]
	print("ES starting at ", last.position)
	var dir := DIR.normalized()
	var yaw := atan2(dir.x, dir.z)
	var pos := last.position
	var made := 0
	var lo := 99.0
	var hi := -99.0
	for i in TREADS:
		var nxt := pos + dir * DEPTH
		var hb = height_at(nxt.x + 111.0 - dir.x * DEPTH * 0.5, nxt.z - 55.0 - dir.z * DEPTH * 0.5)
		var hf = height_at(nxt.x + 111.0 + dir.x * DEPTH * 0.5, nxt.z - 55.0 + dir.z * DEPTH * 0.5)
		if hb == null or hf == null:
			print("ES off the hill at ", nxt)
			break
		var pitch := atan2(float(hf) - float(hb), DEPTH)
		var deg := rad_to_deg(pitch)
		if absf(deg) > MAX_DEG:
			print("ES edge (", deg, " deg) at ", nxt)
			break
		var y: float = (float(hb) + float(hf)) * 0.5 + 0.05
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(WIDTH, 0.10, DEPTH * 1.04)
		mi.mesh = bm
		mi.material_override = mat
		mi.position = Vector3(nxt.x, y, nxt.z)
		mi.rotation = Vector3(pitch, yaw, 0.0)
		mi.name = "SandTread"
		r.add_child(mi)
		mi.owner = r
		var sb := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(WIDTH, 0.26, DEPTH * 1.04)
		col.shape = sh
		sb.add_child(col)
		sb.position = Vector3(nxt.x, y - 0.12, nxt.z)
		sb.rotation = mi.rotation
		sb.name = "SandBody"
		r.add_child(sb)
		sb.owner = r
		pos = Vector3(nxt.x, y, nxt.z)
		lo = minf(lo, deg)
		hi = maxf(hi, deg)
		made += 1
	print("ES treads ", made, " pitch ", lo, " .. ", hi, " deg, ending ", pos)
	var packed := PackedScene.new()
	print("ES pack ", packed.pack(r))
	print("ES save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)


func _build(verts: PackedVector3Array) -> void:
	var xs: Array = []
	var zs: Array = []
	for v in verts:
		xs.append(v.x)
		zs.append(v.z)
	xs.sort()
	zs.sort()
	_x0 = xs[0]
	_z0 = zs[0]
	var dxs := 1e9
	for i in range(1, xs.size()):
		var d: float = xs[i] - xs[i - 1]
		if d > 0.001:
			dxs = minf(dxs, d)
	var dzs := 1e9
	for i in range(1, zs.size()):
		var d: float = zs[i] - zs[i - 1]
		if d > 0.001:
			dzs = minf(dzs, d)
	_dx = dxs
	_dz = dzs
	for v in verts:
		_h["%d,%d" % [int(round((v.x - _x0) / _dx)), int(round((v.z - _z0) / _dz))]] = v.y


func height_at(x: float, z: float):
	var fi := (x - _x0) / _dx
	var fj := (z - _z0) / _dz
	var i := int(floor(fi))
	var j := int(floor(fj))
	var tx := fi - float(i)
	var tz := fj - float(j)
	if not (_h.has("%d,%d" % [i, j]) and _h.has("%d,%d" % [i + 1, j]) \
			and _h.has("%d,%d" % [i, j + 1]) and _h.has("%d,%d" % [i + 1, j + 1])):
		return null
	var h00: float = _h["%d,%d" % [i, j]]
	var h10: float = _h["%d,%d" % [i + 1, j]]
	var h01: float = _h["%d,%d" % [i, j + 1]]
	var h11: float = _h["%d,%d" % [i + 1, j + 1]]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)


func _self_test() -> bool:
	var key := ""
	for k in _h.keys():
		var pr: PackedStringArray = String(k).split(",")
		if _h.has("%d,%d" % [int(pr[0]) + 1, int(pr[1]) + 1]):
			key = String(k)
			break
	if key == "":
		return false
	var pr2: PackedStringArray = key.split(",")
	var i := int(pr2[0])
	var j := int(pr2[1])
	var got = height_at(_x0 + float(i) * _dx, _z0 + float(j) * _dz)
	if got == null or absf(float(got) - float(_h[key])) > 0.001:
		print("ES vertex test got ", got, " want ", _h[key])
		return false
	var mid_want: float = (_h["%d,%d" % [i, j]] + _h["%d,%d" % [i + 1, j]] \
		+ _h["%d,%d" % [i, j + 1]] + _h["%d,%d" % [i + 1, j + 1]]) / 4.0
	var got_mid = height_at(_x0 + (float(i) + 0.5) * _dx, _z0 + (float(j) + 0.5) * _dz)
	if got_mid == null or absf(float(got_mid) - mid_want) > 0.001:
		print("ES midpoint test got ", got_mid, " want ", mid_want)
		return false
	return true
