extends SceneTree
## What is at (-3.8, 0.8, -31)? The bake has nothing there, so it must be code-built.
var m: Node
var frames := 0


func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)


func _scan(n: Node, out: Array) -> void:
	if n is StaticBody3D:
		for c in n.get_children():
			if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
				var b := (c as CollisionShape3D).shape as BoxShape3D
				var at: Vector3 = (c as Node3D).global_position
				var half: Vector3 = b.size * 0.5
				if absf(at.x + 3.79) < half.x + 1.5 and absf(at.z + 31.05) < half.z + 1.5 \
						and at.y - half.y < 1.5 and at.y + half.y > 0.2:
					out.append("%s size=%s at=%s  z:[%.2f..%.2f] x:[%.2f..%.2f] y:[%.2f..%.2f]" % [
						String(n.name), str(b.size), str(at),
						at.z - half.z, at.z + half.z, at.x - half.x, at.x + half.x,
						at.y - half.y, at.y + half.y])
	for c2 in n.get_children():
		_scan(c2, out)


func _process(_d: float) -> bool:
	frames += 1
	if frames < 120:
		return false
	var found: Array = []
	_scan(m, found)
	print("K candidates: ", found.size())
	for f in found:
		print("K ", f)
	quit(0)
	return true
