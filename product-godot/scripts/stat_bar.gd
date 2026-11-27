class_name StatBar
extends Control
## One capsule bar, drawn rather than assembled from ColorRects.
##
## The reference has a pale rounded track, a coloured fill that keeps the capsule's rounded
## end, a dark outline and a white glint along the top. StyleBoxFlat gets the capsule right at
## any width, where a stretched texture would smear its cap.

const OUTLINE := Color(0.08, 0.09, 0.11)
const TRACK := Color(0.72, 0.72, 0.80)
const GLINT := Color(1, 1, 1, 0.78)

var value := 100.0          # percent
var tint := Color(0.45, 0.70, 0.40)
## Health only: when the value falls, a red ghost of what was just lost is left behind and
## drains back over about a second. Without it a 5%-per-second drain under acid rain moves the
## fill so slowly that it reads as nothing happening at all.
var show_damage := false
var _ghost := 100.0
var _hold := 0.0
var empty_tint := Color(0.85, 0.25, 0.20)   # used when the bar is in trouble


func _ready() -> void:
	custom_minimum_size = Vector2(190, 18)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_value(v: float) -> void:
	var c := clampf(v, 0.0, 100.0)
	if is_equal_approx(c, value):
		return
	if show_damage and c < value:
		_ghost = maxf(_ghost, value)
		_hold = 0.45
	value = c
	if show_damage and c > _ghost:
		_ghost = c
	queue_redraw()


func _process(delta: float) -> void:
	if not show_damage:
		return
	if _hold > 0.0:
		_hold -= delta
	elif _ghost > value + 0.05:
		_ghost = maxf(value, _ghost - 34.0 * delta)
		queue_redraw()


func _draw() -> void:
	var h := size.y
	var w := size.x
	var r := h * 0.5

	# the case, then the well inside it
	_box(Rect2(Vector2.ZERO, Vector2(w, h)), OUTLINE, r)
	_box(Rect2(Vector2(2, 2), Vector2(w - 4, h - 4)), TRACK, maxf(1.0, r - 2))

	# the fill, which keeps a rounded end even at a sliver
	var full := w - 4.0
	var fw := full * value / 100.0
	# the ghost sits between the track and the fill, so the fill's rounded end stays on top of it
	if show_damage and _ghost > value + 0.05:
		var gw := full * (_ghost - value) / 100.0
		if gw > 0.5:
			_box(Rect2(Vector2(2.0 + fw, 2), Vector2(gw, h - 4)),
				Color(0.86, 0.22, 0.18, 0.95), maxf(1.0, r - 2))
	if fw > 0.5:
		var col := tint if value > 20.0 else tint.lerp(empty_tint, 0.7)
		_box(Rect2(Vector2(2, 2), Vector2(maxf(fw, h - 4), h - 4)), col, maxf(1.0, r - 2))

	# the glint: a light line just inside the top edge, over the filled part only
	if fw > 6.0:
		draw_rect(Rect2(Vector2(5, 4), Vector2(minf(fw - 6.0, full) - 1.0, 2)), GLINT)


func _box(rect: Rect2, colour: Color, radius: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = colour
	sb.corner_radius_top_left = int(radius)
	sb.corner_radius_top_right = int(radius)
	sb.corner_radius_bottom_left = int(radius)
	sb.corner_radius_bottom_right = int(radius)
	sb.anti_aliasing = false                 # crisp edges, to match the pixel art
	draw_style_box(sb, rect)
