extends SceneTree
## Add trees and rocks to the hand-edited woodland scene WITHOUT touching its terrain or trail.
## Placement is by raycast against the scene's own colliders, so props land on the surface the
## artist moved, wherever he moved it to.

const T_TALL := ["Tree_Pine_B", "Tree_Medium_A"]
const T_SMALL := ["Bush_Plain_A", "Plant_Leafy_A", "Sapling_A"]
const ROCKS := ["Rock_Boulder_A", "Rock_Medium_A", "Rock_Flat_A"]
const TREES := 260
const STONES := 95

var _root: Node3D = null
var _scene: PackedScene = null
var _frames := 0


func _initialize() -> void:
	_scene = load("res://scenes/woodland.tscn")
	_root = _scene.instantiate() as Node3D
	root.add_child(_root)


func _material_for(name_in: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var tex: Texture2D = load("res://assets/woodland/%s_0.png" % name_in)
	if tex != null:
		m.albedo_texture = tex
	m.albedo_color = Color.WHITE
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.40
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 0.95
	return m


func _place(name_in: String, hit: Vector3, scale_in: float, yaw: float) -> void:
	var ps: PackedScene = load("res://assets/woodland/%s.fbx" % name_in)
	if ps == null:
		return
	var n: Node3D = ps.instantiate()
	n.position = hit
	n.rotation_degrees.y = yaw
	n.scale = Vector3.ONE * scale_in
	_root.add_child(n)
	n.owner = _root
	var mat := _material_for(name_in)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat


func _process(_d: float) -> bool:
	_frames += 1
	if _frames < 30:
		return false
	var space := root.get_world_3d().direct_space_state
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261129
	var placed := 0
	for i in TREES:
		var x: float = rng.randf_range(97.0, 141.0)
		var z: float = rng.randf_range(-90.0, -20.0)
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, 40.0, z), Vector3(x, -20.0, z))
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var p: Vector3 = hit.position
		# keep a clear corridor either side of the trail centre-line
		if absf(p.z - -55.0) < 7.0 and p.x < 120.0:
			continue
		if rng.randf() < 0.66:
			_place(T_TALL[i % T_TALL.size()], p, rng.randf_range(0.9, 1.6),
				rng.randf_range(0, 360))
		else:
			_place(T_SMALL[i % T_SMALL.size()], p, rng.randf_range(0.7, 1.3),
				rng.randf_range(0, 360))
		placed += 1
	var stones := 0
	for i in STONES:
		var x: float = rng.randf_range(97.0, 141.0)
		var z: float = rng.randf_range(-90.0, -20.0)
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, 40.0, z), Vector3(x, -20.0, z))
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		_place(ROCKS[i % ROCKS.size()], hit.position, rng.randf_range(0.7, 1.6),
			rng.randf_range(0, 360))
		stones += 1
	print("SCATTER trees=%d stones=%d" % [placed, stones])
	var packed := PackedScene.new()
	print("pack err", packed.pack(_root))
	print("save err", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	print("scene nodes", packed.get_state().get_node_count())
	return true
