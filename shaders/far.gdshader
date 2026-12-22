// Things seen from far away: plain colored blocks, a whole piece of the world in one mesh.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

varying vec3 world_normal;
varying float view_dist;

varying vec3 spot_seen;

void vertex() {
	spot_seen = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	view_dist = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	if (lets_through(in_the_way(spot_seen, CAMERA_POSITION_WORLD, look_keep), FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS)) {
		discard;
	}
	vec3 n = normalize(world_normal);
	float light = 0.78 + 0.26 * n.y + 0.12 * dot(n, normalize(vec3(-0.7, 0.0, 0.6)));
	vec3 col = apply_vivid(COLOR.rgb, COLOR.a) * light;
	if ((CAMERA_VISIBLE_LAYERS & LAYER_MIRROR_ONLY) != 0u) {
		ALBEDO = pack_mask(view_dist, col, SOLID_ID);
	} else {
		ALBEDO = mix(to_linear(col), BACKDROP, haze(view_dist));
	}
}
