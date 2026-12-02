extends SceneTree
## Every large, very dark mesh in the live world, with where it sits.
var m: Node
var frames := 0
func _initialize() -> void:
	m = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(m)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 160:
		return false
	var count := 0
	var rows: Array = []
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		var c := a.position + a.size * 0.5
		var maxdim: float = maxf(a.size.x, maxf(a.size.y, a.size.z))
		if maxdim < 2.5:
			continue
		var lum := 1.0
		var has_tex := false
		if mi.material_override is StandardMaterial3D:
			var mm := mi.material_override as StandardMaterial3D
			lum = mm.albedo_color.get_luminance()
			has_tex = mm.albedo_texture != null
		else:
			for i in mi.mesh.get_surface_count():
				var s = mi.mesh.surface_get_material(i)
				if s is StandardMaterial3D:
					lum = (s as StandardMaterial3D).albedo_color.get_luminance()
					has_tex = (s as StandardMaterial3D).albedo_texture != null
					break
		if false:
			continue
		if Vector2(c.x - 54.0, c.z + 55.5).length() > 18.0:
			continue
		count += 1
		if rows.size() < 12:
			var chain := String(mi.get_path())
			rows.append("PATH " + chain + " | local_pos " + str(mi.position) + " | scale " + str(mi.scale) + " | mesh " + (mi.mesh.resource_path if mi.mesh.resource_path != "" else mi.mesh.resource_name))
			rows.append("%-24s a=%.1fx%.1fx%.1f c=%.1f,%.1f,%.1f lum=%.2f tex=%s" % [
				String(mi.name).substr(0, 24), a.size.x, a.size.y, a.size.z, c.x, c.y, c.z, lum, has_tex])
	print("PD dark big meshes near the playground: ", count)
	for r in rows:
		print("PD  ", r)
	quit(0)
	return true
