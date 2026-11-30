extends SceneTree
## Paint the hillside palette in the corridor between the marked lines: no planks, just vertex
## colours on the terrain, blended at the edges so it fades into the surrounding ground.

const HEX := "#E2CA76"
const DIR := Vector3(0.955, 0.0, -0.30)
const LENGTH := 16.0
const HALF_W := 1.9
const FEATHER := 1.6


func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	# the planks I added are not wanted
	var killed := 0
	for n in _all(r):
		var nm := String(n.name)
		if nm.begins_with("SandTread") or nm.begins_with("SandBody") or nm.begins_with("@MeshInstance3D"):
			# only those carrying the sand material
			if n is MeshInstance3D:
				var mi := n as MeshInstance3D
				if mi.material_override != null and String(mi.material_override.resource_path).contains("trail_sand"):
					n.get_parent().remove_child(n)
					killed += 1
			elif n is StaticBody3D and (n as Node3D).position.x > 15.0:
				n.get_parent().remove_child(n)
				killed += 1
	print("PC removed planks ", killed)
	# terrain
	var terrain: MeshInstance3D = null
	var most := -1
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi2 := n as MeshInstance3D
		if mi2.mesh is ArrayMesh:
			var c: int = (mi2.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
			if c > most:
				most = c
				terrain = mi2
	var arr: Array = (terrain.mesh as ArrayMesh).surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	if cols.size() != verts.size():
		cols.resize(verts.size())
		for i in verts.size():
			cols[i] = Color("#4e5b3c")
	var sand := Color(HEX)
	# the corridor, in the terrain's own space (vertices are world-space already)
	var start := Vector3(14.5 + 111.0, 0.0, 10.0 - 55.0)
	var dir := DIR.normalized()
	var painted := 0
	for i in verts.size():
		var v: Vector3 = verts[i]
		var rel := Vector3(v.x - start.x, 0.0, v.z - start.z)
		var along := rel.dot(dir)
		if along < -1.0 or along > LENGTH:
			continue
		var side := absf(rel.dot(Vector3(-dir.z, 0.0, dir.x)))
		if side > HALF_W + FEATHER:
			continue
		var t := 1.0
		if side > HALF_W:
			t = 1.0 - (side - HALF_W) / FEATHER        # fade out at the edge
		t = clampf(t, 0.0, 1.0)
		t *= clampf((LENGTH - along) / 3.0, 0.0, 1.0)  # fade at the far end
		var base: Color = cols[i]
		cols[i] = base.lerp(sand, t)
		painted += 1
	print("PC vertices painted ", painted, " of ", verts.size())
	arr[Mesh.ARRAY_COLOR] = cols
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var vmat := StandardMaterial3D.new()
	vmat.vertex_color_use_as_albedo = true
	vmat.albedo_color = Color.WHITE
	vmat.roughness = 0.97
	vmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for si in out.get_surface_count():
		out.surface_set_material(si, vmat)
	terrain.mesh = out
	terrain.material_override = vmat
	var packed := PackedScene.new()
	print("PC pack ", packed.pack(r))
	print("PC save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)


func _all(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		out.append(c)
		out.append_array(_all(c))
	return out
