extends Node3D

func _ready() -> void:
	var m = load("res://assets/character.glb").instantiate()
	add_child(m)
	var ap := _find_ap(m)
	var sk := _find_skel(m)
	print("ROOT_NODE ", ap.root_node, "  SKEL ", sk.name if sk else "none")
	for n in ap.get_animation_list():
		var a: Animation = ap.get_animation(n)
		print("CLIP %-6s len=%.2f tracks=%d" % [n, a.length, a.get_track_count()])
		for t in mini(3, a.get_track_count()):
			print("   path=%s type=%d keys=%d" % [a.track_get_path(t), a.track_get_type(t), a.track_get_key_count(t)])
	print("BONES ", range(sk.get_bone_count()).map(func(i): return sk.get_bone_name(i)))
	var idx: int = -1
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).to_lower().contains("thigh"):
			idx = i
			break
	print("THIGH_INDEX ", idx, " name=", sk.get_bone_name(idx) if idx >= 0 else "-")
	if idx >= 0:
		print("THIGH before ", sk.get_bone_pose_rotation(idx))
		ap.play("Run")
		ap.seek(0.35, true)
		await get_tree().create_timer(0.3).timeout
		print("THIGH after  ", sk.get_bone_pose_rotation(idx), " playing=", ap.is_playing(), " cur=", ap.current_animation)
	get_tree().quit()

func _find_ap(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer: return n
	for c in n.get_children():
		var r := _find_ap(c)
		if r != null: return r
	return null

func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D: return n
	for c in n.get_children():
		var r := _find_skel(c)
		if r != null: return r
	return null
