extends Node3D
## Drives every light in the lane so nothing in it is ever perfectly steady.
##
## Two behaviours, because a night alley has both: a slow breath on everything (mains
## hum, a tube warming and cooling) and an occasional dropout on the fittings that are
## failing. The dropout is what sells it — a light that only ever dims smoothly reads
## as an animation loop.
##
## Entries are dictionaries so one controller can drive a Light3D and the emissive
## quad of a sign through the same pass:
##   {kind = "light", node, base, phase, broken}
##   {kind = "albedo", node, base_color, phase, broken}

var _t := 0.0
var items: Array = []

func _process(delta: float) -> void:
	_t += delta
	for it in items:
		var phase: float = it["phase"]
		# two incommensurate sines: no visible period at 60 fps
		var f := 0.92 + 0.07 * sin(_t * 6.1 + phase) + 0.035 * sin(_t * 17.3 + phase * 1.7)

		if it["broken"]:
			# a tube with a bad starter: mostly on, then a stutter
			var k := fmod(_t + phase, 4.6)
			if k > 4.10:
				f *= 0.30 + 0.55 * absf(sin(_t * 43.0 + phase))

		if it["kind"] == "light":
			var lamp: Light3D = it["node"]
			lamp.light_energy = float(it["base"]) * f
		else:
			var mesh: MeshInstance3D = it["node"]
			var c: Color = it["base_color"]
			var m: StandardMaterial3D = mesh.material_override
			m.albedo_color = Color(c.r * f, c.g * f, c.b * f, c.a)
