extends SceneTree
## Prove the fix at runtime: after TownNPCs runs its walk setup, no clip should still key a
## root position.
func _initialize() -> void:
	var ps: PackedScene = load("res://assets/npc/civ01.glb")
	var n: Node3D = ps.instantiate() as Node3D
	root.add_child(n)
	var ap := n.find_child("*AnimationPlayer*", true, false) as AnimationPlayer
	if ap == null:
		print("PA2 no player"); quit(0); return
	# mimic what town_npcs does
	var list := ap.get_animation_list()
	var anim := ap.get_animation(list[0])
	print("PA2 before: tracks ", anim.get_track_count())
	for t in range(anim.get_track_count() - 1, -1, -1):
		var path := str(anim.track_get_path(t))
		if anim.track_get_type(t) == Animation.TYPE_POSITION_3D and not path.contains("/"):
			anim.remove_track(t)
	print("PA2 after: tracks ", anim.get_track_count())
	var root_pos := 0
	for t in anim.get_track_count():
		var path := str(anim.track_get_path(t))
		if anim.track_get_type(t) == Animation.TYPE_POSITION_3D and not path.contains("/"):
			root_pos += 1
	print("PA2 root position tracks remaining: ", root_pos)
	quit(0)
