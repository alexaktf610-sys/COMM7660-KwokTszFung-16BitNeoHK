extends SceneTree
## Scatter trees and rocks over the hillside as FLAT painted meshes.
##
## Each prop is instantiated, its meshes are copied into plain MeshInstance3D nodes with vertex
## colours baked in, and the FBX instance is discarded. No imported-scene children survive, so
## nothing depends on ownership rules at save time — which is what silently ate the last three
## attempts at this.

const T_TALL := ["Tree_Pine_B", "Tree_Medium_A"]
const T_SMALL := ["Bush_Plain_A", "Plant_Leafy_A", "Sapling_A"]
const ROCKS := ["Rock_Boulder_A", "Rock_Medium_A", "Rock_Flat_A"]
const TREES := 320
const STONES := 130

const BARK := Color("#5C4033")
const TAN := Color("#8B6F47")
const GREY := Color("#9E9997")
const LEAF := Color("#86A873")
const OLIVE := Color("#6B7A3F")
const CANOPY := Color("#1B4332")
const MOSS := Color("#52796F")
const SUN := Color("#F0EAD6")

var _root: Node3D
var _terrain: MeshInstance3D
var _poly: Array = []


func _n(x: float, y: float, z: float) -> float:
	return clampf((sin(x * 3.1 + z * 1.7) + sin(y * 2.3 + x * 0.9)) * 0.25 + 0.5, 0.0, 1.0)


func _paint_mesh(src: ArrayMesh, is_bark: bool) -> ArrayMesh:
	var out := ArrayMesh.new()
	for si in src.get_surface_count():
		var arr: Array = src.surface_get_arrays(si)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var cols := PackedColorArray()
		cols.resize(vs.size())
		for i in vs.size():
			var v: Vector3 = vs[i]
			var t := _n(v.x, v.y, v.z)
			var up := clampf(nrm[i].y, 0.0, 1.0) if nrm.size() == vs.size() else 0.0
			var c: Color
			if is_bark:
				c = BARK.lerp(GREY, clampf(v.y * 0.35, 0.0, 0.5)).lerp(TAN, up * 0.35)
			else:
				c = CANOPY.lerp(OLIVE, t * 0.6).lerp(LEAF, up * 0.45)
				c = c.lerp(MOSS, (1.0 - up) * 0.25).lerp(SUN, clampf(up * t - 0.45, 0.0, 0.3))
			cols[i] = c
		arr[Mesh.ARRAY_COLOR] = cols
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


func _scatter_prop(name_in: String, at: Vector3, s_in: float, yaw: float,
		parent: Node3D) -> int:
	var ps: PackedScene = load("res://assets/woodland/%s.fbx" % name_in)
	if ps == null:
		return 0
	var inst: Node3D = ps.instantiate()
	root.add_child(inst)                      # needs a tree for get_aabb to be meaningful
	var made := 0
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if not (m.mesh is ArrayMesh):
			continue
		var bb: AABB = m.get_aabb()
		var thin: float = maxf(bb.size.x, bb.size.z)
		var is_bark: bool = String(m.name).to_lower().contains("trunk") \
			or (bb.size.y > thin * 1.8 and bb.size.y > 0.5)
		var flat := MeshInstance3D.new()
		flat.name = "%s_%s" % [name_in, String(m.name)]
		flat.mesh = _paint_mesh(m.mesh as ArrayMesh, is_bark)
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = Color.WHITE
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 0.92
		flat.material_override = mat
		# preserve the mesh's offset inside the model, then apply the instance transform
		flat.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(
			Vector3.ONE * s_in), at) * Transform3D(Basis.IDENTITY, m.global_position - inst.global_position)
		flat.transform.basis = Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * s_in)
		flat.position = at + Vector3(m.global_position.x - inst.global_position.x,
			m.global_position.y - inst.global_position.y,
			m.global_position.z - inst.global_position.z) * s_in
		flat.scale = Vector3.ONE * s_in
		parent.add_child(flat)
		flat.owner = _root
		made += 1
	inst.free()
	return made


func _initialize() -> void:
	_root = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(_root)
	for n in _root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is ArrayMesh:
			_root = _root  # terrain found below by size
	var holder := Node3D.new()
	holder.name = "Props"
	_root.add_child(holder)
	holder.owner = _root
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261130
	var lo := Vector3(98.0, 0, -88.0)
	var hi := Vector3(140.0, 0, -22.0)
	var t_count := 0
	var r_count := 0
	for i in TREES:
		var x: float = rng.randf_range(lo.x, hi.x)
		var z: float = rng.randf_range(lo.z, hi.z)
		if absf(z + 55.0) < 9.0 and x < 122.0:
			continue
		var y := _height_at(x, z)
		var nm: String = T_TALL[i % T_TALL.size()] if rng.randf() < 0.68 \
			else T_SMALL[i % T_SMALL.size()]
		t_count += _scatter_prop(nm, Vector3(x, y - 0.1, z), rng.randf_range(0.8, 1.7),
			rng.randf_range(0, 360), holder)
	for i in STONES:
		var x: float = rng.randf_range(lo.x, hi.x)
		var z: float = rng.randf_range(lo.z, hi.z)
		if absf(z + 55.0) < 6.0 and x < 122.0:
			continue
		var y := _height_at(x, z)
		r_count += _scatter_prop(ROCKS[i % ROCKS.size()], Vector3(x, y - 0.1, z),
			rng.randf_range(0.7, 1.6), rng.randf_range(0, 360), holder)
	print("SF flat meshes=%d  trees=%d rocks=%d" % [t_count + r_count, t_count, r_count])
	var packed := PackedScene.new()
	print("SF pack err", packed.pack(_root))
	print("SF save err", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	print("SF nodes", packed.get_state().get_node_count())


## Crude height: the trail's own climb, matching the terrain generator.
func _height_at(x: float, _z: float) -> float:
	return (x - 96.2) * (6.2 / 34.0)
