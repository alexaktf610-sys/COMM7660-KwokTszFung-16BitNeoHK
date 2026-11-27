extends Node3D

func _ready() -> void:
	for path in ["res://assets/character.glb", "res://assets/character_coat.glb"]:
		var m = load(path).instantiate()
		add_child(m)
		var ap := _find_ap(m)
		if ap == null:
			print("NO_ANIMPLAYER ", path)
		else:
			print("ANIMS %s -> %s" % [path.split("/")[-1], str(ap.get_animation_list())])
			for n in ap.get_animation_list():
				var a: Animation = ap.get_animation(n)
				print("  clip %-6s len=%.2f tracks=%d loop=%d" % [n, a.length, a.get_track_count(), a.loop_mode])
		m.queue_free()
	get_tree().quit()

func _find_ap(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var r := _find_ap(c)
		if r != null:
			return r
	return null
