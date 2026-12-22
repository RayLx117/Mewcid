// A drawing. Its own fine grid of soft squares, with colours that drift like everything else.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;

#include "res://shaders/look.gdshaderinc"

uniform sampler2D ink : filter_linear, repeat_disable; // premultiplied
uniform vec3 paper = vec3(0.8, 0.77, 0.7);
instance uniform float vivid = 1.0;
global uniform float color_drift;

varying float view_dist;

varying vec3 spot_seen;

void vertex() {
	spot_seen = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	view_dist = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	if (lets_through(in_the_way(spot_seen, CAMERA_POSITION_WORLD, look_keep), FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS)) {
		discard;
	}
	vec2 size = vec2(textureSize(ink, 0));
	vec2 p = UV * size - 0.5;
	vec2 s = clamp(vec2(0.5 * block_soft + 0.08) + fwidth(p) * 0.5, 0.02, 0.5);
	vec2 cell = floor(p);
	vec4 paint = textureLod(ink, (cell + smoothstep(0.5 - s, 0.5 + s, fract(p)) + 0.5) / size, 0.0);
	vec2 patch_id = floor(p / 9.0);
	float h = hash12(patch_id + 3.0);
	vec3 ground = paper * (0.97 + 0.05 * hash12(floor(p + 0.5)));
	float swing = sin(shift_time * mix(0.15, 0.4, h) + h * TAU) * color_drift;
	vec3 col = ground * (1.0 - paint.a) + turn_hue(paint.rgb, swing) * (1.0 + 0.08 * sin(shift_time * 0.3 + h * 30.0));
	col = apply_vivid(clamp(col, 0.0, 1.0), vivid);
	if ((CAMERA_VISIBLE_LAYERS & LAYER_MIRROR_ONLY) != 0u) {
		ALBEDO = pack_mask(view_dist, col, SOLID_ID);
	} else {
		ALBEDO = mix(to_linear(col), BACKDROP, haze(view_dist));
	}
}
