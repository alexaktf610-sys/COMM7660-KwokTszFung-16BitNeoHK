extends SceneTree
## What is at z -31? List every StaticBody3D whose box overlaps the band she stops in.
var a: Node3D
var frames := 0


func _initialize() -> void:
	var ps: PackedScene = load("res://scenes/world_baked.tscn")
	a = ps.instantiate() as Node3D
	root.add_child(a)


func _scan(n: Node, out: Array) -> void:
	if n is StaticBody3D:
		var body := n as StaticBody3D
		for c in body.get_children():
			if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
				var b := (c as CollisionShape3D).shape as BoxShape3D
				var at: Vector3 = (c as Node3D).global_position
				# boxes that sit in the alley->gate band, at body height
				if at.y + b.size.y * 0.5 > 0.2 and at.y - b.size.y * 0.5 < 2.6 \
						and at.z + b.size.z * 0.5 > -32.0 and at.z - b.size.z * 0.5 < -29.5 \
						and absf(at.x) < 6.0:
					out.append("%s  box=%s at=%s  z:[%.2f..%.2f] x:[%.2f..%.2f] y:[%.2f..%.2f]" % [
						String(body.name), str(b.size), str(at),
						at.z - b.size.z * 0.5, at.z + b.size.z * 0.5,
						at.x - b.size.x * 0.5, at.x + b.size.x * 0.5,
						at.y - b.size.y * 0.5, at.y + b.size.y * 0.5])
	for c2 in n.get_children():
		_scan(c2, out)


func _process(_d: float) -> bool:
	frames += 1
	if frames < 120:
		return false
	var found: Array = []
	_scan(a, found)
	print("Z bodies in the band: ", found.size())
	for f in found:
		print("Z ", f)
	quit(0)
	return true
