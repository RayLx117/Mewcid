// Paths on the floor. COLOR.a says how much of one: laid stones are solid, and where the cat
// just walks a lot the floor is only a little worn.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_never, cull_back;

#include "res://shaders/look.gdshaderinc"

varying float view_dist;
varying vec2 local;
varying vec3 world_pos;

void vertex() {
	view_dist = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	local = UV - 0.5;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float id = hash12(floor(world_pos.xz / 0.5) + 7.0);
	vec2 d = abs(local) * 2.0;
	float edge = max(d.x, d.y);
	float soft = 0.04 + fwidth(edge);
	float shape = 1.0 - smoothstep(0.94 - soft, 0.94, edge);
	float rim = smoothstep(0.76 - soft, 0.82, edge);
	vec3 col = COLOR.rgb * (0.86 + 0.22 * id + 0.03 * sin(shift_time * 0.2 + id * TAU)) + rim * 0.07;
	ALBEDO = mix(to_linear(col), BACKDROP, haze(view_dist));
	ALPHA = shape * COLOR.a * (1.0 - smoothstep(30.0, 60.0, view_dist));
}
