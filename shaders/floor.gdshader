// Glossy checkered floor. The reflection is a mirrored view of the cat that has been
// through the same block filter.
shader_type spatial;
render_mode unshaded, fog_disabled;

#include "res://shaders/look.gdshaderinc"

uniform sampler2D mirror_blocks : filter_linear, repeat_disable;
uniform sampler2D mirror_mask : filter_nearest, repeat_disable;
uniform float filter_on = 1.0;
uniform float reflection = 0.6;
uniform float tile_size = 1.7;
uniform vec3 backdrop : source_color = vec3(0.09, 0.133, 0.222);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 tile_color(float x) {
	const vec3 colors[5] = {
		vec3(0.80, 0.84, 0.60), // pale yellow-green
		vec3(0.86, 0.52, 0.72), // pink
		vec3(0.45, 0.50, 0.74), // slate blue
		vec3(0.88, 0.74, 0.64), // peach
		vec3(0.62, 0.46, 0.72)  // violet
	};
	float s = fract(x) * 5.0;
	int i = int(s) % 5;
	return to_linear(mix(colors[i], colors[(i + 1) % 5], smoothstep(0.55, 1.0, fract(s))));
}

void fragment() {
	vec2 t = world_pos.xz / tile_size + vec2(0.35, 0.2);
	// Anti-aliased checkerboard (box-filtered), so distant tiles don't shimmer.
	vec2 w = max(fwidth(t), vec2(1e-4));
	vec2 tri = 2.0 * (abs(fract((t - 0.5 * w) * 0.5) - 0.5) - abs(fract((t + 0.5 * w) * 0.5) - 0.5)) / w;
	float light_tile = 0.5 - 0.5 * tri.x * tri.y;

	vec2 id = floor(t);
	float h = hash12(id + 200.0);
	vec2 f = fract(t);
	vec3 tile = tile_color(h + fx_time * 0.012 + (f.x * 0.10 + f.y * 0.07));
	// A slanted sheen, like light sweeping over glass.
	float sheen = smoothstep(0.35, 0.65, fract(f.x * 0.6 + f.y * 0.5 + h * 3.0));
	tile *= mix(0.55, 1.0, sheen) * mix(0.75, 1.0, hash12(id + 31.0));
	vec3 col = mix(vec3(0.008, 0.012, 0.024), tile, light_tile);

	float d = length(world_pos - CAMERA_POSITION_WORLD);
	col = mix(col, backdrop, smoothstep(9.0, 25.0, d) * 0.96);

	vec2 pixel = vec2(FRAGCOORD.x, VIEWPORT_SIZE.y - FRAGCOORD.y);
	vec4 cat;
	if (filter_on > 0.5) {
		cat = sample_blocks(mirror_blocks, pixel);
		cat.rgb *= brightness;
	} else {
		cat = vec4(texture(mirror_mask, pixel / VIEWPORT_SIZE).r > 0.0001 ? 1.0 : 0.0);
	}
	ALBEDO = col * (1.0 - cat.a * reflection) + cat.rgb * reflection;
}
