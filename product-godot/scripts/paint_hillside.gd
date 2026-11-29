extends SceneTree
## Paint the hillside with vertex colours from the agreed palette. Vertex colours rather than a
## texture: no UV work, no tiling seams, and it survives the mesh being regenerated.

const DEEP := Color("#1f1603")     # crevices and the base
const EARTH := Color("#31260c")    # bare earth
const MUD := Color("#5c4433")      # damp soil
const MOSS := Color("#6B7A3F")     # moss on the flats
const DRY := Color("#7a7c4e")      # dry grass uphill


func _n(x: float, z: float) -> float:
	return (sin(x * 0.31 + z * 0.17) + sin(x * 0.11 - z * 0.29) * 1.4
		+ sin(x * 0.63 + z * 0.41) * 0.6) * 0.22 + 0.5


func _colour_at(x: float, y: float, z: float, slope: float) -> Color:
	var t := clampf(_n(x, z), 0.0, 1.0)
	var h := clampf((y + 1.0) / 8.0, 0.0, 1.0)
	var c: Color
	if t < 0.34:
		c = EARTH.lerp(MUD, t / 0.34)
	elif t < 0.66:
		c = MUD.lerp(MOSS, (t - 0.34) / 0.32)
	else:
		c = MOSS.lerp(DRY, (t - 0.66) / 0.34)
	# steeper ground shows bare soil; hollows go dark
	c = c.lerp(EARTH, clampf(slope * 1.6, 0.0, 0.55))
	c = c.lerp(DRY, h * 0.22)
	c = c.lerp(DEEP, clampf((0.35 - h) * 1.1, 0.0, 0.45))
	return c


func _initialize() -> void:
	var ps: PackedScene = load("res://scenes/woodland.tscn")
	var rootn: Node3D = ps.instantiate() as Node3D
	root.add_child(rootn)
	var terrain: MeshInstance3D = null
	for c in rootn.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is ArrayMesh:
			terrain = c as MeshInstance3D
	if terrain == null:
		print("PAINT no terrain")
		quit(1)
		return
	var old: ArrayMesh = terrain.mesh
	var arr: Array = old.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols := PackedColorArray()
	cols.resize(vs.size())
	for i in vs.size():
		var v: Vector3 = vs[i]
		if v.y < -7.0:
			cols[i] = DEEP                       # the skirt faces
			continue
		# local slope from the two neighbours on the grid row
		var slope := 0.0
		if i + 1 < vs.size():
			var d: Vector3 = vs[i + 1] - v
			if Vector2(d.x, d.z).length() > 0.01:
				slope = absf(d.y) / Vector2(d.x, d.z).length()
		cols[i] = _colour_at(v.x, v.y, v.z, slope)
	arr[Mesh.ARRAY_COLOR] = cols
	var nm := ArrayMesh.new()
	nm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.97
	nm.surface_set_material(0, mat)
	terrain.mesh = nm
	var packed := PackedScene.new()
	print("PAINT pack err", packed.pack(rootn))
	print("PAINT save err", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	print("PAINT vertices painted", cols.size())
