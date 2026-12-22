// A long carpet between two places. UV.x is metres from its middle line, UV.y metres along it.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;

#include "res://shaders/look.gdshaderinc"

uniform vec3 edge_color = vec3(0.4, 0.35, 0.45);
uniform vec3 main_color = vec3(0.5, 0.4, 0.5);
uniform vec3 mark_color = vec3(0.7, 0.6, 0.6);
uniform float wide = 1.1;
uniform float long = 10.0;
uniform float laid = 1000.0;     // metres that are unrolled
uniform float seed = 0.0;
uniform int pattern = 0;         // 0 diamonds, 1 bars, 2 a line of squares, 3 steps, 4 plain

uniform float grain = 1.0;       // 1 for a narrow one, 2 for a wide one

const float FINE = 0.085;        // metres, about as on the furniture

varying float view_dist;

void vertex() {
	view_dist = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

// How much of the mark there is in one little square.
float mark(vec2 cell) {
	float x = abs(cell.x);
	float y = cell.y;
	if (pattern == 0) {
		float d = x + abs(mod(y, 14.0) - 7.0);
		return d < 1.5 || (d > 3.5 && d < 4.5) ? 1.0 : 0.0;
	}
	if (pattern == 1) {
		return mod(y, 9.0) < 2.0 && x < 3.5 ? 1.0 : 0.0;
	}
	if (pattern == 2) {
		return x < 1.5 && mod(y, 6.0) < 3.0 ? 1.0 : 0.0;
	}
	if (pattern == 3) {
		return mod(y + x * 1.0, 8.0) < 2.0 ? 1.0 : 0.0;
	}
	return 0.0;
}

void fragment() {
	if (UV.y > laid) {
		discard;
	}
	float square = FINE * grain;
	float to_side = wide * 0.5 - abs(UV.x);
	float to_end = min(UV.y, long - UV.y);
	// Loose threads at both ends.
	if (to_end < 0.09 && fract(UV.x / 0.055) > 0.55) {
		discard;
	}
	vec2 cell = floor(vec2(UV.x / square + 0.5, UV.y / square));
	float id = hash12(cell + seed);
	float border = to_side < 0.13 * grain || (to_end > 0.09 && to_end < 0.09 + 0.13 * grain) ? 1.0 : 0.0;
	float thin = to_side > 0.17 * grain && to_side < 0.21 * grain ? 1.0 : 0.0;
	float near = smoothstep(26.0, 8.0, view_dist);
	vec3 col = mix(main_color, mark_color, mark(cell) * 0.55 * (1.0 - border) * mix(0.4, 1.0, near));
	col = mix(col, edge_color, border);
	col = mix(col, mark_color, thin * 0.5 * near);
	// The same faint, slowly breathing squares as on the furniture.
	float breathe = sin(shift_time * mix(0.12, 0.3, id) + id * TAU);
	col *= 0.92 + (0.05 * id + 0.035 * breathe) * near;
	ALBEDO = mix(to_linear(col), BACKDROP, haze(view_dist));
}
