// What the raccoon builds: many plain blocks in one go. Quiet like the rest of the environment, see solid.gdshader.
// Each block brings its own color (COLOR) and how light it is, how much it shines and whether it can be lifted off
// to look inside (INSTANCE_CUSTOM).
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

instance uniform float lifted = 0.0; // 1 takes the roof off, for a camera above
instance uniform float ghost = 0.0;  // 1 is only an idea

varying vec3 local_pos;
varying vec3 half_size;
varying vec3 local_normal;
varying vec3 world_normal;
varying vec3 world_pos;
varying float view_dist;
varying flat vec4 about; // shade, lamp, cover, seed
varying flat vec3 tint;

void vertex() {
	half_size = 0.5 * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	local_pos = VERTEX * 2.0 * half_size;
	local_normal = NORMAL;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	view_dist = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	about = INSTANCE_CUSTOM;
	tint = COLOR.rgb;
}

void fragment() {
	bool mirrored = (CAMERA_VISIBLE_LAYERS & LAYER_MIRROR_ONLY) != 0u;
	if (about.z > 0.5 && !mirrored && lifted > hash12(floor(FRAGCOORD.xy / 3.0)) * 0.98 + 0.01) {
		discard;
	}
	vec3 n = normalize(world_normal);
	float light = 0.76 + 0.26 * n.y + 0.13 * dot(n, normalize(vec3(-0.7, 0.0, 0.6)));
	light *= mix(0.82, 1.0, smoothstep(0.0, 0.9, world_pos.y));
	vec3 col = tint * mix(0.5, 1.12, about.x);
	col = turn_hue(col, (hash12(vec2(about.w, 3.0)) - 0.5) * 0.16) * (0.965 + 0.07 * hash12(vec2(about.w, 9.0)));
	col *= mix(light, 1.0, about.y);
	vec3 a = abs(local_normal);
	vec3 to_edge = half_size - abs(local_pos) + step(0.5, a) * 100.0;
	float d = min(to_edge.x, min(to_edge.y, to_edge.z));
	float line = 1.0 - smoothstep(0.006, 0.02 + fwidth(d), d);
	col = mix(col, vec3(0.85, 0.88, 1.0), line * 0.13 * smoothstep(16.0, 3.0, view_dist) * (1.0 - about.y));
	if (ghost > 0.0) {
		// Only the edges, and a flicker.
		float there = 0.5 + 0.5 * sin(shift_time * (0.7 + hash12(vec2(about.w, 1.0))) + about.w);
		if (line < 0.35 && hash12(floor(FRAGCOORD.xy / 2.0)) > 0.1 * ghost || there > 0.4 + 0.6 * ghost) {
			discard;
		}
		col = mix(col, vec3(0.6, 0.85, 1.0), 0.6);
	}
	if (mirrored) {
		if (ghost > 0.0) {
			discard;
		}
		ALBEDO = pack_mask(view_dist, col, SOLID_ID);
	} else {
		ALBEDO = mix(to_linear(col) * (1.0 + about.y * 0.25), BACKDROP, haze(view_dist));
	}
}
