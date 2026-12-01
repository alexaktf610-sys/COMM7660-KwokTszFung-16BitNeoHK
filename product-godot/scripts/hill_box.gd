extends SceneTree
## Replace the sculpted hill with a plain flat box: a rectangular plateau whose top is level
## with the bridge deck at its far end, with a matching box collider.

const TOP_Y := 8.73          # bridge deck height at the far end
const X0 := 52.0
const X1 := 118.0
const Z_HALF := 22.0
const Z_MID := 4.73
const THICK := 8.0

func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	for nm in ["NewHillside", "NewHillside2"]:
		var old := r.get_node_or_null(nm)
		if old != null:
			r.remove_child(old)
	var holder := Node3D.new()
	holder.name = "NewHillside"
	r.add_child(holder)
	holder.owner = r
	var size := Vector3(X1 - X0, THICK, Z_HALF * 2.0)
	var centre := Vector3((X0 + X1) * 0.5, TOP_Y - THICK * 0.5, Z_MID)
	# the flat surface
	var mi := MeshInstance3D.new()
	mi.name = "HillSurface"
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#4e5b3c")
	mat.roughness = 0.98
	mi.material_override = mat
	mi.position = centre
	holder.add_child(mi)
	mi.owner = r
	# its collider, same box
	var sb := StaticBody3D.new()
	sb.name = "HillBody"
	sb.position = centre
	holder.add_child(sb)
	sb.owner = r
	var col := CollisionShape3D.new()
	col.name = "Shape"
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	sb.add_child(col)
	col.owner = r
	print("HB box size ", size, " centre ", centre, " top ", TOP_Y)
	var packed := PackedScene.new()
	print("HB pack ", packed.pack(r))
	print("HB save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	# verify from the file
	var again: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	var h := again.get_node_or_null("NewHillside")
	var body := h.get_node_or_null("HillBody") if h != null else null
	var shape := body.get_node_or_null("Shape") as CollisionShape3D if body != null else null
	var ok: bool = shape != null and shape.shape is BoxShape3D
	var ssize: Vector3 = (shape.shape as BoxShape3D).size if ok else Vector3.ZERO
	var surf := h.get_node_or_null("HillSurface") as MeshInstance3D if h != null else null
	var top: float = (surf.position.y + (surf.mesh as BoxMesh).size.y * 0.5) if surf != null else 0.0
	print("HB VERIFY collider ", ok, " size ", ssize, " surface top ", top)
	again.free()
	quit(0)
