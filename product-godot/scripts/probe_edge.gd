extends SceneTree
## Height of the hillside surface along its four edges, in the scene's own space, so the highway
## can meet the sandy slope instead of floating beside it.
var r: Node3D
var frames := 0
func _initialize() -> void:
	r = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 25:
		return false
	var hill := r.find_child("NewHillside", true, false) as Node3D
	if hill == null:
		print("PE2 no NewHillside"); quit(0); return true
	var bands := {"east x>200": [], "west x<170": [], "north z<-85": [], "south z>-30": []}
	for mi in hill.find_children("*", "MeshInstance3D", true, false):
		var m2 := (mi as MeshInstance3D).mesh
		if m2 == null:
			continue
		var xf := (mi as MeshInstance3D).global_transform
		for s in m2.get_surface_count():
			var arr := m2.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for v in verts:
				var w: Vector3 = xf * v
				if w.x > 200.0: bands["east x>200"].append(w)
				elif w.x < 170.0: bands["west x<170"].append(w)
				if w.z < -85.0: bands["north z<-85"].append(w)
				elif w.z > -30.0: bands["south z>-30"].append(w)
	for k in bands:
		var vs: Array = bands[k]
		if vs.is_empty():
			print("PE2 ", k, " none")
			continue
		var lo := 1e9
		var hi := -1e9
		var sum := 0.0
		for v in vs:
			lo = minf(lo, v.y); hi = maxf(hi, v.y); sum += v.y
		print("PE2 %-12s n=%4d  y %.2f .. %.2f  mean %.2f" % [k, vs.size(), lo, hi, sum / vs.size()])
	quit(0)
	return true
