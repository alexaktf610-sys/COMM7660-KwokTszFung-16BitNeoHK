extends Node3D

var skel: Skeleton3D
var bones := {}

func _ready() -> void:
	var m = load("res://assets/character.glb").instantiate()
	add_child(m)
	skel = _find(m)
	for i in skel.get_bone_count():
		bones[skel.get_bone_name(i)] = i
	await get_tree().process_frame
	print("--- REST directions (world) ---")
	_dump()
	var down := Vector3.DOWN
	for b in ["arm_L", "arm_R", "fore_L", "fore_R", "thigh_L", "thigh_R"]:
		pose_dir(b, down)
	await get_tree().process_frame
	print("--- AFTER pose_dir(down) ---")
	_dump()
	print("AABB_BOTTOM ", _bottom(m))
	get_tree().quit()

func _dump() -> void:
	for b in ["arm_L", "arm_R", "thigh_L", "thigh_R", "shin_L", "foot_L"]:
		if not bones.has(b):
			print(b, " MISSING"); continue
		var idx: int = bones[b]
		var g: Transform3D = skel.get_bone_global_pose(idx)
		var dir: Vector3 = (g.basis * Vector3.UP).normalized()
		print("%-8s dir=(%.2f,%.2f,%.2f) head_y=%.2f" % [b, dir.x, dir.y, dir.z, g.origin.y])

func pose_dir(name: String, target: Vector3) -> void:
	var idx: int = bones[name]
	var parent_g := Basis()
	var parent: int = skel.get_bone_parent(idx)
	if parent >= 0:
		parent_g = skel.get_bone_global_pose(parent).basis
	var to_parent: Basis = parent_g.inverse()
	var t: Vector3 = (to_parent * target).normalized()
	var rest_dir: Vector3 = (skel.get_bone_rest(idx).basis * Vector3.UP).normalized()
	if rest_dir.dot(t) > 0.9999:
		skel.set_bone_pose_rotation(idx, Quaternion())
		return
	var axis: Vector3 = rest_dir.cross(t)
	if axis.length() < 0.0001:
		skel.set_bone_pose_rotation(idx, Quaternion())
		return
	skel.set_bone_pose_rotation(idx, Quaternion(axis.normalized(), rest_dir.angle_to(t)))

func _bottom(n: Node) -> float:
	var lo := 999.0
	for mi in _meshes(n):
		var b: AABB = mi.global_transform * mi.get_aabb()
		lo = minf(lo, b.position.y)
	return lo

func _meshes(n: Node) -> Array[MeshInstance3D]:
	var a: Array[MeshInstance3D] = []
	if n is MeshInstance3D:
		a.append(n)
	for c in n.get_children():
		a.append_array(_meshes(c))
	return a

func _find(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _find(c)
		if s != null:
			return s
	return null
