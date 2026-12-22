// A glowing screen: the clock in big, clear pixels, or the web with a light touch of old glass.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform sampler2D page : source_color, filter_linear, repeat_disable;
uniform float web = 0.0;   // 0 the clock, 1 the web
uniform vec4 tint : source_color = vec4(1.0);
uniform vec3 paw = vec3(-1.0, -1.0, 0.0); // where an animal's pointer is, and whether it presses

varying float view_dist;

varying vec3 spot_seen;

void vertex() {
	spot_seen = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	view_dist = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

vec3 clock_at(vec2 uv, out float far) {
	vec2 size = vec2(textureSize(picture, 0));
	vec2 p = uv * size;
	// Crisp up close, smooth when a pixel gets smaller than one on your own screen.
	vec2 w = clamp(fwidth(p), vec2(1e-4), vec2(1.0));
	vec2 q = clamp(floor(p) + clamp((fract(p) - 0.5) / w + 0.5, 0.0, 1.0), vec2(0.5), size - 0.5);
	far = w.y;
	return textureLod(picture, q / size, 0.0).rgb;
}

// Text on a page shimmers from far away unless every bit of it is looked at.
vec3 page_at(vec2 uv, vec2 step_x, vec2 step_y) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 9; i++) {
		vec2 o = (vec2(float(i % 3), float(i / 3)) - 1.0) / 3.0;
		sum += textureLod(page, clamp(uv + step_x * o.x + step_y * o.y, 0.001, 0.999), 0.0).rgb;
	}
	return sum / 9.0;
}

float box(vec2 p, vec2 at, vec2 half_size) {
	vec2 d = abs(p - at) - half_size;
	return step(max(d.x, d.y), 0.0);
}

float paw_shape(vec2 p, float more) {
	vec2 toe = vec2(0.6, 1.0) + more;
	return min(box(p, vec2(1.0, 4.0), vec2(2.6, 1.6) + more) + box(p, vec2(-3.0, 1.0), toe) + box(p, vec2(-1.0, -1.0), toe) + box(p, vec2(2.0, -1.0), toe) + box(p, vec2(5.0, 1.0), toe), 1.0);
}

void fragment() {
	if (lets_through(in_the_way(spot_seen, CAMERA_POSITION_WORLD, 0.9), FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS)) {
		discard;
	}
	float far;
	vec3 clock = clock_at(UV, far);
	float lines = 0.5 + 0.5 * cos(UV.y * vec2(textureSize(picture, 0)).y * TAU);
	clock *= 1.0 - 0.22 * lines * (1.0 - smoothstep(0.25, 0.6, far));
	vec3 col = clock;
	if (web > 0.0) {
		// It opens from the middle, like a tube warming up.
		vec2 open = vec2(smoothstep(0.0, 0.5, web), smoothstep(0.25, 1.0, web));
		vec2 d = abs(UV - 0.5) * 2.0;
		vec2 dx = dFdx(UV), dy = dFdy(UV);
		vec2 off = (UV - 0.5) * 0.0007;
		vec3 seen = page_at(UV, dx, dy);
		seen.r = mix(seen.r, page_at(UV + off, dx, dy).r, 0.7);
		seen.b = mix(seen.b, page_at(UV - off, dx, dy).b, 0.7);
		// White pages are very bright here. They come down a little and take on the world's cool light.
		seen = pow(seen, vec3(1.08)) * vec3(0.72, 0.745, 0.81);
		float fine = 0.5 + 0.5 * cos(UV.y * 336.0 * TAU);
		seen *= 1.0 - 0.07 * fine * (1.0 - smoothstep(0.2, 0.6, fwidth(UV.y) * 336.0));
		// The paw: four toes and a pad, in the same squares as everything else.
		if (paw.x >= 0.0) {
			vec2 p = floor((UV - paw.xy) * vec2(170.0, 102.0));
			float around = paw_shape(p, 1.0);
			seen = mix(seen, vec3(0.93), around);
			seen = mix(seen, mix(vec3(0.07, 0.06, 0.15), tint.rgb * 0.8, paw.z), paw_shape(p, 0.0));
		}
		float inside = step(d.x, open.x) * step(d.y, open.y + 0.01);
		col = mix(clock * (1.0 - web), seen + 0.5 * (1.0 - smoothstep(0.6, 1.0, web)), inside);
	}
	// A slow band rolling through, and softly glowing edges.
	float band = fract(UV.y * 0.7 - fx_time * 0.09);
	col *= 1.0 + mix(0.16, 0.05, web) * smoothstep(0.85, 1.0, band);
	vec2 e = abs(UV - 0.5) * 2.0;
	float rim = pow(max(e.x, e.y), mix(7.0, 24.0, web));
	col += tint.rgb * (0.004 + 0.075 * rim) * (1.0 - 0.4 * web);
	col *= 1.12;
	if ((CAMERA_VISIBLE_LAYERS & LAYER_MIRROR_ONLY) != 0u) {
		ALBEDO = pack_mask(view_dist, pow(clamp(col, 0.0, 1.0), vec3(1.0 / 2.2)), SOLID_ID);
	} else {
		ALBEDO = mix(col * mix(1.25, 1.0, web), BACKDROP, haze(view_dist) * 0.55);
	}
}
