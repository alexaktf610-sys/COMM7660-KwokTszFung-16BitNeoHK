extends SceneTree
## The new hillside, built the same way as the original: take the terrain ArrayMesh (its exact
## vertices, colours and normals), deform it, and give it the same trimesh collider. Verified
## from the saved file — collider, verts, and its world position.

const X0 := 56.0
const DECK_Y := 8.73

var r: Node3D


func _initialize() -> void:
	r = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	for nm in ["NewHillside", "NewHillside2"]:
		var old := r.get_node_or_null(nm)
		if old != null:
			r.remove_child(old)
	# find the original terrain
	var terrain: MeshInstance3D = null
	var most := -1
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is ArrayMesh and not String(mi.name).contains("Hill"):
			var c: int = (mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
			if c > most:
				most = c
				terrain = mi
	if terrain == null:
		print("HC no source terrain"); quit(1); return
	var src: Array = (terrain.mesh as ArrayMesh).surface_get_arrays(0)
	var verts: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = src[Mesh.ARRAY_COLOR]
	var norms: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	var idx = src[Mesh.ARRAY_INDEX]
	print("HC source verts ", verts.size(), " colours ", cols.size(), " idx ", idx.size() if idx != null else -1)
	# deform: squash across, stretch along, and lift the far edge so it becomes a different hill
	var minx := 1e9
	for v in verts:
		minx = minf(minx, v.x)
	var out := PackedVector3Array()
	out.resize(verts.size())
	for i in verts.size():
		var v: Vector3 = verts[i]
		var t: float = (v.x - minx) / 44.0          # 0..1 across the source hill
		var y: float = v.y * (1.0 + t * 1.9)        # rises much more steeply toward the far side
		var x: float = (v.x - minx) * 1.55          # stretched along the crossing
		var z: float = v.z * 1.15
		out[i] = Vector3(x, y, z)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = out
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_NORMAL] = norms
	if idx != null:
		arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	# same material treatment as the original: vertex colours, double sided, matte
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.98
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, mat)
	var holder := Node3D.new()
	holder.name = "NewHillside2"
	holder.position = Vector3(48.0, DECK_Y - 1.0, 0.0)
	r.add_child(holder)
	holder.owner = r
	var mi := MeshInstance3D.new()
	mi.name = "HillSurface"
	mi.mesh = mesh
	mi.material_override = mat
	holder.add_child(mi)
	mi.owner = r
	# collider built from the same faces, exactly like the original hill's
	var sb := StaticBody3D.new()
	sb.name = "HillBody"
	holder.add_child(sb)
	sb.owner = r
	var col := CollisionShape3D.new()
	col.name = "Shape"
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(mesh.get_faces())
	col.shape = sh
	sb.add_child(col)
	col.owner = r
	print("HC holder at ", holder.position, " faces ", mesh.get_faces().size() / 3)
	# trees and rocks, same donor meshes
	var trees: Array = []
	var rocks: Array = []
	for n2 in r.find_children("*", "MeshInstance3D", true, false):
		var d := n2 as MeshInstance3D
		if d.mesh == null:
			continue
		var nm2 := String(d.name)
		if nm2.begins_with("tree-"):
			trees.append(d.mesh)
		elif nm2.begins_with("rock"):
			rocks.append(d.mesh)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	var made := 0
	for i in 40:
		var x: float = rng.randf_range(2.0, 62.0)
		var z: float = rng.randf_range(-30.0, 30.0)
		var t2: float = clampf(x / 62.0, 0.0, 1.0)
		var y: float = 6.0 * (0.2 + t2 * 1.6)
		var is_tree := (i % 3) != 2
		var m2 := MeshInstance3D.new()
		m2.mesh = trees[rng.randi() % trees.size()] if is_tree and not trees.is_empty() else (rocks[rng.randi() % rocks.size()] if not rocks.is_empty() else trees[0])
		m2.position = Vector3(x, y, z)
		m2.rotation_degrees.y = rng.randf_range(0, 360)
		m2.scale = Vector3.ONE * rng.randf_range(0.9, 1.5)
		m2.name = ("NTree%d" % made) if is_tree else ("NRock%d" % made)
		holder.add_child(m2)
		m2.owner = r
		made += 1
	print("HC scattered ", made)
	var packed := PackedScene.new()
	print("HC pack ", packed.pack(r))
	print("HC save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	# verify from the file
	var again: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	var h2 := again.get_node_or_null("NewHillside2")
	if h2 == null:
		print("HC VERIFY: hillside missing")
	else:
		var body := h2.get_node_or_null("HillBody")
		var shape := body.get_node_or_null("Shape") as CollisionShape3D if body != null else null
		var ok: bool = shape != null and shape.shape is ConcavePolygonShape3D
		var faces: int = (shape.shape as ConcavePolygonShape3D).get_faces().size() / 3 if ok else 0
		print("HC VERIFY pos ", (h2 as Node3D).position, " collider ", ok, " faces ", faces)
	again.free()
	quit(0)
