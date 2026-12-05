extends SceneTree
## Where is the desk? For each roof item, look for a surface NEAR it (not just directly under) so
## the item can be placed on the furniture instead of hovering over the deck.
var m: Node
var frames := 0


func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)


func _process(_d: float) -> bool:
	frames += 1
	if frames < 150:
		return false
	var space := (m as Node3D).get_world_3d().direct_space_state
	for u in m.get("_use"):
		var p: Vector3 = u["pos"]
		if p.y < 5.0:
			continue
		var here := 0.0
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 3.0, p.z), Vector3(p.x, p.y - 3.0, p.z))
		q.collide_with_areas = false
		var h: Dictionary = space.intersect_ray(q)
		if not h.is_empty():
			here = float(h["position"].y)
		# best surface within 1.2 m, by height
		var best := here
		var bestd := 99.0
		for dz in [-1.2, -0.8, -0.4, 0.0, 0.4, 0.8, 1.2]:
			for dx in [-1.2, -0.8, -0.4, 0.0, 0.4, 0.8, 1.2]:
				var probe := Vector3(p.x + dx * 0.35, p.y + 3.0, p.z + dz * 0.35)
				var q2 := PhysicsRayQueryParameters3D.create(probe, Vector3(probe.x, p.y - 3.0, probe.z))
				q2.collide_with_areas = false
				var h2: Dictionary = space.intersect_ray(q2)
				if h2.is_empty():
					continue
				var sy := float(h2["position"].y)
				var d := Vector2(dx * 0.35, dz * 0.35).length()
				if sy > best + 0.05 and sy < p.y + 1.6 and d < bestd:
					best = sy
					bestd = d
		print("S %-9s item_y=%.3f here=%.3f nearby_high=%.3f at %.2fm" % [
			String(u.get("kind")), p.y, here, best, bestd])
	quit(0)
	return true
