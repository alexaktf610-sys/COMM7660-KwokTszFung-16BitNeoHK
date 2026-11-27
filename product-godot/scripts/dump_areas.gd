extends SceneTree
## Write the garden, the passage and the open area out as real scenes so they can be opened in
## the editor. They are built by main.gd at runtime, which is why the editor shows an empty
## level: nothing exists until the game runs.
##
## Run:  Godot --headless --path . --script scripts/dump_areas.gd

func _own(n: Node, root: Node) -> void:
	for c in n.get_children():
		c.owner = root
		_own(c, root)


func _finish(holder: Node3D, path: String) -> void:
	_own(holder, holder)
	var ps := PackedScene.new()
	var err := ps.pack(holder)
	if err != OK:
		push_error("pack failed %d for %s" % [err, path])
		return
	err = ResourceSaver.save(ps, path)
	print("saved ", path, " nodes=", holder.get_child_count(), " err=", err)


func _initialize() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main: Node = packed.instantiate()
	root.add_child(main)

	var before: int = main.get_child_count()
	main.call("_build_garden")
	var made: Array[Node] = []
	for i in range(before, main.get_child_count()):
		made.append(main.get_child(i))
	# the build queues deletions (the garden sweep); settle them now, since a headless script
	# cannot wait for a frame
	for n in made:
		if is_instance_valid(n) and n.is_queued_for_deletion():
			n.free()
	made = made.filter(func(n): return is_instance_valid(n))
	print("built ", made.size(), " nodes")

	var garden := Node3D.new()
	garden.name = "Garden"
	var passage := Node3D.new()
	passage.name = "Passage"
	var area := Node3D.new()
	area.name = "OpenArea"
	for h in [garden, passage, area]:
		main.add_child(h)

	for n in made:
		if not (n is Node3D):
			continue
		var c: Vector3 = (n as Node3D).position
		if c.x > 36.0:
			n.reparent(area, false)
		elif c.x > 5.0 and c.z < -50.0 and c.z > -61.0:
			n.reparent(passage, false)          # the corridor east of the garden
		elif absf(c.x) <= 13.0 and c.z < -33.0 and c.z > -67.0:
			n.reparent(garden, false)
		else:
			n.reparent(garden, false)           # the door and its frame belong with the garden

	# Centre each scene on the origin, using the centre of the area itself rather than the mean
	# of its children: a single backdrop or light node far away skews an automatic midpoint.
	var centres := {garden: Vector3(0.0, 0.0, -50.0), passage: Vector3(21.15, 0.0, -55.5),
		area: Vector3(53.0, 0.0, -57.0)}
	for h in [garden, passage, area]:
		var centre: Vector3 = centres[h]
		for c in h.get_children():
			(c as Node3D).position -= centre
		print(h.name, " -> ", h.get_child_count(), " centred by ", centre)

	_finish(garden, "res://scenes/garden.tscn")
	_finish(passage, "res://scenes/passage.tscn")
	_finish(area, "res://scenes/open_area.tscn")
	quit(0)
