// Put this on anything that should get the Mewcid look.
// The normal camera sees plain glowing white; the hidden mask cameras see data.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://shaders/cat_filter.gdshaderinc"

const uint LAYER_WHITE = 4u; // render layer 3, see scripts/main.gd

uniform int kind = 0;
// Where this part sits on the resting body, so colours are continuous across parts.
uniform mat4 rest_xform = mat4(1.0);

varying vec3 body_pos;
varying vec3 view_pos;

void vertex() {
	body_pos = (rest_xform * vec4(VERTEX, 1.0)).xyz;
	view_pos = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	if ((CAMERA_VISIBLE_LAYERS & LAYER_WHITE) != 0u) {
		ALBEDO = kind == KIND_PUPIL ? vec3(0.03) : vec3(mix(0.62, 1.15, facing));
	} else {
		vec3 screen_pos = vec3(view_pos.xy, 0.0);
		vec2 patch_data = color_patch(mix(screen_pos, body_pos, body_lock));
		float value = patch_data.y * mix(0.8, 1.1, facing);
		ALBEDO = encode_mask(-view_pos.z, kind, patch_data.x, value);
	}
}
