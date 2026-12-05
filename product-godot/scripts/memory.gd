extends CanvasLayer
## The memory overlay — task 3.
##
## The locket's memory, revealed one line at a time, over a black screen. Same
## content, same pacing and the same dismissal rule as v0.1: 2.8 s per line, any key
## lets go, and there is deliberately no guard on completeness.
##
## That last point is not laziness. A player who reads two lines and walks away has
## learned what the relic is; forcing twenty-two seconds on them would be the engine
## deciding how long a memory takes. The recorded 29 s is the read-in-full figure and
## the ~7 s is the dismissed-at-the-first-line figure, and both are real.
##
## Two layout decisions that cost time to find:
##
##   1. Reveal with `visible_characters`, never by rewriting `text`. Rewriting resizes
##      the label on every character, so a line that wraps mid-sentence shoves every
##      line below it down the screen. Setting the full text once and revealing it
##      leaves the layout fixed and the typing still reads as typing.
##   2. Everything has to fit 720 px. The first version put 8 lines at 44 px plus
##      title, photo, closing, engraving and hint in one centred column — 770 px of
##      content in 580 px of space — so the closing beat, which is the whole point of
##      the overlay, was pushed below the bottom edge and never appeared. Metrics were
##      cut until the engraving sits on screen with room to spare.

signal closed

const Text := preload("res://scripts/relic_memory.gd")

const FADE_IN := 0.25
const TYPE_TIME := 0.30      # was 0.55: the reveal read as slow at 1 char per 18 frames
const CLOSING_FADE := 1.6
const HINT_DELAY := 2.2

const PAPER := Color("e8e3d7")
const WARM := Color("f0dfbe")
const DIM := Color("7c828a")
const DIMMER := Color("5a6067")
const HINT := Color("464b51")

var is_open := false
var _t := 0.0
var _max_line := 0

var _root: Control
var _veil: ColorRect
var _body: VBoxContainer
var _labels: Array[Label] = []
var _frame: Control
var _closing: Label
var _engraving: TextureRect
var _photo: TextureRect
var _hint: Label

func _ready() -> void:
	layer = 10
	visible = false
	_build()

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_veil = ColorRect.new()
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.color = Color(0.016, 0.019, 0.024, 0.0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_veil)

	# Not a MarginContainer. The card's content is taller than the window at 960x540, and a
	# container has nowhere to put the overflow: the column centred itself, ran off the top and
	# the cut fell through the first typed line, so "black" rendered as "black" with the tops of
	# its letters gone — two participants read H as N. A plain Control plus _fit() scales the
	# whole column to whatever room there is, at any window size, so nothing can be clipped.
	_frame = Control.new()
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.offset_left = 70.0
	_frame.offset_right = -70.0
	_frame.offset_top = 22.0
	_frame.offset_bottom = -30.0
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_frame)

	_body = VBoxContainer.new()
	_body.alignment = BoxContainer.ALIGNMENT_BEGIN
	_body.add_theme_constant_override("separation", 9)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_body)

	_body.add_child(_label(Text.TITLE.to_upper(), 13, DIM, false))
	_body.add_child(_label(Text.PHOTO, 13, DIMMER, false))
	# One participant asked what the object *is* — the word for it never appears in plain
	# language anywhere in the game, only the object's name. This is that sentence.
	_body.add_child(_label("A locket: the small thing people kept so someone would not be forgotten.", 12, DIMMER, false))

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(gap)

	for line in Text.LINES:
		var l := _label(line, 17, PAPER, true)
		_body.add_child(l)
		_labels.append(l)

	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 10)
	gap2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(gap2)

	_closing = _label(Text.CLOSING, 17, WARM, false)
	_body.add_child(_closing)

	# the print of the family, revealed here rather than on the prop: this is the beat where
	# the player is reading about it, so this is where it belongs
	_photo = TextureRect.new()
	_photo.texture = load("res://assets/locket_open.png")
	_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE     # natural size overflowed the frame
	_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_photo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_photo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_photo.custom_minimum_size = Vector2(156, 196)   # both axes: with IGNORE_SIZE a zero width collapses
	_photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(_photo)

	_engraving = TextureRect.new()
	_engraving.texture = load("res://assets/engraving.png")
	# natural size, nearest sampling, no scaling at all.
	#
	# Downscaling this to 38 px tall produced a ghosted double row of strokes — the
	# mip chain on a 351x112 texture sampled through a 3x reduction. Rendering it at
	# its own size is both crisper and impossible to get wrong, and 112 px is a fair
	# size for the last beat of the memory.
	_engraving.expand_mode = TextureRect.EXPAND_KEEP_SIZE
	_engraving.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_engraving.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_engraving.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_engraving.custom_minimum_size = Vector2(0, 112)
	_engraving.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(_engraving)

	# the hint lives outside the column, pinned to the bottom: it must not compete
	# with the text for vertical space, and it must not autowrap — a zero-width node
	# with autowrap on turns one line into a vertical column of single letters
	_hint = _label("press any key", 12, HINT, false)
	_hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -34
	_hint.offset_bottom = -14
	_root.add_child(_hint)

