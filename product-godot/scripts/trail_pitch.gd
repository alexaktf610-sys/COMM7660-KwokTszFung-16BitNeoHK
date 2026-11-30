extends SceneTree
## Pitch the extended treads to the hillside using a proper grid interpolation, which is
## self-tested against known vertices before anything is written.

const DEPTH := 1.3
const WIDTH := 3.0
const MAX_PITCH_DEG := 35.0

var _gx: Dictionary = {}      # round(x/eps) -> row index
var _gz: Dictionary = {}
var _x0 := 0.0
var _z0 := 0.0
var _dx := 1.0
var _dz := 1.0
var _h: Dictionary = {}       # "i,j" -> y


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
	var verts: PackedVector3Array = (terrain.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	_build(verts)
	print("TP grid dx=", _dx, " dz=", _dz, " cells=", _h.size())
	if not _self_test():
		print("TP SELF TEST FAILED — not touching the trail")
		quit(1)
		return
	print("TP self test passed")
	# now the treads
	var treads: Array = []
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi2 := n as MeshInstance3D
		if mi2.mesh is BoxMesh:
			var bm := mi2.mesh as BoxMesh
			if absf(bm.size.x - 3.0) < 0.45 and bm.size.y < 0.2 and bm.size.z < 2.4:
				treads.append(mi2)
	treads.sort_custom(func(a, b): return (a as Node3D).position.x < (b as Node3D).position.x)
	# only the ones I built carry the name TrailTread
	var mine: Array = []
	for n in r.find_children("*", "MeshInstance3D", true, false):
		if String(n.name).begins_with("TrailTread") or String(n.name).begins_with("@MeshInstance3D"):
			mine.append(n)
	var last: Node3D = treads[0]
	for t in treads:
		if (t as Node3D).position.x > last.position.x:
			last = t
	var prev: Node3D = treads[0]
	for t in treads:
		if (t as Node3D).position.x > prev.position.x and (t as Node3D).position.x < last.position.x:
			prev = t
	var dir := (last.position - prev.position)
	dir.y = 0.0
	dir = dir.normalized()
	# rebuild the extension with pitch and matching bodies
	var killed := 0
	for n in _all(r):
		var nm := String(n.name)
		if nm.begins_with("TrailTread") or nm.begins_with("TreadBody") or nm.begins_with("TrailBody"):
			if (n as Node3D).position.x > last.position.x - 0.6:
				n.get_parent().remove_child(n)
				killed += 1
	print("TP removed ", killed)
	var wood: StandardMaterial3D = load("res://assets/materials/trail_treads.tres")
	var pos := last.position
	var made := 0
	var lo := 99.0
	var hi := -99.0
	for i in 40:
		var nxt := pos + dir * DEPTH
		var back := nxt - dir * DEPTH * 0.5
		var fwd := nxt + dir * DEPTH * 0.5
		var hb = height_at(back.x + 111.0, back.z - 55.0)
		var hf = height_at(fwd.x + 111.0, fwd.z - 55.0)
		if hb == null or hf == null:
			print("TP edge at ", nxt)
			break
		var pitch := atan2(float(hf) - float(hb), DEPTH)
		var deg := rad_to_deg(pitch)
		if absf(deg) > MAX_PITCH_DEG:
			# a 35-degree step means the ground has fallen away: this is the hill's edge, so
			# the track ends here rather than following the cliff down
			print("TP edge (", deg, " deg) at ", nxt, " — stopping")
			break
		var y: float = (float(hb) + float(hf)) * 0.5 + 0.05
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(WIDTH, 0.10, DEPTH * 1.04)
		mi.mesh = bm
		if wood != null:
			mi.material_override = wood
		mi.position = Vector3(nxt.x, y, nxt.z)
		mi.rotation = Vector3(pitch, atan2(dir.x, dir.z), 0.0)
		mi.name = "TrailTread"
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
		sb.name = "TreadBody"
		r.add_child(sb)
		sb.owner = r
		pos = Vector3(nxt.x, y, nxt.z)
		lo = minf(lo, deg)
		hi = maxf(hi, deg)
		made += 1
	print("TP treads ", made, " pitch ", lo, " .. ", hi, " deg")
	var packed := PackedScene.new()
	print("TP pack ", packed.pack(r))
	print("TP save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)


## Index the vertices into a grid keyed by rounded coordinates.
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
	# spacing: the smallest positive difference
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
		_gx[v.x] = i
		_gz[v.z] = j


## Bilinear height at world (x, z); null outside the grid.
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
	var a: float = lerpf(h00, h10, tx)
	var b: float = lerpf(h01, h11, tx)
	return lerpf(a, b, tz)


## The interpolator must reproduce a known vertex exactly, and the midpoint of four corners
## must be their average. If either fails, nothing is written.
func _self_test() -> bool:
	var key := ""
	for k in _h.keys():
		var parts: PackedStringArray = String(k).split(",")
		if int(parts[0]) > 0 and int(parts[1]) > 0 and _h.has("%d,%d" % [int(parts[0]) + 1, int(parts[1])]):
			key = String(k)
			break
	if key == "":
		print("TP no interior cell for the test")
		return false
	var parts2: PackedStringArray = key.split(",")
	var i := int(parts2[0])
	var j := int(parts2[1])
	var wx: float = _x0 + float(i) * _dx
	var wz: float = _z0 + float(j) * _dz
	var got = height_at(wx, wz)
	var want: float = _h[key]
	if got == null or absf(float(got) - want) > 0.001:
		print("TP vertex test failed: got ", got, " want ", want)
		return false
	# midpoint of the four corners
	var mx: float = _x0 + (float(i) + 0.5) * _dx
	var mz: float = _z0 + (float(j) + 0.5) * _dz
	var want_mid: float = (_h["%d,%d" % [i, j]] + _h["%d,%d" % [i + 1, j]] \
		+ _h["%d,%d" % [i, j + 1]] + _h["%d,%d" % [i + 1, j + 1]]) / 4.0
	var got_mid = height_at(mx, mz)
	if got_mid == null or absf(float(got_mid) - want_mid) > 0.001:
		print("TP midpoint test failed: got ", got_mid, " want ", want_mid)
		return false
	return true


func _all(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		out.append(c)
		out.append_array(_all(c))
	return out
