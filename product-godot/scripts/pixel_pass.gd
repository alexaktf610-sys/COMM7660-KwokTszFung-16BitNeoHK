extends CanvasLayer
## Sits above the 3D world and below the HUD, and redraws the frame on a pixel grid.
##
## Two things make this "pixelated and high resolution at once": the grid is only 2x
## coarser than the display, so there is still detail inside every block; and the UI
## lives on higher layers, so text is never filtered through it.
##
## `?pixel=0` turns it off. The test suite uses that: a full-screen pass halves the
## frame rate on a software renderer, which is fine for a player and ruinous for a
## suite with fixed 20-second waits — and it is a filter, not behaviour, so the tests
## are not losing coverage of anything they are meant to catch.
##
## It also switches itself off on a machine that cannot afford it. A full-screen pass
## costs a screen fetch per pixel, and on a software renderer — the CI runner, a
## laptop on integrated graphics — that takes the frame rate below the point where
## Godot's physics catch-up can keep the simulation real-time. The filter is cosmetic;
## the game is not. Losing the filter is the right trade, and it has to be automatic
## because the machine that needs it cannot be asked.

const SHADER := preload("res://scripts/post_pixel.gdshader")

@export var virtual_size := Vector2(640.0, 360.0)
@export var levels := 34.0
@export var edge_strength := 0.55
@export var min_fps := 5.0

var _rect: ColorRect
var _warm := 0.0
var _acc := 0.0
var _frames := 0
var _measured := false

func _ready() -> void:
	var mode := _query_mode()
	if mode == "0":
		visible = false
		set_process(false)
		return
	if mode == "1":
		# forced on: used for look tests and screenshots, where the machine is slow by
		# circumstance rather than by capability
		set_process(false)

	layer = 2
	_rect = ColorRect.new()
	_rect.name = "PixelPass"
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("virtual_size", virtual_size)
	mat.set_shader_parameter("levels", levels)
	mat.set_shader_parameter("edge_strength", edge_strength)
	_rect.material = mat
	add_child(_rect)

func _query_mode() -> String:
	if not OS.has_feature("web"):
		return ""
	var query := str(JavaScriptBridge.eval("window.location.search", true))
	if query.contains("pixel=0"):
		return "0"
	if query.contains("pixel=1"):
		return "1"
	return ""

func _process(delta: float) -> void:
	if _measured:
		return
	# Do not measure the boot. The first two seconds include shader compilation and
	# the wasm start, and on a machine that runs the game perfectly well that stall
	# reads as two frames per second — which is how the filter switched itself off on
	# a machine that could afford it.
	_warm += delta
	if _warm < 2.0:
		return
	_acc += delta
	_frames += 1
	if _acc < 2.0:
		return
	_measured = true
	if _frames / _acc < min_fps:
		visible = false
	set_process(false)
