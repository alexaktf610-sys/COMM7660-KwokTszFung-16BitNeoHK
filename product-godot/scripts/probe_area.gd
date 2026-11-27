extends SceneTree
## Build the level and report every mesh standing in the open area, with its world AABB.
## Screenshots have been misleading all session; this is the ground truth.

func _initialize() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main: Node = packed.instantiate()
	root.add_child(main)
	main.call("_build_garden")            # builds the passage, the garden and the open area
	_report(main, Transform3D.IDENTITY, 0)
	quit()

func _report(n: Node, xf: Transform3D, depth: int) -> void:
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var box: AABB = t * (n as MeshInstance3D).mesh.get_aabb()
		var c := box.position + box.size * 0.5
		if c.x > 28.0 and c.x < 72.0 and c.z > -82.0 and c.z < -38.0:
			print("%-22s c=(%6.1f,%5.1f,%7.1f) s=(%5.1f,%5.1f,%5.1f)" % [
				String(n.name).substr(0, 22), c.x, c.y, c.z, box.size.x, box.size.y, box.size.z])
	for ch in n.get_children():
		_report(ch, t, depth + 1)
