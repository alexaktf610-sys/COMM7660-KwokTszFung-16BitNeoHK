extends SceneTree
## The hill as ONE closed solid: the deformed top surface, with side walls dropping straight
## down from its edges to a flat base. No separate box under a sheet.

const TOP_Y := 8.73
const X0 := 52.0
const X1 := 118.0
const Z_HALF := 22.0
const Z_MID := 4.73
const NX := 44
const NZ := 28
const DIP := 5.2
const DEPTH := 9.0
const BAND_Z := -80.0          # which slice of the hill the concave area occupies
const BAND_HALF := 14.0        # how wide that slice is
const SAND_CORE := 5.0         # full sand within this distance of the band centre
const SAND_FADE := 13.0        # sand fades out completely by here
const RAMP_X0 := -17.0         # left-hand picture edge of the hill
const RAMP_X1 := 27.0          # right-hand picture edge
const BASE := -9.0


func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	for nm in ["NewHillside", "NewHillside2"]:
		var old := r.get_node_or_null(nm)
		if old != null:
			r.remove_child(old)
	var holder := Node3D.new()
	holder.name = "NewHillside"
	holder.position = Vector3(0.0, TOP_Y, 0.0)
	holder.rotation.y = deg_to_rad(90.0)
	r.add_child(holder)
	holder.owner = r
	_load_palette(r)
	_build(holder, r)
	var packed := PackedScene.new()
	print("HS pack ", packed.pack(r))
	print("HS save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	var again: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	var h := again.get_node_or_null("NewHillside")
	var surf := h.get_node_or_null("HillSurface") as MeshInstance3D if h != null else null
	var shape := (h.get_node("HillBody/Shape") as CollisionShape3D) if h != null else null
	print("HS VERIFY mesh ", surf != null, " collider ", shape != null and shape.shape is ConcavePolygonShape3D,
		" faces ", (shape.shape as ConcavePolygonShape3D).get_faces().size() / 3 if shape != null and shape.shape is ConcavePolygonShape3D else 0)
	again.free()
	quit(0)


func _h(x: float, z: float) -> float:
	# Work in WORLD axes so "right" means right on screen, regardless of the hill's rotation.
	# The holder is turned 90 deg about Y, so local (x, z) maps to world (z, -x).
	var wx: float = z
	var wz: float = -x
	# the circled band: narrow across the view (world z), full width the other way
	var band: float = smoothstep(0.0, 1.0, 1.0 - absf(wz - BAND_Z) / BAND_HALF)
	# within that band, ease down toward the right-hand edge of the picture (world +x)
	var ramp: float = smoothstep(0.0, 1.0, (wx - RAMP_X0) / (RAMP_X1 - RAMP_X0))
	return -DEPTH * band * ramp


func _build(holder: Node3D, r: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(StandardMaterial3D.new())
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.98
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	# ---- top surface
	for i in NX:
		for j in NZ:
			var x0: float = X0 + float(i) / float(NX) * (X1 - X0)
			var x1: float = X0 + float(i + 1) / float(NX) * (X1 - X0)
			var z0: float = (Z_MID - Z_HALF) + float(j) / float(NZ) * (Z_HALF * 2.0)
			var z1: float = (Z_MID - Z_HALF) + float(j + 1) / float(NZ) * (Z_HALF * 2.0)
			_tri(st, Vector3(x0, _h(x0, z0), z0), Vector3(x0, _h(x0, z1), z1), Vector3(x1, _h(x1, z0), z0))
			_tri(st, Vector3(x1, _h(x1, z0), z0), Vector3(x0, _h(x0, z1), z1), Vector3(x1, _h(x1, z1), z1))
	# ---- four walls, dropping from the surface edge to the base
	for i in NX:
		var xa: float = X0 + float(i) / float(NX) * (X1 - X0)
		var xb: float = X0 + float(i + 1) / float(NX) * (X1 - X0)
		var zn: float = Z_MID - Z_HALF
		var zs: float = Z_MID + Z_HALF
		_wall(st, Vector3(xa, _h(xa, zn), zn), Vector3(xb, _h(xb, zn), zn), false)
		_wall(st, Vector3(xa, _h(xa, zs), zs), Vector3(xb, _h(xb, zs), zs), true)
	for j in NZ:
		var za: float = (Z_MID - Z_HALF) + float(j) / float(NZ) * (Z_HALF * 2.0)
		var zb: float = (Z_MID - Z_HALF) + float(j + 1) / float(NZ) * (Z_HALF * 2.0)
		_wall(st, Vector3(X0, _h(X0, za), za), Vector3(X0, _h(X0, zb), zb), false)
		_wall(st, Vector3(X1, _h(X1, za), za), Vector3(X1, _h(X1, zb), zb), true)
	# ---- base
	_quad(st, Vector3(X0, BASE, Z_MID - Z_HALF), Vector3(X1, BASE, Z_MID - Z_HALF),
		Vector3(X1, BASE, Z_MID + Z_HALF), Vector3(X0, BASE, Z_MID + Z_HALF))
	st.index()
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = "HillSurface"
	mi.mesh = mesh
	mi.material_override = mat
	holder.add_child(mi)
	mi.owner = r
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
	print("HS tris ", mesh.get_faces().size() / 3, " one solid from ", _h(X0, Z_MID), " to ", BASE)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for v in [a, b, c]:
		st.set_color(_col(v))
		st.add_vertex(v)


## The palette is sampled from the hillside before the bridge: for each point on the new
## hill we take the colour of the nearest vertex of the original terrain mesh.
var _sample_xz := PackedVector2Array()
var _sample_col := PackedColorArray()


func _load_palette(r: Node3D) -> void:
	var best: MeshInstance3D = null
	var most := -1
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is ArrayMesh and String(mi.name) != "HillSurface":
			var arrays: Array = (mi.mesh as ArrayMesh).surface_get_arrays(0)
			var vcount: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			if vcount > most and arrays[Mesh.ARRAY_COLOR] != null:
				most = vcount
				best = mi
	if best == null:
		print("HS palette: no source terrain, keeping flat green")
		return
	var a: Array = (best.mesh as ArrayMesh).surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var cs: PackedColorArray = a[Mesh.ARRAY_COLOR]
	for i in vs.size():
		_sample_xz.append(Vector2(vs[i].x, vs[i].z))
		_sample_col.append(cs[i])
	print("HS palette sampled from ", best.name, ": ", vs.size(), " vertices")


func _col(v: Vector3) -> Color:
	# same world axes as the height field (the holder is turned 90 deg about Y)
	var wz: float = -v.x
	# ---- the ground colour, scattered greens and browns
	var base := _ground_col(v)
	# ---- sand: narrow core, then a wide soft fade so the two colours mix into each other
	var dist: float = absf(wz - BAND_Z)
	var sand_w: float = 1.0 - smoothstep(SAND_CORE, SAND_FADE, dist)
	if sand_w <= 0.0:
		return base
	var h1: float = _hash01(v.x * 0.7 + v.z * 1.1)
	var sand: Color = Color("#a38b4e").lerp(Color("#e2ca76"), h1)
	var speck: float = _hash01(v.x * 3.1 - v.z * 2.3) * 0.10 - 0.05
	sand = Color(clampf(sand.r + speck, 0, 1), clampf(sand.g + speck, 0, 1), clampf(sand.b + speck, 0, 1))
	# dither the sand line itself, so the join is ragged like real ground, not a drawn edge
	var ragged: float = (_hash01(v.x * 2.7 + v.z * 4.1) - 0.5) * 0.22
	var w: float = clampf(sand_w + ragged * sand_w * (1.0 - sand_w) * 4.0, 0.0, 1.0)
	return base.lerp(sand, w)


func _ground_col(v: Vector3) -> Color:
	if _sample_xz.is_empty():
		return Color("#4e5b3c")
	# jitter the lookup a long way, so neighbouring vertices land on unrelated colours
	var jx: float = (_hash01(v.x * 1.7 + v.z * 0.9) - 0.5) * 46.0
	var jz: float = (_hash01(v.z * 1.3 - v.x * 2.1) - 0.5) * 46.0
	var px: float = v.x + X0 + jx
	var pz: float = v.z + Z_MID + jz
	var best_i := 0
	var best_d := INF
	for i in _sample_xz.size():
		var d: float = (px - _sample_xz[i].x) * (px - _sample_xz[i].x) + (pz - _sample_xz[i].y) * (pz - _sample_xz[i].y)
		if d < best_d:
			best_d = d
			best_i = i
	var c: Color = _sample_col[best_i]
	var shift: float = (_hash01(v.x * 5.3 + v.z * 3.7) - 0.5) * 0.14
	return Color(clampf(c.r + shift, 0, 1), clampf(c.g + shift * 0.9, 0, 1), clampf(c.b + shift * 0.6, 0, 1))


## Deterministic pseudo-random in 0..1 from a float, so the same vertex always gets the same
## colour — no drift between runs.
func _hash01(n: float) -> float:
	var x: float = sin(n * 12.9898) * 43758.5453
	return x - floor(x)


func _wall(st: SurfaceTool, a: Vector3, b: Vector3, flip: bool) -> void:
	var a2: Vector3 = Vector3(a.x, BASE, a.z)
	var b2: Vector3 = Vector3(b.x, BASE, b.z)
	if flip:
		_quad(st, a, b, b2, a2)
	else:
		_quad(st, b, a, a2, b2)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tri(st, a, b, c)
	_tri(st, a, c, d)
