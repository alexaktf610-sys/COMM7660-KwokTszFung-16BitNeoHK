extends SceneTree
## Extend the trail as a continuous pitched track, using bilinear height on the terrain's
## regular grid. Refuses to save if the gradient comes out implausible.

const DEPTH := 1.35
const WIDTH := 3.0


func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var terrain: MeshInstance3D = null
	var most := -1
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is ArrayMesh:
			var c: int = (mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
			if c > most:
				most = c
				terrain = mi
	var verts: PackedVector3Array = (terrain.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var off := terrain.position
	# grid extent and spacing
	var mn := Vector3(1e9, 0, 1e9)
	var mx := Vector3(-1e9, 0, -1e9)
	for v in verts:
		mn.x = minf(mn.x, v.x); mn.z = minf(mn.z, v.z)
		mx.x = maxf(mx.x, v.x); mx.z = maxf(mx.z, v.z)
	var step := 2.0
	print("TG grid ", mn.x, "..", mx.x, " ", mn.z, "..", mx.z)
	var treads: Array = []
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi2 := n as MeshInstance3D
		if mi2.mesh is BoxMesh:
			var bm := mi2.mesh as BoxMesh
			if absf(bm.size.x - 3.0) < 0.45 and bm.size.y < 0.2 and bm.size.z < 2.4:
				treads.append(mi2)
	treads.sort_custom(func(a, b): return (a as Node3D).position.x < (b as Node3D).position.x)
	var last: Node3D = treads[treads.size() - 1]
	var prev: Node3D = treads[treads.size() - 2]
	var dir := (last.position - prev.position)
	dir.y = 0.0
	dir = dir.normalized()
	var wood: StandardMaterial3D = load("res://assets/materials/trail_treads.tres")
	# build into a list first, sanity-check, then commit
	var plan: Array = []
	var pos := last.position
	for i in 40:
		var nxt := pos + dir * DEPTH
		var h1 = _bilinear(verts, step, Vector3(nxt.x + 111.0 - dir.x * DEPTH * 0.5, 0, nxt.z - 55.0 - dir.z * DEPTH * 0.5))
		var h2 = _bilinear(verts, step, Vector3(nxt.x + 111.0 + dir.x * DEPTH * 0.5, 0, nxt.z - 55.0 + dir.z * DEPTH * 0.5))
		if h1 == null or h2 == null:
			break
		var pitch := atan2(float(h2) - float(h1), DEPTH)
		var y: float = (float(h1) + float(h2)) * 0.5 + 0.05
		plan.append([Vector3(nxt.x, y, nxt.z), pitch])
		pos = Vector3(nxt.x, y, nxt.z)
	print("TG planned ", plan.size())
	if plan.size() < 4:
		print("TG too few, aborting"); quit(1); return
	var lo := 99.0
	var hi := -99.0
	for e in plan:
		lo = minf(lo, rad_to_deg(float(e[1])))
		hi = maxf(hi, rad_to_deg(float(e[1])))
	print("TG pitch deg ", lo, " .. ", hi)
	if hi - lo > 30.0 or absf(lo) > 40.0 or absf(hi) > 40.0:
		print("TG gradient implausible, NOT SAVING"); quit(1); return
	for e in plan:
		var p: Vector3 = e[0]
		var pitch: float = e[1]
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(WIDTH, 0.10, DEPTH * 1.02)
		mi.mesh = bm
		if wood != null:
			mi.material_override = wood
		mi.position = p
		mi.rotation = Vector3(pitch, atan2(dir.x, dir.z), 0.0)
		mi.name = "TrailTread"
		r.add_child(mi)
		mi.owner = r
		var sb := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(WIDTH, 0.26, DEPTH * 1.02)
		col.shape = sh
		sb.add_child(col)
		sb.position = p - Vector3(0.0, 0.12, 0.0)
		sb.rotation = mi.rotation
		sb.name = "TreadBody"
		r.add_child(sb)
		sb.owner = r
	print("TG committed ", plan.size())
	var packed := PackedScene.new()
	print("TG pack ", packed.pack(r))
	print("TG save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)


## Bilinear height on the grid, or null outside it.
func _bilinear(verts: PackedVector3Array, step: float, p: Vector3):
	var best := 1e18
	var y = null
	for v in verts:
		var dx: float = absf(v.x - p.x)
		var dz: float = absf(v.z - p.z)
		if dx > step or dz > step:
			continue
		var w: float = (1.0 - dx / step) * (1.0 - dz / step)
		if w > 0.0:
			best = minf(best, 1.0 - w)
			y = v.y if y == null else lerpf(float(y), v.y, w * 0.5)
	if y == null:
		return null
	return y
