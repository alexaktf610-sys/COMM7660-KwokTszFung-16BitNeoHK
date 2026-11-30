extends SceneTree
## Remove the bridge and every hillside attempt, leaving the trail as it was. Everything is
## identified by name or by its exact plank/rope/post dimensions, so nothing else is touched.

const NAMES := ["SwingingBridge", "FarSide", "FarHill", "FarHill2", "Approach", "ApproachDeck",
	"FarLanding", "Deck", "Landing", "PixelWaterfall"]


func _initialize() -> void:
	var r: Node3D = (load("res://scenes/woodland.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var killed := 0
	for n in r.find_children("*", "", true, false):
		if String(n.name) in NAMES:
			n.get_parent().remove_child(n)
			killed += 1
	print("CB by name ", killed)
	# bridge parts by exact dimensions
	var parts := 0
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not (mi.mesh is BoxMesh):
			continue
		var s := (mi.mesh as BoxMesh).size
		var is_plank: bool = absf(s.x - 2.4) < 0.05 and s.y < 0.1 and absf(s.z - 0.22) < 0.02
		var is_rope: bool = absf(s.x - 0.045) < 0.01 and absf(s.y - 0.045) < 0.01
		var is_post: bool = absf(s.x - 0.24) < 0.02 and absf(s.z - 0.24) < 0.02
		if is_plank or is_rope or is_post:
			mi.get_parent().remove_child(mi)
			parts += 1
	print("CB bridge parts ", parts)
	# any leftover collider bodies standing on their own
	var bodies := 0
	for n in r.find_children("*", "StaticBody3D", true, false):
		var nm := String(n.name)
		if nm in ["PlankBody", "Deck", "Landing", "FarLanding", "Approach"]:
			n.get_parent().remove_child(n)
			bodies += 1
	print("CB bodies ", bodies)
	var packed := PackedScene.new()
	print("CB pack ", packed.pack(r))
	print("CB save ", ResourceSaver.save(packed, "res://scenes/woodland.tscn"))
	print("CB nodes now ", packed.get_state().get_node_count())
	quit(0)
