extends SceneTree
## Rebuild the extension as a continuous track that follows the gradient: each tread pitched
## to the slope, spaced by exactly its own depth so neighbours touch, height averaged over the
## nearest few vertices so it does not jog.

const DEPTH := 1.35
const WIDTH := 3.0


func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var gone := 0
	for n in _all(r):
		var nm := String(n.name)
		if nm == "TrailTread" or nm == "TreadBody":
			n.get_parent().remove_child(n)
			gone += 1
	print("PT cleared ", gone)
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
	var pos := last.position
	var made := 0
	var pitch_lo := 999.0
	var pitch_hi := -999.0
	for i in 40:
		var nxt := pos + dir * DEPTH
		var h = _avg(verts, off, Vector3(nxt.x, 0.0, nxt.z))
		if h == null:
			print("PT edge at ", nxt)
			break
		var ahead = _avg(verts, off, Vector3(nxt.x + dir.x * DEPTH, 0.0, nxt.z + dir.z * DEPTH))
		var behind = _avg(verts, off, Vector3(nxt.x - dir.x * DEPTH, 0.0, nxt.z - dir.z * DEPTH))
		var pitch := 0.0
		if ahead != null and behind != null:
			pitch = atan2(float(ahead) - float(behind), DEPTH * 2.0)
		var y: float = float(h) + 0.05
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(WIDTH, 0.10, DEPTH * 1.02)
		mi.mesh = bm
		if wood != null:
			mi.material_override = wood
		mi.position = Vector3(nxt.x, y, nxt.z)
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
		sb.position = Vector3(nxt.x, y - 0.12, nxt.z)
		sb.rotation = mi.rotation
		sb.name = "TreadBody"
		r.add_child(sb)
		sb.owner = r
		pos = Vector3(nxt.x, y, nxt.z)
		pitch_lo = minf(pitch_lo, pitch)
		pitch_hi = maxf(pitch_hi, pitch)
		made += 1
	print("PT treads ", made, " pitch deg ", rad_to_deg(pitch_lo), " .. ", rad_to_deg(pitch_hi))
	var packed := PackedScene.new()
	print("PT pack ", packed.pack(r))
	print("PT save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)


func _all(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		out.append(c)
		out.append_array(_all(c))
	return out


## Height averaged over the three nearest vertices: follows the surface, no single-point jitter.
func _avg(verts: PackedVector3Array, off: Vector3, p: Vector3):
	var best: Array = []
	var lx := p.x - off.x
	var lz := p.z - off.z
	for v in verts:
		var dx: float = v.x - lx
		var dz: float = v.z - lz
		var d: float = dx * dx + dz * dz
		best.append([d, v.y + off.y])
	best.sort_custom(func(a, b): return a[0] < b[0])
	if best.size() < 3 or best[0][0] > 26.0:
		return null
	return (float(best[0][1]) + float(best[1][1]) + float(best[2][1])) / 3.0
