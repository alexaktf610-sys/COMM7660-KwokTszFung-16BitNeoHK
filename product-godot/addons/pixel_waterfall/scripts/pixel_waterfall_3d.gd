#pixel_waterfall_3d.gd

# Reusable stylized pixel waterfall asset for Godot 4+
#
# This script acts as the public control panel for the asset.
# Users should usually customize the root PixelWaterfall3D node,
# not the internal WaterPlane, BackWaterPlane, or particle nodes directly.
#
# Main responsibilities:
# - Resize and position the waterfall pieces.
# - Send Inspector values into the waterfall shader.
# - Control splash particle amount, color, width, and size.
# - Apply simple visual presets.
# - Make per-instance resource copies so multiple waterfalls can have different looks.

@tool
extends Node3D
# class_name removed: it collides with another addon's global class

# Preset options shown in the root Inspector.
# CUSTOM means "do not apply a preset automatically."

enum WaterfallPreset {
	CUSTOM,
	SMALL,
	DEFAULT,
	WIDE,
	MAGIC,
	TOXIC
}

var _needs_update: bool = true
var _resources_made_unique: bool = false

# -------------------------------------------------------------------
# Inspector Controls
# -------------------------------------------------------------------

@export_group("Preset")
@export var preset: WaterfallPreset = WaterfallPreset.CUSTOM:
	set(value):
		preset = value
		_apply_preset()
		_request_update()

@export_group("Shape")
@export var width: float = 2.0:
	set(value):
		width = max(value, 0.1)
		_request_update()

@export var height: float = 4.0:
	set(value):
		height = max(value, 0.1)
		_request_update()


@export_group("Layering")
@export var back_layer_offset: float = 0.03:
	set(value):
		back_layer_offset = value
		_request_update()

@export var splash_z_offset: float = -0.04:
	set(value):
		splash_z_offset = value
		_request_update()


@export_group("Water Style")
@export var base_color: Color = Color(0.43, 0.78, 0.79, 0.82):
	set(value):
		base_color = value
		_request_update()

@export var inner_streak_color: Color = Color(0.31, 0.67, 0.69, 0.95):
	set(value):
		inner_streak_color = value
		_request_update()

@export var bright_streak_color: Color = Color(0.83, 0.96, 0.97, 0.98):
	set(value):
		bright_streak_color = value
		_request_update()

@export var edge_color: Color = Color(0.78, 1.0, 1.0, 0.9):
	set(value):
		edge_color = value
		_request_update()

@export_range(0.0, 1.0) var edge_brightness: float = 1.0:
	set(value):
		edge_brightness = value
		_request_update()

@export_range(0.01, 0.5) var edge_width: float = 0.31:
	set(value):
		edge_width = value
		_request_update()

@export_range(0.0, 2.0) var flow_speed: float = 0.55:
	set(value):
		flow_speed = value
		_request_update()

@export_range(8.0, 128.0) var pixel_resolution: float = 64.0:
	set(value):
		pixel_resolution = value
		_request_update()

@export_range(0.25, 4.0) var detail_scale: float = 1.0:
	set(value):
		detail_scale = value
		_request_update()

@export_range(0.0, 1.0) var opacity: float = 0.82:
	set(value):
		opacity = value
		_request_update()

@export_group("Splash")
@export var splash_enabled: bool = true:
	set(value):
		splash_enabled = value
		_request_update()

@export_range(0, 512) var big_splash_amount: int = 18:
	set(value):
		big_splash_amount = value
		_request_update()

@export_range(0, 256) var small_splash_amount: int = 10:
	set(value):
		small_splash_amount = value
		_request_update()

@export var big_splash_color: Color = Color(1.0, 1.0, 1.0, 1.0):
	set(value):
		big_splash_color = value
		_request_update()

@export var small_splash_color: Color = Color(0.75, 1.0, 1.0, 1.0):
	set(value):
		small_splash_color = value
		_request_update()

@export_range(0.1, 2.0) var splash_width_multiplier: float = 1.1:
	set(value):
		splash_width_multiplier = value
		_request_update()
		

@export_range(0.05, 4.0) var big_splash_size: float = 1.0:
	set(value):
		big_splash_size = value
		_request_update()

@export_range(0.05, 4.0) var small_splash_size: float = 1.0:
	set(value):
		small_splash_size = value
		_request_update()

@export var big_splash_base_size: Vector2 = Vector2(0.13, 0.13):
	set(value):
		big_splash_base_size = value
		_request_update()

@export var small_splash_base_size: Vector2 = Vector2(0.05, 0.05):
	set(value):
		small_splash_base_size = value
		_request_update()

