extends SceneTree
## Instantiate the open area by itself and report what it built. No main.gd, no palette.

func _initialize() -> void:
	var scene: PackedScene = load("res://scripts/open_area.tscn") \
		if ResourceLoader.exists("res://scripts/open_area.tscn") else null
	var mod: Node3D = (load("res://scripts/open_area.gd") as GDScript).new()
	root.add_child(mod)
	var n: int = mod.call("build")
	print("children:", n)
	var probe: Array = []
	_collect(mod, probe)
	var xs: Array = []
	var zs: Array = []
	for q in probe:
		var mq := q as MeshInstance3D
		if mq.mesh == null:
			continue
		xs.append(mq.position.x)
		zs.append(mq.position.z)
	xs.sort()
	zs.sort()
	print("x range %.1f .. %.1f   z range %.1f .. %.1f" % [xs[0], xs[-1], zs[0], zs[-1]])
	var meshes: Array = []
	_collect(mod, meshes)
	print("meshes:", meshes.size())
	var lo := Vector3(1e9, 1e9, 1e9)
	var hi := Vector3(-1e9, -1e9, -1e9)
	for m in meshes:
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		lo = lo.min(a.position)
		hi = hi.max(a.position + a.size)
	print("bounds x %.1f..%.1f  y %.1f..%.1f  z %.1f..%.1f" % [
		lo.x, hi.x, lo.y, hi.y, lo.z, hi.z])
	# does the paving exist?
	var paved := false
	for m in meshes:
		var mi2 := m as MeshInstance3D
		if mi2.mesh is PlaneMesh:
			paved = (mi2.material_override as StandardMaterial3D) != null \
				and (mi2.material_override as StandardMaterial3D).albedo_texture != null
	print("paving textured:", paved)
	# what stands inside each shop?
	for st in [["north", 54.6, 61.6, -66.0, -60.5], ["south", 46.8, 54.0, -49.4, -44.0]]:
		var n2 := 0
		var tall := 0
		var goods := 0
		for m in meshes:
			var mi3 := m as MeshInstance3D
			if mi3.mesh == null:
				continue
			var a3: AABB = mi3.global_transform * mi3.get_aabb()
			var c3 := a3.position + a3.size * 0.5
			if c3.x < float(st[1]) - 0.5 or c3.x > float(st[2]) + 0.5:
				continue
			if c3.z < minf(float(st[3]), float(st[4])) - 0.5 or c3.z > maxf(float(st[3]), float(st[4])) + 0.5:
				continue
			n2 += 1
			if a3.size.y > 1.5:
				tall += 1
			if maxf(a3.size.x, maxf(a3.size.y, a3.size.z)) < 0.6:
				goods += 1
		print("%s: %d meshes, %d tall, %d small goods" % [st[0], n2, tall, goods])
	quit(0)


func _collect(node: Node, out: Array) -> void:
	for n in node.get_children():
		if n is MeshInstance3D:
			out.append(n)
		_collect(n, out)
