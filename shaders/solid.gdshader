// The environment: walls, podiums, pillars. Plain and clean, with no colour squares,
// so the things standing in it are what you look at.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

instance uniform vec3 half_size = vec3(0.5);
instance uniform float shade = 0.5; // 0 dark, 1 light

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

void fragment() {
	// Simple light so the shape reads: bright on top, one side lighter than the other.
	vec3 n = normalize(world_normal);
	float light = 0.72 + 0.3 * n.y + 0.14 * dot(n, normalize(vec3(-0.7, 0.0, 0.6)));
	light *= mix(0.8, 1.0, smoothstep(0.0, 0.9, world_pos.y)); // darker near the ground
	vec3 col = mix(vec3(0.15, 0.17, 0.24), vec3(0.62, 0.64, 0.7), shade) * light;

	// A faint pale line along the edges.
	vec3 a = abs(local_normal);
	vec3 to_edge = half_size - abs(local_pos) + step(0.5, a) * 100.0;
	float d = min(to_edge.x, min(to_edge.y, to_edge.z));
	float line = 1.0 - smoothstep(0.008, 0.022 + fwidth(d), d);
	col = mix(col, vec3(0.85, 0.88, 1.0), line * 0.16 * smoothstep(14.0, 3.0, view_dist));

	if ((CAMERA_VISIBLE_LAYERS & LAYER_MIRROR_ONLY) != 0u) {
		ALBEDO = pack_mask(view_dist, col, SOLID_ID);
	} else {
		ALBEDO = mix(to_linear(col), BACKDROP, haze(view_dist));
	}
}
