extends SceneTree
## Run the real game for a few frames and count every node that looks like a rope bridge.

func _initialize() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.call("_ready") if false else null
	await process_frame
	await process_frame
	await process_frame
	var found: Array = []
	for n in _all(main):
		if String(n.name).contains("RopeBridge"):
			var p := (n as Node3D).global_position if n is Node3D else Vector3.ZERO
			found.append("%s@%.1f,%.1f,%.1f" % [n.name, p.x, p.y, p.z])
	print("CB bridges ", found.size())
	for f in found:
		print("CB ", f)
	quit(0)


func _all(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		out.append(c)
		out.append_array(_all(c))
	return out
