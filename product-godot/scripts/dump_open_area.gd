extends SceneTree
## Dump the procedurally built open area into an editable scene.
##
## The plaza has only ever existed at runtime: _build_free_roam() creates its boxes and
## building parts as children of Main, so the editor has nothing to show and nothing to drag.
## This builds exactly that function in headless Godot and saves the nodes it produced as
## res://scenes/open_area.tscn, which the editor CAN show.
##
## Run:  Godot --headless --path . --script scripts/dump_open_area.gd

func _own(n: Node, root: Node) -> void:
	for c in n.get_children():
		c.owner = root
		_own(c, root)

func _initialize() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		push_error("main.tscn did not load")
		quit(1)
		return
	var main: Node = packed.instantiate()
	root.add_child(main)      # _ready runs synchronously: the atlas and materials exist now

	var before: int = main.get_child_count()
	main.call("_build_free_roam", false)   # false = build it, do not load the scene we are writing
	var made: int = main.get_child_count() - before
	print("built ", made, " nodes")

	var holder := Node3D.new()
	main.add_child(holder)
	holder.name = "OpenArea"
	var count := 0
	# snapshot first: reparenting changes Main's child count under the loop
	var list: Array[Node] = []
	for i in range(before, main.get_child_count()):
		list.append(main.get_child(i))
	for nd in list:
		nd.reparent(holder, false)      # keep the transform the build gave it
		count += 1
	print("moved ", count, " nodes into OpenArea")

	# Name nodes by type and place. Godot numbers them @MeshInstance3D@2 otherwise, which is
	# unusable in the editor's tree when you are looking for one building.
	var seq := 0
	for nd in holder.get_children():
		seq += 1
		var tag := "node"
		if nd is StaticBody3D:
			tag = "solid"
		elif nd is MeshInstance3D:
			tag = "mesh"
		var p3: Vector3 = (nd as Node3D).position
		nd.name = "%s_%d_%.0f_%.0f" % [tag, seq, p3.x, p3.z]

	# PackedScene.pack only serialises nodes whose owner is the packed root — reparent alone
	# leaves owner null, which produced a 76-byte scene with no children.
	_own(holder, holder)

	# Centre the plaza on the origin so it is workable in the 3D view, and record where it
	# belongs as metadata on the root: the game reads that back and restores the world position,
	# so editing here cannot shift the level.
	var lo := Vector3(1e9, 0, 1e9)
	var hi := Vector3(-1e9, 0, -1e9)
	for nd in holder.get_children():
		var p3: Vector3 = (nd as Node3D).position
		lo = Vector3(minf(lo.x, p3.x), 0, minf(lo.z, p3.z))
		hi = Vector3(maxf(hi.x, p3.x), 0, maxf(hi.z, p3.z))
	var centre := Vector3((lo.x + hi.x) * 0.5, 0.0, (lo.z + hi.z) * 0.5)
	for nd in holder.get_children():
		(nd as Node3D).position -= centre
	holder.set_meta("world_offset", centre)
	print("centred by ", centre)

	var out := PackedScene.new()
	var err := out.pack(holder)
	if err != OK:
		push_error("pack failed: %d" % err)
		quit(1)
		return
	err = ResourceSaver.save(out, "res://scenes/open_area.tscn")
	print("save -> ", err, " (0 = OK)")
	quit(0 if err == OK else 1)
