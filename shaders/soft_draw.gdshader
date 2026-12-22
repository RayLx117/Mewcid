// Draws one soft thing's blocks over the scene, or its reflection on the floor.
// Runs before glow, so bright blocks bloom.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

uniform sampler2D atlas_tex : filter_linear, repeat_disable;
uniform sampler2D mask_tex : filter_nearest, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform bool mirrored = false;
uniform float strength = 1.0;
uniform float glitch = 0.5;
uniform float rim = 0.5;

instance uniform vec4 grid; // see sample_blocks; w = distance to the thing
instance uniform vec4 cell;
instance uniform vec4 info; // xy = first block, z = id, w = vivid

varying flat vec4 v_grid;
varying flat vec4 v_cell;
varying flat vec4 v_info;

const float SMEAR = 8.0;

void vertex() {
	v_grid = grid;
	v_cell = cell;
	v_info = info;
	vec2 at = info.xy + mix(vec2(-SMEAR, 0.0), cell.zw + vec2(SMEAR, 0.0), VERTEX.xy * 0.5 + 0.5);
	vec2 p = (grid.xy + at * grid.z) / VIEWPORT_SIZE * 2.0 - 1.0;
	POSITION = vec4(p.x, mirrored ? -p.y : p.y, 1.0, 1.0);
}

vec4 blocks(vec2 pixel) {
	return sample_blocks(atlas_tex, pixel, v_grid, v_cell, v_info.xy);
}

void fragment() {
	vec2 screen_uv = FRAGCOORD.xy / VIEWPORT_SIZE;
	vec2 pixel = mirrored ? vec2(FRAGCOORD.x, VIEWPORT_SIZE.y - FRAGCOORD.y) : FRAGCOORD.xy;
	float size = v_grid.z;
	vec4 v = INV_PROJECTION_MATRIX * vec4(screen_uv * 2.0 - 1.0, texture(depth_tex, screen_uv).r, 1.0);
	v.xyz /= max(v.w, 1e-6);
	float scene = -v.z;

	// How far away is this block? Look here first, then just around for its soft edge.
	int id = int(v_info.z + 0.5);
	// If even that finds nothing, it counts as the far side of the thing, so no edge shines through a wall.
	float across = max(v_cell.z, v_cell.w) * size / VIEWPORT_SIZE.y * v_grid.w / abs(PROJECTION_MATRIX[1][1]);
	float dist = v_grid.w + across;
	float slack = 0.15;
	vec3 here = textureLod(mask_tex, pixel / VIEWPORT_SIZE, 0.0).rgb;
	if (mask_id(here) == id) {
		dist = here.r * MASK_DEPTH_RANGE;
		slack = 0.04 + dist * 0.004;
	} else {
		// The second four reach further, for corners: missing those would let a thin edge show through walls.
		const vec2 around[8] = {vec2(-0.7, 0.0), vec2(0.7, 0.0), vec2(0.0, -0.7), vec2(0.0, 0.7), vec2(-1.1, -1.1), vec2(1.1, -1.1), vec2(-1.1, 1.1), vec2(1.1, 1.1)};
		for (int i = 0; i < 8; i++) {
			vec3 m = textureLod(mask_tex, (pixel + around[i] * size) / VIEWPORT_SIZE, 0.0).rgb;
			if (mask_id(m) == id) {
				dist = m.r * MASK_DEPTH_RANGE;
				slack = 0.04 + dist * 0.006;
				break;
			}
		}
	}
	float shown;
	if (mirrored) {
		// Reflections only appear on the floor, and behind the reflections of solid things.
		float height = (INV_VIEW_MATRIX * vec4(v.xyz, 1.0)).y;
		bool behind = mask_id(here) == SOLID_ID && here.r * MASK_DEPTH_RANGE < dist;
		shown = abs(height) < 0.004 + scene * 0.0008 && !behind ? strength * gloss(CAMERA_POSITION_WORLD.y, scene, dist) : 0.0;
	} else {
		shown = scene > dist - slack ? 1.0 : 0.0;
	}

	// Pale light catching left-hand edges, and a slightly deeper right-hand edge.
	vec4 here_block = blocks(pixel);
	float left = blocks(pixel - vec2(size * 0.55, 0.0)).a;
	float right = blocks(pixel + vec2(size * 0.55, 0.0)).a;
	float vivid = v_info.w;
	vec3 col = here_block.rgb;
	col = mix(col, vec3(here_block.a) * mix(0.3, 1.0, vivid), clamp(here_block.a - left, 0.0, 1.0) * rim);
	col *= 1.0 - clamp(here_block.a - right, 0.0, 1.0) * rim * 0.45;
	float a = here_block.a * shown;
	col = mix(col * brightness, BACKDROP * here_block.a, haze(dist)) * shown;

	// Smears: some block rows leak colour sideways.
	vec3 add = vec3(0.0);
	if (a < 0.99 && !mirrored) {
		float tick = floor(fx_time * 1.6);
		float row = floor((pixel.y - v_grid.y) / size / 1.5) + v_info.z * 71.0;
		if (hash12(vec2(row + 300.0, tick)) < 0.2 * glitch * vivid) {
			float side = hash12(vec2(row + 90.0, tick)) < 0.5 ? -1.0 : 1.0;
			for (int i = 1; i <= 7; i++) {
				vec4 s = blocks(pixel + vec2(side * float(i) * size, 0.0));
				if (s.a > 0.5 && scene > v_grid.w - 0.5) {
					vec3 tint = mix(s.rgb, vec3(0.30, 0.07, 0.36), 0.75);
					add = tint * 0.42 * (1.0 - float(i) / 8.0) * (1.0 - haze(dist));
					break;
				}
			}
		}
	}
	add *= 1.0 - a;
	// Soft dark edge just off the right-hand side, which lifts it off the background.
	float beside = blocks(pixel - vec2(size * 0.9, 0.0)).a * shown;
	a += (1.0 - a) * beside * rim * 1.6 * (1.0 - haze(dist));
	ALBEDO = col + add;
	ALPHA = a;
	if (a < 0.002 && max(add.r, max(add.g, add.b)) < 0.002) {
		discard;
	}
}
