// Shrinks the painted picture to one pixel per block, from 16 points in each.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "res://shaders/look.gdshaderinc"

uniform sampler2D mask_tex : filter_nearest, repeat_disable;
uniform vec2 screen_size = vec2(1280.0, 800.0);

void fragment() {
	vec2 block = floor(FRAGCOORD.xy) + first_block();
	vec2 corner = block * block_px + block_origin;
	vec3 sum = vec3(0.0);
	float weights = 0.0;
	float hits = 0.0;
	float lit = 0.0;
	float shadowed = 0.0;
	if (corner.x < screen_size.x && corner.y < screen_size.y) {
		for (int x = 0; x < 4; x++) {
			for (int y = 0; y < 4; y++) {
				vec2 pixel = corner + (vec2(float(x), float(y)) + 0.5) * 0.25 * block_px;
				vec3 m = textureLod(mask_tex, pixel / screen_size, 0.0).rgb;
				if (m.r > 0.0001) {
					// The middle of the block counts most, which keeps patch borders clean.
					float w = (x == 1 || x == 2) && (y == 1 || y == 2) ? 1.0 : 0.08;
					sum += to_linear(unpack_mask_color(m)) * w;
					weights += w;
					hits += 1.0;
					// Edges between body parts: light on the left, shadow below.
					float left = textureLod(mask_tex, (pixel - vec2(block_px, 0.0)) / screen_size, 0.0).r;
					float above = textureLod(mask_tex, (pixel - vec2(0.0, block_px * 1.3)) / screen_size, 0.0).r;
					lit += left > 0.0001 && left > m.r + 0.16 / MASK_DEPTH_RANGE ? 1.0 : 0.0;
					shadowed += above > 0.0001 && above < m.r - 0.16 / MASK_DEPTH_RANGE ? 1.0 : 0.0;
				}
			}
		}
	}
	if (hits > 0.0) {
		// Blocks that are barely touched stay off, mostly covered ones are solid.
		float a = smoothstep(0.2, 0.62, hits / 16.0);
		vec3 col = sum / weights;
		col = mix(col, vec3(1.0), 0.32 * lit / hits);
		col *= 1.0 - 0.22 * shadowed / hits;
		COLOR = vec4(col * a, a);
	} else {
		COLOR = vec4(0.0);
	}
}
