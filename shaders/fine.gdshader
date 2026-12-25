// Something big out of very small blocks, as one mesh, see fine_skin.gd. Quiet and lit like the buildings around it.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

instance uniform float risen = 100000.0; // metres above its foot: what's higher isn't finished yet
instance uniform float grand = 0.0;      // see building.gdshader

varying vec3 world_normal;
varying vec3 world_pos;
varying float view_dist;
varying float high;
varying vec3 tint;

void vertex() {
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	high = world_pos.y - MODEL_MATRIX[3].y;
	view_dist = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	tint = COLOR.rgb;
}

void fragment() {
	if (high > risen || lets_through(in_the_way(world_pos, CAMERA_POSITION_WORLD, 0.5) * smoothstep(0.2, 0.3, world_pos.y), FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS)) {
		discard;
	}
	vec3 n = normalize(world_normal);
	float light = 0.8 + 0.22 * n.y + 0.13 * dot(n, normalize(vec3(-0.7, 0.0, 0.6)));
	light *= mix(0.86, 1.0, smoothstep(0.0, 0.9, world_pos.y));
	light += grand * 0.1 * dot(n, vec3(-0.55, 0.0, 0.83));
	light += 0.35 * smoothstep(0.35, 0.0, risen - high); // where it has just come out
	vec3 col = tint * light;
	if ((CAMERA_VISIBLE_LAYERS & LAYER_MIRROR_ONLY) != 0u) {
		ALBEDO = pack_mask(view_dist, col, SOLID_ID);
	} else {
		float gone = mix(haze(view_dist), smoothstep(25.0, 210.0, view_dist) * 0.72 * (1.0 - clear_air), grand);
		ALBEDO = mix(to_linear(col), BACKDROP, gone);
	}
}
