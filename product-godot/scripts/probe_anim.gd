extends SceneTree
## What is actually in the walk clip? If the armature's own position is animated, the model
## slides out of the body and snaps back — which reads as teleporting.
func _initialize() -> void:
	var ps: PackedScene = load("res://assets/npc/civ01.glb")
	var n: Node3D = ps.instantiate() as Node3D
	root.add_child(n)
	var ap := n.find_child("*AnimationPlayer*", true, false) as AnimationPlayer
	if ap == null:
		print("PA no AnimationPlayer"); quit(0); return
	for nm in ap.get_animation_list():
		var a := ap.get_animation(nm)
		print("PA clip ", nm, " length ", a.length, " tracks ", a.get_track_count())
		for t in a.get_track_count():
			var path := str(a.track_get_path(t))
			var ty := a.track_get_type(t)
			if t < 12 or ty == Animation.TYPE_POSITION_3D:
				print("   track ", t, " type ", ty, " path ", path)
	quit(0)
