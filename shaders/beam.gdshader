// The light on top of the big computer: a soft column into the sky with squares rising through
// it. Always turned toward you, never hidden by distance.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

uniform vec4 mood : source_color = vec4(1.0, 1.0, 1.0, 0.0); // the cat's, and how much of it
uniform float wonder = 0.0;                                   // it just found something wonderful

varying float height;
varying float wide;

void vertex() {
	vec3 middle = (MODEL_MATRIX * vec4(0.0, VERTEX.y, 0.0, 1.0)).xyz;
	vec3 to_you = CAMERA_POSITION_WORLD - middle;
	float away = length(to_you.xz);
	vec3 across = normalize(vec3(to_you.z, 0.0, -to_you.x) + 1e-5);
	height = VERTEX.y + 75.0;
	wide = 1.7 + away * 0.03; // stays easy to spot from far off
	VERTEX = (inverse(MODEL_MATRIX) * vec4(middle + across * VERTEX.x * wide, 1.0)).xyz;
}

void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float glow = pow(max(1.0 - x, 0.0), 3.0) * 0.30 + smoothstep(0.16, 0.06, x) * 0.42;
	// Steps instead of a smooth fade, like everything here.
	vec3 color = 0.74 + 0.26 * cos(TAU * (floor(height * 0.8) * 0.035 - fx_time * 0.11) + vec3(0.0, 2.1, 4.2));
	color = mix(color, mood.rgb * 1.1, mood.a);
	vec2 g = vec2((UV.x - 0.5) * wide / 0.16, (height - fx_time * 3.0) / 0.16);
	vec2 id = floor(g);
	float square = step(0.965 - 0.12 * wonder, hash12(id)) * smoothstep(0.75, 0.2, x);
	float fade = smoothstep(130.0, 8.0, height) * smoothstep(0.0, 0.25, height);
	ALBEDO = to_linear(color) * (glow + square * 0.5) * fade + vec3(0.9, 0.95, 1.0) * smoothstep(0.07, 0.02, x) * 0.35 * fade;
	ALBEDO *= 1.0 + 1.1 * wonder;
}
