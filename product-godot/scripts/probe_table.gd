extends SceneTree
## The table top is built by the code at DECK_Y + 0.78, and the items are placed at tabletop +
## half their own height. If they still float, the table in the build is not at that height.
## Print the actual AABB of the tabletop slab and of each table item.
var m: Node
var frames := 0


func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)


func _tallest_box(n: Node, out: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var aabb: AABB = (n as MeshInstance3D).get_aabb()
		var sz: Vector3 = aabb.size
		# the tabletop slab: 1.30 x 0.08 x 0.80
		if absf(sz.x - 1.30) < 0.12 and absf(sz.z - 0.80) < 0.12 and sz.y < 0.2:
			var g: Vector3 = (n as MeshInstance3D).global_transform.origin
			if absf(g.z + 27.9) < 2.0:
				out.append({"node": n, "top": g.y + sz.y * 0.5, "origin": g, "size": sz})
	for c in n.get_children():
		_tallest_box(c, out)


func _process(_d: float) -> bool:
	frames += 1
	if frames < 150:
		return false
	var boxes: Array = []
	_tallest_box(m, boxes)
	print("T tables found=", boxes.size())
	for b in boxes:
		print("T tabletop origin=", b["origin"], " size=", b["size"], " top=", b["top"])
	var deck: float = float(m.get("DECK_Y")) if m.get("DECK_Y") != null else -1.0
	print("T DECK_Y=", deck)
	for u in m.get("_use"):
		if not u.get("table", false):
			continue
		var nd = u["node"]
		if nd is Sprite3D:
			var sp := nd as Sprite3D
			var h: float = sp.texture.get_height() * sp.pixel_size if sp.texture else 0.0
			var gy: float = (sp as Node3D).global_position.y
			print("T %-9s y=%.3f h=%.3f bottom=%.3f top=%.3f" % [
				String(u.get("kind")), gy, h, gy - h * 0.5, gy + h * 0.5])
	quit(0)
	return true
