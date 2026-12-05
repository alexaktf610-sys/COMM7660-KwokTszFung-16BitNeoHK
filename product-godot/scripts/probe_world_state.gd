extends SceneTree
## What is actually in the world this build loads: the baked scene, its meshes, the pickups, and
## the door. "Items disappeared" is a question about counts, not about looking.
var m: Node
var frames := 0


func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)


func _process(_d: float) -> bool:
	frames += 1
	# stand her at the gate so the garden/town world is asked to load, then look again
	if frames == 60:
		var pl := m.get("player") as Node3D
		if pl != null:
			pl.global_position = Vector3(0.9, 9.6, -26.5)
	if frames < 150:
		return false
	var world := (m as Node).get_node_or_null("World")
	print("W world=", world, " children=", world.get_child_count() if world else -1)
	var meshes := 0
	if world != null:
		meshes = (world as Node).find_children("*", "MeshInstance3D", true, false).size()
	print("W world meshes=", meshes)
	print("W passage=", (m as Node).get_node_or_null("Passage"))
	print("W garden_built=", m.get("garden_built"), " world_loaded=", m.get("world_loaded"))
	var use: Array = m.get("_use")
	print("W pickups(_use)=", use.size())
	for u in use:
		var nd = u.get("node")
		if nd is Sprite3D:
			var sp := nd as Sprite3D
			var tex := sp.texture
			print("W   sprite kind=", u.get("kind"), " tex=", tex,
				" size=", (tex.get_size() if tex else Vector2.ZERO),
				" region=", sp.region_enabled, " modulate=", sp.modulate,
				" pixel_size=", sp.pixel_size, " visible=", sp.visible)
		print("W   pickup kind=", u.get("kind"), " at ", u.get("pos"),
			" node=", (nd as Node).name if nd else "null",
			" visible=", (nd as Node3D).visible if nd is Node3D else "n/a",
			" used=", u.get("used", false))
	var relic = m.get("relic")
	print("W relic=", relic, " at ", (relic as Node3D).global_position if relic else Vector3.ZERO)
	print("W door_shape=", m.get("door_shape"), " door_open=", m.get("door_open"))
	# where the props actually are, by height band: roof interior, 1st floor, ground
	var bands := {"roof y>9": 0, "first 5..9": 0, "ground y<5": 0}
	var samples: Array = []
	for n in (m as Node).find_children("*", "MeshInstance3D", true, false):
		var g := (n as Node3D).global_position
		if g.y > 9.0:
			bands["roof y>9"] += 1
		elif g.y > 4.5:
			bands["first 5..9"] += 1
		else:
			bands["ground y<5"] += 1
		if g.y > 4.5 and samples.size() < 8:
			samples.append("%s at (%.1f, %.1f, %.1f)" % [n.name, g.x, g.y, g.z])
	print("W meshes by band: ", bands)
	for l in samples:
		print("W   interior mesh ", l)
	quit(0)
	return true
