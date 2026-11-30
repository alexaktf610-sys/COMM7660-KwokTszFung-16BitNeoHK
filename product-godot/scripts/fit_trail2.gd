extends SceneTree
## Rebuild the extended stretch on the hillside using the nearest surface vertex for height
## and a two-point difference for pitch — simple, and it cannot silently sample the wrong
## triangle.

const RUN := 1.2


func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	# strip every previous extension tread and its body
	var gone := 0
	for n in _all(r):
		if String(n.name) == "TrailTread":
			n.get_parent().remove_child(n)
			gone += 1
	print("F2 removed treads ", gone)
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
	# the trail's last original tread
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
	for n in _all(r):
		if String(n.name) == "TreadBody" and (n as Node3D).position.x > last.position.x + 0.4:
			n.get_parent().remove_child(n)
	var wood: StandardMaterial3D = load("res://assets/materials/trail_treads.tres")
	var pos := last.position
	var made := 0
	for i in 40:
		var nxt := pos + dir * RUN
		var gh = _near(verts, off, nxt)
		if gh == null:
			print("F2 edge at ", nxt)
			break
		var gh2 = _near(verts, off, nxt + dir * 0.8)
		var pitch := 0.0
		if gh2 != null:
			pitch = atan2(float(gh2) - float(gh), 0.8)
		nxt.y = float(gh) + 0.04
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
		sh.size = Vector3(3.0, 0.26, RUN * 1.08)
		col.shape = sh
		sb.add_child(col)
		sb.position = nxt + Vector3(0.0, -0.13, 0.0)
		sb.rotation = mi.rotation
		sb.name = "TreadBody"
		r.add_child(sb)
		sb.owner = r
		pos = nxt
		made += 1
	print("F2 rebuilt ", made, " ending ", pos)
	var packed := PackedScene.new()
	print("F2 pack ", packed.pack(r))
	print("F2 save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)


func _all(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		out.append(c)
		out.append_array(_all(c))
	return out


## Height from the nearest surface vertex, or null if the point is far off the hill.
func _near(verts: PackedVector3Array, off: Vector3, p: Vector3):
	var best := 1e18
	var y = null
	var lx := p.x - off.x
	var lz := p.z - off.z
	for v in verts:
		var dx: float = v.x - lx
		var dz: float = v.z - lz
		var d: float = dx * dx + dz * dz
		if d < best:
			best = d
			y = v.y + off.y
	if best > 30.0:      # ~5.5 m from any vertex: the hill has run out
		return null
	return y
