// Glossy checkered floor. The reflection comes from a mirrored camera that
// sees the same squares, so the reflected cat has the look too.
shader_type spatial;
render_mode unshaded, fog_disabled;

#include "res://shaders/look.gdshaderinc"

uniform sampler2D mirror_tex : filter_linear, repeat_disable;
uniform sampler2D mirror_mask : filter_nearest, repeat_disable;
uniform float filter_on = 1.0;
uniform float reflection = 0.6;
uniform float tile_size = 1.5;
uniform vec3 backdrop : source_color = vec3(0.09, 0.115, 0.2);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 t = world_pos.xz / tile_size;
	// Anti-aliased checkerboard (box-filtered), so distant tiles don't shimmer.
	vec2 w = max(fwidth(t), vec2(1e-4));
	vec2 tri = 2.0 * (abs(fract((t - 0.5 * w) * 0.5) - 0.5) - abs(fract((t + 0.5 * w) * 0.5) - 0.5)) / w;
	float light_tile = 0.5 - 0.5 * tri.x * tri.y;

	vec2 id = floor(t);
	float h = hash12(id + 200.0);
	vec3 tile = palette(h + fx_time * 0.015 + dot(fract(t), vec2(0.06, 0.04)));
	tile = mix(tile, vec3(dot(tile, vec3(0.33))), 0.25) * mix(0.25, 0.55, hash12(id + 31.0));
	vec3 col = mix(vec3(0.006, 0.007, 0.016), tile, light_tile);

	float d = length(world_pos - CAMERA_POSITION_WORLD);
	col = mix(col, backdrop, smoothstep(9.0, 32.0, d));

	vec2 uv = SCREEN_UV;
	uv.y = 1.0 - uv.y;
	vec4 cat = texture(mirror_tex, uv); // already multiplied by its alpha
	vec3 mask = texture(mirror_mask, uv).rgb;
	if (mask.r > 0.0001 && filter_on > 0.5) {
		cat = vec4(cat.rgb + fill_color(mask) * (1.0 - cat.a), 1.0);
	}
	ALBEDO = col * (1.0 - cat.a * reflection) + cat.rgb * reflection;
}
