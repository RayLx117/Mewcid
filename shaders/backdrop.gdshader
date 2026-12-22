// The empty background: a flat colour with faint floating bars. They hang in the
// distance, so they stay put when you look around.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

uniform float glitch = 0.5;

void vertex() {
	// Just in front of the far plane, so everything else covers it.
	POSITION = vec4(VERTEX.xy, 1e-7, 1.0);
}

void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(FRAGCOORD.xy / VIEWPORT_SIZE * 2.0 - 1.0, 0.5, 1.0);
	vec3 dir = normalize(mat3(INV_VIEW_MATRIX) * (v.xyz / v.w));
	vec3 add = vec3(0.0);
	float up = asin(clamp(dir.y, -1.0, 1.0));
	vec2 g = vec2(atan(dir.x, dir.z) / TAU * 44.0, up * 46.0);
	float line = floor(g.y);
	float clock = fx_time * 0.25 + hash12(vec2(line, 7.0)) * 10.0;
	float slot = floor(clock);
	float along = fract(clock);
	// Whole bars only, so nothing is cut where the circle closes.
	float shift = floor(hash12(vec2(line, slot)) * 20.0);
	float c = mod(floor(g.x) + shift, 44.0);
	if (hash12(vec2(c + 40.0, line * 3.0 + slot)) < 0.1 * glitch) {
		vec2 f = fract(g);
		float thin = hash12(vec2(line, slot + 5.0)) < 0.4 ? 0.22 : 0.0;
		float shape = smoothstep(0.0, 0.1, f.x) * smoothstep(1.0, 0.88, f.x)
				* smoothstep(0.12 + thin, 0.27 + thin, f.y) * smoothstep(0.88 - thin, 0.73 - thin, f.y);
		float pick = hash12(vec2(c, line + 11.0));
		vec3 bar = pick < 0.4 ? vec3(0.04, 0.09, 0.32)
				: (pick < 0.6 ? vec3(0.05, 0.018, 0.08) : vec3(0.075, 0.085, 0.03));
		bar *= f.x < 0.5 ? 1.0 : 0.82;
		add = bar * shape * smoothstep(0.0, 0.15, along) * smoothstep(1.0, 0.85, along);
		add *= smoothstep(1.3, 0.9, abs(up)); // they would bunch up overhead
	}
	ALBEDO = BACKDROP + add;
}
