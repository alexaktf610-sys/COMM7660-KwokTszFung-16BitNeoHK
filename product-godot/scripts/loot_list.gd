extends Control

## The "what is on the table" strip: when she walks up to a surface with things on it, this
## lists them just above it, nearest first, with the row F would take picked out.
##
## Styled after the reference: near-black slate panel, oxblood hairlines, red header caps,
## a square icon per row and the count hard right. Drawn as plain Controls rather than a
## texture so it stays crisp at any distance and the text can be real text.

const PANEL_W := 232.0
const ROW_H := 21.0
const HEAD_H := 22.0
const PAD := 8.0
const ICON := 15.0

const C_PANEL := Color(0.043, 0.039, 0.051, 0.88)
const C_HEAD := Color(0.06, 0.055, 0.07, 0.72)
const C_RED := Color("d8382b")
const C_RED_SOFT := Color(0.847, 0.365, 0.302, 0.85)
const C_TEXT := Color("e06253")
const C_NAME := Color("d9c9bd")
const C_RULE := Color(0.847, 0.220, 0.165, 0.42)
const C_PICK := Color(0.847, 0.220, 0.165, 0.16)

var _body: Control
var _bg: ColorRect
var _edge: ColorRect
var _rows: Array[Control] = []
var _icons: Array[TextureRect] = []
var _names: Array[Label] = []
var _counts: Array[Label] = []
var _marks: Array[ColorRect] = []
var _built := false
var _tween: Tween
var _showing := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate = Color(1, 1, 1, 0)
	visible = false


func _build() -> void:
	_built = true
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.size = Vector2(PANEL_W, HEAD_H + ROW_H * 4)
	add_child(_body)

	var bg := ColorRect.new()
	bg.color = C_PANEL
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.size = _body.size
	_body.add_child(bg)
	_bg = bg

	var headbg := ColorRect.new()
	headbg.color = C_HEAD
	headbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	headbg.size = Vector2(PANEL_W, HEAD_H)
	_body.add_child(headbg)

	var edge := ColorRect.new()
	edge.color = C_RED
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.position = Vector2(0, 0)
	edge.size = Vector2(3, HEAD_H + ROW_H * 4)
	_body.add_child(edge)
	_edge = edge

	var top := ColorRect.new()
	top.color = C_RULE
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.size = Vector2(PANEL_W, 1)
	top.position = Vector2(0, HEAD_H - 1)
	_body.add_child(top)

	var header := Label.new()
	header.text = "CONTENTS"
	header.position = Vector2(PAD + 4, 5)
	header.add_theme_font_size_override("font_size", 10)
	header.add_theme_color_override("font_color", C_RED)
	_body.add_child(header)

	for i in 4:
		var y := HEAD_H + ROW_H * i
		var pick := ColorRect.new()
		pick.color = C_PICK
		pick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pick.position = Vector2(3, y)
		pick.size = Vector2(PANEL_W - 3, ROW_H)
		pick.visible = false
		_body.add_child(pick)
		_marks.append(pick)

		var icon := TextureRect.new()
		icon.position = Vector2(PAD + 4, y + (ROW_H - ICON) * 0.5)
		icon.size = Vector2(ICON, ICON)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_body.add_child(icon)
		_icons.append(icon)

		var name := Label.new()
		name.position = Vector2(PAD + 4 + ICON + 8, y + 3)
		name.size = Vector2(PANEL_W - 90, ROW_H)
		name.add_theme_font_size_override("font_size", 10)
		name.add_theme_color_override("font_color", C_NAME)
		_body.add_child(name)
		_names.append(name)

		var count := Label.new()
		count.text = "1"
		count.position = Vector2(PANEL_W - 24, y + 3)
		count.size = Vector2(16, ROW_H)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count.add_theme_font_size_override("font_size", 10)
		count.add_theme_color_override("font_color", C_TEXT)
		_body.add_child(count)
		_counts.append(count)

		var rule := ColorRect.new()
		rule.color = C_RULE
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rule.position = Vector2(3, y + ROW_H - 1)
		rule.size = Vector2(PANEL_W - 3, 1)
		_body.add_child(rule)
		_rows.append(rule)


## `items` is [{name, icon, count}], already in the order they should be listed.
## `picked` is the index F would take from here, or -1.
func show_items(screen_pos: Vector2, items: Array, picked: int) -> void:
	if items.is_empty():
		hide_items()
		return
	if not _built:
		_build()
	var n: int = mini(items.size(), 4)
	_body.size = Vector2(PANEL_W, HEAD_H + ROW_H * n)
	# the backdrop has to shrink with the rows, or a two-row list still draws a four-row slab
	_bg.size = _body.size
	_edge.size = Vector2(3, _body.size.y)
	for i in 4:
		var on := i < n
		_icons[i].visible = on
		_names[i].visible = on
		_counts[i].visible = on
		_rows[i].visible = on
		_marks[i].visible = on and i == picked
		if not on:
			continue
		_icons[i].texture = items[i].get("icon", null)
		_names[i].text = String(items[i].get("name", ""))
		_counts[i].text = str(int(items[i].get("count", 1)))
		_names[i].add_theme_color_override("font_color",
			C_TEXT if i == picked else C_NAME)
	# above the anchor point, centred on it, and never off the top of the screen
	var pos := Vector2(screen_pos.x - PANEL_W * 0.5, screen_pos.y - _body.size.y - 10)
	var vp := get_viewport_rect().size
	pos.x = clampf(pos.x, 6.0, vp.x - PANEL_W - 6.0)
	pos.y = clampf(pos.y, 6.0, vp.y - _body.size.y - 6.0)
	_body.position = pos.round()
	if not _showing:
		_showing = true
		visible = true
		if _tween:
			_tween.kill()
		_tween = create_tween()
		_tween.tween_property(self, "modulate:a", 1.0, 0.12)


func hide_items() -> void:
	if not _showing:
		return
	_showing = false
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, 0.10)
	_tween.tween_callback(func() -> void: visible = false)
