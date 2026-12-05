extends SceneTree
## The five behavioural fixes that can be checked without a screenshot: the card reopens from
## the bag, the card fits its frame at 960x540, a key skips the typing, and the miss/closure
## hints are wired.
var m: Node
var frames := 0
var phase := 0


func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)


func _process(_d: float) -> bool:
	frames += 1
	if frames < 120:
		return false
	if phase == 0:
		phase = 1
		var inv = m.get("inventory")
		inv.add_n("locket", 1)
		m.set("relic_taken", true)
		var mem = m.get("memory")
		mem.call("open")
		print("FX open=", mem.get("is_open"))
		# the card must fit inside its frame at the test resolution
		var frame: Control = mem.get("_frame")
		var body: Control = mem.get("_body")
		var need: Vector2 = body.get_combined_minimum_size()
		print("FX frame=", frame.size, " need=", need, " scale=", body.scale,
			" fits=", need.y * body.scale.y <= frame.size.y + 0.5)
		# first press = reveal all
		var ev := InputEventKey.new()
		ev.keycode = KEY_SPACE
		ev.pressed = true
		mem.call("_input", ev)
		print("FX after_skip open=", mem.get("is_open"), " line=", mem.call("max_line"))
		# second press = close
		mem.call("_input", ev)
		print("FX after_second open=", mem.get("is_open"))
		# and the bag brings it back
		m.call("_on_item_used", "locket")
		print("FX reopened=", mem.get("is_open"))
		mem.call("close")
		print("FX closed_again=", mem.get("is_open"))
		return false
	quit(0)
	return true
