extends SceneTree
## What is actually sitting in the space just past the bridge deck? Ask the physics server.

var r: Node3D
var frames := 0


func _initialize() -> void:
	r = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)


func _process(_d: float) -> bool:
	frames += 1
	if frames < 4:
		return false
	var space: PhysicsDirectSpaceState3D = (r as Node3D).get_world_3d().direct_space_state
	var checks := [
		Vector3(53.5, 8.6, 4.73), Vector3(54.5, 8.5, 4.73), Vector3(55.5, 8.2, 4.73),
		Vector3(57.0, 8.0, 4.73), Vector3(60.0, 7.9, 4.73), Vector3(65.0, 7.9, 4.73),
		Vector3(70.0, 7.9, 4.73), Vector3(80.0, 7.9, 4.73), Vector3(95.0, 7.9, 4.73),
	]
	for pos in checks:
		var box := BoxShape3D.new()
		box.size = Vector3(0.8, 0.5, 0.8)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = box
		q.transform = Transform3D(Basis(), pos)
		q.collide_with_bodies = true
		var hits: Array = space.intersect_shape(q, 8)
		var names: Array = []
		for h in hits:
			var c: Object = h.get("collider")
			if c != null:
				names.append("%s(%s)" % [String(c.name), String(c.get_parent().name) if c.get_parent() != null else "?"])
		print("PB x=", pos.x, " y=", pos.y, " -> ", names.size(), " ", names)
	quit(0)
	return true
