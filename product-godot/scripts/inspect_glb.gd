extends SceneTree

func _init() -> void:
	var ps = load("res://assets/character.glb")
	print("PACKED ", ps)
	if ps == null:
		quit()
		return
	var inst = ps.instantiate()
	_walk(inst, 0)
	quit()

func _walk(n: Node, d: int) -> void:
	print(" ".repeat(d * 2), n.name, "  [", n.get_class(), "]")
	if n is Skeleton3D:
		var sk := n as Skeleton3D
		var names: Array[String] = []
		for i in sk.get_bone_count():
			names.append(sk.get_bone_name(i))
		print(" ".repeat(d * 2 + 2), "BONES ", names)
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		print(" ".repeat(d * 2 + 2), "AABB ", mi.get_aabb(), "  skin=", mi.skin != null)
	for c in n.get_children():
		_walk(c, d + 1)
