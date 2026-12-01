extends SceneTree
## A stone cave on the flat top of the hill, built from four rocks out of the woodland pack:
## a tall mass behind, two flanking walls, and a slab across the top. The mouth faces +z,
## toward the concave area, and the interior is walkable.

const CENTRE := Vector3(3.0, 8.73, -101.0)
const MOUTH := Vector3(0.0, 0.0, 1.0)      # +z, toward the concave band at z -80

const ROCKS := {
	"back": "res://assets/rocks/rock3.natural.medium.glb",
	"left": "res://assets/rocks/rock4.natural.medium.glb",
	"right": "res://assets/rocks/rock2.natural.medium.glb",
	"roof": "res://assets/rocks/rock5.natural.medium.glb",
	"s1": "res://assets/rocks/rock1.natural.medium.glb",
	"s2": "res://assets/rocks/rock6.natural.medium.glb",
	"s3": "res://assets/rocks/rock7.natural.medium.glb",
	"s4": "res://assets/rocks/rock10.natural.medium.glb",
}


func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var old := r.get_node_or_null("Cave")
	if old != null:
		r.remove_child(old)
	var cave := Node3D.new()
	cave.name = "Cave"
	cave.position = CENTRE
	r.add_child(cave)
	cave.owner = r
	# ---- the four rock masses
	_add_rock(cave, r, "RockBack", "back", Vector3(0.0, -0.9, -3.2), 180.0, 1.85)
	_add_rock(cave, r, "RockLeft", "left", Vector3(-4.8, -0.7, 0.6), -58.0, 1.7)
	_add_rock(cave, r, "RockRight", "right", Vector3(4.8, -0.7, 0.6), 58.0, 1.7)
	_add_rock(cave, r, "RockRoof", "roof", Vector3(0.0, 3.7, -1.3), 12.0, 2.35)
	# ---- a flat dark plane inside, so the mouth reads as depth without a black dome
	var back_in := MeshInstance3D.new()
	back_in.name = "InteriorBack"
	var qm := QuadMesh.new()
	qm.size = Vector2(9.6, 4.9)
	back_in.mesh = qm
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.05, 0.05, 0.055)
	dark.roughness = 1.0
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	back_in.material_override = dark
	back_in.position = Vector3(0.0, 2.3, -2.4)
	back_in.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	cave.add_child(back_in)
	back_in.owner = r
	# ---- colliders: back, two sides, roof. Mouth stays open.
	_body(cave, r, "BackWall", Vector3(0.0, 2.6, -5.0), Vector3(9.5, 5.2, 2.2))
	_body(cave, r, "LeftWall", Vector3(-6.0, 2.6, 0.2), Vector3(2.0, 5.2, 7.5))
	_body(cave, r, "RightWall", Vector3(6.0, 2.6, 0.2), Vector3(2.0, 5.2, 7.5))
	_body(cave, r, "Roof", Vector3(0.0, 5.0, -1.4), Vector3(13.0, 0.7, 9.0))
	_scatter(cave, r)
	_outcrops(cave, r)
	var packed := PackedScene.new()
	print("CV pack ", packed.pack(r))
	print("CV save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	# verify from the file
	var again: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	var c := again.get_node_or_null("Cave")
	if c == null:
		print("CV VERIFY: missing")
	else:
		var rocks := 0
		var bodies := c.find_children("*", "StaticBody3D", true, false).size()
		for n in c.get_children():
			if String(n.name).begins_with("Rock"):
				var mi := _find_mesh(n)
				if mi != null and mi.mesh != null:
					rocks += 1
		print("CV VERIFY rocks-with-mesh ", rocks, " colliders ", bodies,
			" mouth faces ", MOUTH, " at ", c.position)
	again.free()
	quit(0)


func _find_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n as MeshInstance3D
	for ch in n.get_children():
		var m := _find_mesh(ch)
		if m != null:
			return m
	return null


func _add_rock(cave: Node3D, r: Node3D, nm: String, key: String, pos: Vector3, yaw: float, scale: float) -> void:
	var ps := load(ROCKS[key]) as PackedScene
	if ps == null:
		print("CV missing rock ", key)
		return
	var inst: Node3D = ps.instantiate() as Node3D
	inst.name = nm
	inst.position = pos
	inst.rotation_degrees = Vector3(0.0, yaw, 0.0)
	inst.scale = Vector3.ONE * scale
	cave.add_child(inst)
	inst.owner = r
	# an invisible collider box roughly matching the rock's footprint
	pass


func _body(cave: Node3D, r: Node3D, nm: String, pos: Vector3, size: Vector3) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = nm
	sb.position = pos
	cave.add_child(sb)
	sb.owner = r
	var col := CollisionShape3D.new()
	col.name = "Shape"
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	sb.add_child(col)
	col.owner = r
	return sb


## Stones scattered around the outside of the cave, leaning against it. The mouth path is
## kept clear so you can walk in.
func _scatter(cave: Node3D, r: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 770021
	var keys := ["s1", "s2", "s3", "s4"]
	var made := 0
	for i in 16:
		var ang: float = rng.randf_range(-PI, PI)
		# skip a wedge in front of the mouth
		if absf(ang) < 0.62:
			continue
		var rad: float = rng.randf_range(6.5, 13.0)
		var sc: float = rng.randf_range(0.55, 1.15)
		var nm := "Stone%d" % made
		_add_rock(cave, r, nm, keys[made % keys.size()],
			Vector3(sin(ang) * rad, -0.5, cos(ang) * rad),
			rng.randf() * 360.0, sc)
		# a low stone you can step over, not a wall
		var sb := StaticBody3D.new()
		sb.name = nm + "Body"
		sb.position = Vector3(sin(ang) * rad, 0.2 * sc, cos(ang) * rad)
		cave.add_child(sb)
		sb.owner = r
		var col := CollisionShape3D.new()
		col.name = "Shape"
		var sh := BoxShape3D.new()
		sh.size = Vector3(2.6, 2.2, 2.6) * sc
		col.shape = sh
		sb.add_child(col)
		col.owner = r
		made += 1
	print("CV stones ", made)


## Two or three big stone structures standing beside and behind the cave: piles of several
## large rocks leaning on each other, each with its own collider.
func _outcrops(cave: Node3D, r: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 88123
	var keys := ["back", "left", "right", "roof", "s1", "s2", "s3", "s4"]
	var sites := [
		Vector3(-16.0, 0.0, -8.0),    # beside, left
		Vector3(17.0, 0.0, -5.0),     # beside, right
		Vector3(2.0, 0.0, -19.0),     # behind
	]
	var n := 0
	for site in sites:
		var pieces: int = 5 + (n % 2)
		for k in pieces:
			var ang: float = rng.randf() * TAU
			var rad: float = rng.randf_range(0.0, 4.6)
			var sc: float = rng.randf_range(1.5, 2.4)
			var y: float = rng.randf_range(-0.8, 2.4) + float(k) * 0.5
			var nm := "Outcrop%d_%d" % [n, k]
			var site3: Vector3 = site
			var pos: Vector3 = site3 + Vector3(sin(ang) * rad, y, cos(ang) * rad)
			_add_rock(cave, r, nm, keys[(n * 3 + k) % keys.size()], pos, rng.randf() * 360.0, sc)
			# solid: a box matching the rock, sunk slightly so it does not float
			var sb := StaticBody3D.new()
			sb.name = nm + "Body"
			sb.position = Vector3(pos.x, pos.y + 0.9 * sc, pos.z)
			cave.add_child(sb)
			sb.owner = r
			var col := CollisionShape3D.new()
			col.name = "Shape"
			var sh := BoxShape3D.new()
			sh.size = Vector3(3.0, 2.4, 3.0) * sc
			col.shape = sh
			sb.add_child(col)
			col.owner = r
		n += 1
	print("CV outcrops ", sites.size())
