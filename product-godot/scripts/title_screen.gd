extends CanvasLayer
## The title screen for the native build.
##
## On the web this lives in `web/menu.html`, and the shell also owns the film, so the engine
## only ever hears "the intro is over" over JavaScriptBridge. A desktop build has no shell at
## all - which is why the exported app used to drop straight onto the roof with no menu and no
## film. This draws the same poster, the same title and the same two items in Godot, then plays
## the same film, and reports back so the rest of the boot is unchanged.

signal started

const TITLE := "NEO-HK Stories:2100"
# the download has to be able to say which release it is; the web footer carries the same string
const VERSION := "v0.2 - PROTOTYPE"
const AMBER := Color("f0c987")
const AMBER_HOT := Color("ffdca6")
const AMBER_DIM := Color("8f7248")
# Every attribution below is a licence condition, not a courtesy: the music is CC BY and the
# title font is CC BY-SA, so both must be named wherever the game is handed out. The art is not
# Kenney in this build — the Godot port imports seventeen itch.io packs, one of which
# (pixelando_art) makes credit a condition rather than a courtesy. The full record with each
# licence is LICENSES.md in the repository; this is the short form a player sees.
const CREDIT_LINES := [
	"NEO-HK Stories:2100  -  a student prototype",
	"",
	"Design, code, level, film   Kwok Tsz Fung",
	"Course   HKBU COMM7660",
	"Engine   Godot 4.7.2",
	"",
	"Art   pixelando_art · piiixl · Almighty",
	"      Screaming Brain Studios · Kisworo",
	"      peste · tempisq · mehrasaur · T Allen",
	"      Aspecs Gaming · gamer247 · Ivan P.",
	"      Vsigos · Sospeero · najjar320",
	"      dream-search-repeat",
	"Licences   LICENSES.md (repository)",
	"Music   \"Retro Dreamscape\"  Twin Musicom  CC BY 4.0",
	"Title font   KenPixel  Kenney  CC BY-SA 3.0",
]

var _root: Control
var _title: Label
var _items: Array[Button] = []
var _film: VideoStreamPlayer
var _credit: Control
var _hint: Label
var _ver: Label
var _font: Font
var _sel := 0
var _playing := false


func _ready() -> void:
	layer = 64
	var f = load("res://assets/fonts/kenpixel.ttf")
	_font = f if f != null else ThemeDB.fallback_font
	_build()
	get_viewport().size_changed.connect(_layout)
	_layout()
	_focus(0)
	# `--autoplay` walks the screen without a hand on the keyboard: used to verify the film leg
	# of a desktop export, where a screenshot needs the menu out of the way.
	var _args: PackedStringArray = OS.get_cmdline_args() + OS.get_cmdline_user_args()
	# `--shot` saves what the menu actually draws, without a screen capture or a window in front
	if "--shot" in _args:
		if "--credit" in _args:
			_show_credit()
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png("/tmp/menu_shot.png")
		print("TITLE shot saved ", img.get_width(), "x", img.get_height())
		get_tree().quit()
		return
	if "--autoplay" in _args:
		# a fixed position and a file on disk: an exported build buffers stdout, and a screenshot
		# needs to know the rect while the film is still on screen
		DisplayServer.window_set_position(Vector2i(120, 120))
		var fh := FileAccess.open("/tmp/neo_win.txt", FileAccess.WRITE)
		if fh != null:
			fh.store_string("120 120 %d %d" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y])
			fh.close()
		# long enough that the menu itself can be photographed before the film takes over
		await get_tree().create_timer(3.0).timeout
		_play_film()


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var black := ColorRect.new()
	black.color = Color(0, 0, 0, 1)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(black)

	var poster := TextureRect.new()
	poster.texture = load("res://assets/title_poster.jpg")
	poster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	poster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	poster.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(poster)

	# the poster's lower third is near-black artwork, which is where the items sit; a wash keeps
	# the amber readable without hiding the skyline
	var wash := ColorRect.new()
	wash.color = Color(0, 0, 0, 0.30)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(wash)

	_title = Label.new()
	_title.text = TITLE
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_color_override("font_color", AMBER)
	_title.add_theme_font_override("font", _font)
	_root.add_child(_title)

	for text in ["PLAY", "CREDIT"]:
		var b := Button.new()
		b.text = text
		b.flat = true
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_font_override("font", _font)
		b.add_theme_color_override("font_color", AMBER_DIM)
		b.add_theme_color_override("font_hover_color", AMBER_HOT)
		b.add_theme_color_override("font_focus_color", AMBER_HOT)
		b.add_theme_color_override("font_pressed_color", AMBER_HOT)
		b.pressed.connect(_on_item.bind(_items.size()))
		b.focus_entered.connect(_focus.bind(_items.size()))
		b.mouse_entered.connect(_hover.bind(_items.size()))
		_items.append(b)
		_root.add_child(b)

	_hint = Label.new()
	_hint.text = "UP / DOWN   ENTER"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_override("font", _font)
	_hint.add_theme_color_override("font_color", AMBER_DIM)
	_root.add_child(_hint)

	_ver = Label.new()
	_ver.text = VERSION
	_ver.add_theme_font_override("font", _font)
	_ver.add_theme_color_override("font_color", AMBER_DIM)
	_root.add_child(_ver)


