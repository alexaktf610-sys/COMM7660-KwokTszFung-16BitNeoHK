extends Node3D
## The roof campfire, rebuilt inside the cave: same ring of stones, same crossed timber,
## same flame and smoke, animated the same way. This is also the savepoint.

const FLAME_COLORS := ["ff8a2a", "ff8a2a", "ffd86a"]

var _flames: Array[MeshInstance3D] = []
var _flame_base: Array[Vector3] = []
var _smoke: Array[MeshInstance3D] = []
var _smoke_base: Array[Vector3] = []
var _light: OmniLight3D
var _t := 0.0


func _ready() -> void:
	# ring of stones
	for i in 9:
		var a: float = TAU * float(i) / 9.0
		var w: float = 0.28 + 0.06 * float(i % 3)
		_box(Vector3(w, 0.22, w), Vector3(cos(a) * 0.74, 0.11, sin(a) * 0.74),
			Color("565b57") if i % 2 else Color("6a6f6a"))
	# timber across the ring
	_box(Vector3(1.15, 0.16, 0.19), Vector3(0, 0.20, 0.10), Color("5a3a24"))
	_box(Vector3(0.19, 0.16, 1.15), Vector3(-0.10, 0.20, 0), Color("4e3220"))
	_box(Vector3(0.95, 0.15, 0.18), Vector3(0.05, 0.34, -0.12), Color("63412a"))
	_box(Vector3(0.18, 0.15, 0.95), Vector3(0.12, 0.34, 0.05), Color("57381f"))
	# embers
	for i in 4:
		_box(Vector3(0.14, 0.09, 0.14), Vector3(-0.22 + 0.16 * i, 0.12, -0.1 + 0.09 * i), Color("ff6a18"))
	# flame tongues, hot core
	for i in 5:
		var t: float = float(i) / 4.0
		var sz: float = 0.38 - 0.15 * t
		var p := Vector3(0.05 * sin(i * 2.3), 0.30 + 0.10 * i, 0.04 * cos(i * 1.7))
		var m := _box(Vector3(sz, sz * 1.35, sz), p, Color("ff8a2a"))
		_flames.append(m)
		_flame_base.append(p)
	for i in 3:
		var sz2: float = 0.20 - 0.05 * i
		_box(Vector3(sz2, sz2 * 1.4, sz2), Vector3(0, 0.34 + 0.10 * i, 0), Color("ffd86a"))
	# smoke
	for i in 5:
		var w2: float = 0.20 + 0.05 * i
		var p2 := Vector3(-0.20 * i, 1.00 + 0.34 * i, 0.08 * i)
		var s := _box(Vector3(w2, 0.18, w2), p2, Color("5c5e62"))
		_smoke.append(s)
		_smoke_base.append(p2)
	# warm light, same as the roof fire
	_light = OmniLight3D.new()
	_light.light_color = Color("ff8a3a")
	_light.light_energy = 6.0
	_light.omni_range = 14.0
	_light.position = Vector3(0, 0.7, 0)
	add_child(_light)


func _process(delta: float) -> void:
	_t += delta
	# the same rule the roof fire uses: tongues rise and fall, smoke drifts up and thins
	for i in _flames.size():
		var f := _flames[i]
		var ph: float = _t * 5.2 + float(i) * 1.7
		f.position = _flame_base[i] + Vector3(sin(ph * 0.7) * 0.045, sin(ph) * 0.075 + 0.02, cos(ph * 0.9) * 0.045)
		var sy: float = 1.0 + sin(ph * 1.3) * 0.22
		f.scale = Vector3(1.0 - absf(sin(ph * 0.8)) * 0.12, sy, 1.0 - absf(cos(ph * 0.8)) * 0.12)
	for i in _smoke.size():
		var s := _smoke[i]
		var ph2: float = _t * 0.55 + float(i) * 0.9
		s.position = _smoke_base[i] + Vector3(sin(ph2) * 0.14, fmod(_t * 0.35 + float(i) * 0.4, 1.6), cos(ph2 * 0.8) * 0.10)
		var fade: float = 1.0 - fmod(_t * 0.35 + float(i) * 0.4, 1.6) / 1.6
		s.scale = Vector3.ONE * (0.7 + fade * 0.6)
	if _light != null:
		_light.light_energy = 6.0 + sin(_t * 7.3) * 0.8 + sin(_t * 3.1) * 0.5


func _box(size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.9
	if col.r > 0.9 and col.g > 0.3 and col.b < 0.5:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 2.4
	mi.material_override = m
	mi.position = pos
	add_child(mi)
	return mi
