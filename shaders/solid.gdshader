// The quiet look, for whatever shouldn't compete with the cat.
// Environment (walls, podiums): plain gray, "squares" is 0.
// Furniture: one muted colour with faint, slowly breathing squares of the same colour.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

instance uniform vec3 half_size = vec3(0.5);
instance uniform float shade = 0.5; // 0 dark, 1 light
instance uniform vec3 tint = vec3(1.0);
instance uniform float squares = 0.0;
instance uniform float seed = 0.0;
instance uniform float lamp = 0.0; // 1 makes it shine

global uniform float quiet_squares; // strength of the faint squares on furniture

const float SQUARE = 0.09; // metres

varying vec3 local_pos;
varying vec3 local_normal;
varying vec3 world_normal;
varying vec3 world_pos;
varying float view_dist;

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	view_dist = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

// Overlapping rectangles that are a bit lighter, darker or shifted in hue. x = light, y = hue.
vec2 faint_squares(vec2 p, float face) {
	vec2 sum = vec2(0.0);
	for (int i = 0; i < 3; i++) {
		float layer = float(i) + face * 9.0 + seed * 1.37;
		vec2 q = p / (0.75 / (1.0 + 0.6 * float(i))) + hash33(vec3(layer, 4.0, 2.0)).xy * 7.0;
		vec3 h = hash33(vec3(floor(q), layer));
		vec3 h2 = hash33(vec3(floor(q) + 31.0, layer));
		vec2 d = abs(fract(q) - 0.5 - (h.xy - 0.5) * 0.3) - (0.2 + 0.3 * h2.xy);
		float breathe = 0.65 + 0.35 * sin(shift_time * mix(0.12, 0.3, h.z) + h2.z * TAU);
		sum += max(d.x, d.y) < 0.0 ? (vec2(h.z, h2.x) - 0.5) * breathe : vec2(0.0);
	}
	return sum;
}

void fragment() {
	if (lets_through(in_the_way(world_pos, CAMERA_POSITION_WORLD, 0.5), FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS)) {
		discard;
	}
	// Simple light so the shape reads: bright on top, one side lighter than the other.
	vec3 n = normalize(world_normal);
	float light = 0.72 + 0.3 * n.y + 0.14 * dot(n, normalize(vec3(-0.7, 0.0, 0.6)));
	light *= mix(0.8, 1.0, smoothstep(0.0, 0.9, world_pos.y)); // darker near the ground
	vec3 col = mix(vec3(0.15, 0.17, 0.24), vec3(0.62, 0.64, 0.7), shade);
	vec3 a = abs(local_normal);
	if (squares > 0.0) {
		col = tint * mix(0.5, 1.12, shade);
		vec2 p = a.x > 0.5 ? local_pos.zy : (a.y > 0.5 ? local_pos.xz : local_pos.xy);
		vec2 corner = a.x > 0.5 ? half_size.zy : (a.y > 0.5 ? half_size.xz : half_size.xy);
		float face = dot(local_normal, vec3(1.0, 2.0, 3.0)) + 4.0;
		vec2 g = (p + corner) / SQUARE - 0.5;
		vec2 s = clamp(vec2(0.35 * block_soft + 0.1) + fwidth(g) * 0.5, 0.02, 0.5);
		vec2 f = smoothstep(0.5 - s, 0.5 + s, fract(g));
		vec2 c = floor(g) * SQUARE;
		vec2 v = mix(mix(faint_squares(c, face), faint_squares(c + vec2(SQUARE, 0.0), face), f.x),
				mix(faint_squares(c + vec2(0.0, SQUARE), face), faint_squares(c + SQUARE, face), f.x), f.y);
		v *= squares * quiet_squares * smoothstep(30.0, 8.0, view_dist);
		col = turn_hue(col, v.y * 0.9) * (1.0 + v.x * 0.5);
	}
	col *= mix(light, 1.0, lamp);

	// A faint pale line along the edges.
	vec3 to_edge = half_size - abs(local_pos) + step(0.5, a) * 100.0;
	float d = min(to_edge.x, min(to_edge.y, to_edge.z));
	float line = 1.0 - smoothstep(0.008, 0.022 + fwidth(d), d);
	col = mix(col, vec3(0.85, 0.88, 1.0), line * 0.16 * smoothstep(14.0, 3.0, view_dist));

	if ((CAMERA_VISIBLE_LAYERS & LAYER_MIRROR_ONLY) != 0u) {
		ALBEDO = pack_mask(view_dist, col, SOLID_ID);
	} else {
		ALBEDO = mix(to_linear(col) * (1.0 + lamp * 0.25), BACKDROP, haze(view_dist));
	}
}
