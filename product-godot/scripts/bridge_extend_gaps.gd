extends SceneTree
## Lengthen the bridge by a third and open two gaps to jump, rebuilding ONLY the children.
## The RopeBridge node's own transform is read first and written back unchanged.

const SPAN := 24.0          # was 18
const SAG := 1.87
const WIDTH := 3.0
const RAIL_H := 1.05
const PLANKS := 47
const GAPS := [[15, 16], [31, 32]]     # plank indices removed: two jumps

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
	var b := r.get_node_or_null("RopeBridge") as Node3D
	if b == null:
		print("BG no bridge"); quit(1); return
	var keep_pos := b.position
	var keep_rot := b.rotation
	var keep_scale := b.scale
	print("BG root before  ", keep_pos, " rot ", keep_rot)
	# clear children only
	for c in b.get_children():
		b.remove_child(c)
	var step := SPAN / float(PLANKS)
	var removed := 0
	for i in PLANKS:
		var skip := false
		for g in GAPS:
			if i == int(g[0]) or i == int(g[1]):
				skip = true
		var t := (i + 0.5) / float(PLANKS)
		var x: float = t * SPAN
		var y: float = -SAG * sin(t * PI)
		_rail(b, r, x, y, step, -1.0)
		_rail(b, r, x, y, step, 1.0)
		if skip:
			removed += 1
			continue
		_plank(b, r, x, y, step)
	_post(b, r, 0.0)
	_post(b, r, SPAN)
	# restore the transform exactly as it was
	b.position = keep_pos
	b.rotation = keep_rot
	b.scale = keep_scale
	print("BG root after   ", b.position, " rot ", b.rotation)
	print("BG planks removed ", removed, " span ", SPAN)
	var packed := PackedScene.new()
	print("BG pack ", packed.pack(r))
	print("BG save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	# verify from the file
	var again: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	var b2 := again.get_node_or_null("RopeBridge") as Node3D
	var planks := 0
	var bodies := 0
	for n in b2.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is BoxMesh:
			var s := (mi.mesh as BoxMesh).size
			if s.y < 0.12 and s.z > 2.0:
				planks += 1
	for n2 in b2.find_children("*", "StaticBody3D", true, false):
		bodies += 1
	print("BG verify planks ", planks, " bodies ", bodies, " transform ", b2.position)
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
