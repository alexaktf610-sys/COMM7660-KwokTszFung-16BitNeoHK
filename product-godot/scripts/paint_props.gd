extends SceneTree
## Paint the woodland props from the agreed palette, the same way the hillside is painted.
## No textures: the FBX atlases do not survive to the exported build, so colour lives in the
## mesh itself and cannot be lost.

const BARK := Color("#5C4033")
const TAN := Color("#8B6F47")
const GREY := Color("#9E9997")
const LEAF := Color("#86A873")
const OLIVE := Color("#6B7A3F")
const CANOPY := Color("#1B4332")
const MOSS := Color("#52796F")
const SUN := Color("#F0EAD6")

var _root: Node3D


func _n(x: float, y: float, z: float) -> float:
	return clampf((sin(x * 3.1 + z * 1.7) + sin(y * 2.3 + x * 0.9)) * 0.25 + 0.5, 0.0, 1.0)


func _paint(mi: MeshInstance3D, is_bark: bool) -> int:
	var src: ArrayMesh = mi.mesh as ArrayMesh
	if src == null:
		return 0
	# Shape test beats a name test: a trunk is tall and thin whatever the model calls it.
	var bb: AABB = mi.get_aabb()
	var thin: float = maxf(bb.size.x, bb.size.z)
	if bb.size.y > thin * 1.8 and bb.size.y > 0.5:
		is_bark = true
	var out := ArrayMesh.new()
	var total := 0
	# EVERY surface, not just the first: multi-surface models were rebuilt with surface 0 only,
	# which is why some pieces stayed white no matter how many times they were "painted".
	for si in src.get_surface_count():
		var arr: Array = src.surface_get_arrays(si)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var cols := PackedColorArray()
		cols.resize(vs.size())
		for i in vs.size():
			var v: Vector3 = vs[i]
			var t := _n(v.x, v.y, v.z)
			var up := 0.0
			if nrm.size() == vs.size():
				up = clampf(nrm[i].y, 0.0, 1.0)
			var c: Color
			if is_bark:
				c = BARK.lerp(GREY, clampf(v.y * 0.35, 0.0, 0.5))
				c = c.lerp(TAN, up * 0.35)
			else:
				c = CANOPY.lerp(OLIVE, t * 0.6)
				c = c.lerp(LEAF, up * 0.45)
				c = c.lerp(MOSS, (1.0 - up) * 0.25)
				c = c.lerp(SUN, clampf(up * t - 0.45, 0.0, 0.30))
			cols[i] = c
		arr[Mesh.ARRAY_COLOR] = cols
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		total += vs.size()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.92
	for si in out.get_surface_count():
		out.surface_set_material(si, mat)
	mi.mesh = out
	mi.material_override = mat
	mi.owner = _root
	return total


func _initialize() -> void:
	var ps: PackedScene = load("res://scenes/woodland.tscn")
	_root = ps.instantiate() as Node3D
	root.add_child(_root)
	var painted := 0
	var nodes := 0
	# Find the terrain first: it is the largest mesh in the scene and is already painted.
	var terrain: MeshInstance3D = null
	var most := -1
	for n in _root.find_children("*", "MeshInstance3D", true, false):
		var mm := n as MeshInstance3D
		if mm.mesh is ArrayMesh:
			var vc: int = (mm.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
			if vc > most:
				most = vc
				terrain = mm
	print("PP terrain is ", terrain.name if terrain else "none", " with ", most, " verts")
	# Paint every mesh that is not the terrain and not one of the trail's box treads. Props whose
	# FBX happens to have a single mesh as its ROOT are MeshInstance3D themselves, which the
	# earlier child-only walk skipped — those were the ones left white.
	for n in _root.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m == terrain or m.mesh == null:
			continue
		if m.mesh is BoxMesh:
			continue
		if not (m.mesh is ArrayMesh):
			continue
		var nm_low := String(m.name).to_lower()
		var is_bark: bool = nm_low.contains("trunk") or nm_low.contains("bark") \
			or nm_low.contains("stump") or nm_low.contains("log") or nm_low.contains("branch")
		painted += _paint(m, is_bark)
		nodes += 1
	print("PP painted %d vertices across %d meshes" % [painted, nodes])
	var packed := PackedScene.new()
	print("PP pack err", packed.pack(_root))
	print("PP save err", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	print("PP png refs left: ", str(ResourceLoader.exists("res://assets/woodland/Bark.png")))
