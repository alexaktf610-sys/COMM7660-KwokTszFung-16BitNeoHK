extends SceneTree
## Knock the corridor back to a natural dry-earth ochre: darker, slightly desaturated, with a
## little per-vertex variation so it does not read as a painted stripe.

const DIR := Vector3(0.955, 0.0, -0.30)
const LENGTH := 16.0
const HALF_W := 1.9
const FEATHER := 1.6
const OCHRE := "#A38B4E"     # sun-dried earth, well below the bright sand
const STRENGTH := 0.62       # how far to push toward it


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
	var arr: Array = (terrain.mesh as ArrayMesh).surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	if cols.size() != verts.size():
		print("TC no vertex colours to tone"); quit(1); return
	var start := Vector3(14.5 + 111.0, 0.0, 10.0 - 55.0)
	var dir := DIR.normalized()
	var ochre := Color(OCHRE)
	var n2 := 0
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
			t = 1.0 - (side - HALF_W) / FEATHER
		t = clampf(t, 0.0, 1.0) * clampf((LENGTH - along) / 3.0, 0.0, 1.0)
		var c: Color = cols[i]
		var pushed: Color = c.lerp(ochre, STRENGTH * t)
		# a touch of variation so it does not read as one flat pigment
		var wobble: float = sin(v.x * 1.7) * sin(v.z * 1.3) * 0.035
		pushed = Color(clampf(pushed.r + wobble, 0, 1), clampf(pushed.g + wobble, 0, 1),
			clampf(pushed.b + wobble * 0.6, 0, 1))
		cols[i] = pushed
		n2 += 1
	print("TC toned ", n2, " vertices")
	arr[Mesh.ARRAY_COLOR] = cols
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var vmat := StandardMaterial3D.new()
	vmat.vertex_color_use_as_albedo = true
	vmat.albedo_color = Color.WHITE
	vmat.roughness = 0.99
	vmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for si in out.get_surface_count():
		out.surface_set_material(si, vmat)
	terrain.mesh = out
	terrain.material_override = vmat
	var packed := PackedScene.new()
	print("TC pack ", packed.pack(r))
	print("TC save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	quit(0)
