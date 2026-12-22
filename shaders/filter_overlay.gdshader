// Full-screen filter drawn over the 3D scene, before glow is applied.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/cat_filter.gdshaderinc"

uniform sampler2D mask_tex : filter_nearest, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float glitch = 0.5;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float scene_distance(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / max(v.w, 1e-6);
}

void fragment() {
	vec2 center = snap_to_block(FRAGCOORD.xy);
	vec2 uv = center / VIEWPORT_SIZE;
	vec2 block = floor((FRAGCOORD.xy - block_origin) / block_px);
	float dist;
	vec4 cat = decode_mask(texture(mask_tex, uv).rgb, hash12(block + 500.0), dist);
	// Hide the cat where something solid is in front of it.
	if (cat.a > 0.5 && scene_distance(uv, INV_PROJECTION_MATRIX) > dist - 0.05) {
		ALBEDO = cat.rgb;
		ALPHA = 1.0;
	} else {
		vec3 add = vec3(0.0);
		float tick = floor(fx_time * 5.0);

		// Smears: some block rows leak the cat's colour sideways.
		float row_rand = hash12(vec2(block.y + 300.0, tick));
		if (row_rand < 0.22 * glitch) {
			float side = hash12(vec2(block.y + 90.0, tick)) < 0.5 ? -1.0 : 1.0;
			for (int i = 1; i <= 7; i++) {
				vec2 suv = uv + vec2(side * float(i) * block_px / VIEWPORT_SIZE.x, 0.0);
				float sd;
				vec4 s = decode_mask(texture(mask_tex, suv).rgb, 0.5, sd);
				if (s.a > 0.5 && scene_distance(suv, INV_PROJECTION_MATRIX) > sd - 0.05) {
					add += mix(s.rgb, vec3(0.45, 0.08, 0.5), 0.6) * 0.45 * (1.0 - float(i) / 8.0);
					break;
				}
			}
		}

		// Floating bars in the empty background only.
		if (scene_distance(FRAGCOORD.xy / VIEWPORT_SIZE, INV_PROJECTION_MATRIX) > 90.0) {
			vec2 g = vec2(FRAGCOORD.x / VIEWPORT_SIZE.y, FRAGCOORD.y / VIEWPORT_SIZE.y) * vec2(3.0, 42.0);
			float row = floor(g.y);
			float slot = floor(fx_time * 0.35 + hash12(vec2(row, 7.0)) * 10.0);
			float shift = hash12(vec2(row, slot)) * 20.0;
			float col = floor(g.x + shift);
			float r = hash12(vec2(col + 40.0, row * 3.0 + slot));
			if (r < 0.09 * glitch) {
				vec2 f = vec2(fract(g.x + shift), fract(g.y));
				float shape = smoothstep(0.0, 0.08, f.x) * smoothstep(1.0, 0.85, f.x)
						* smoothstep(0.1, 0.25, f.y) * smoothstep(0.9, 0.75, f.y);
				float pick = hash12(vec2(col, row + 11.0));
				vec3 bar = pick < 0.4 ? vec3(0.10, 0.20, 0.55)
						: (pick < 0.7 ? vec3(0.20, 0.06, 0.26) : vec3(0.18, 0.19, 0.07));
				add += bar * shape * 0.7;
			}
		}
		// Coverage from brightness keeps the smears translucent.
		float a = clamp(max(add.r, max(add.g, add.b)) * 1.6, 0.0, 1.0);
		if (a < 0.002) {
			discard;
		}
		ALBEDO = add / a;
		ALPHA = a;
	}
}
