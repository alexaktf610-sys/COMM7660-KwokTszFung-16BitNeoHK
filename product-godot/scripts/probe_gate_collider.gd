extends SceneTree
## Name the collider that stands across the open gateway, and print its box.
var a: Node3D
var frames := 0


func _initialize() -> void:
	var ps: PackedScene = load("res://scenes/world_baked.tscn")
	a = ps.instantiate() as Node3D
	root.add_child(a)


func _chain(n: Node) -> String:
	var s := String(n.name)
	var p := n.get_parent()
	while p != null and p != root:
		s = String(p.name) + "/" + s
		p = p.get_parent()
	return s


func _process(_d: float) -> bool:
	frames += 1
	if frames < 120:
		return false
	var space = a.get_world_3d().direct_space_state
	for y in [0.9, 1.2, 1.6]:
		var q := PhysicsRayQueryParameters3D.new()
		q.from = Vector3(0.0, y, -30.0)
		q.to = Vector3(0.0, y, -36.0)
		q.collide_with_areas = false
		var h: Dictionary = space.intersect_ray(q)
		if h.has("collider"):
			var c = h["collider"]
			var out := "G y=%.1f hit z=%.2f  %s" % [y, float(h["position"].z), _chain(c)]
			if c is CollisionObject3D:
				var owner_sb := c as Node3D
				for child in owner_sb.get_children():
					if child is CollisionShape3D and (child as CollisionShape3D).shape is BoxShape3D:
						var b := (child as CollisionShape3D).shape as BoxShape3D
						out += "  size=%s  at=%s" % [str(b.size), str((child as Node3D).global_position)]
			print(out)
		else:
			print("G y=%.1f  clear" % y)
	quit(0)
	return true
