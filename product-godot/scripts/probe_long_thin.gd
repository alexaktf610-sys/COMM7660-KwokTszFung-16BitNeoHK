extends SceneTree

## Lists every long, thin piece of geometry in the built level, in world space.
##
## Written to answer one question without guessing: what are the bright horizontal lines
## that run the length of both walls at several heights? A line that spans the alley and is
## thin in y is either a ledge, a rail, a cable or a stretched quad, and the AABB says which
## by its exact size and position. Headless, ~5 s, no export:
##
##   godot --headless --script scripts/probe_long_thin.gd

const SCENE := "res://scenes/main.tscn"


func _initialize() -> void:
	var packed: PackedScene = load(SCENE)
	if packed == null:
		print("cannot load ", SCENE)
		quit(1)
		return
	var root := packed.instantiate()
	get_root().add_child(root)

	# let one frame run so builders that add children in _ready have done so
	await process_frame
	await process_frame

	var found: Array = []
	_walk(root, found)
	found.sort_custom(func(a, b): return a[0] > b[0])   # longest first
	print("long thin geometry (size.x > 2.5 and size.y < 0.35):")
	for row in found:
		print("  x %.2f  y %.2f  z %.2f   at (%6.2f, %5.2f, %7.2f)  %s" % [
			row[0], row[1], row[2], row[3], row[4], row[5], row[6]])
	print("total: ", found.size())
	quit()


func _walk(node: Node, found: Array) -> void:
	if node is MeshInstance3D and node.mesh != null:
		var aabb: AABB = node.get_aabb()
		var size := aabb.size.abs()
		if size.x > 2.5 and size.y < 0.35:
			found.append([size.x, size.y, size.z, node.global_position.x,
				node.global_position.y, node.global_position.z,
				"Mesh " + node.name + " " + str(node.mesh.get_class())])
	elif node is MultiMeshInstance3D and node.multimesh != null:
		var mm: MultiMesh = node.multimesh
		for i in range(mm.instance_count):
			var t: Transform3D = mm.get_instance_transform(i)
			var s: Vector3 = t.basis.get_scale().abs()
			if s.x > 2.5 and s.y < 0.35:
				found.append([s.x, s.y, s.z, t.origin.x, t.origin.y, t.origin.z, "Multi " + node.name])
	for child in node.get_children():
		_walk(child, found)
