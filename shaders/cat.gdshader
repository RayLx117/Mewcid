// Put this on the white model. What it draws depends on which camera looks:
//  - filter off: plain glowing white
//  - mask cameras: distance and colour, slightly shrunken. Used for the colour fill
//    under the squares, to hide squares behind the cat, and for the glitch smears.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

uniform int kind = 0;
// Where this part sits on the resting body, so colours are continuous across parts.
uniform mat4 rest_xform = mat4(1.0);
uniform float shrink = 0.03;

varying vec3 body_pos;
varying float view_dist;

void vertex() {
	body_pos = (rest_xform * vec4(VERTEX, 1.0)).xyz;
	if ((CAMERA_VISIBLE_LAYERS & LAYER_WHITE) == 0u) {
		// Eyes and nose are drawn as rectangles instead (squares.gdshader).
		VERTEX = kind == KIND_FUR ? VERTEX - NORMAL * shrink : vec3(0.0);
	}
	view_dist = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	if ((CAMERA_VISIBLE_LAYERS & LAYER_WHITE) != 0u) {
		ALBEDO = kind == KIND_PUPIL ? vec3(0.03) : vec3(mix(0.62, 1.15, facing));
	} else {
		ALBEDO = vec3(view_dist / MASK_DEPTH_RANGE, fract(body_phase(body_pos)), 1.0);
	}
}
