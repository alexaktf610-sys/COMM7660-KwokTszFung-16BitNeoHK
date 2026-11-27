extends CanvasLayer
## The bag screen — task 4.
##
## Two panes: twenty-four slots on the left (six across, four rows), the selected item's picture and description on
## the right. Same palette as v0.1's bagscreen.js, expanded from 12 slots to 24 — 6 wide,
## 60 px cells, the brown card with the gold rule.
##
## Opened with I, closed with I or Esc. Selection moves with the arrow keys and the
## mouse; the right pane follows.

signal closed

const Inv := preload("res://scripts/inventory.gd")

const W_GOLD := Color("e8c87a")
const W_GOLD_DIM := Color("b8934f")
const W_PAPER := Color("e6d7b6")
const W_BODY := Color("cbb896")
const W_DIM := Color("8d7852")
const W_BORDER := Color("57401f")
const W_CARD := Color("271b13")
const W_SLOT := Color("3a2b1b")

## Clicking an item uses it: F only ever picks up from the world, so everything carried is
## used the same way. Consumables are removed; wearables toggle their worn state.
signal item_used(id: String)

var is_open := false
var selected := 0

var _inv
var _root: Control
var _veil: ColorRect
var _grid: GridContainer
var _slots: Array[Panel] = []
var _icons: Array[TextureRect] = []
var _count: Label
var _art: TextureRect
var _name: Label
var _tag: Label
var _desc: Label
var _engraving: TextureRect
var _empty: Label

func setup(inventory) -> void:
	_inv = inventory

func _ready() -> void:
	layer = 11
	visible = false
	_build()

static func _panel(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_veil = ColorRect.new()
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.color = Color(0.027, 0.024, 0.020, 0.975)
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_veil)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(860, 520)
	card.add_theme_stylebox_override("panel", _panel(W_CARD, Color("7a5f33"), 1))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(card)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 20)
	pad.add_theme_constant_override("margin_right", 20)
	pad.add_theme_constant_override("margin_top", 16)
	pad.add_theme_constant_override("margin_bottom", 12)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(pad)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(col)

	# ── header ──
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 11)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)

	var mark := TextureRect.new()
	mark.texture = load("res://assets/bag.png")
	mark.custom_minimum_size = Vector2(34, 34)
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head.add_child(mark)

	var title := Label.new()
	title.text = "Bag"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", W_GOLD)
	head.add_child(title)

	_count = Label.new()
	_count.text = "0 / 24"
	_count.add_theme_font_size_override("font_size", 11)
	_count.add_theme_color_override("font_color", Color("9a8055"))
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(_count)

	var rule := ColorRect.new()
	rule.color = Color(0.788, 0.643, 0.384, 0.26)
	rule.custom_minimum_size = Vector2(0, 1)
	col.add_child(rule)

	# ── body: grid + detail ──
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 20)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(body)

	_grid = GridContainer.new()
	_grid.columns = 6
	_grid.add_theme_constant_override("h_separation", 7)
	_grid.add_theme_constant_override("v_separation", 7)
	_grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	body.add_child(_grid)

	for i in Inv.SLOTS:
		var slot := Panel.new()
		slot.custom_minimum_size = Vector2(60, 60)
		slot.add_theme_stylebox_override("panel", _panel(Color(0.22, 0.16, 0.10, 0.5), W_BORDER, 1))
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		slot.gui_input.connect(_on_slot_input.bind(i))
		_grid.add_child(slot)

		var icon := TextureRect.new()
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		_slots.append(slot)
		_icons.append(icon)

	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 6)
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(detail)

	_art = TextureRect.new()
	_art.custom_minimum_size = Vector2(0, 170)
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail.add_child(_art)

	_name = _detail_label(18, W_GOLD)
	detail.add_child(_name)
	_tag = _detail_label(9, W_GOLD_DIM)
	detail.add_child(_tag)
	_desc = _detail_label(13, W_BODY)
	detail.add_child(_desc)

	_engraving = TextureRect.new()
	_engraving.texture = load("res://assets/engraving_small.png")
	_engraving.expand_mode = TextureRect.EXPAND_KEEP_SIZE
	_engraving.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_engraving.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_engraving.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_engraving.custom_minimum_size = Vector2(150, 48)
	_engraving.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail.add_child(_engraving)

	_empty = _detail_label(12, W_DIM)
	_empty.text = "Nothing yet. The alley keeps what it has."
	detail.add_child(_empty)

	# ── footer ──
	var foot := ColorRect.new()
	foot.color = Color(0.788, 0.643, 0.384, 0.2)
	foot.custom_minimum_size = Vector2(0, 1)
	col.add_child(foot)

	var hints := Label.new()
	hints.text = "CLICK  use        ARROWS  select        I  or  Esc  —  close"
	hints.add_theme_font_size_override("font_size", 9)
	hints.add_theme_color_override("font_color", W_DIM)
	col.add_child(hints)

