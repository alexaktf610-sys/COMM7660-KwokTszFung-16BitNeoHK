extends SceneTree
## Trees scattered over the new hillside, standing straight: only yaw varies, never tilt.

const HILL_TOP := 8.73
const X0 := -17.0
const X1 := 27.0
const Z0 := -118.0
const Z1 := -52.0
const COUNT := 42
const BAND_Z := -80.0
const BAND_HALF := 16.0

const TREES := [
	"res://assets/trees/tree-branched.glb",
	"res://assets/trees/tree-conical.glb",
	"res://assets/trees/tree-oval.glb",
	"res://assets/trees/tree-round.glb",
	"res://assets/trees/tree-spreading.glb",
	"res://assets/trees/tree-vase.glb",
]

const BLOCKERS := [
	Vector3(3.0, 0.0, -101.0),    # cave
	Vector3(-13.0, 0.0, -109.0),  # outcrop 0
	Vector3(20.0, 0.0, -106.0),   # outcrop 1
	Vector3(5.0, 0.0, -120.0),    # outcrop 2
]


func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var old := r.get_node_or_null("Trees")
	if old != null:
		r.remove_child(old)
	var holder := Node3D.new()
	holder.name = "Trees"
	r.add_child(holder)
	holder.owner = r
	var rng := RandomNumberGenerator.new()
	rng.seed = 31415
	var made := 0
	var tries := 0
	while made < COUNT and tries < 900:
		tries += 1
		var x: float = rng.randf_range(X0 + 2.0, X1 - 2.0)
		var z: float = rng.randf_range(Z0 + 2.0, Z1 - 2.0)
		# keep off the sloped band and away from the rocks
		if absf(z - BAND_Z) < BAND_HALF:
			continue
		var blocked := false
		for b in BLOCKERS:
			if Vector2(x - b.x, z - b.z).length() < 11.0:
				blocked = true
				break
		if blocked:
			continue
		var ps := load(TREES[made % TREES.size()]) as PackedScene
		if ps == null:
			continue
		var t: Node3D = ps.instantiate() as Node3D
		t.name = "Tree%d" % made
		t.position = Vector3(x, HILL_TOP - 0.15, z)
		# upright: yaw only, no pitch or roll
		t.rotation = Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)
		t.scale = Vector3.ONE * rng.randf_range(1.25, 2.3)
		holder.add_child(t)
		t.owner = r
		# a slim trunk collider so you cannot walk through the base
		var sb := StaticBody3D.new()
		sb.name = "Tree%dTrunk" % made
		sb.position = Vector3(x, HILL_TOP + 1.6, z)
		holder.add_child(sb)
		sb.owner = r
		var col := CollisionShape3D.new()
		col.name = "Shape"
		var sh := CylinderShape3D.new()
		sh.radius = 0.42 * t.scale.x
		sh.height = 3.2
		col.shape = sh
		sb.add_child(col)
		col.owner = r
		made += 1
	print("TR trees ", made, " from ", tries, " tries")
	var packed := PackedScene.new()
	print("TR pack ", packed.pack(r))
	print("TR save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	var again: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	var h := again.get_node_or_null("Trees")
	var meshes := 0
	var tilted := 0
	if h != null:
		for n in h.get_children():
			if n is Node3D:
				var nd := n as Node3D
				if absf(nd.rotation.x) > 0.001 or absf(nd.rotation.z) > 0.001:
					tilted += 1
		meshes = h.get_child_count()
	print("TR VERIFY nodes ", meshes, " tilted ", tilted)
	again.free()
	quit(0)
