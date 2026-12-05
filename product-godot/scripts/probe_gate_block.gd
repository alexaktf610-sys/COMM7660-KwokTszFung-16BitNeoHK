extends SceneTree
## What stops her at z -31? Cast forward from her own position and name the collider.
var a: Node3D
var frames := 0


func _initialize() -> void:
	var ps: PackedScene = load("res://scenes/world_baked.tscn")
	a = ps.instantiate() as Node3D
	root.add_child(a)


func _process(_d: float) -> bool:
	frames += 1
	if frames < 120:
		return false
	var space = a.get_world_3d().direct_space_state
	print("C children=", a.get_child_count())
	if space == null:
		print("C no space")
		quit(0)
		return true
	for y in [0.5, 1.2, 2.0]:
		var q := PhysicsRayQueryParameters3D.new()
		q.from = Vector3(0.69, y, -30.0)
		q.to = Vector3(0.69, y, -36.0)
		q.collide_with_areas = false
		var h: Dictionary = space.intersect_ray(q)
		if h.has("collider"):
			var c = h["collider"]
			print("C y=%.1f  HIT z=%.2f  x=%.2f  collider=%s  parent=%s" % [
				y, float(h["position"].z), float(h["position"].x),
				String(c.name), String(c.get_parent().name)])
		else:
			print("C y=%.1f  clear through the doorway" % y)
	# and something standing in the doorway itself?
	for z in [-31.5, -32.0, -32.5, -33.0]:
		var q2 := PhysicsRayQueryParameters3D.new()
		q2.from = Vector3(0.69, 1.2, z)
		q2.to = Vector3(0.69, 1.2, z - 0.2)
		q2.collide_with_areas = false
		var h2: Dictionary = space.intersect_ray(q2)
		print("C at z=%.1f  %s" % [z, "blocked" if h2.has("collider") else "open"])
	quit(0)
	return true
