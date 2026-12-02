extends SceneTree
## Plant a fake pebble slab and a fake pebble floor on the world, run the sweep, and check that it
## took the slab and left the floor. Otherwise the guard is untested.
var m: Node
var frames := 0
var made := false
func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 90:
		return false
	m.call("_ensure_garden")
	if frames < 150:
		return false
	if not made:
		made = true
		var tex: Texture2D = load("res://assets/textures/pebbles_round_s42.png")
		for spec in [["fake_slab", Vector3(2.0, 3.0, 2.0), Vector3(60.0, 1.5, -55.0)],
				["fake_floor", Vector3(6.0, 0.2, 6.0), Vector3(60.0, 0.1, -60.0)]]:
			var mi := MeshInstance3D.new()
			mi.name = spec[0]
			var bm := BoxMesh.new()
			bm.size = spec[1]
			mi.mesh = bm
			var mm := StandardMaterial3D.new()
			mm.albedo_texture = tex
			mi.material_override = mm
			mi.position = spec[2]
			m.add_child(mi)
		print("PSW planted a 2x3x2 pebble slab and a 6x0.2x6 pebble floor")
		return false
	if frames == 160:
		m.call("_drop_pebble_slabs")
		return false
	if frames == 175:
		var slab := m.get_node_or_null("fake_slab")
		var floor_node := m.get_node_or_null("fake_floor")
		print("PSW after sweep: slab ", "GONE" if slab == null else "STILL THERE",
			" | floor ", "GONE" if floor_node == null else "KEPT")
		quit(0)
		return true
	return false
