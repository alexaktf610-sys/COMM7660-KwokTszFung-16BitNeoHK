extends SceneTree
## List every large collider and the height of its top surface. A walkable floor that is not
## at y ~0 is exactly the invisible step the player keeps hitting.

var main: Node = null
var frames := 0
var built := false

func _initialize() -> void:
	var ps: PackedScene = load("res://scenes/main.tscn")
	main = ps.instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 20 and not built:
		main.call("_ensure_garden")
		built = true
		return false
	if frames < 80:
		return false
	print("PROBE  top_y   size(x,y,z)              pos")
	var n := 0
	var slabs: Array = []
	_scan(main, slabs)
	for sb in slabs:
		var b := sb as StaticBody3D
		for c in b.get_children():
			if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
				var sh := (c as CollisionShape3D).shape as BoxShape3D
				var top: float = b.global_position.y + sh.size.y * 0.5
				# walkable floor: wide and flat
				if sh.size.x > 3.0 and sh.size.z > 3.0 and sh.size.y < 1.0:
					n += 1
					if n < 26:
						print("PROBE %7.3f  %s  %s" % [top,
							str(sh.size).pad_decimals(2), str(b.global_position).pad_decimals(1)])
	print("PROBE floors:", n)
	return true

func _scan(node: Node, out: Array) -> void:
	for c in node.get_children():
		if c is StaticBody3D:
			out.append(c)
		_scan(c, out)
