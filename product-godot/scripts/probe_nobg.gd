extends SceneTree
## After a normal load (no query flags), how many painted panels are still visible?
var m: Node
var frames := 0
func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 90:
		return false
	m.call("_ensure_garden")
	if frames < 220:
		return false
	var bodies: Array = m.find_children("*", "StaticBody3D", true, false)
	var vis := 0
	var hid := 0
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var tex := ""
		var mt: Material = mi.material_override
		if mt == null and mi.mesh.get_surface_count() > 0:
			mt = mi.mesh.surface_get_material(0)
		if mt is StandardMaterial3D and (mt as StandardMaterial3D).albedo_texture != null:
			tex = "yes"
		if tex == "":
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		var area: float = maxf(a.size.x * a.size.y, maxf(a.size.y * a.size.z, a.size.x * a.size.z))
		if area < 12.0:
			continue
		var c := a.position + a.size * 0.5
		var has_col := false
		for b in bodies:
			if (b as Node3D).global_position.distance_to(c) < 2.5:
				has_col = true
				break
		if has_col:
			continue
		if mi.visible:
			vis += 1
		else:
			hid += 1
	print("PNB painted panels: visible ", vis, " | hidden ", hid)
	quit(0)
	return true
