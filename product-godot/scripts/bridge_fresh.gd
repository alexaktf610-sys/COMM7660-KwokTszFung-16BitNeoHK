extends SceneTree
## A rope bridge built from scratch, span along +X, deck level at local y 0.
## Mouth at local x 0 so the scene origin IS the edge the hillside ends on.

const SPAN := 16.0
const WIDTH := 3.6
const SAG := 1.1
const PLANK := 0.36
const GAP := 0.05
const RAIL_H := 1.05


func _initialize() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#6d4f31")
	wood.roughness = 0.95
	var rope := StandardMaterial3D.new()
	rope.albedo_color = Color("#3f3428")
	rope.roughness = 0.99
	var r := Node3D.new()
	r.name = "RopeBridge"
	root.add_child(r)
	var count := int(SPAN / (PLANK + GAP))
	var step := SPAN / float(count)
	for i in count:
		var t := (float(i) + 0.5) / float(count)
		var x: float = t * SPAN
		var y: float = -SAG * sin(t * PI)
		# plank
		var p := MeshInstance3D.new()
		var pb := BoxMesh.new()
		pb.size = Vector3(step * 1.02, 0.09, WIDTH)
		p.mesh = pb
		p.material_override = wood
		p.position = Vector3(x, y - 0.045, 0.0)
		p.name = "Plank%d" % (i + 1)
		r.add_child(p)
		p.owner = r
		# collider: 0.8 m thick, TOP flush with the plank surface
		var sb := StaticBody3D.new()
		sb.name = "Deck%d" % (i + 1)
		sb.position = Vector3(x, y - 0.45, 0.0)
		r.add_child(sb)
		sb.owner = r
		var col := CollisionShape3D.new()
		col.name = "Shape"
		var sh := BoxShape3D.new()
		sh.size = Vector3(step * 1.3, 0.8, WIDTH * 0.92)
		col.shape = sh
		sb.add_child(col)
		col.owner = r
		# rope rails
		for side in [-1.0, 1.0]:
			var rl := MeshInstance3D.new()
			var rb := BoxMesh.new()
			rb.size = Vector3(step * 1.1, 0.08, 0.08)
			rl.mesh = rb
			rl.material_override = rope
			rl.position = Vector3(x, y + RAIL_H, float(side) * (WIDTH * 0.5 - 0.06))
			rl.name = "Rail%d_%d" % [i + 1, int(side)]
			r.add_child(rl)
			rl.owner = r
	# anchor posts at both mouths
	for xpos in [0.0, SPAN]:
		for side in [-1.0, 1.0]:
			var po := MeshInstance3D.new()
			var pob := BoxMesh.new()
			pob.size = Vector3(0.22, 2.0, 0.22)
			po.mesh = pob
			po.material_override = wood
			po.position = Vector3(xpos, RAIL_H - 0.55, float(side) * (WIDTH * 0.5 + 0.12))
			po.name = "Post%d_%d" % [int(xpos), int(side)]
			r.add_child(po)
			po.owner = r
	var packed := PackedScene.new()
	print("BF pack ", packed.pack(r))
	print("BF save ", ResourceSaver.save(packed, "res://scenes/rope_bridge.tscn"))
	print("BF planks ", count, " span ", SPAN, " width ", WIDTH)
	# verify from the file
	var again: Node3D = (load("res://scenes/rope_bridge.tscn") as PackedScene).instantiate() as Node3D
	var good := 0
	var bad := 0
	for n in again.find_children("*", "StaticBody3D", true, false):
		var c: CollisionShape3D = null
		if (n as Node).get_child_count() > 0:
			c = (n as Node).get_child(0) as CollisionShape3D
		if c != null and c.shape is BoxShape3D and (c.shape as BoxShape3D).size.y > 0.5:
			good += 1
		else:
			bad += 1
	print("BF verify good ", good, " bad ", bad)
	again.free()
	quit(0)
