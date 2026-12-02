extends SceneTree
## Is the hand-built cycle actually reaching the bones? Instantiate a rigged NPC the way
## town_npcs does and report what it finds.
func _initialize() -> void:
	var ps: PackedScene = load("res://assets/npc/civ01.glb")
	var art: Node3D = ps.instantiate() as Node3D
	root.add_child(art)
	var skel := art.find_child("*Skeleton3D*", true, false) as Skeleton3D
	print("PW skeleton found: ", skel != null)
	if skel == null:
		for n in art.find_children("*", "Node3D", true, false):
			print("PW node ", n.name, " class ", n.get_class())
		quit(0); return
	print("PW path ", skel.get_path(), " bones ", skel.get_bone_count())
	var names: Array[String] = []
	for b in skel.get_bone_count():
		names.append(skel.get_bone_name(b))
	print("PW bone names: ", names)
	for want in ["thigh_L", "thigh_R", "arm_L", "shin_L", "hips", "chest"]:
		print("PW find_bone('", want, "') = ", skel.find_bone(want))
	var before := skel.get_bone_pose_rotation(skel.find_bone("thigh_L")) if skel.find_bone("thigh_L") >= 0 else Quaternion()
	NpcWalk.apply(skel, 1.2, 1.0, Vector3.FORWARD)
	var after := skel.get_bone_pose_rotation(skel.find_bone("thigh_L")) if skel.find_bone("thigh_L") >= 0 else Quaternion()
	print("PW thigh_L rotation before ", before, " after ", after, " changed ", before != after)
	quit(0)
