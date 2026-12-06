extends CanvasLayer
const Shop = preload("res://scripts/items.gd")
## The merchants' counter — a swap, not a shop.
##
## There is no money in this world, so nothing here carries a price: one item crosses each way.
## Click something of hers on the left, click something of theirs on the right, and the two change
## hands. Same twenty-square grid as the bag, cell for cell, so a player who has learned the bag
## does not have to learn a second one to trade.
##
## Both panes are redrawn from the inventory and the stock after every swap, which is why an item
## appears on the other side without a special case: one truth, two drawings of it.

signal closed
signal traded

const W_GOLD := Color("e8c87a")
const W_GOLD_DIM := Color("b8934f")
const W_PAPER := Color("e6d7b6")
const W_BODY := Color("cbb896")
const W_BORDER := Color("57401f")
const W_CARD := Color("271b13")
const W_PICK := Color("e8c87a")

const COLS := 4
const ROWS := 5
const CELL := 60

var is_open := false

var _inv
var _shop: Dictionary = {}
var _sel_mine := ""
var _sel_theirs := ""

var _status: Label
var _title: Label
var _greet: Label
var _art: TextureRect
var _name: Label
var _desc: Label

var _sell_slots: Array[Panel] = []
var _buy_slots: Array[Panel] = []
var _sell_ids: Array[String] = []
var _buy_ids: Array[String] = []


func setup(inventory) -> void:
	_inv = inventory


func _ready() -> void:
	layer = 12
	visible = false
	_build()


static func _panel(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.content_margin_left = 3
	sb.content_margin_right = 3
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	return sb


func _build() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var veil := ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# 0.965 put everything on the counter into near-darkness: the darker icons (torch, lockpicks,
	# meat, wood, scrap) read as empty slots, and the card's own text came out at a tenth of its
	# colour. The world behind only has to stop competing, not disappear.
	veil.color = Color(0.020, 0.018, 0.016, 0.82)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(veil)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(900, 512)
	card.add_theme_stylebox_override("panel", _panel(W_CARD, Color("7a5f33"), 1))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(card)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 20)
	pad.add_theme_constant_override("margin_right", 20)
	pad.add_theme_constant_override("margin_top", 14)
	pad.add_theme_constant_override("margin_bottom", 12)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(pad)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 11)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)

	_title = Label.new()
	_title.text = "Merchant"
	_title.add_theme_font_size_override("font_size", 24)
	_title.add_theme_color_override("font_color", W_GOLD)
	head.add_child(_title)

	var hint := Label.new()
	hint.text = "one for one"
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color("9a8055"))
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(hint)

	_greet = Label.new()
	_greet.text = "Hello, do you need something?"
	_greet.add_theme_font_size_override("font_size", 15)
	_greet.add_theme_color_override("font_color", W_BODY)
	col.add_child(_greet)

	var rule := ColorRect.new()
	rule.color = Color(0.788, 0.643, 0.384, 0.26)
	rule.custom_minimum_size = Vector2(0, 1)
	col.add_child(rule)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(body)

	_pane(body, "Yours", "pick one to give", true)
	_build_detail(body)
	_pane(body, "Theirs", "pick one to take", false)

	_status = Label.new()
	_status.text = "Pick something of yours, then something of theirs."
	_status.add_theme_font_size_override("font_size", 13)
	_status.add_theme_color_override("font_color", W_GOLD_DIM)
	col.add_child(_status)


func _pane(parent: Control, title: String, hint: String, selling: bool) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)

	var lab := Label.new()
	lab.text = title
	lab.add_theme_font_size_override("font_size", 15)
	lab.add_theme_color_override("font_color", W_GOLD)
	box.add_child(lab)

	var tiny := Label.new()
	tiny.text = hint
	tiny.add_theme_font_size_override("font_size", 11)
	tiny.add_theme_color_override("font_color", Color("9a8055"))
	box.add_child(tiny)

	var grid := GridContainer.new()
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(grid)

	for i in COLS * ROWS:
		var slot := Panel.new()
		slot.custom_minimum_size = Vector2(CELL, CELL)
		slot.add_theme_stylebox_override("panel", _panel(Color(0.22, 0.16, 0.10, 0.5), W_BORDER, 1))
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		slot.gui_input.connect(_on_slot_input.bind(selling, i))
		grid.add_child(slot)
		if selling:
			_sell_slots.append(slot)
		else:
			_buy_slots.append(slot)


func _build_detail(parent: Control) -> void:
	var detail := VBoxContainer.new()
	detail.custom_minimum_size = Vector2(300, 0)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 6)
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(detail)

	_art = TextureRect.new()
	_art.custom_minimum_size = Vector2(0, 118)
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	detail.add_child(_art)

	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 20)
	_name.add_theme_color_override("font_color", W_PAPER)
	detail.add_child(_name)

	_desc = Label.new()
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.add_theme_font_size_override("font_size", 13)
	_desc.add_theme_color_override("font_color", W_BODY)
	detail.add_child(_desc)

	var tiny := Label.new()
	tiny.text = "E or Esc leaves the counter."
	tiny.add_theme_font_size_override("font_size", 11)
	tiny.add_theme_color_override("font_color", Color("9a8055"))
	detail.add_child(tiny)


# ── the counter ────────────────────────────────────────────────────────────

