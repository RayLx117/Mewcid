// Something that is only planned: blue, with fine white lines, a little see-through.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_back;

global uniform float shift_time;

varying vec3 world;
varying vec3 facing;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	VERTEX += NORMAL * 0.002;
}

void fragment() {
	vec3 flat_by = 1.0 - abs(facing);
	vec3 cell = fract(world / 0.4 + 0.001);
	vec3 near_line = step(cell, vec3(0.07)) * flat_by;
	float line = max(near_line.x, max(near_line.y, near_line.z));
	float sweep = step(0.93, fract(world.y * 0.35 - TIME * 0.22)); // somebody reads it, from the bottom up
	vec3 blue = mix(vec3(0.08, 0.24, 0.62), vec3(0.16, 0.42, 0.88), 0.5 + 0.35 * facing.y + 0.15 * facing.x);
	ALBEDO = mix(blue, vec3(0.78, 0.9, 1.0), max(line * 0.8, sweep * 0.45));
	ALPHA = 0.3 + 0.35 * line + 0.18 * sweep;
}
