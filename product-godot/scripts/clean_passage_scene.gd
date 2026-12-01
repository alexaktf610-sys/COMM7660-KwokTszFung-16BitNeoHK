extends SceneTree
## The bake captured the on-screen diagnostics and the controls legend as real nodes, so they
## came back the moment main.gd started loading the scene. Delete them from the scene itself.
func _initialize() -> void:
	var r: Node3D = (load("res://scenes/passage_level.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(r)
	var doomed: Array[Node] = []
	for n in r.find_children("*", "Label", true, false):
		var t := (n as Label).text
		if t.contains("WALLS") or t.contains("Gorge=MISSING") or t.contains("Trees="):
			doomed.append(n)
	for n in r.find_children("*", "RichTextLabel", true, false):
		var r2 := n as RichTextLabel
		if r2.text.contains("WALLS") or r2.text.contains("Gorge=MISSING"):
			doomed.append(n)
	# the controls legend is a TextureRect holding controls_hint.png
	for n in r.find_children("*", "TextureRect", true, false):
		var tr := n as TextureRect
		var path := ""
		if tr.texture != null:
			path = tr.texture.resource_path
		if path.contains("controls_hint"):
			doomed.append(n)
	for n in r.find_children("*", "Sprite3D", true, false):
		var sp := n as Sprite3D
		if sp.texture != null and sp.texture.resource_path.contains("controls_hint"):
			doomed.append(n)
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh != null and mi.mesh.resource_name.contains("controls_hint"):
			doomed.append(n)
	print("CP removing ", doomed.size(), " diagnostic/legend nodes")
	for n in doomed:
		print("CP   ", n.name, " (", n.get_class(), ")")
		n.get_parent().remove_child(n)
		n.queue_free()
	var packed := PackedScene.new()
	print("CP pack ", packed.pack(r))
	print("CP save ", ResourceSaver.save(packed, "res://scenes/passage_level.tscn"))
	var again: Node3D = (load("res://scenes/passage_level.tscn") as PackedScene).instantiate() as Node3D
	var left := 0
	for n in again.find_children("*", "Label", true, false):
		if (n as Label).text.contains("WALLS"):
			left += 1
	print("CP VERIFY WALLS labels left: ", left)
	again.free()
	quit(0)
