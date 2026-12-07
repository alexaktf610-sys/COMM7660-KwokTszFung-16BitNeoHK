extends CanvasLayer
## Guidance — task 6.
##
## Two pieces, kept deliberately small, as in v0.1's guidance.js: a key list that
## teaches the controls and then gets out of the way, and an objective that says how
## far along you are.
##
## The objective never names the locket. The memory is supposed to be a discovery, not
## a checklist item — "Search the block", then "Remember", then "Leave" is the whole
## arc of it, and anything more specific would spend the story before it is told.
##
## This matters more in the Godot build than it did in the browser one: the pilot is
## remote, they are alone, and nobody is there to say "press F". If the controls are
## not on screen at the start, the run ends with a participant standing still.

const W_KEY_TEXT := Color("d8cbb0")
const W_CONTROL := Color("8d8168")
const W_LABEL := Color("6f6555")
const W_TEXT := Color("e2d3b4")
const W_FLASH := Color("f2e2bb")

const OBJECTIVES := {
	"search": "Search the block",
	"remember": "Remember",
	"leave": "Leave",
	# the garden is its own beat: once she is out of the block the old "Leave" is done, and a
	# stale objective sitting there reads as a bug rather than a goal
	"garden": "Cross the garden",
}

var objective := ""
var controls_visible := false

var _controls: Control
var _objective: Control
var _objective_text: Label
var _hide_at := 0.0
var _clock := 0.0

## The four survival bars, bottom-left: label, fill, and the width the fill started at.
const BAR_W := 168.0      # four of these plus gaps still fit the 960-wide frame
## preloaded rather than reached through class_name: the global class cache is written by the
## editor, and the CI export runs headless before it has ever been opened here
const StatBarScript := preload("res://scripts/stat_bar.gd")
const BARS := {
	"health": Color("8cc06a"),
	"thirst": Color("f0c04a"),
	"stamina": Color("e0553f"),
	"energy": Color("8cc06a"),
}
const BAR_NAMES := {
	"health": "HEALTH",
	"thirst": "THIRST",
	"stamina": "STAMINA",
	"energy": "ENERGY",
}
var _bars: Dictionary = {}
## The acid-rain tell. Not a hint: `set_stats` owns its visibility and rewrites it every tick.
var _warning: Label
## The one-line hint line, separate from the rain tell so a hint cannot be switched off by a
## stat update. Its text is what the player was told, and it is published as `hint`.
var _hint: Label
var _hint_tween: Tween
var _death: Control
var _death_label: Label

func _ready() -> void:
	layer = 5
	# the key list used to sit in the bottom-right corner; it is an opening card now
	_build_objective()
	_build_stats()
	_build_death()

