// The body of the big computer: plain dark metal with big keys and a few lights.
// Every face knows its size in metres; the vertex colour says what it is, see scripts/computer.gd.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

global uniform float quiet_squares;

uniform vec4 sides[4] : source_color;

varying vec3 world_pos;
varying vec3 world_normal;
varying float view_dist;
varying flat vec3 what; // shade, kind, side

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	view_dist = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	what = vec3(COLOR.r, round(COLOR.g * 4.0), round(COLOR.b * 4.0));
}

void fragment() {
	if (lets_through(in_the_way(world_pos, CAMERA_POSITION_WORLD, 0.9), FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS)) {
		discard;
	}
	vec3 n = normalize(world_normal);
	float light = 0.74 + 0.3 * n.y + 0.14 * dot(n, normalize(vec3(-0.7, 0.0, 0.6)));
	light *= mix(0.75, 1.0, smoothstep(0.0, 1.2, world_pos.y));
	vec3 col = mix(vec3(0.10, 0.12, 0.19), vec3(0.50, 0.53, 0.64), what.x) * light;
	vec3 side = pow(sides[int(what.z)].rgb, vec3(1.0 / 2.2));
	vec2 soft = fwidth(UV) + 0.001;
	float detail = smoothstep(26.0, 9.0, view_dist);
	int kind = int(what.y);
	float shine = 0.0;

	// Large faint squares, like on the furniture.
	vec3 h3 = hash33(vec3(floor((UV + 7.0) / 0.42), what.z * 3.0 + n.y * 5.0 + floor(what.x * 20.0)));
	col *= 1.0 + (h3.x - 0.5) * 0.16 * (0.7 + 0.3 * sin(shift_time * 0.25 + h3.y * TAU)) * quiet_squares;

	if (kind == 1) { // a keyboard with big keys
		vec2 g = (UV + UV2) / (UV2 * 2.0 / vec2(9.0, 4.0));
		vec2 id = floor(g);
		vec2 f = abs(fract(g) - 0.5);
		float key = smoothstep(0.44, 0.36, max(f.x, f.y));
		float h = hash12(id + what.z * 17.0);
		vec3 cap = h < 0.25 ? side * 0.9 : (h < 0.4 ? vec3(0.66, 0.70, 0.82) : vec3(0.34, 0.37, 0.48));
		col = mix(col * 0.4, cap * light, mix(0.6, key, detail));
	} else if (kind == 2) { // big blinking squares
		vec2 g = UV / vec2(0.19, 0.15);
		vec2 id = floor(g);
		vec2 f = abs(fract(g) - 0.5);
		float h = hash12(id + what.z * 31.0);
		float glow = smoothstep(0.35, 0.65, sin(fx_time * (0.4 + h * 1.1) + h * 40.0) * 0.5 + 0.5);
		float on = step(0.72, h) * glow;
		float seen = mix(0.3, smoothstep(0.36, 0.28, max(f.x, f.y)), detail) * on;
		col = mix(col, side, seen);
		shine = seen * 0.5;
	}
	if (kind != 3) {
		// A pale line along the edges, like on the walls.
		vec2 e = UV2 - abs(UV);
		float line = 1.0 - smoothstep(0.008, 0.022 + soft.x + soft.y, min(e.x, e.y));
		col = mix(col, vec3(0.85, 0.88, 1.0), line * 0.18 * smoothstep(20.0, 4.0, view_dist));
	}
	if ((CAMERA_VISIBLE_LAYERS & LAYER_MIRROR_ONLY) != 0u) {
		ALBEDO = pack_mask(view_dist, col, SOLID_ID);
	} else {
		// Its lights reach further through the haze than anything else.
		ALBEDO = mix(to_linear(col) * (1.0 + shine * 0.45), BACKDROP, haze(view_dist) * (1.0 - 0.6 * shine));
	}
}