@export_group("Rendering")
@export var water_render_priority: int = -1:
	set(value):
		water_render_priority = value
		_request_update()

@export var big_splash_render_priority: int = 1:
	set(value):
		big_splash_render_priority = value
		_request_update()

@export var small_splash_render_priority: int = 2:
	set(value):
		small_splash_render_priority = value
		_request_update()

# -------------------------------------------------------------------
# Godot Lifecycle
# -------------------------------------------------------------------

# Called when the node enters the scene tree.
# In @tool scripts, this also runs inside the editor.
func _enter_tree() -> void:
	set_process(true)
	_make_instance_resources_unique()
	_request_update()

# Called when the node is ready.
# We request an update so the asset reflects the current Inspector values.
func _ready() -> void:
	set_process(true)
	_make_instance_resources_unique()
	_request_update()

# Runs in the editor and during play.
# We only update when something changes
func _process(_delta: float) -> void:
	if _needs_update:
		_update_waterfall()
		_update_materials()
		_update_splash()
		_update_rendering()
		_needs_update = false

# Marks the asset as needing a refresh.
# Deferred calls help avoid editor timing issues with @tool scripts.
func _request_update() -> void:
	_needs_update = true
	call_deferred("_update_waterfall")
	call_deferred("_update_materials")
	call_deferred("_update_splash")
	call_deferred("_update_rendering")

# -------------------------------------------------------------------
# Waterfall Layout
# -------------------------------------------------------------------

# Updates child positions and scale based on the root width/height.
# The root acts like the top anchor of the waterfall.
func _update_waterfall() -> void:
	var water_plane := get_node_or_null("WaterPlane") as MeshInstance3D
	var back_water_plane := get_node_or_null("BackWaterPlane") as MeshInstance3D
	var foam_plane := get_node_or_null("FoamPlane") as MeshInstance3D
	var splash_big_particles := get_node_or_null("SplashBigParticles") as GPUParticles3D
	var splash_small_particles := get_node_or_null("SplashSmallParticles") as GPUParticles3D
	var impact_marker := get_node_or_null("ImpactMarker") as Marker3D

	if water_plane:
		water_plane.position = Vector3(0.0, -height * 0.5, 0.0)
		water_plane.scale = Vector3(width, height, 1.0)

	if back_water_plane:
		back_water_plane.position = Vector3(0.0, -height * 0.5, back_layer_offset)
		back_water_plane.scale = Vector3(width, height, 1.0)

	if foam_plane:
		foam_plane.position = Vector3(0.0, -height, splash_z_offset)
		foam_plane.scale = Vector3(width * 1.1, 0.45, 1.0)

	if splash_big_particles:
		splash_big_particles.position = Vector3(0.0, -height, splash_z_offset)

	if splash_small_particles:
		splash_small_particles.position = Vector3(0.0, -height, splash_z_offset)

	if impact_marker:
		impact_marker.position = Vector3(0.0, -height, 0.0)

# Makes material/mesh/process resources unique per instance.
# Without this, changing one waterfall preset could affect every instance sharing the same resource.
func _make_instance_resources_unique() -> void:
	if _resources_made_unique:
		return

	_resources_made_unique = true

	var water_plane := get_node_or_null("WaterPlane") as MeshInstance3D
	var back_water_plane := get_node_or_null("BackWaterPlane") as MeshInstance3D
	var splash_big_particles := get_node_or_null("SplashBigParticles") as GPUParticles3D
	var splash_small_particles := get_node_or_null("SplashSmallParticles") as GPUParticles3D

	_make_mesh_material_unique(water_plane)
	_make_mesh_material_unique(back_water_plane)

	_make_particle_resources_unique(splash_big_particles)
	_make_particle_resources_unique(splash_small_particles)


func _make_mesh_material_unique(mesh_instance: MeshInstance3D) -> void:
	if mesh_instance == null:
		return

	var material := mesh_instance.get_active_material(0)

	if material:
		var unique_material := material.duplicate()
		mesh_instance.set_surface_override_material(0, unique_material)


func _make_particle_resources_unique(particles: GPUParticles3D) -> void:
	if particles == null:
		return

	if particles.process_material:
		particles.process_material = particles.process_material.duplicate()

	var draw_mesh: Mesh = particles.draw_pass_1

	if draw_mesh:
		var unique_mesh: Mesh = draw_mesh.duplicate()

		var material: Material = unique_mesh.surface_get_material(0)
		if material:
			var unique_material: Material = material.duplicate()
			unique_mesh.surface_set_material(0, unique_material)

		particles.draw_pass_1 = unique_mesh

