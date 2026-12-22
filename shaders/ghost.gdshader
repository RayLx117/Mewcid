// The cat's idea of what it is about to build: faint, flickering, never quite complete.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

instance uniform float amount = 0.0; // 0 hidden, 1 as clear as it gets
instance uniform float built_to = 0.0; // height that is already built

varying vec3 cube_pos;
varying vec3 color;

void vertex() {
	cube_pos = VERTEX - NORMAL * 0.05;
	color = COLOR.rgb;
}

void fragment() {
	vec3 id = floor(cube_pos / 0.1 + 0.01);
	float h = hash12(id.xy + id.z * 13.0);
	float there = 0.5 + 0.5 * sin(shift_time * mix(0.6, 1.4, h) + h * 50.0);
	if (there > 0.75 * amount || cube_pos.y < built_to) {
		discard;
	}
	float top = 0.5 + 0.5 * NORMAL.y;
	ALBEDO = to_linear(color) * (0.12 + 0.12 * top) * amount;
}
