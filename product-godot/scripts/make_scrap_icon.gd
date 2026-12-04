extends SceneTree
## A metal scrap icon that reads at 60 px: one buckled steel plate, torn along one edge, two
## bolt holes, rust bleeding from the seams. The old icon was a tangle of gears — detail that
## collapses into a dark blob in the bag grid, so this is a single silhouette with clear shading.

const S := 64
const OUT := "res://assets/icon_scrap.png"

var _rng := RandomNumberGenerator.new()


func _initialize() -> void:
	_rng.seed = 20261204
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# the plate, clockwise; the right and left edges are deliberately ragged — a torn sheet
	var poly := PackedVector2Array([
		Vector2(11, 11), Vector2(50, 16), Vector2(55, 23), Vector2(49, 28),
		Vector2(54, 34), Vector2(47, 39), Vector2(53, 45), Vector2(45, 50),
		Vector2(48, 55), Vector2(38, 54), Vector2(9, 49), Vector2(5, 43),
		Vector2(9, 37), Vector2(4, 31), Vector2(9, 25), Vector2(5, 19),
	])

	var base := Color("79808a")
	var light := Color("a7aeb6")
	var dark := Color("4c525b")
	var edge := Color("272b31")
	var rust := Color("8a5230")
	var rust_l := Color("a86a3c")

	var inside := {}
	for y in S:
		for x in S:
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), poly):
				inside[Vector2i(x, y)] = true

	# Two planes meeting at a fold: the near face catches the light, the far face falls away.
	# A single gradient made the plate look like flat card, which is why the first pass read
	# as a grey blob rather than bent metal.
	var fold_x := func(y: int) -> int: return int(21 + (y - 20) * 0.45)
	for cell in inside:
		var x: int = cell.x
		var y: int = cell.y
		var fx: int = fold_x.call(y)
		var c: Color
		if x < fx:
			c = light.lerp(base, clampf(float(fx - x) / 18.0, 0.0, 1.0))
		else:
			c = base.lerp(dark, clampf(float(x - fx) / 16.0, 0.0, 1.0))
		img.set_pixel(x, y, c)

	# the fold itself: one bright pixel on the ridge, one dark pixel in its shadow
	for y in range(17, 53):
		var fx: int = fold_x.call(y)
		if inside.has(Vector2i(fx, y)):
			img.set_pixel(fx, y, light.lightened(0.25))
		if inside.has(Vector2i(fx + 1, y)):
			img.set_pixel(fx + 1, y, dark.darkened(0.35))

	# bolt holes: punched through, with a bright rim so they read as holes
	for hole in [Vector2i(14, 28), Vector2i(43, 40)]:
		for y in range(hole.y - 6, hole.y + 7):
			for x in range(hole.x - 6, hole.x + 7):
				var d := Vector2(x - hole.x, y - hole.y).length()
				if not inside.has(Vector2i(x, y)):
					continue
				if d <= 3.2:
					img.set_pixel(x, y, Color("14171b"))
				elif d <= 4.6:
					img.set_pixel(x, y, light.lightened(0.12))
				elif d <= 5.4:
					img.set_pixel(x, y, dark.darkened(0.2))

	# rust bleeding along the lower seams
	for i in 26:
		var x := _rng.randi_range(10, 50)
		var y := _rng.randi_range(34, 50)
		if inside.has(Vector2i(x, y)):
			img.set_pixel(x, y, rust if i % 3 else rust_l)
	for i in 6:
		var x := _rng.randi_range(12, 46)
		var y := _rng.randi_range(18, 30)
		if inside.has(Vector2i(x, y)):
			img.set_pixel(x, y, rust_l)

	# outline: every plate pixel with an empty neighbour
	var out := {}
	for cell in inside:
		for d in [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1),
				Vector2i(1,1), Vector2i(-1,1), Vector2i(1,-1), Vector2i(-1,-1)]:
			if not inside.has(cell + d):
				out[cell] = true
				break
	for cell in out:
		img.set_pixel(cell.x, cell.y, edge)

	var err := img.save_png(ProjectSettings.globalize_path(OUT))
	print("ICON scrap -> ", OUT, " err=", err, " plate px=", inside.size())
	quit(0)
