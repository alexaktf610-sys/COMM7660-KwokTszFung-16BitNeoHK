extends SceneTree
## The collapse brought back: does the storey exist, does it fall, and does the roadblock arrive
## with the rubble rather than before it?
var m: Node
var frames := 0
var started_at := -1
var started_ms := 0


func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)


func _process(_d: float) -> bool:
	frames += 1
	if frames == 90:
		m.call("_build_collapse")
		var pieces: Array = m.get("_collapse_pieces")
		var dust := 0
		for c in m.get_children():
			if String(c.name).begins_with("Dust"):
				dust += 1
		print("COLL pieces=", pieces.size(), " dust=", dust)
		m.call("_start_collapse")
		started_at = frames
		started_ms = Time.get_ticks_msec()
		return false
	if started_at > 0 and frames == started_at + 3:
		print("COLL started=", m.get("_collapse_started"),
			" done=", m.get("_collapse_done"), " (collider must still be absent)")
		return false
	if started_at > 0 and Time.get_ticks_msec() - started_ms > 3200:
		var bodies := 0
		for c in m.get_children():
			if c is StaticBody3D:
				bodies += 1
		print("COLL after_landing started=", m.get("_collapse_started"),
			" done=", m.get("_collapse_done"), " bodies=", bodies)
		quit(0)
		return true
	return false