func _detail_label(size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("line_spacing", 4)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func open() -> void:
	if is_open:
		return
	is_open = true
	visible = true
	selected = 0
	refresh()

func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	closed.emit()

func _on_slot_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if index < _inv.count():
			var items: Array = _inv.list()
			selected = index
			refresh()
			item_used.emit(String(items[index]["id"]))

func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE, KEY_I:
				close()
				get_viewport().set_input_as_handled()
				return
			KEY_LEFT:
				_move(-1)
			KEY_RIGHT:
				_move(1)
			KEY_UP:
				_move(-4)
			KEY_DOWN:
				_move(4)
		get_viewport().set_input_as_handled()

## Movement is clamped to what she actually carries, so a selection can never land on
## an empty slot and leave the right pane blank.
func _move(step: int) -> void:
	var n: int = _inv.count()
	if n == 0:
		return
	var target := clampi(selected + step, 0, n - 1)
	if target != selected:
		selected = target
		refresh()

func refresh() -> void:
	var items: Array = _inv.list()
	var n := items.size()

	_count.text = "%d / %d" % [n, Inv.SLOTS]

	for i in _slots.size():
		var icon := _icons[i]
		if i < n:
			var it: Dictionary = items[i]
			icon.texture = load(it["icon"])
			# a worn item is dimmed: the player can see at a glance that it is on
			var worn: bool = _inv.is_active(String(it["id"]))
			_slots[i].modulate.a = 0.45 if worn else 1.0
			_slots[i].add_theme_stylebox_override("panel",
				_panel(Color(0.22, 0.16, 0.10, 0.7), W_BORDER, 1))
		else:
			icon.texture = null

	if n == 0:
		_art.texture = null
		_name.text = ""
		_tag.text = ""
		_desc.text = ""
		_engraving.visible = false
		_empty.visible = true
		return

	_empty.visible = false
	selected = clampi(selected, 0, n - 1)
	# selection highlight, applied last so it wins over the filled style
	_slots[selected].add_theme_stylebox_override("panel",
		_panel(Color(0.388, 0.278, 0.149, 0.9), W_GOLD, 2))

	var it: Dictionary = items[selected]
	_art.texture = load(it["icon"])
	_name.text = it["name"]
	var tag := String(it.get("tag", "")).to_upper()
	_tag.text = (tag + "  ·  WORN") if _inv.is_active(String(it["id"])) else tag
	_desc.text = it["description"]
	# the engraved characters belong to the locket alone; showing them under a water bottle
	# reads as a corrupt label
	_engraving.visible = String(it["id"]) == "locket"

## Where the filled slots are, in viewport pixels, so a test can click a real target
## instead of guessing at a layout it cannot see.
func slot_rects() -> Array:
	var out: Array = []
	var items: Array = _inv.list()
	# Screen pixels, computed explicitly.
	#
	# Controls are laid out in the project's design space (1280x720), while input arrives in
	# window pixels — 960x540 under the test harness. `get_global_transform_with_canvas()`
	# is not the right conversion: it reported exactly 2x the design coordinates here, well
	# outside the 960 px window, so a test clicking what the build published hit nothing.
	# Window size over design width is the scale the renderer actually applies.
	var design_w: float = float(ProjectSettings.get_setting("display/window/size/viewport_width", 1280))
	var scale: float = float(DisplayServer.window_get_size().x) / maxf(design_w, 1.0)
	for i in range(mini(items.size(), _slots.size())):
		var r: Rect2 = _slots[i].get_global_rect()
		out.append({"id": String(items[i]["id"]), "x": r.position.x * scale,
			"y": r.position.y * scale, "w": r.size.x * scale, "h": r.size.y * scale})
	return out

func selected_id() -> String:
	var items: Array = _inv.list()
	if items.is_empty():
		return ""
	return items[clampi(selected, 0, items.size() - 1)]["id"]
