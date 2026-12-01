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


func _col(v: Vector3) -> Color:
	var c := Color("#4e5b3c") if v.y > -0.8 else Color("#6b7a3f")
	var wob: float = sin(v.x * 1.3) * sin(v.z * 1.1) * 0.04
	return Color(clampf(c.r + wob, 0, 1), clampf(c.g + wob, 0, 1), clampf(c.b + wob, 0, 1))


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
