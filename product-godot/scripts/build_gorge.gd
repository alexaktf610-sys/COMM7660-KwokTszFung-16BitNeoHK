extends SceneTree
## The landscape the bridge crosses: river gorge beneath it, the far hillside it lands on, and
## the mountain with its waterfall coming down beside the crossing.

var _rock: StandardMaterial3D
var _rock2: StandardMaterial3D
var _water: StandardMaterial3D
var _foam: StandardMaterial3D
var _root: Node3D


func _mat(col: String, rough := 0.95) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col)
	m.roughness = rough
	return m


func _box(size: Vector3, at: Vector3, mat: StandardMaterial3D, solid := false, nm := "Gorge") -> Node3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	mi.name = nm
	_root.add_child(mi)
	mi.owner = _root
	if solid:
		var sb := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		col.shape = sh
		sb.add_child(col)
		sb.position = at
		_root.add_child(sb)
		sb.owner = _root
	return mi


func _initialize() -> void:
	_rock = _mat("#3f4a3a")
	_rock2 = _mat("#4a5340")
	_water = _mat("#2f6b7a", 0.35)
	_foam = _mat("#cdd9d6", 0.6)

	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	_root = Node3D.new()
	_root.name = "Gorge"
	r.add_child(_root)
	_root.owner = r

	var b := r.get_node_or_null("SwingingBridge") as Node3D
	var base := b.position if b != null else Vector3(14.5, 5.86, 10.0)
	var offs := Vector3(111.0, 0.0, -55.0)
	var yaw := b.rotation.y if b != null else 0.0
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	print("BG bridge base ", base + offs, " yaw ", yaw, " fwd ", fwd)

	# far hillside: the bridge lands on this
	var far := base + fwd * 50.0
	_box(Vector3(46.0, 14.0, 40.0), far + Vector3(0.0, 5.86 - 7.0, 0.0), _rock2, true, "FarHillside")
	# a lighter top skin so it reads as ground, not a wall
	_box(Vector3(45.6, 0.3, 39.6), far + Vector3(0.0, 5.86 - 0.15, 0.0), _mat("#4e5b3c"), false, "FarGrass")

	# the gorge sides, running across the bridge rather than along it
	_box(Vector3(40.0, 12.0, 3.0), base - fwd * 3.0 + Vector3(0.0, -6.0, 0.0), _rock, true, "GorgeLip")
	# river bed, well below the sag
	_box(Vector3(40.0, 1.0, 60.0), base + fwd * 22.0 + Vector3(0.0, -14.0, 0.0), _rock, true, "RiverBed")
	# the river itself
	_box(Vector3(16.0, 0.35, 58.0), base + fwd * 22.0 + Vector3(0.0, -13.4, 0.0), _water, false, "River")

	# the mountain, beyond the river, with a face the waterfall runs down
	var mtn := base + fwd * 74.0 + Vector3(0.0, 0.0, 0.0)
	_box(Vector3(52.0, 26.0, 26.0), mtn + Vector3(0.0, -13.0 + 5.86, 0.0), _rock2, true, "Mountain")
	_box(Vector3(30.0, 16.0, 18.0), mtn + Vector3(0.0, -2.0 + 5.86, -10.0), _rock2, true, "MountainRidge")
	# the waterfall: beside the bridge, down the mountain face into the river
	var wf := base + fwd * 40.0 + Vector3(0.0, 0.0, 0.0)
	var top := 16.0
	var bottom := -13.0
	_box(Vector3(3.2, top - bottom, 0.6), wf + Vector3(0.0, (top + bottom) * 0.5, 0.0), _water, false, "Waterfall")
	# streaked face: thin pale columns for falling water
	for i in 5:
		var xo: float = -1.3 + float(i) * 0.65
		_box(Vector3(0.22, top - bottom - 1.0, 0.12),
			wf + Vector3(xo, (top + bottom) * 0.5, 0.34), _foam, false, "FallStreak")
	# foam where it lands
	_box(Vector3(6.0, 0.25, 5.0), wf + Vector3(0.0, bottom + 0.2, 1.6), _foam, false, "Foam")

	print("BG gorge children ", _root.get_child_count())
	var packed := PackedScene.new()
	print("BG pack ", packed.pack(r))
	print("BG save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)
