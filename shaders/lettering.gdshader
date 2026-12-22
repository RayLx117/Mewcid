// Pixel letters painted on a sign. The mesh comes from Words.build(); its dark backs are left out.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

uniform vec4 ink : source_color = vec4(1.0);
varying float view_dist;

void vertex() {
	view_dist = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	if (UV2.x > 0.5) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	ALBEDO = mix(ink.rgb, BACKDROP, haze(view_dist));
}
