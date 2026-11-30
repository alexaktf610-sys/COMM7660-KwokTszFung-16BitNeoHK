extends SceneTree
## The rope bridge, built directly into woodland.tscn.
## Mouth at the sandy edge: world 141.5, 8.55, -45  →  local 30.5, 8.55, 10 (woodland sits at 111, 0, -55).
## Deck level with the ground there. Span runs east (+X), the direction the sand path travels.

const SPAN := 18.0
const WIDTH := 3.0
const SAG := 1.4
const RAIL_H := 1.05
const MOUTH := Vector3(30.5, 8.55, 10.0)

var _wood: StandardMaterial3D
var _rope: StandardMaterial3D


func _initialize() -> void:
	_wood = StandardMaterial3D.new()
	_wood.albedo_color = Color("#7a5a3a")
	_wood.roughness = 0.95
	_rope = StandardMaterial3D.new()
	_rope.albedo_color = Color("#463a2c")
	_rope.roughness = 0.99
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	# clear any earlier bridge
	for n in _all(r):
		if String(n.name).contains("RopeBridge"):
			n.get_parent().remove_child(n)
	var b := Node3D.new()
	b.name = "RopeBridge"
	b.position = MOUTH
	r.add_child(b)
	b.owner = r
	var count := 47
	var step := SPAN / float(count)
	for i in count:
		var t := (i + 0.5) / float(count)
		var x: float = t * SPAN
		var y: float = -SAG * sin(t * PI)
		_plank(b, r, x, y, step)
		_rail(b, r, x, y, step, -1.0)
		_rail(b, r, x, y, step, 1.0)
	_post(b, r, 0.0)
	_post(b, r, SPAN)
	var packed := PackedScene.new()
	print("BW pack ", packed.pack(r))
	print("BW save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	# verify from the file
	var again: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	var br := again.get_node_or_null("RopeBridge")
	var good := 0
	var bad := 0
	if br != null:
		for n2 in br.find_children("*", "StaticBody3D", true, false):
			var c := (n2 as Node).get_child(0) as CollisionShape3D
			if c != null and c.shape is BoxShape3D and (c.shape as BoxShape3D).size.y > 0.3:
				good += 1
			else:
				bad += 1
		print("BW bridge at ", (br as Node3D).position, " children ", br.get_child_count())
	else:
		print("BW bridge MISSING after reload")
	print("BW verify good ", good, " bad ", bad)
	again.free()
	quit(0)


func _plank(b: Node3D, r: Node3D, x: float, y: float, step: float) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(step * 0.92, 0.09, WIDTH)
	mi.mesh = bm
	mi.material_override = _wood
	mi.position = Vector3(x, y - 0.045, 0.0)
	b.add_child(mi)
	mi.owner = r
	var sb := StaticBody3D.new()
	sb.position = Vector3(x, y - 0.55, 0.0)
	b.add_child(sb)
	sb.owner = r
	var col := CollisionShape3D.new()
	col.name = "Shape"
	var sh := BoxShape3D.new()
	sh.size = Vector3(step * 1.3, 1.0, WIDTH * 0.9)
	col.shape = sh
	sb.add_child(col)
	col.owner = r


func _rail(b: Node3D, r: Node3D, x: float, y: float, step: float, side: float) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(step * 1.05, 0.07, 0.07)
	mi.mesh = bm
	mi.material_override = _rope
	mi.position = Vector3(x, y + RAIL_H, side * (WIDTH * 0.5 - 0.05))
	b.add_child(mi)
	mi.owner = r


func _post(b: Node3D, r: Node3D, x: float) -> void:
	for side in [-1.0, 1.0]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.22, 2.0, 0.22)
		mi.mesh = bm
		mi.material_override = _wood
		mi.position = Vector3(x, RAIL_H - 0.6, float(side) * (WIDTH * 0.5 + 0.1))
		b.add_child(mi)
		mi.owner = r


func _all(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		out.append(c)
		out.append_array(_all(c))
	return out
