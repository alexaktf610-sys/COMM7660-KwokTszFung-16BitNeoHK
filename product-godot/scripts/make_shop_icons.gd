extends SceneTree
## Draw the shop icons at the same size and palette as the existing bag icons (32x32, gold on
## brown, nearest-neighbour filtered). Generated rather than painted so they stay consistent and
## can be regenerated: run headless, writes into assets/.

const S := 32
const OUT := {
	"medkit": "res://assets/icon_medkit.png",
	"torch": "res://assets/icon_torch.png",
	"lockpicks": "res://assets/icon_lockpicks.png",
	"apple": "res://assets/icon_apple.png",
	"meat": "res://assets/icon_meat.png",
	"beer": "res://assets/icon_beer.png",
	"wood": "res://assets/icon_wood.png",
	"scrap": "res://assets/icon_scrap.png",
}


func _initialize() -> void:
	for key in OUT:
		# wood and scrap already had hand-drawn icons in the project — never regenerate art
		# that exists, or a rerun of this script silently replaces the better version
		if FileAccess.file_exists(OUT[key]) and (key == "wood" or key == "scrap"):
			print("ICON ", key, " kept (already drawn)")
			continue
		var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		match key:
			"medkit": _medkit(img)
			"torch": _torch(img)
			"lockpicks": _lockpicks(img)
			"apple": _apple(img)
			"meat": _meat(img)
			"beer": _beer(img)
			"wood": _wood(img)
			"scrap": _scrap(img)
		var err := img.save_png(ProjectSettings.globalize_path(OUT[key]))
		print("ICON ", key, " -> ", OUT[key], " err=", err)
	quit(0)


func _box(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	for y in range(max(0, y0), min(S, y1 + 1)):
		for x in range(max(0, x0), min(S, x1 + 1)):
			img.set_pixel(x, y, c)


func _outline(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	_box(img, x0, y0, x1, y0, c)
	_box(img, x0, y1, x1, y1, c)
	_box(img, x0, y0, x0, y1, c)
	_box(img, x1, y0, x1, y1, c)


func _medkit(img: Image) -> void:
	var body := Color("e6d7b6")
	var edge := Color("57401f")
	_box(img, 5, 9, 26, 25, body)
	_outline(img, 5, 9, 26, 25, edge)
	_box(img, 12, 5, 19, 8, body)          # handle block
	_outline(img, 12, 5, 19, 8, edge)
	_box(img, 14, 13, 17, 21, Color("b03a2e"))   # cross
	_box(img, 10, 16, 21, 18, Color("b03a2e"))


func _torch(img: Image) -> void:
	_box(img, 6, 13, 15, 21, Color("3a2b1b"))      # grip
	_outline(img, 6, 13, 15, 21, Color("57401f"))
	_box(img, 16, 11, 23, 23, Color("8d7852"))     # head
	_outline(img, 16, 11, 23, 23, Color("57401f"))
	_box(img, 24, 13, 27, 16, Color("e8c87a"))     # lens
	_box(img, 24, 18, 27, 21, Color("e8c87a"))
	_box(img, 8, 22, 13, 23, Color("b8934f"))      # switch band


func _lockpicks(img: Image) -> void:
	var m := Color("cbb896")
	# a tension wrench
	_box(img, 4, 20, 18, 21, m)
	_box(img, 4, 16, 5, 21, m)
	_box(img, 17, 17, 18, 21, m)
	# a pick with a hook
	_box(img, 8, 10, 22, 11, m)
	_box(img, 21, 11, 22, 15, m)
	_box(img, 19, 15, 22, 16, m)
	_box(img, 8, 12, 11, 12, Color("e8c87a"))      # grip


func _apple(img: Image) -> void:
	var red := Color("a83228")
	for y in range(60, 250, 2):
		pass
	# body: rows of a circle, dithered edges
	var cx := 15.5
	var cy := 18.0
	var r := 9.0
	for y in range(S):
		for x in range(S):
			var d := Vector2(x - cx, (y - cy) * 1.05).length()
			if d < r - 0.8:
				img.set_pixel(x, y, red)
			elif d < r:
				img.set_pixel(x, y, Color("7d241c"))
	_box(img, 15, 5, 16, 9, Color("57401f"))       # stem
	_box(img, 17, 7, 22, 9, Color("4a7a3a"))       # leaf
	_box(img, 12, 15, 14, 17, Color("c2564a"))     # highlight


func _meat(img: Image) -> void:
	_box(img, 8, 12, 22, 24, Color("8a4b2a"))      # meat
	_outline(img, 8, 12, 22, 24, Color("5c2f1a"))
	_box(img, 20, 8, 25, 15, Color("8a4b2a"))
	_box(img, 23, 5, 27, 10, Color("e6d7b6"))      # bone
	_outline(img, 23, 5, 27, 10, Color("b8a887"))
	_box(img, 11, 15, 15, 18, Color("a35c34"))     # char


func _beer(img: Image) -> void:
	var glass := Color("b8843a")
	var edge := Color("6b4a1e")
	_box(img, 10, 14, 21, 27, glass)               # body
	_outline(img, 10, 14, 21, 27, edge)
	_box(img, 13, 8, 18, 14, glass)                # neck
	_outline(img, 13, 8, 18, 13, edge)
	_box(img, 12, 5, 19, 7, Color("f0e6cf"))       # foam cap
	_box(img, 13, 3, 17, 4, Color("f0e6cf"))
	_box(img, 11, 24, 20, 26, Color("8a5b22"))     # darker base
	_box(img, 12, 17, 19, 21, Color("e8c87a"))     # label
	_outline(img, 12, 17, 19, 21, edge)
	_box(img, 11, 15, 12, 22, Color("d0a45c"))     # highlight down the left


func _wood(img: Image) -> void:
	_box(img, 4, 13, 27, 20, Color("7a5636"))      # stick
	_outline(img, 4, 13, 27, 20, Color("4d3620"))
	_box(img, 4, 15, 5, 18, Color("c9a06a"))       # cut ends
	_box(img, 26, 15, 27, 18, Color("c9a06a"))
	_box(img, 9, 16, 20, 16, Color("8d6a45"))      # grain
	_box(img, 12, 18, 24, 18, Color("67482c"))


func _scrap(img: Image) -> void:
	_box(img, 7, 14, 24, 22, Color("8d8d8d"))      # plate
	_outline(img, 7, 14, 24, 22, Color("4f4f4f"))
	_box(img, 11, 9, 17, 14, Color("9a9a9a"))      # bent flange
	_box(img, 18, 10, 22, 13, Color("7a7a7a"))
	_box(img, 10, 17, 13, 19, Color("6a6a6a"))     # rivets
	_box(img, 18, 17, 21, 19, Color("6a6a6a"))
	_box(img, 12, 23, 19, 24, Color("4f4f4f"))     # shadow lip
