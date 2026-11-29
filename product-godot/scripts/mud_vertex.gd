extends SceneTree
## The trail's mud texture survives in the editor and not in the export: the material points at
## a raw PNG, which the exported build cannot load as a texture. Paint the treads with vertex
## colours instead — no texture, nothing to lose.

const MUD := Color("#685842")
const DRY := Color("#7d6b4a")
const DARK := Color("#4a3d2b")
const LEAFY := Color("#5c6136")


func _n(x: float, z: float) -> float:
	return clampf((sin(x * 2.7 + z * 1.3) + sin(x * 0.9 - z * 2.1)) * 0.25 + 0.5, 0.0, 1.0)


func _paint(mi: MeshInstance3D) -> void:
	var src := mi.mesh as ArrayMesh
	if src == null:
		return
	var out := ArrayMesh.new()
	for si in src.get_surface_count():
		var arr: Array = src.surface_get_arrays(si)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var cols := PackedColorArray()
		cols.resize(vs.size())
		for i in vs.size():
			var v: Vector3 = vs[i]
			var t := _n(v.x, v.z)
			var c := MUD.lerp(DRY, t * 0.55)
			c = c.lerp(LEAFY, clampf(t - 0.62, 0.0, 0.35))
			c = c.lerp(DARK, clampf(0.25 - t, 0.0, 0.3))
			cols[i] = c
		arr[Mesh.ARRAY_COLOR] = cols
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color("#685842")
	mat.roughness = 0.97
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	for si in out.get_surface_count():
		out.surface_set_material(si, mat)
	mi.mesh = out
	mi.material_override = mat


func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var n := 0
	for node in r.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh is BoxMesh:
			var bm := mi.mesh as BoxMesh
			if absf(bm.size.x - 3.0) < 0.45 and bm.size.y < 0.2:
				_paint(mi)
				n += 1
	print("MV treads painted: ", n)
	var packed := PackedScene.new()
	print("MV pack err", packed.pack(r))
	print("MV save err", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
