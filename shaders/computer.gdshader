// The body of the big computer: plain dark metal with panel edges, vents, keys and lights.
// Every face knows its size in metres; the vertex colour says what it is, see scripts/computer.gd.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

uniform vec4 sides[4] : source_color;

varying vec3 world_pos;
varying vec3 world_normal;
varying float view_dist;
varying flat vec3 what; // shade, kind, side

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	view_dist = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	what = vec3(COLOR.r, round(COLOR.g * 8.0), round(COLOR.b * 4.0));
}

// 1 inside a rectangle of this half size, soft over one pixel.
float inside(vec2 p, vec2 half_size, vec2 soft) {
	vec2 d = smoothstep(half_size + soft * 0.5, half_size - soft * 0.5, abs(p));
	return d.x * d.y;
}

void fragment() {
	vec3 n = normalize(world_normal);
	float light = 0.74 + 0.3 * n.y + 0.14 * dot(n, normalize(vec3(-0.7, 0.0, 0.6)));
	light *= mix(0.75, 1.0, smoothstep(0.0, 1.2, world_pos.y));
	vec3 col = mix(vec3(0.10, 0.12, 0.19), vec3(0.50, 0.53, 0.64), what.x) * light;
	vec3 side = pow(sides[int(what.z)].rgb, vec3(1.0 / 2.2));
	vec2 soft = fwidth(UV) + 0.001;
	float detail = smoothstep(26.0, 9.0, view_dist);
	int kind = int(what.y);
	float shine = 0.0;

	// Lit from the screens: the light of its own side falls on whatever faces outward.
	col += side * 0.05 * smoothstep(3.4, 1.2, world_pos.y) * max(1.0 - n.y, 0.0);

	if (kind == 1) { // vents
		float s = fract(UV.y / 0.075);
		float gap = smoothstep(0.35, 0.45, s) * smoothstep(1.0, 0.9, s) * inside(UV, UV2 - 0.07, soft);
		col *= 1.0 - 0.6 * gap * detail;
	} else if (kind == 2) { // a strip of light
		float run = 0.5 + 0.5 * sin(UV.x * 2.2 - fx_time * 1.6 + world_pos.y * 0.7);
		col = side * (0.74 + 0.26 * run);
		shine = 1.0;
	} else if (kind == 3) { // a keyboard
		vec2 g = (UV + UV2) / vec2(0.084, 0.092);
		vec2 id = floor(g);
		vec2 f = abs(fract(g) - 0.5);
		float key = smoothstep(0.42, 0.34, max(f.x, f.y)) * inside(UV, UV2 - 0.03, soft);
		float h = hash12(id + what.z * 17.0);
		vec3 cap = h < 0.12 ? side * 0.85 : (h < 0.2 ? vec3(0.62, 0.66, 0.78) : vec3(0.30, 0.33, 0.43));
		col = mix(col * 0.45, cap * light, mix(0.55, key, detail));
	} else if (kind == 4) { // little lights
		vec2 g = UV / vec2(0.095, 0.075);
		vec2 id = floor(g);
		vec2 f = abs(fract(g) - 0.5);
		float h = hash12(id + what.z * 31.0 + floor(world_pos.y) * 7.0);
		float blink = hash12(id + floor(fx_time * (0.6 + 2.0 * h) + h * 9.0));
		float on = step(0.62, h) * step(0.35, blink) * inside(UV, UV2 - 0.05, soft);
		vec3 lamp = h > 0.93 ? vec3(1.0, 0.95, 0.85) : side;
		float dot_shape = smoothstep(0.36, 0.26, f.x) * smoothstep(0.3, 0.2, f.y);
		float seen = mix(0.18, dot_shape, detail) * on;
		col = mix(col, lamp, seen);
		shine = seen * 0.6;
	}
	if (kind != 2) {
		// A seam around each panel, and a pale line on the very edge.
		vec2 e = UV2 - abs(UV);
		float d = min(e.x, e.y);
		float line = 1.0 - smoothstep(0.006, 0.018 + soft.x + soft.y, d);
		col = mix(col, vec3(0.80, 0.86, 1.0), line * 0.2 * smoothstep(20.0, 4.0, view_dist));
		if (kind == 0 && min(UV2.x, UV2.y) > 0.2) {
			float seam = smoothstep(0.012 + soft.x, 0.0, abs(d - 0.075));
			col *= 1.0 - 0.35 * seam * detail;
		}
	}
	if ((CAMERA_VISIBLE_LAYERS & LAYER_MIRROR_ONLY) != 0u) {
		ALBEDO = pack_mask(view_dist, col, SOLID_ID);
	} else {
		// Its lights reach further through the haze than anything else.
		ALBEDO = mix(to_linear(col) * (1.0 + shine * 0.45), BACKDROP, haze(view_dist) * (1.0 - 0.6 * shine));
	}
}
