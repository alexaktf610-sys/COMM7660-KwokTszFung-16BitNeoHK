shader_type canvas_item;
// A pixel-art pass that keeps the display crisp.
//
// The world is snapped to a virtual grid and its colours are banded, but the grid is
// 640x360 inside a 1280x720 frame — 2x2 blocks, not 4x4 mush — and the pass adds its
// own edge term so shapes stay readable. Anything drawn on a CanvasLayer above this
// one (the guidance HUD at 5, the bag at 11) is untouched and stays sharp.

// canvas_item has no SCREEN_TEXTURE built-in: it must be declared. Without this the
// shader fails to compile and the ColorRect draws its own white.
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 virtual_size = vec2(640.0, 360.0);
uniform float levels : hint_range(4.0, 64.0) = 22.0;
uniform float edge_strength : hint_range(0.0, 1.5) = 0.55;

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

// 4x4 ordered dither, procedurally — no array constant needed. Without this, banding
// a smooth falloff draws contour rings around every lamp; with it, the gradient breaks
// into the checkerboard the reference art uses.
float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x / 2.0 + a.y * a.y * 0.75);
}

float bayer4(vec2 a) {
	return bayer2(0.5 * a) * 0.25 + bayer2(a);
}

void fragment() {
	vec2 cell = 1.0 / virtual_size;
	// sample at the centre of the block, so the whole block takes one colour
	vec2 uv = (floor(SCREEN_UV / cell) + 0.5) * cell;

	vec3 c = texture(screen_tex, uv).rgb;
	// band the tone: this is what makes a shaded render read as drawn. The dither
	// offset is taken on the *block* grid, so the pattern is as coarse as the pixels.
	vec2 block = floor(SCREEN_UV / cell);
	// a full-strength Bayer offset turns large flat walls into a screen door. At 60%
	// it still breaks the contours without becoming the texture itself.
	float d = mix(0.5, bayer4(block), 0.55);
	c = floor(c * (levels - 1.0) + d) / (levels - 1.0);

	// The outline used to cost two extra screen fetches per pixel — three in total,
	// which is what pushed the software renderer in CI below the frame rate where the
	// physics catch-up can keep the simulation real-time. Derivatives of a block-snapped
	// colour are zero inside a block and a step at its boundary, so they give the same
	// outline for one fetch instead of three.
	float l = luma(c);
	float e = clamp((abs(dFdx(l)) + abs(dFdy(l))) * 6.0, 0.0, 1.0);
	c *= 1.0 - edge_strength * smoothstep(0.05, 0.30, e);

	COLOR = vec4(c, 1.0);
}