func _layout() -> void:
	var vp := get_viewport().get_visible_rect().size
	var h := vp.y
	var w := vp.x
	var title_size := int(clampf(h * 0.062, 18.0, 96.0))
	var item_size := int(clampf(h * 0.040, 14.0, 56.0))
	var hint_size := int(clampf(h * 0.022, 10.0, 26.0))

	_title.add_theme_font_size_override("font_size", title_size)
	_title.size = Vector2(w, title_size * 2.0)
	_title.position = Vector2(0, h * 0.10)

	# the items sit in the poster's dark band, stacked, centred
	var top := h * 0.66
	for i in _items.size():
		var b := _items[i]
		b.add_theme_font_size_override("font_size", item_size)
		b.size = Vector2(w * 0.5, item_size * 1.9)
		b.position = Vector2(w * 0.25, top + i * item_size * 2.1)

	_hint.add_theme_font_size_override("font_size", hint_size)
	_hint.size = Vector2(w, hint_size * 2.0)
	_hint.position = Vector2(0, h - hint_size * 3.0)

	_ver.add_theme_font_size_override("font_size", maxi(int(hint_size * 0.9), 9))
	_ver.size = Vector2(w * 0.45, hint_size * 2.0)
	_ver.position = Vector2(w * 0.03, h - hint_size * 3.0)

	if _credit != null:
		_credit.queue_free()
		_credit = null


func _refresh() -> void:
	for i in _items.size():
		var focused := i == _sel
		_items[i].text = ("▸ " if focused else "   ") + ("PLAY" if i == 0 else "CREDIT")
		_items[i].add_theme_color_override(
			"font_color", AMBER_HOT if focused else AMBER_DIM
		)


func _focus(i: int) -> void:
	_sel = clampi(i, 0, _items.size() - 1)
	_refresh()


func _hover(i: int) -> void:
	_focus(i)


func _on_item(i: int) -> void:
	_focus(i)
	if i == 0:
		_play_film()
	else:
		_show_credit()


func _unhandled_input(event: InputEvent) -> void:
	if _playing:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
			_end_film()
			get_viewport().set_input_as_handled()
		return
	if _credit != null:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
			_credit.queue_free()
			_credit = null
			_focus(1)
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_down"):
		_focus(_sel + 1)
	elif event.is_action_pressed("ui_up"):
		_focus(_sel - 1)
	elif event.is_action_pressed("ui_accept"):
		_on_item(_sel)
	else:
		return
	get_viewport().set_input_as_handled()


func _play_film() -> void:
	var path := "res://assets/film/intro.ogv"
	if not ResourceLoader.exists(path):
		# no film shipped: the run still needs to start
		_finish()
		return
	_playing = true
	for b in _items:
		b.visible = false
	_title.visible = false
	_hint.visible = false
	_film = VideoStreamPlayer.new()
	_film.stream = load(path)
	_film.expand = true
	_film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_film.finished.connect(_end_film)
	_root.add_child(_film)
	_film.play()
	print("TITLE film playing, stream=", _film.stream, " pos=", _film.get_stream_position())


func _end_film() -> void:
	if not _playing:
		return
	_playing = false
	if _film != null:
		_film.stop()
		_film.queue_free()
		_film = null
	_finish()


func _finish() -> void:
	started.emit()
	queue_free()


func _show_credit() -> void:
	if _credit != null:
		return
	var panel := ColorRect.new()
	panel.color = Color(0, 0, 0, 0.92)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(panel)

	var label := Label.new()
	label.text = "\n".join(CREDIT_LINES)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", _font)
	label.add_theme_color_override("font_color", AMBER)
	label.add_theme_font_size_override("font_size", int(clampf(get_viewport().get_visible_rect().size.y * 0.028, 11.0, 34.0)))
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(label)
	_credit = panel
	_focus(1)
