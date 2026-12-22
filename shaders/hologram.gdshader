// What you hold, standing where it would stand: green if it can, red if something is in the way.
shader_type spatial;
render_mode unshaded, depth_prepass_alpha, shadows_disabled, cull_back;

global uniform float shift_time;

uniform float free = 1.0;     // 0 red, 1 green
uniform float there = 0.0;

varying vec3 world;
varying vec3 facing;

float hash(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 cell = floor(world / 0.2 - facing * 0.02);
	float n = hash(cell);
	vec3 green = mix(vec3(0.10, 0.62, 0.30), vec3(0.36, 0.95, 0.55), n);
	vec3 red = mix(vec3(0.62, 0.10, 0.12), vec3(1.0, 0.34, 0.30), n);
	float light = 0.72 + 0.28 * facing.y + 0.1 * facing.x;
	float line = step(0.82, fract(world.y * 2.5 - TIME * 0.5)); // a slow line going up
	ALBEDO = mix(red, green, free) * light * (1.0 + 0.35 * line);
	ALPHA = there * (0.88 + 0.1 * line);
}