# Updates render priority for transparent waterfall and splash materials.
# This helps users solve transparency sorting conflicts with other transparent objects.
func _update_rendering() -> void:
	var water_plane := get_node_or_null("WaterPlane") as MeshInstance3D
	var back_water_plane := get_node_or_null("BackWaterPlane") as MeshInstance3D
	var splash_big_particles := get_node_or_null("SplashBigParticles") as GPUParticles3D
	var splash_small_particles := get_node_or_null("SplashSmallParticles") as GPUParticles3D

	_apply_mesh_render_priority(water_plane, water_render_priority)
	_apply_mesh_render_priority(back_water_plane, water_render_priority)

	_apply_particle_render_priority(splash_big_particles, big_splash_render_priority)
	_apply_particle_render_priority(splash_small_particles, small_splash_render_priority)
	
func _apply_mesh_render_priority(mesh_instance: MeshInstance3D, priority: int) -> void:
	if mesh_instance == null:
		return

	var material := mesh_instance.get_active_material(0)

	if material:
		material.render_priority = priority


func _apply_particle_render_priority(particles: GPUParticles3D, priority: int) -> void:
	if particles == null:
		return

	var mesh := particles.draw_pass_1
	if mesh == null:
		return

	var material := mesh.surface_get_material(0)

	if material:
		material.render_priority = priority

# -------------------------------------------------------------------
# Water Shader Updates
# -------------------------------------------------------------------

# Sends root Inspector values into the water ShaderMaterial.
func _update_materials() -> void:
	var water_plane := get_node_or_null("WaterPlane") as MeshInstance3D
	var back_water_plane := get_node_or_null("BackWaterPlane") as MeshInstance3D

	_apply_water_shader_params(water_plane)
	_apply_water_shader_params(back_water_plane)


# Applies shader parameters to one mesh instance if it has a ShaderMaterial.
func _apply_water_shader_params(mesh_instance: MeshInstance3D) -> void:
	if mesh_instance == null:
		return

	var material := mesh_instance.get_active_material(0)

	if material is ShaderMaterial:
		material.set_shader_parameter("base_color", base_color)
		material.set_shader_parameter("inner_streak_color", inner_streak_color)
		material.set_shader_parameter("bright_streak_color", bright_streak_color)
		material.set_shader_parameter("flow_speed", flow_speed)
		material.set_shader_parameter("pixel_size", pixel_resolution)
		material.set_shader_parameter("opacity", opacity)
		material.set_shader_parameter("edge_color", edge_color)
		material.set_shader_parameter("edge_brightness", edge_brightness)
		material.set_shader_parameter("edge_width", edge_width)
		material.set_shader_parameter("detail_scale", detail_scale)

# -------------------------------------------------------------------
# Splash Particle Updates
# -------------------------------------------------------------------

# Updates splash particle visibility, amount, color, emission width, and visual size.
func _update_splash() -> void:
	var splash_big_particles := get_node_or_null("SplashBigParticles") as GPUParticles3D
	var splash_small_particles := get_node_or_null("SplashSmallParticles") as GPUParticles3D

	if splash_big_particles:
		splash_big_particles.emitting = splash_enabled
		splash_big_particles.amount = big_splash_amount
		_apply_particle_color(splash_big_particles, big_splash_color)
		_apply_particle_emission_width(splash_big_particles, width * splash_width_multiplier)
		_apply_particle_quad_size(splash_big_particles, big_splash_base_size, big_splash_size)

	if splash_small_particles:
		splash_small_particles.emitting = splash_enabled
		splash_small_particles.amount = small_splash_amount
		_apply_particle_color(splash_small_particles, small_splash_color)
		_apply_particle_emission_width(splash_small_particles, width * splash_width_multiplier)
		_apply_particle_quad_size(splash_small_particles, small_splash_base_size, small_splash_size)

# Changes the particle's visual material color.
# This affects the drawn squares, not the particle movement.
func _apply_particle_color(particles: GPUParticles3D, color: Color) -> void:
	if particles == null:
		return

	var mesh := particles.draw_pass_1
	if mesh == null:
		return

	var material := mesh.surface_get_material(0)

	if material is StandardMaterial3D:
		material.albedo_color = color

# Adjusts how wide the particle emitter spreads across the waterfall bottom.
# Emission box extents are half-size values, so target_width * 0.5 gives the full width.
func _apply_particle_emission_width(particles: GPUParticles3D, target_width: float) -> void:
	if particles == null:
		return

	var process_material := particles.process_material

	if process_material is ParticleProcessMaterial:
		process_material.emission_box_extents.x = target_width * 0.5

