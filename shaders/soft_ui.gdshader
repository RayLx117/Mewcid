// A flat piece of the picture in front of the world, made of the same soft blocks as everything in it.
shader_type canvas_item;

global uniform float shift_time;

uniform vec4 one : source_color = vec4(0.25, 0.32, 0.5, 1.0);
uniform vec4 two : source_color = vec4(0.32, 0.3, 0.55, 1.0);
uniform vec4 three : source_color = vec4(0.2, 0.4, 0.5, 1.0);
uniform vec2 size = vec2(64.0);
uniform float block = 8.0;
uniform float vivid = 0.0;   // dull to bright, as everywhere: how much it matters right now
uniform float there = 0.8;
uniform float seed = 0.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float slow(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

vec3 paint(vec2 cell) {
	float n = slow(cell * 0.31 + vec2(seed * 7.1 + shift_time * 0.09, seed * 3.3 - shift_time * 0.05));
	return n < 0.42 ? one.rgb : (n < 0.66 ? two.rgb : three.rgb);
}

void fragment() {
	vec2 many = floor(size / block + 0.5);
	vec2 p = UV * many;
	vec2 cell = floor(p);
	// Neighbours run into each other a little.
	vec2 f = fract(p) - 0.5;
	vec2 to = sign(f) * smoothstep(0.3, 0.5, abs(f)) * 0.5;
	vec3 col = mix(paint(cell), paint(cell + vec2(sign(f.x), 0.0)), abs(to.x));
	col = mix(col, paint(cell + vec2(0.0, sign(f.y))), abs(to.y));
	float light = dot(col, vec3(0.3, 0.55, 0.15));
	col = mix(vec3(light) * vec3(0.5, 0.55, 0.75), col, mix(0.35, 1.0, vivid)) * mix(0.5, 1.12, vivid);
	vec2 in_from = min(cell, many - 1.0 - cell);
	float edge = in_from.x + in_from.y < 0.5 ? 0.0 : 1.0; // the corners are left out
	col += 0.07 * step(in_from.y, 0.5) * step(cell.y, 0.5);
	COLOR = vec4(col, there * edge);
}
