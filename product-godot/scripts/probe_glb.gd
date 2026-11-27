extends SceneTree
## Print the AABB of every GLB in assets/openarea so the builder can scale and place them
## against real dimensions instead of guessing.

func _initialize() -> void:
	for dir in ["res://assets/openarea/playground/", "res://assets/openarea/store/", "res://assets/openarea/"]:
		var d := DirAccess.open(dir)
		if d == null:
			continue
		d.list_dir_begin()
		var f := d.get_next()
		while f != "":
			if f.begins_with(".") :
				f = d.get_next()
				continue
			if f.ends_with(".glb"):
				var ps: PackedScene = load(dir + f)
				if ps == null:
					print("FAIL ", f)
				else:
					var inst: Node3D = ps.instantiate()
					var box := _walk_aabb(inst, Transform3D.IDENTITY)
					print("%-34s size=(%.2f, %.2f, %.2f)  min=(%.2f, %.2f, %.2f)" % [f, box.size.x,
						box.size.y, box.size.z, box.position.x, box.position.y, box.position.z])
					inst.free()
			f = d.get_next()
	quit()

func _walk_aabb(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out = t * (n as MeshInstance3D).mesh.get_aabb()
		first = false
	for c in n.get_children():
		var b := _walk_aabb(c, t)
		if b.size == Vector3.ZERO and b.position == Vector3.ZERO:
			continue
		if first:
			out = b
			first = false
		else:
			out = out.merge(b)
	return out
