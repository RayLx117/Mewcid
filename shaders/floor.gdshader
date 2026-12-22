// Glossy checkered floor. It reflects solid things here; soft_draw.gdshader adds the
// reflections of soft things on top.
shader_type spatial;
render_mode unshaded, fog_disabled;

#include "res://shaders/look.gdshaderinc"

uniform sampler2D mirror_mask : filter_nearest, repeat_disable;
uniform float filter_on = 1.0;
uniform float reflection = 0.27;
uniform float floor_light = 0.8;
uniform float tile_size = 1.7;
// What the animals laid in their places, a quarter of a tile per dot. See scripts/flooring.gd.
uniform sampler2D laid_floors : filter_linear_mipmap, repeat_disable;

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
	tile *= floor_light * mix(0.55, 1.0, sheen) * mix(0.75, 1.0, hash12(id + 31.0));
	vec3 col = mix(vec3(0.008, 0.012, 0.024), tile, light_tile);

	// Smaller tiles, four in a row to each big one, with thin dark lines between them.
	vec2 s = world_pos.xz / (tile_size * 0.25) + vec2(1.4, 0.8);
	vec2 sw = max(fwidth(s), vec2(1e-4));
	vec2 seam = floor(s + 0.5);
	vec2 at = (seam + clamp((s - seam) / sw, -0.5, 0.5) + 256.0) / 512.0;
	vec4 laid = textureGrad(laid_floors, at, dFdx(s) / 512.0, dFdy(s) / 512.0);
	if (laid.a > 0.004) {
		vec2 edge = min(fract(s), 1.0 - fract(s));
		float line = 1.0 - smoothstep(0.035, 0.035 + max(sw.x, sw.y), min(edge.x, edge.y));
		line *= 1.0 - smoothstep(0.12, 0.4, max(sw.x, sw.y));
		vec2 sid = floor(s);
		float one = mix(0.86, 1.06, hash12(sid + 77.0)) * mix(0.9, 1.05, sheen);
		vec3 stone = to_linear(laid.rgb / laid.a) * one * (floor_light / 0.8);
		col = mix(col, stone * (1.0 - 0.6 * line), laid.a);
	}

	float d = length(world_pos - CAMERA_POSITION_WORLD);
	col = mix(col, BACKDROP, smoothstep(10.0, 38.0, d) * 0.97);

	vec2 uv = vec2(FRAGCOORD.x, VIEWPORT_SIZE.y - FRAGCOORD.y) / VIEWPORT_SIZE;
	vec3 m = textureLod(mirror_mask, uv, 0.0).rgb;
	int thing = mask_id(m);
	if (thing == SOLID_ID) {
		vec3 seen = mix(to_linear(mask_color(m)), BACKDROP, haze(m.r * MASK_DEPTH_RANGE));
		float spot = -(VIEW_MATRIX * vec4(world_pos, 1.0)).z;
		col = mix(col, seen, reflection * gloss(CAMERA_POSITION_WORLD.y, spot, m.r * MASK_DEPTH_RANGE));
	} else if (thing > 0 && filter_on < 0.5) {
		col = mix(col, vec3(0.7), reflection * 0.8);
	}
	ALBEDO = col;
}
