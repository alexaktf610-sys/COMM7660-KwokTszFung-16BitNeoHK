extends SceneTree
## Rest direction and hierarchy of each limb bone, so the cycle can target the right axis
## instead of assuming limbs point down their +Y.
func _initialize() -> void:
	var ps: PackedScene = load("res://assets/npc/civ01.glb")
	var art: Node3D = ps.instantiate() as Node3D
	root.add_child(art)
	var skel := art.find_child("*Skeleton3D*", true, false) as Skeleton3D
	if skel == null:
		print("PB no skeleton"); quit(0); return
	print("PB art scale ", art.scale, " skel scale ", skel.scale)
	for nm in ["hips", "chest", "thigh_L", "shin_L", "foot_L", "thigh_R", "arm_L", "fore_L"]:
		var i := skel.find_bone(nm)
		if i < 0:
			print("PB ", nm, " missing"); continue
		var rest := skel.get_bone_rest(i)
		var up: Vector3 = (rest.basis * Vector3.UP).normalized()
		print("PB ", nm, " idx ", i, " parent ", skel.get_bone_parent(i),
			" rest_origin ", rest.origin, " rest_+Y ", up)
	# where do the feet actually sit in world space at rest?
	for nm in ["foot_L", "foot_R"]:
		var i2 := skel.find_bone(nm)
		if i2 >= 0:
			print("PB ", nm, " global pose origin ", skel.get_bone_global_pose(i2).origin)
	quit(0)
