extends SceneTree
## Add a highway to woodland.tscn, outside the new hillside.
##
## Coordinates are the SCENE's own (the woodland is placed at (111, 0, -55) at runtime, which the
## game applies to this scene). Measured against the hill: the plateau is flat at y 8.73 and its
## south edge is at scene z = 24 (world -31), with nothing beyond it. So the road abuts that edge
## at the plateau's own height and runs south, giving the hill somewhere to end instead of a void.

const ROAD_Y := 8.73          # the plateau's height, so stepping off is level
const ROAD_X := 75.0          # scene x, world 186
const ROAD_Z := 39.0          # scene z, world -16
const ROAD_LEN := 70.0
const ROAD_DEEP := 30.0


func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/woodland.tscn")
	var r: Node3D = scene.instantiate() as Node3D
	root.add_child(r)

	var old := r.get_node_or_null("Highway")
	if old != null:
		r.remove_child(old)
		old.free()
		print("HW removed the previous Highway node")

	var hw := Node3D.new()
	hw.name = "Highway"
	hw.position = Vector3.ZERO
	r.add_child(hw)
	hw.owner = r

	# carriageway: 70 x 0.6 x 30, top surface exactly at the plateau height
	_slab(hw, Vector3(ROAD_LEN, 0.6, ROAD_DEEP),
		Vector3(ROAD_X, ROAD_Y - 0.3, ROAD_Z), Color(0.17, 0.17, 0.18), true, r)

	# shoulder strips so the edge reads as a kerb rather than a cut slab
	for side in [-1.0, 1.0]:
		_slab(hw, Vector3(ROAD_LEN, 0.35, 2.0),
			Vector3(ROAD_X, ROAD_Y + 0.05, ROAD_Z + side * (ROAD_DEEP * 0.5 - 1.0)),
			Color(0.42, 0.40, 0.36), false, r)

	# centre dashes
	for i in 9:
		_slab(hw, Vector3(4.0, 0.06, 0.35),
			Vector3(ROAD_X - 32.0 + float(i) * 8.0, ROAD_Y + 0.04, ROAD_Z),
			Color(0.72, 0.70, 0.52), false, r)

	# crash barrier on the far side, which is where the drop is
	_slab(hw, Vector3(ROAD_LEN, 0.9, 0.3),
		Vector3(ROAD_X, ROAD_Y + 0.5, ROAD_Z + ROAD_DEEP * 0.5 - 0.3),
		Color(0.46, 0.47, 0.45), true, r)
	for i in 11:
		_slab(hw, Vector3(0.18, 1.0, 0.18),
			Vector3(ROAD_X - 33.0 + float(i) * 6.6, ROAD_Y + 0.5, ROAD_Z + ROAD_DEEP * 0.5 - 0.3),
			Color(0.38, 0.38, 0.36), false, r)

	# three wrecked cars, so the road reads as abandoned rather than new
	for i in 3:
		var cx := ROAD_X - 22.0 + float(i) * 20.0
		var cz := ROAD_Z + (7.0 if i % 2 == 0 else -7.0)
		_slab(hw, Vector3(4.4, 1.15, 1.95), Vector3(cx, ROAD_Y + 0.62, cz),
			Color(0.31, 0.17, 0.14), true, r)
		_slab(hw, Vector3(2.3, 0.85, 1.75), Vector3(cx - 0.3, ROAD_Y + 1.55, cz),
			Color(0.23, 0.13, 0.11), false, r)

	# one lamp post at each end, so the road has scale
	for side in [-1.0, 1.0]:
		_slab(hw, Vector3(0.22, 5.0, 0.22),
			Vector3(ROAD_X + side * 31.0, ROAD_Y + 2.5, ROAD_Z - ROAD_DEEP * 0.5 + 1.5),
			Color(0.34, 0.34, 0.33), true, r)

	var packed := PackedScene.new()
	print("HW pack ", packed.pack(r))
	print("HW save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	print("HW highway: ", ROAD_LEN, " x ", ROAD_DEEP, " at scene ", Vector3(ROAD_X, ROAD_Y, ROAD_Z),
		"  (world ", Vector3(ROAD_X + 111.0, ROAD_Y, ROAD_Z - 55.0), ")")
	quit(0)


func _slab(parent: Node3D, size: Vector3, pos: Vector3, col: Color, solid: bool, owner_node: Node) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.92
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	mi.owner = owner_node
	if solid:
		var body := StaticBody3D.new()
		body.position = pos
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)
		parent.add_child(body)
		body.owner = owner_node
		cs.owner = owner_node      # without this the shape is dropped when the scene is saved


func log_info(msg: String) -> void:
	print("HW ", msg)
