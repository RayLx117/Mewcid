// A glowing screen that shows part of the computer's picture in big, clear pixels.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 tint : source_color = vec4(1.0);

varying float view_dist;

void vertex() {
	view_dist = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	vec2 size = vec2(textureSize(picture, 0));
	vec2 p = (part.xy + UV * part.zw) * size;
	// Crisp up close, smooth when a pixel gets smaller than one on your own screen.
	vec2 w = clamp(fwidth(p), vec2(1e-4), vec2(1.0));
	vec2 q = floor(p) + clamp((fract(p) - 0.5) / w + 0.5, 0.0, 1.0) ;
	q = clamp(q, part.xy * size + 0.5, (part.xy + part.zw) * size - 0.5);
	vec3 col = textureLod(picture, q / size, 0.0).rgb;
	// Lines like an old tube, a slow band rolling through, and softly glowing edges.
	float lines = 0.5 + 0.5 * cos(p.y * TAU);
	col *= 1.0 - 0.22 * lines * (1.0 - smoothstep(0.25, 0.6, w.y));
	float band = fract(UV.y * 0.7 - fx_time * 0.09);
	col *= 1.0 + 0.16 * smoothstep(0.85, 1.0, band);
	vec2 e = abs(UV - 0.5) * 2.0;
	float edge = pow(max(e.x, e.y), 7.0);
	col += tint.rgb * (0.004 + 0.075 * edge);
	col *= 1.12;
	if ((CAMERA_VISIBLE_LAYERS & LAYER_MIRROR_ONLY) != 0u) {
		ALBEDO = pack_mask(view_dist, pow(clamp(col, 0.0, 1.0), vec3(1.0 / 2.2)), SOLID_ID);
	} else {
		ALBEDO = mix(col * 1.25, BACKDROP, haze(view_dist) * 0.55);
	}
}
