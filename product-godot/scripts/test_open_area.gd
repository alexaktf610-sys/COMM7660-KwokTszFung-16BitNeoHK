extends SceneTree
## Instantiate the open area by itself and report what it built. No main.gd, no palette.

func _initialize() -> void:
	var scene: PackedScene = load("res://scripts/open_area.tscn") \
		if ResourceLoader.exists("res://scripts/open_area.tscn") else null
	var mod: Node3D = (load("res://scripts/open_area.gd") as GDScript).new()
	root.add_child(mod)
	var n: int = mod.call("build")
	print("children:", n)
	var meshes: Array = []
	_collect(mod, meshes)
	print("meshes:", meshes.size())
	var lo := Vector3(1e9, 1e9, 1e9)
	var hi := Vector3(-1e9, -1e9, -1e9)
	for m in meshes:
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		lo = lo.min(a.position)
		hi = hi.max(a.position + a.size)
	print("bounds x %.1f..%.1f  y %.1f..%.1f  z %.1f..%.1f" % [
		lo.x, hi.x, lo.y, hi.y, lo.z, hi.z])
	# does the paving exist?
	var paved := false
	for m in meshes:
		var mi2 := m as MeshInstance3D
		if mi2.mesh is PlaneMesh:
			paved = (mi2.material_override as StandardMaterial3D) != null \
				and (mi2.material_override as StandardMaterial3D).albedo_texture != null
	print("paving textured:", paved)
	quit(0)


func _collect(node: Node, out: Array) -> void:
	for n in node.get_children():
		if n is MeshInstance3D:
			out.append(n)
		_collect(n, out)
