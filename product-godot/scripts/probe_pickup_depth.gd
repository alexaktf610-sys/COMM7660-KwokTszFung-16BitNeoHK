extends SceneTree
## Are the pickups sitting ON their furniture or inside it? Usability is XZ distance, so an item
## sunk in a tabletop is still pickable and draws nothing — which is exactly what was reported.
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
	var use: Array = m.get("_use")
	print("S pickups=", use.size())
	for u in use:
		var p: Vector3 = u["pos"]
		# what is directly under the item?
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 6.0, p.z), Vector3(p.x, p.y - 3.0, p.z))
		q.collide_with_areas = false
		var hit: Dictionary = space.intersect_ray(q)
		var top: float = float(hit["position"].y) if not hit.is_empty() else NAN
		print("S %-9s item_y=%.3f  surface_y=%.3f  %s" % [
			String(u.get("kind")), p.y, top,
			"BURIED by %.3f" % (top - p.y) if not is_nan(top) and top > p.y + 0.01 else "ok"])
	quit(0)
	return true
