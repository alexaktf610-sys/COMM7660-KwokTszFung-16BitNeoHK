extends SceneTree
## Pitch the existing extension treads in place: read each one's own position, sample the
## hillside ahead and behind it, tilt it to match. Nothing is moved, nothing rebuilt.

const HALF := 0.65
const MAX_DEG := 35.0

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
		print("PI self test FAILED — nothing changed")
		quit(1)
		return
	print("PI self test passed, dx ", _dx, " dz ", _dz)
	# pair each extension tread with its body by proximity
	# the extension starts past the original trail end at x 14.5, so select by position:
	# duplicate node names get engine-generated prefixes and cannot be matched by name
	var treads: Array = []
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is BoxMesh:
			var bm := mi.mesh as BoxMesh
			if absf(bm.size.x - 3.0) < 0.5 and bm.size.y < 0.2 and bm.size.z < 2.4 \
					and mi.position.x > 15.5:
				treads.append(n)
	var bodies: Array = []
	for n in r.find_children("*", "StaticBody3D", true, false):
		if (n as Node3D).position.x > 15.5:
			bodies.append(n)
	print("PI treads ", treads.size(), " bodies ", bodies.size())
	var tilted := 0
	var lo := 99.0
	var hi := -99.0
	for t in treads:
		var tn := t as Node3D
		var yaw := tn.rotation.y
		var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
		var hb = height_at(tn.position.x + 111.0 - fwd.x * HALF, tn.position.z - 55.0 - fwd.z * HALF)
		var hf = height_at(tn.position.x + 111.0 + fwd.x * HALF, tn.position.z - 55.0 + fwd.z * HALF)
		if hb == null or hf == null:
			continue
		var pitch := atan2(float(hf) - float(hb), HALF * 2.0)
		var deg := rad_to_deg(pitch)
		if absf(deg) > MAX_DEG:
			continue
		tn.rotation = Vector3(pitch, yaw, 0.0)
		# its body: nearest one within a metre
		for b in bodies:
			var bn := b as Node3D
			if bn.position.distance_to(tn.position + Vector3(0.0, 0.12, 0.0)) < 1.0:
				bn.rotation = tn.rotation
				break
		tilted += 1
		lo = minf(lo, deg)
		hi = maxf(hi, deg)
	print("PI tilted ", tilted, " of ", treads.size(), " pitch ", lo, " .. ", hi, " deg")
	var packed := PackedScene.new()
	print("PI pack ", packed.pack(r))
	print("PI save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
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
		var i := int(round((v.x - _x0) / _dx))
		var j := int(round((v.z - _z0) / _dz))
		_h["%d,%d" % [i, j]] = v.y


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
		print("PI vertex test: got ", got, " want ", _h[key])
		return false
	var mid_want: float = (_h["%d,%d" % [i, j]] + _h["%d,%d" % [i + 1, j]] \
		+ _h["%d,%d" % [i, j + 1]] + _h["%d,%d" % [i + 1, j + 1]]) / 4.0
	var got_mid = height_at(_x0 + (float(i) + 0.5) * _dx, _z0 + (float(j) + 0.5) * _dz)
	if got_mid == null or absf(float(got_mid) - mid_want) > 0.001:
		print("PI midpoint test: got ", got_mid, " want ", mid_want)
		return false
	return true
