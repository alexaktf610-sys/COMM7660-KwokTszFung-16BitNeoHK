extends SceneTree
## A wooden swinging bridge hanging off the hill edge where the trail ends. Planks follow a
## catenary sag, rope rails dip with them, and every plank carries a collider so the player
## can actually walk across.

const SPAN := 30.0          # length of the bridge
const WIDTH := 2.4
const SAG := 3.2            # how far the middle drops below the ends
const PLANK_LEN := 0.22
const GAP := 0.30
const ROPE_R := 0.045

var _wood: StandardMaterial3D
var _rope: StandardMaterial3D


func _initialize() -> void:
	_wood = StandardMaterial3D.new()
	_wood.albedo_color = Color("#7a5a3a")
	_wood.roughness = 0.95
	print("BB wood ", ResourceSaver.save(_wood, "res://assets/materials/bridge_wood.tres"))
	_rope = StandardMaterial3D.new()
	_rope.albedo_color = Color("#3e3327")
	_rope.roughness = 0.98
	print("BB rope ", ResourceSaver.save(_rope, "res://assets/materials/bridge_rope.tres"))

	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	# the trail's end: furthest tread along +x
	var end := Vector3.ZERO
	var prev := Vector3.ZERO
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is BoxMesh:
			var bm := mi.mesh as BoxMesh
			if absf(bm.size.x - 3.0) < 0.45 and bm.size.y < 0.2:
				if mi.position.x > end.x:
					prev = end
					end = mi.position
	var dir := Vector3.RIGHT
	if prev != Vector3.ZERO:
		dir = (end - prev).normalized()
		dir.y = 0.0
		dir = dir.normalized()
	if dir.length() < 0.1:
		dir = Vector3.RIGHT
	print("BB trail end ", end, " dir ", dir)

	var holder := Node3D.new()
	holder.name = "SwingingBridge"
	holder.position = end
	holder.rotation.y = atan2(dir.x, dir.z)
	r.add_child(holder)
	holder.owner = r

	var count := int(SPAN / (PLANK_LEN + GAP))
	var planks := 0
	var rails := 0
	for i in count:
		var t := (float(i) + 0.5) / float(count)          # 0..1 along the span
		var d := t * SPAN
		# catenary-ish: deepest in the middle, level at both mouths
		var drop := -SAG * (1.0 - pow(2.0 * t - 1.0, 2.0))
		var y := drop
		var sway := sin(t * PI * 2.0) * 0.12              # a little lateral wobble
		var p := Vector3(sway, y, d)
		# plank
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(WIDTH, 0.07, PLANK_LEN)
		mi.mesh = bm
		mi.material_override = _wood
		mi.position = p
		mi.rotation.z = deg_to_rad(sin(t * 7.0) * 2.0)    # planks slightly askew, worn
		holder.add_child(mi)
		mi.owner = r
		var sb := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(WIDTH, 0.07, PLANK_LEN + GAP)
		col.shape = shape
		sb.add_child(col)
		sb.position = p
		holder.add_child(sb)
		sb.owner = r
		planks += 1
		# rope rails either side, following the same sag a touch higher
		for side in [-1.0, 1.0]:
			var rm := MeshInstance3D.new()
			var rbm := BoxMesh.new()
			rbm.size = Vector3(ROPE_R, ROPE_R, PLANK_LEN + GAP)
			rm.mesh = rbm
			rm.material_override = _rope
			rm.position = Vector3(float(side) * (WIDTH * 0.5 - 0.05), y + 0.95, d)
			holder.add_child(rm)
			rm.owner = r
			rails += 1
	# anchor posts at both mouths
	for zpos in [0.0, SPAN]:
		for side in [-1.0, 1.0]:
			var post := MeshInstance3D.new()
			var pbm := BoxMesh.new()
			pbm.size = Vector3(0.24, 2.2, 0.24)
			post.mesh = pbm
			post.material_override = _wood
			post.position = Vector3(float(side) * (WIDTH * 0.5 + 0.15), 0.7, zpos)
			holder.add_child(post)
			post.owner = r
	print("BB planks=", planks, " rails=", rails)
	var packed := PackedScene.new()
	print("BB pack ", packed.pack(r))
	print("BB save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)