# Changes the QuadMesh size used to draw each particle.
# This changes visual particle size without scaling the whole emitter.
func _apply_particle_quad_size(particles: GPUParticles3D, base_size: Vector2, size_multiplier: float) -> void:
	if particles == null:
		return

	var quad_mesh := particles.draw_pass_1 as QuadMesh

	if quad_mesh == null:
		return

	quad_mesh.size = base_size * size_multiplier

# -------------------------------------------------------------------
# Presets
# -------------------------------------------------------------------

# Restores the natural/default waterfall values.
# Other presets call this first so they do not inherit settings from the previous preset.
func _apply_default_values() -> void:
	width = 2.0
	height = 4.0

	back_layer_offset = 0.03
	splash_z_offset = -0.04

	base_color = Color(0.43, 0.78, 0.79, 0.82)
	inner_streak_color = Color(0.31, 0.67, 0.69, 0.95)
	bright_streak_color = Color(0.83, 0.96, 0.97, 0.98)

	edge_color = Color(0.78, 1.0, 1.0, 0.9)
	edge_brightness = 1.0
	edge_width = 0.31

	flow_speed = 0.55
	pixel_resolution = 64.0
	detail_scale = 1.0
	opacity = 0.82

	splash_enabled = true
	big_splash_amount = 18
	small_splash_amount = 10
	big_splash_color = Color(1.0, 1.0, 1.0, 1.0)
	small_splash_color = Color(0.75, 1.0, 1.0, 1.0)
	splash_width_multiplier = 1.1
	big_splash_size = 1.0
	small_splash_size = 1.0
	
	water_render_priority = -1
	big_splash_render_priority = 1
	small_splash_render_priority = 2

# Applies a complete preset.
# Each non-custom preset starts from default values, then overrides what makes it unique.
func _apply_preset() -> void:
	match preset:
		WaterfallPreset.CUSTOM:
			return

		WaterfallPreset.DEFAULT:
			_apply_default_values()
			big_splash_size = 1.0
			small_splash_size = 1.0

		WaterfallPreset.SMALL:
			_apply_default_values()
			width = 1.4
			height = 2.8
			flow_speed = 0.65
			pixel_resolution = 48.0
			detail_scale = 0.9
			big_splash_amount = 6
			small_splash_amount = 6
			splash_width_multiplier = 1.0
			big_splash_size = 0.75
			small_splash_size = 0.75

		WaterfallPreset.WIDE:
			_apply_default_values()
			width = 5.0
			height = 5.0
			flow_speed = 0.5
			pixel_resolution = 96.0
			detail_scale = 2.5
			big_splash_amount = 36
			small_splash_amount = 18
			splash_width_multiplier = 1.15
			big_splash_size = 1.2
			small_splash_size = 1.0

		WaterfallPreset.MAGIC:
			_apply_default_values()
			width = 2.2
			height = 4.5
			base_color = Color(0.55, 0.85, 1.0, 0.78)
			inner_streak_color = Color(0.35, 0.55, 0.95, 0.95)
			bright_streak_color = Color(0.9, 0.85, 1.0, 1.0)
			edge_color = Color(0.52, 0.15, 1.0, 1.0)
			edge_brightness = 0.65
			edge_width = 0.28
			flow_speed = 0.45
			pixel_resolution = 64.0
			detail_scale = 1.2
			big_splash_color = Color(0.41, 0.48, 1.0, 1.0)
			small_splash_color = Color(1.0, 0.64, 0.98, 0.96)
			big_splash_amount = 18
			small_splash_amount = 14
			splash_width_multiplier = 1.1
			big_splash_size = 1.15
			small_splash_size = 0.9

		WaterfallPreset.TOXIC:
			_apply_default_values()
			width = 2.2
			height = 4.0
			base_color = Color(0.55, 0.88, 0.59, 0.82)
			inner_streak_color = Color(0.21, 0.63, 0.27, 0.95)
			bright_streak_color = Color(0.82, 1.0, 0.18, 1.0)
			edge_color = Color(0.78, 1.0, 0.28, 1.0)
			edge_brightness = 0.75
			edge_width = 0.30
			flow_speed = 0.38
			pixel_resolution = 64.0
			detail_scale = 1.1
			opacity = 0.88
			big_splash_color = Color(0.75, 1.0, 0.12, 1.0)
			small_splash_color = Color(0.45, 1.0, 0.18, 1.0)
			big_splash_amount = 16
			small_splash_amount = 12
			splash_width_multiplier = 1.08
			big_splash_size = 1.35
			small_splash_size = 1.1