## Scale the column to the room it has. The card is a fixed amount of text, the window is not,
## and this is the difference between a card that fits a projector and one that clips a letter.
##
## The height is summed here rather than read from get_combined_minimum_size(): a wrapped label
## reports a minimum width of about one character until it has been given a width, so asking the
## container before laying it out said 6412 px tall, and scaling to that would have shrunk the
## whole card to a tenth of its size. Give each label the frame's width, then ask.
func _fit() -> void:
	if _body == null or _frame == null:
		return
	var w: float = _frame.size.x
	var sep: float = _body.get_theme_constant("separation")
	var h := 0.0
	var n := 0
	for c in _body.get_children():
		if not (c is Control):
			continue
		var cc := c as Control
		if cc is Label:
			var l := cc as Label
			l.size = Vector2(w, l.size.y)
			h += l.get_minimum_size().y
		elif cc is TextureRect:
			h += cc.custom_minimum_size.y
		else:
			h += cc.custom_minimum_size.y
		n += 1
	if n > 1:
		h += sep * float(n - 1)
	if h <= 1.0:
		return
	var sc: float = minf(1.0, _frame.size.y / h)
	_body.pivot_offset = Vector2.ZERO
	_body.size = Vector2(w, h)
	_body.scale = Vector2(sc, sc)
	_body.position = Vector2(0.0, (_frame.size.y - h * sc) * 0.5)


func _label(text: String, size: int, col: Color, typing: bool) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("line_spacing", 5)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if typing:
		l.text = text
		l.visible_characters = 0
		l.set_meta("full", text)
	else:
		l.text = text
	return l

func open() -> void:
	if is_open:
		return
	is_open = true
	visible = true
	_t = 0.0
	_max_line = 0
	for l in _labels:
		l.visible_characters = 0
		l.modulate.a = 0.0
	_closing.modulate.a = 0.0
	_engraving.modulate.a = 0.0
	_photo.modulate.a = 0.0
	_hint.modulate.a = 0.0
	_veil.color.a = 1.0
	_fit()

func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	closed.emit()

func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		# E is the dismiss key everywhere else in the game, so it goes on closing the card.
		# Any other key (SPACE included) reveals the whole thing instead of throwing it away —
		# before this, the only thing any key could do was close, so a player who wanted the
		# words faster lost them, and two participants dismissed it inside two seconds (P3).
		# Losing it is survivable now anyway: the locket in the bag reopens the card.
		if (event as InputEventKey).keycode == KEY_E:
			close()
		elif not _all_shown():
			_show_all()
		else:
			close()
		get_viewport().set_input_as_handled()


## Everything typed, printed and faded in.
func _all_shown() -> bool:
	var end := float(_labels.size()) * Text.SECONDS_PER_LINE + CLOSING_FADE
	return _t >= end


func _show_all() -> void:
	_t = float(_labels.size()) * Text.SECONDS_PER_LINE + CLOSING_FADE + 0.1
	for l in _labels:
		l.modulate.a = 1.0
		l.visible_characters = -1
	_closing.modulate.a = 1.0
	_engraving.modulate.a = 1.0
	_photo.modulate.a = 1.0
	_hint.modulate.a = 0.8
	_max_line = _labels.size()

## Driven from main's _physics_process so the reveal is tied to game time, not to
## frames: a background tab that throttles rendering must not slow the memory down.
func tick(delta: float) -> void:
	if not is_open:
		return
	_t += delta

	for i in _labels.size():
		var local: float = _t - float(i) * Text.SECONDS_PER_LINE
		if local < 0.0:
			continue
		var l := _labels[i]
		l.modulate.a = min(local / FADE_IN, 1.0)
		var full: String = l.get_meta("full")
		var k := int(clamp(local / TYPE_TIME, 0.0, 1.0) * float(full.length()))
		l.visible_characters = k
		_max_line = maxi(_max_line, i + 1)

	var closing_start := float(_labels.size()) * Text.SECONDS_PER_LINE
	if _t >= closing_start:
		var a: float = clamp((_t - closing_start) / CLOSING_FADE, 0.0, 1.0)
		_closing.modulate.a = a
		_engraving.modulate.a = a

	# in early and stays: the print is the thing being described
	_photo.modulate.a = clamp(_t / 0.5, 0.0, 1.0)
	_hint.text = "E closes · space skips" if not _all_shown() else "E closes"
	_hint.modulate.a = clamp((_t - HINT_DELAY) / 1.2, 0.0, 1.0) * 0.8

## Seconds into the memory, and how many lines were actually revealed — the two
## numbers the write-up asks for when it asks whether they read it or clicked past.
func elapsed() -> float:
	return _t

func max_line() -> int:
	return _max_line

## For the tests: which line is on screen, and how far into the memory we are.
func line_index() -> int:
	return int(min(floor(_t / Text.SECONDS_PER_LINE), float(_labels.size())))
