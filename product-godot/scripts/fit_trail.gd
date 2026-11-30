extends SceneTree
## Rebuild the extended stretch so it sits on the hillside: height sampled from the triangle
## under the tread (not the nearest vertex), and each tread pitched to the slope it crosses.

const RUN := 1.2


func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	# remove the previous extension
	var gone := 0
	for n in r.find_children("*", "", true, false):
		if String(n.name) == "TrailTread":
			n.get_parent().remove_child(n)
			gone += 1
	print("FT removed treads ", gone)
	# terrain triangles
	var terrain: MeshInstance3D = null
	var most := -1
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is ArrayMesh:
			var c: int = (mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
			if c > most:
				most = c
				terrain = mi
	if terrain == null:
		print("FT no terrain"); quit(1); return
	var verts: PackedVector3Array = (terrain.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var off := terrain.position
	# treads we are replacing, to know where the extension begins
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
	# bodies to remove near the old extension
	for n in r.find_children("*", "StaticBody3D", true, false):
		if String(n.name) == "TreadBody" and (n as Node3D).position.x > last.position.x + 0.5:
			n.get_parent().remove_child(n)
	var wood: StandardMaterial3D = load("res://assets/materials/trail_treads.tres")
	var pos := last.position
	var made := 0
	for i in 40:
		var nxt := pos + dir * RUN
		var rh = _sample(verts, off, nxt, dir)     # [height, pitch]
		if rh == null:
			print("FT ran out at ", nxt)
			break
		var y: float = rh[0]
		var pitch: float = rh[1]
		nxt.y = y + 0.03        # skin just proud of the ground
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.0, 0.06, RUN * 1.08)
		mi.mesh = bm
		if wood != null:
			mi.material_override = wood
		mi.position = nxt
		mi.rotation = Vector3(pitch, atan2(dir.x, dir.z), 0.0)
		mi.name = "TrailTread"
		r.add_child(mi)
		mi.owner = r
		var sb := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(3.0, 0.24, RUN * 1.08)
		col.shape = sh
		sb.add_child(col)
		sb.position = nxt + Vector3(0.0, -0.12, 0.0)
		sb.rotation = Vector3(pitch, atan2(dir.x, dir.z), 0.0)
		sb.name = "TreadBody"
		r.add_child(sb)
		sb.owner = r
		pos = nxt
		made += 1
	print("FT treads rebuilt ", made, " ending ", pos)
	var packed := PackedScene.new()
	print("FT pack ", packed.pack(r))
	print("FT save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)


## Height and pitch straight off the terrain triangle under (x,z), or null off the hill.
func _sample(verts: PackedVector3Array, off: Vector3, p: Vector3, dir: Vector3):
	var lx := p.x - off.x
	var lz := p.z - off.z
	var best := 1e12
	var hy := 0.0
	for tri in range(0, verts.size() - 2, 3):
		var a: Vector3 = verts[tri]
		var b: Vector3 = verts[tri + 1]
		var c: Vector3 = verts[tri + 2]
		var bary = _bary(lx, lz, a, b, c)
		if bary == null:
			continue
		var h: float = a.y * bary[0] + b.y * bary[1] + c.y * bary[2]
		var d: float = absf(h - (p.y - off.y))
		if d < best:
			best = d
			hy = h + off.y
	if best > 8.0:
		return null
	# pitch from the slope along the direction of travel
	var ahead := p + dir * 0.8
	var back := p - dir * 0.8
	var ha = _height_only(verts, off, ahead)
	var hb = _height_only(verts, off, back)
	if ha == null or hb == null:
		return [hy, 0.0]
	var pitch := atan2(float(ha) - float(hb), 1.6)
	return [hy, pitch]


func _height_only(verts: PackedVector3Array, off: Vector3, p: Vector3):
	var lx := p.x - off.x
	var lz := p.z - off.z
	var best := 1e12
	var hy = null
	for tri in range(0, verts.size() - 2, 3):
		var bary = _bary(lx, lz, verts[tri], verts[tri + 1], verts[tri + 2])
		if bary == null:
			continue
		var h: float = verts[tri].y * bary[0] + verts[tri + 1].y * bary[1] + verts[tri + 2].y * bary[2]
		var d: float = absf(h - (p.y - off.y))
		if d < best:
			best = d
			hy = h + off.y
	return hy


func _bary(px: float, pz: float, a: Vector3, b: Vector3, c: Vector3):
	var d := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
	if absf(d) < 1e-6:
		return null
	var u: float = ((b.z - c.z) * (px - c.x) + (c.x - b.x) * (pz - c.z)) / d
	var v: float = ((c.z - a.z) * (px - c.x) + (a.x - c.x) * (pz - c.z)) / d
	var w: float = 1.0 - u - v
	if u < -0.02 or v < -0.02 or w < -0.02:
		return null
	return [u, v, w]