func _chip(text: String) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.02)
	sb.border_color = Color(0.847, 0.796, 0.690, 0.34)
	sb.set_border_width_all(1)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", sb)

	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 9)
	l.add_theme_color_override("font_color", W_KEY_TEXT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p

func _row(keys: Array, action: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.alignment = BoxContainer.ALIGNMENT_END
	for k in keys:
		h.add_child(_chip(String(k)))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(5, 0)
	h.add_child(gap)
	var l := Label.new()
	l.text = action
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", W_CONTROL)
	h.add_child(l)
	return h

func _build_controls() -> void:
	_controls = VBoxContainer.new()
	_controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_controls.offset_left = -260
	_controls.offset_top = -96
	_controls.offset_right = -16
	_controls.offset_bottom = -14
	_controls.alignment = BoxContainer.ALIGNMENT_END
	_controls.add_theme_constant_override("separation", 3)
	_controls.modulate.a = 0.0
	add_child(_controls)

	_controls.add_child(_row(["W", "A", "S", "D"], "move"))
	_controls.add_child(_row(["SPACE"], "vault"))
	_controls.add_child(_row(["E"], "dismiss"))
	_controls.add_child(_row(["SHIFT"], "run"))
	_controls.add_child(_row(["F"], "use"))
	_controls.add_child(_row(["I"], "bag"))

func _build_objective() -> void:
	_objective = VBoxContainer.new()
	_objective.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_objective.offset_left = 18
	_objective.offset_top = 16
	_objective.offset_right = 300
	_objective.offset_bottom = 96
	_objective.add_theme_constant_override("separation", 4)
	_objective.modulate.a = 0.0
	add_child(_objective)

	var lab := Label.new()
	lab.text = "OBJECTIVE"
	lab.add_theme_font_size_override("font_size", 9)
	lab.add_theme_color_override("font_color", W_LABEL)
	_objective.add_child(lab)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_objective.add_child(row)

	var bar := ColorRect.new()
	bar.color = Color(0.788, 0.706, 0.541, 0.55)
	bar.custom_minimum_size = Vector2(2, 18)
	row.add_child(bar)

	_objective_text = Label.new()
	_objective_text.text = ""
	_objective_text.add_theme_font_size_override("font_size", 13)
	_objective_text.add_theme_color_override("font_color", W_TEXT)
	row.add_child(_objective_text)

## Four thin bars, bottom-left, out of the way of the objective and the control list.
func _build_stats() -> void:
	var col := VBoxContainer.new()
	# centred along the bottom, directly above the build stamp: anchors on the horizontal centre
	# with symmetric offsets, so the row stays centred whatever the frame width is
	# Full width along the bottom, with the row told to centre itself inside it. Offsets worked
	# out by hand were always going to be one padding constant away from off-centre, and the
	# container's own margins shifted the result again.
	col.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	col.offset_left = 0
	col.offset_right = 0
	col.offset_top = -92
	col.offset_bottom = -30
	col.alignment = BoxContainer.ALIGNMENT_END
	col.add_theme_constant_override("separation", 4)
	add_child(col)

	# one row, four bars: the reference is a column, but a column of four capsules at this size
	# stacked to 200 px and crossed the build stamp. Side by side they read as a HUD strip.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER      # the actual centring
	row.size_flags_horizontal = Control.SIZE_FILL
	col.add_child(row)

	# name above each bar, as in the reference
	for key in ["health", "thirst", "stamina", "energy"]:
		var group := VBoxContainer.new()
		group.add_theme_constant_override("separation", 2)
		row.add_child(group)

		var lab := Label.new()
		lab.text = BAR_NAMES[key]
		lab.add_theme_font_size_override("font_size", 11)
		lab.add_theme_color_override("font_color", W_LABEL)
		group.add_child(lab)

		var bar: Control = StatBarScript.new()
		bar.set("tint", BARS[key])
		# only health shows the loss: thirst and stamina drain continuously as part of play, and
		# a red ghost on them would be permanent noise
		bar.set("show_damage", key == "health")
		bar.custom_minimum_size = Vector2(BAR_W, 14)
		group.add_child(bar)
		_bars[key] = bar

	# a tell for the one hazard that has no other sign: the rain is invisible until the bar
	# moves, and a bar moving for no visible reason reads as a bug
	_warning = Label.new()
	_warning.text = ""
	_warning.add_theme_font_size_override("font_size", 11)
	_warning.add_theme_color_override("font_color", Color("d9624a"))
	_warning.visible = false
	_warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warning.size_flags_horizontal = Control.SIZE_FILL
	col.add_child(_warning)

	# The hint line is its own label, and that is a bug fix rather than tidiness: hints used to
	# share the rain warning, and `set_stats` sets that label's visibility on every tick — so
	# every hint the pilot asked for ("the gate is chained shut", "the way out is east", the
	# vault's distance) was switched off in the frame after it was written. A test found it
	# because the sentence was published to the state bridge: `hint` was "" while the event log
	# said a miss had been recorded. One label per thing that speaks.
	_hint = Label.new()
	_hint.text = ""
	_hint.add_theme_font_size_override("font_size", 11)
	_hint.add_theme_color_override("font_color", Color("d8cbb0"))
	_hint.visible = false
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.size_flags_horizontal = Control.SIZE_FILL
	col.add_child(_hint)


## Called every published tick by main. Values are percent, 0..100.
func set_stats(d: Dictionary) -> void:
	for key in _bars.keys():
		var v: float = clampf(float(d.get(key, 0.0)), 0.0, 100.0)
		# the bar does its own urgency colouring: see StatBar._draw
		(_bars[key] as Control).call("set_value", v)

	# acid rain: only worth saying when it is actually reaching the body
	var exposed := bool(d.get("raining", false)) and bool(d.get("exposed", false))
	var coated := bool(d.get("raincoat", false))
	_warning.visible = exposed
	if exposed:
		_warning.text = "ACID RAIN — COATED" if coated else "ACID RAIN — HEALTH FALLING"
		_warning.add_theme_color_override("font_color",
			Color("8fa08a") if coated else Color("d9624a"))

func _build_death() -> void:
	_death = Control.new()
	_death.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_death.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_death.visible = false
	add_child(_death)

	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.02, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_death.add_child(dim)

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.offset_left = -220
	box.offset_top = -52
	box.offset_right = 220
	box.offset_bottom = 60
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	_death.add_child(box)

	_death_label = Label.new()
	_death_label.text = "YOU DID NOT MAKE IT"
	_death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_label.add_theme_font_size_override("font_size", 22)
	_death_label.add_theme_color_override("font_color", Color("d9624a"))
	box.add_child(_death_label)

	var hint := Label.new()
	hint.text = "[R] restart at the checkpoint      [N] start over"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", W_TEXT)
	box.add_child(hint)

## The hint currently on screen, or "" when none is.
##
## Published to the state bridge so a test can assert what the build said to a player rather
## than inferring it from a screenshot. The pilot's central complaint about the vault was that
## a miss "did nothing and said nothing", which is a claim about words on screen — the only
## honest way to test it is to read the words.
func hint_text() -> String:
	if _hint == null or not _hint.visible:
		return ""
	return _hint.text

## A one-line hint under the bars, for "it went into the bag" and similar.
func flash_hint(text: String) -> void:
	if _hint == null:
		return
	# a new hint cancels the old one's fade, or the old tween turns this one off three
	# seconds later while it is still meant to be readable
	if _hint_tween != null and _hint_tween.is_valid():
		_hint_tween.kill()
	_hint.visible = true
	_hint.modulate.a = 1.0
	_hint.text = text
	_hint.add_theme_color_override("font_color", Color("d8cbb0"))
	_hint_tween = create_tween()
	_hint_tween.tween_interval(3.0)
	_hint_tween.tween_property(_hint, "modulate:a", 0.0, 0.8)
	_hint_tween.tween_callback(func():
		_hint.visible = false
		_hint.modulate.a = 1.0)

func show_death(cause := "") -> void:
	_death_label.text = "YOU DID NOT MAKE IT" if cause == "" else cause.to_upper()
	_death.visible = true
	_death.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_death, "modulate:a", 1.0, 0.6)

func hide_death() -> void:
	_death.visible = false

func death_visible() -> bool:
	return _death != null and _death.visible

## Kept as the flag the rest of the level asks about, but there is no list to fade any more —
## the instruction is the opening card, drawn by main.gd while she is asleep.
func show_controls(seconds := 22.0) -> void:
	controls_visible = true
	_hide_at = _clock + seconds

func hide_controls() -> void:
	controls_visible = false
	_hide_at = 0.0

## Returns false when the key is unknown or nothing changed, so callers can tell a
## real transition from a no-op. The flash marks the moment the objective moves.
func set_objective(key: String) -> bool:
	if not OBJECTIVES.has(key) or key == objective:
		return false
	objective = key
	_objective_text.text = OBJECTIVES[key]
	var tw := create_tween()
	tw.tween_property(_objective, "modulate:a", 1.0, 0.5)
	var flash := create_tween()
	_objective_text.add_theme_color_override("font_color", W_FLASH)
	flash.tween_method(func(c: Color): _objective_text.add_theme_color_override("font_color", c),
		W_FLASH, W_TEXT, 1.1)
	return true

func tick(delta: float) -> void:
	_clock += delta
	if _hide_at > 0.0 and _clock > _hide_at:
		hide_controls()

func state() -> Dictionary:
	return {"objective": objective, "controlsVisible": controls_visible}
