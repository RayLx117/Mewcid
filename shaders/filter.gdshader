// Full-screen pass: draws the soft blocks over the scene, plus the glitch lines.
// Runs before glow, so the blocks bloom.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

uniform sampler2D blocks_tex : filter_linear, repeat_disable;
uniform sampler2D mask_tex : filter_nearest, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float cat_dist = 5.0;
uniform float glitch = 0.5;
uniform float rim = 0.5;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float scene_distance(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / max(v.w, 1e-6);
}

void fragment() {
	vec2 pixel = FRAGCOORD.xy;
	vec2 uv = pixel / VIEWPORT_SIZE;
	float scene = scene_distance(uv, INV_PROJECTION_MATRIX);

	vec4 cat = sample_blocks(blocks_tex, pixel);
	float m = texture(mask_tex, uv).r;
	float dist = m > 0.0001 ? m * MASK_DEPTH_RANGE : cat_dist;
	// Something solid in front? The floor doesn't count: blocks may overlap it a bit.
	float shown = scene > dist - 0.25 ? 1.0 : 0.0;

	// Pale light catching left-hand edges, and a slightly deeper right-hand edge.
	float left = sample_blocks(blocks_tex, pixel - vec2(block_px * 0.55, 0.0)).a;
	float right = sample_blocks(blocks_tex, pixel + vec2(block_px * 0.55, 0.0)).a;
	vec3 col = cat.rgb;
	col = mix(col, vec3(cat.a), clamp(cat.a - left, 0.0, 1.0) * rim);
	col *= 1.0 - clamp(cat.a - right, 0.0, 1.0) * rim * 0.45;
	col *= brightness * shown;
	float a = cat.a * shown;

	vec3 add = vec3(0.0);
	if (a < 0.99) {
		float tick = floor(fx_time * 1.6);
		// Smears: some block rows leak colour sideways.
		float row = floor((pixel.y - block_origin.y) / block_px / 1.5);
		if (hash12(vec2(row + 300.0, tick)) < 0.2 * glitch) {
			float side = hash12(vec2(row + 90.0, tick)) < 0.5 ? -1.0 : 1.0;
			for (int i = 1; i <= 7; i++) {
				vec4 s = sample_blocks(blocks_tex, pixel + vec2(side * float(i) * block_px, 0.0));
				if (s.a > 0.5 && scene > cat_dist - 0.5) {
					vec3 tint = mix(s.rgb, vec3(0.30, 0.07, 0.36), 0.75);
					add += tint * 0.42 * (1.0 - float(i) / 8.0);
					break;
				}
			}
		}

		// Floating bars in the empty background only.
		if (scene > 90.0) {
			vec2 g = pixel / VIEWPORT_SIZE.y * vec2(5.5, 36.0);
			float line = floor(g.y);
			float slot = floor(fx_time * 0.25 + hash12(vec2(line, 7.0)) * 10.0);
			float along = fract(fx_time * 0.25 + hash12(vec2(line, 7.0)) * 10.0);
			float shift = hash12(vec2(line, slot)) * 20.0;
			float c = floor(g.x + shift);
			if (hash12(vec2(c + 40.0, line * 3.0 + slot)) < 0.085 * glitch) {
				vec2 f = vec2(fract(g.x + shift), fract(g.y));
				float thin = hash12(vec2(line, slot + 5.0)) < 0.4 ? 0.22 : 0.0;
				float shape = smoothstep(0.0, 0.1, f.x) * smoothstep(1.0, 0.88, f.x)
						* smoothstep(0.12 + thin, 0.27 + thin, f.y) * smoothstep(0.88 - thin, 0.73 - thin, f.y);
				float pick = hash12(vec2(c, line + 11.0));
				vec3 bar = pick < 0.4 ? vec3(0.04, 0.09, 0.32)
						: (pick < 0.6 ? vec3(0.05, 0.018, 0.08) : vec3(0.075, 0.085, 0.03));
				bar *= f.x < 0.5 ? 1.0 : 0.82;
				add += bar * shape * smoothstep(0.0, 0.15, along) * smoothstep(1.0, 0.85, along);
			}
		}
	}
	add *= 1.0 - a;
	// Soft dark edge just off the right-hand side, which lifts the cat off the background.
	float beside = sample_blocks(blocks_tex, pixel - vec2(block_px * 0.9, 0.0)).a * shown;
	a += (1.0 - a) * beside * rim * 1.6;
	ALBEDO = col + add;
	ALPHA = a;
	if (a < 0.002 && max(add.r, max(add.g, add.b)) < 0.002) {
		discard;
	}
}
