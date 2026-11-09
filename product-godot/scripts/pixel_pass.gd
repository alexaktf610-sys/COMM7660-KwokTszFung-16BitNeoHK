extends CanvasLayer
## Sits above the 3D world and below the HUD, and redraws the frame on a pixel grid.
##
## Two things make this "pixelated and high resolution at once": the grid is only 2x
## coarser than the display, so there is still detail inside every block; and the UI
## lives on higher layers, so text is never filtered through it.

const SHADER := preload("res://scripts/post_pixel.gdshader")

@export var virtual_size := Vector2(640.0, 360.0)
@export var levels := 34.0
@export var edge_strength := 0.55

func _ready() -> void:
	layer = 2
	var rect := ColorRect.new()
	rect.name = "PixelPass"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("virtual_size", virtual_size)
	mat.set_shader_parameter("levels", levels)
	mat.set_shader_parameter("edge_strength", edge_strength)
	rect.material = mat
	add_child(rect)
