// An eye: one soft-edged rectangle on the face, turning and tilting with the head, white at the sides, dark inside.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

uniform vec2 size = vec2(0.3, 0.13);
uniform float dark_part = 0.66; // how much of the width is dark
uniform float sparkle = 0.0;   // size of a tiny white dot on it, in metres
instance uniform float vivid = 1.0;
uniform sampler2D mask_tex : filter_nearest, repeat_disable;

varying flat float visible_amount;
varying flat vec2 shown_size;

void vertex() {
	vec3 center = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 forward = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz);
	float facing = dot(forward, normalize(-center));
	float open = length(MODEL_MATRIX[1].xyz);
	// Hide it when another part of the cat is in front.
	float seen = 0.0;
	for (int i = -1; i <= 1; i++) {
		vec4 clip = PROJECTION_MATRIX * vec4(center + vec3(float(i) * 0.06, 0.0, 0.0), 1.0);
		float d = textureLod(mask_tex, clip.xy / clip.w * 0.5 + 0.5, 0.0).r * MASK_DEPTH_RANGE;
		seen += d < 0.01 || d > -center.z - 0.28 ? 1.0 : 0.0;
	}
	visible_amount = smoothstep(0.12, 0.3, facing) * smoothstep(0.2, 0.9, seen / 3.0);
	shown_size = size * vec2(1.0, open);
	// Lies on the face. Seen from the front the head's own right is on the left.
	vec3 across = -normalize((MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	vec3 up = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	center += normalize(-center) * 0.1;
	POSITION = PROJECTION_MATRIX * vec4(center + across * VERTEX.x * shown_size.x + up * VERTEX.y * shown_size.y, 1.0);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	vec2 soft = max(vec2(0.022) / shown_size, fwidth(p));
	vec2 border = smoothstep(vec2(0.0), soft, 1.0 - abs(p));
	float pupil = smoothstep(dark_part + soft.x * 0.5, dark_part - soft.x * 0.5, abs(p.x));
	ALBEDO = mix(vec3(0.78, 0.77, 0.76), vec3(0.045, 0.042, 0.04), pupil) * mix(0.3, 1.0, vivid);
	if (sparkle > 0.0) {
		ALBEDO *= 0.06; // truly black
		vec2 d = abs(p - vec2(-0.3, -0.36)) * shown_size * 0.5;
		vec2 edge = max(fwidth(p) * shown_size * 0.5, vec2(0.006));
		vec2 dot_on = smoothstep(vec2(sparkle * 0.5) + edge, vec2(sparkle * 0.5) - edge, d);
		ALBEDO = mix(ALBEDO, vec3(0.95), dot_on.x * dot_on.y * smoothstep(0.3, 0.7, shown_size.y / size.y));
	}
	ALPHA = border.x * border.y * visible_amount;
}