func open(shop: Dictionary) -> void:
	# A caller can open the counter before this layer's _ready has run (a ?demo= query does
	# exactly that), and the widgets would all be null. Build on demand rather than order the
	# construction around every caller.
	if _title == null:
		_build()
	_shop = shop
	_sel_mine = ""
	_sel_theirs = ""
	_title.text = String(shop.get("name", "Merchant"))
	_greet.text = String(shop.get("greeting", "Hello, do you need something?"))
	_status.text = "Pick something of yours, then something of theirs."
	is_open = true
	visible = true
	refresh()
	# fill the middle pane from the start: an empty description reads as a broken panel
	if not _buy_ids.is_empty():
		_show(_buy_ids[0], Shop.def(_buy_ids[0]))
	elif not _sell_ids.is_empty():
		_show(_sell_ids[0], Shop.def(_sell_ids[0]))


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	emit_signal("closed")


## Redraw both panes from inventory + stock. Every swap calls this, which is why an item crosses
## the counter without a special case.
func refresh() -> void:
	_sell_ids = []
	for it in _inv.list():
		_sell_ids.append(String(it["id"]))

	_buy_ids = []
	for id in _shop.get("stock", {}):
		if int(_shop["stock"][id]) > 0:
			_buy_ids.append(String(id))

	if _sel_mine != "" and not _sell_ids.has(_sel_mine):
		_sel_mine = ""
	if _sel_theirs != "" and not _buy_ids.has(_sel_theirs):
		_sel_theirs = ""

	_paint(_sell_slots, _sell_ids, true)
	_paint(_buy_slots, _buy_ids, false)


func _paint(slots: Array[Panel], ids: Array[String], selling: bool) -> void:
	for i in slots.size():
		var slot: Panel = slots[i]
		for c in slot.get_children():
			c.queue_free()
		var filled: bool = i < ids.size()
		var picked: bool = filled and ids[i] == (_sel_mine if selling else _sel_theirs)
		# lighter than they were: a slot has to be a surface an icon can be seen against, and the
		# old browns were within a shade of the icons themselves
		var bg := Color(0.30, 0.25, 0.18, 0.55)
		if filled:
			bg = Color(0.44, 0.35, 0.22, 0.92)
		slot.add_theme_stylebox_override("panel", _panel(bg, W_PICK if picked else W_BORDER, 2 if picked else 1))
		if not filled:
			continue
		var id: String = ids[i]
		var d: Dictionary = Shop.def(id)
		var icon := TextureRect.new()
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.offset_left = 6
		icon.offset_top = 6
		icon.offset_right = -6
		icon.offset_bottom = -6
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.texture = load(String(d.get("icon", "")))
		icon.modulate = Color(1.18, 1.18, 1.18)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)

		var qty: int = _inv.count_of(id) if selling else int(_shop["stock"].get(id, 0))
		if qty > 1:
			var badge := Label.new()
			badge.text = "x%d" % qty
			badge.add_theme_font_size_override("font_size", 10)
			badge.add_theme_color_override("font_color", Color("cbb896"))
			badge.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
			badge.add_theme_constant_override("outline_size", 4)
			badge.position = Vector2(4, 2)
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_child(badge)


func _on_slot_input(event: InputEvent, selling: bool, i: int) -> void:
	if not (event is InputEventMouseButton) or not event.pressed:
		return
	if (event as InputEventMouseButton).button_index != MOUSE_BUTTON_LEFT:
		return
	var ids: Array[String] = _sell_ids if selling else _buy_ids
	if i >= ids.size():
		return
	var id: String = ids[i]
	_show(id, Shop.def(id))
	if selling:
		# Materials (wood, scrap) are what these counters buy, so a click on one hands it over
		# there and then: it leaves her side and appears on theirs. Asking for a second click to
		# pick a trade first made "wood can be traded" read as a dead slot.
		if String(Shop.def(id).get("tag", "")) == "Material":
			_sell_one(id)
			return
		_sel_mine = id
		if _sel_theirs == "":
			_status.text = "Now click something of theirs."
		else:
			_swap()
	else:
		_sel_theirs = id
		if _sel_mine == "":
			_status.text = "Now click something of yours to give."
		else:
			_swap()
	refresh()


func _show(id: String, d: Dictionary) -> void:
	_art.texture = load(String(d.get("icon", "")))
	_name.text = String(d.get("name", id))
	_desc.text = String(d.get("description", ""))


## One item each way. Both halves are taken together, so nothing can be handed over for nothing.
## One-way: a material leaves the bag and lands in the shop's stock. No price, no change back -
## this world has no money, and the counter is the only place a stick of wood is worth anything.
func _sell_one(id: String) -> void:
	if _inv.take(id, 1) <= 0:
		_status.text = "You have none of that."
		_sel_mine = ""
		refresh()
		return
	_shop["stock"][id] = int(_shop["stock"].get(id, 0)) + 1
	_status.text = "Sold %s." % String(Shop.def(id).get("name", id))
	_sel_mine = ""
	refresh()
	emit_signal("traded")


func _swap() -> void:
	if _sel_mine == "" or _sel_theirs == "":
		return
	if int(_shop["stock"].get(_sel_theirs, 0)) <= 0:
		_status.text = "They have none of that left."
		_sel_theirs = ""
		return
	if _inv.take(_sel_mine, 1) <= 0:
		_status.text = "You have none of that."
		_sel_mine = ""
		return
	var mine_name := String(Shop.def(_sel_mine).get("name", _sel_mine))
	var theirs_name := String(Shop.def(_sel_theirs).get("name", _sel_theirs))
	_shop["stock"][_sel_theirs] = int(_shop["stock"][_sel_theirs]) - 1
	_shop["stock"][_sel_mine] = int(_shop["stock"].get(_sel_mine, 0)) + 1
	_inv.add_n(_sel_theirs, 1)
	_status.text = "Traded %s for %s." % [mine_name, theirs_name]
	_sel_mine = ""
	_sel_theirs = ""
	refresh()
	emit_signal("traded")
