shader_type spatial;

render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform vec4 base_color : source_color = vec4(0.43, 0.78, 0.79, 0.82);
uniform vec4 inner_streak_color : source_color = vec4(0.31, 0.67, 0.69, 0.95);
uniform vec4 bright_streak_color : source_color = vec4(0.83, 0.96, 0.97, 0.98);

uniform float flow_speed = 0.55;
uniform float pixel_size = 64.0;
uniform float inner_streak_amount = 0.75;
uniform float bright_streak_amount = 1.0;

uniform vec4 edge_color : source_color = vec4(0.78, 1.0, 1.0, 0.9);
uniform float edge_brightness = 1.0;
uniform float edge_width = 0.31;
uniform float opacity = 0.82;

uniform float detail_scale = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

void fragment() {
	vec2 uv = UV;

	// Pixelate the UVs so the pattern feels blocky instead of smooth.
	vec2 p_uv = floor(uv * pixel_size) / pixel_size;

	float t = TIME * flow_speed;

	// Start from the base waterfall color.
	vec3 color = base_color.rgb;

	// Add an independent stylized side tint/edge glow.
	float dist_from_center = abs(p_uv.x - 0.5) * 2.0;
	float edge_start = 1.0 - edge_width;
	float edge_mask = smoothstep(edge_start, 1.0, dist_from_center);
	color = mix(color, edge_color.rgb, edge_mask * edge_brightness);

	// ------------------------------------------------------------
	// 1) INNER VERTICAL STREAK MASS
	// ------------------------------------------------------------
	vec2 inner_uv = vec2(p_uv.x, p_uv.y - t * 0.65);

	vec2 inner_cell = vec2(
		floor(inner_uv.x * 12.0 * detail_scale),
		floor(inner_uv.y * 20.0 * detail_scale)
	);

	float inner_a = hash(vec2(inner_cell.x, floor(inner_cell.y * 0.30)));
	float inner_b = hash(vec2(inner_cell.x * 0.73 + 4.0, floor(inner_cell.y * 0.18) + 7.0));
	float inner_value = inner_a * 0.65 + inner_b * 0.35;
	float inner_mask = step(0.52, inner_value);

	color = mix(color, inner_streak_color.rgb, inner_mask * inner_streak_amount);

	// ------------------------------------------------------------
	// 2) BRIGHT IRREGULAR FALLING STREAKS
	// ------------------------------------------------------------
	vec2 bright_uv = vec2(p_uv.x, p_uv.y - t * 1.25);

	vec2 bright_cell = vec2(
		floor(bright_uv.x * 24.0 * detail_scale),
		floor(bright_uv.y * 48.0 * detail_scale)
	);

	float bright_a = hash(vec2(bright_cell.x + 13.0, floor(bright_cell.y * 0.16)));
	float bright_b = hash(vec2(bright_cell.x * 1.71 + 5.0, floor(bright_cell.y * 0.38)));
	float bright_value = bright_a * 0.72 + bright_b * 0.28;
	float bright_mask = step(0.84, bright_value);

	color = mix(color, bright_streak_color.rgb, bright_mask * bright_streak_amount);

	float alpha = opacity;
	alpha = max(alpha, bright_mask * bright_streak_color.a);

	ALBEDO = color;
	ALPHA = alpha;
}