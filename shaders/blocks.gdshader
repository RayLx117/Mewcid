// Shrinks one thing's painted picture to one pixel per block, from 16 points in each.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "res://shaders/look.gdshaderinc"

uniform sampler2D mask_tex : filter_nearest, repeat_disable;
uniform vec2 screen_size = vec2(1280.0, 800.0);
uniform vec4 grid; // see sample_blocks
uniform vec4 cell;
uniform vec2 first;
uniform int thing_id = 0;
uniform float vivid = 1.0;

void fragment() {
	float size = grid.z;
	vec2 corner = (floor(FRAGCOORD.xy) - cell.xy + first) * size + grid.xy;
	vec3 sum = vec3(0.0);
	float weights = 0.0;
	float hits = 0.0;
	float lit = 0.0;
	float shadowed = 0.0;
	float dist = 0.0;
	float other[16];
	for (int i = 0; i < 16; i++) {
		int x = i % 4;
		int y = i / 4;
		vec2 pixel = corner + (vec2(float(x), float(y)) + 0.5) * 0.25 * size;
		vec3 m = textureLod(mask_tex, pixel / screen_size, 0.0).rgb;
		other[i] = 1000.0;
		if (mask_id(m) == thing_id) {
			// The middle of the block counts most, which keeps patch borders clean.
			float w = (x == 1 || x == 2) && (y == 1 || y == 2) ? 1.0 : 0.08;
			sum += to_linear(mask_color(m)) * w;
			weights += w;
			hits += 1.0;
			dist += m.r;
			// Edges between parts: light on the left, shadow below.
			vec3 left = textureLod(mask_tex, (pixel - vec2(size, 0.0)) / screen_size, 0.0).rgb;
			vec3 above = textureLod(mask_tex, (pixel - vec2(0.0, size * 1.3)) / screen_size, 0.0).rgb;
			lit += mask_id(left) == thing_id && left.r > m.r + 0.16 / MASK_DEPTH_RANGE ? 1.0 : 0.0;
			shadowed += mask_id(above) == thing_id && above.r < m.r - 0.16 / MASK_DEPTH_RANGE ? 1.0 : 0.0;
		} else if (m.r > 0.0) {
			other[i] = m.r;
		}
	}
	COLOR = vec4(0.0);
	if (hits > 0.0) {
		// Points hidden behind a nearer thing don't count, so no gap opens between the two.
		float visible = 16.0;
		for (int i = 0; i < 16; i++) {
			visible -= other[i] < dist / hits ? 1.0 : 0.0;
		}
		// Blocks that are barely touched stay off, mostly covered ones are solid.
		float a = smoothstep(0.2, 0.62, hits / max(visible, 1.0));
		vec3 col = sum / weights;
		col = mix(col, vec3(mix(0.25, 1.0, vivid)), 0.32 * lit / hits);
		col *= 1.0 - 0.22 * shadowed / hits;
		COLOR = vec4(col * a, a);
	}
}
