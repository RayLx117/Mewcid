// One line of floating pixel words, always facing you, in front of whatever is in the way, walls too. See scripts/words.gd.
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

const float PX = 0.026;      // one pixel, as in words.gd
const float TALL = 7.0 * PX;

uniform int tone = 0;        // see TONES in words.gd
uniform float shown = 0.0;   // how many letters have appeared
uniform float age = 0.0;     // seconds
uniform float fade = 0.0;    // 0 there, 1 crumbled away
uniform float quiet = 1.0;   // older lines and far away lines are fainter

varying flat float visible_amount;
varying flat float since;    // how long ago this letter appeared, in letters

void vertex() {
	// UV.x: which letter, UV.y: a random number for this pixel,
	// UV2.x: 1 for the dark edge, UV2.y: the middle of this letter.
	since = shown - UV.x;
	float pop = clamp(since / 1.5, 0.0, 1.0);
	float gone = smoothstep(UV.y * 0.7, UV.y * 0.7 + 0.3, fade);
	vec3 p = VERTEX;
	vec2 move = vec2(0.0);
	float size = 1.0;
	float beat = floor(age * 14.0); // shakes jump from place to place, like an old game
	vec2 shake = vec2(hash12(vec2(UV.x, beat)), hash12(vec2(UV.x + 40.0, beat))) - 0.5;
	if (tone == 1) {
		move.y = sin(age * 3.0 - UV.x * 0.55) * 1.3;
	} else if (tone == 2) {
		size = 1.0 + 1.3 * exp(-age * 5.0) + 0.06 * sin(age * 9.0 - UV.x);
		move = shake * 5.0 * exp(-age * 2.2);
	} else if (tone == 3) {
		move.y = -abs(sin(UV.x * 1.7)) * min(age * 0.6, 2.2);
	} else if (tone == 4) {
		move = shake * 2.4;
	} else if (tone == 5) {
		move = shake * 1.2;
	} else if (tone == 6) {
		move.y = abs(sin(age * 4.5 - UV.x * 0.45)) * 1.8 * exp(-age * 0.35);
	} else if (tone == 7) {
		move.y = sin(age * 1.2 - UV.x * 0.3) * 1.0;
	}
	vec2 middle = vec2(UV2.y, TALL * 0.5);
	p.xy = middle + (p.xy - middle) * size;
	p.x += (size - 1.0) * UV2.y * 0.6;
	p.xy += floor(move * 2.0 + 0.5) * 0.5 * PX;
	// Letters drop into place; crumbling pixels float up, or fall if it is sad.
	p.y += (1.0 - floor(pop * 3.0) / 3.0) * 0.06 + gone * (0.05 + 0.12 * UV.y) * (tone == 3 ? -1.5 : 1.0);
	visible_amount = step(0.0, since) * (1.0 - gone) * quiet * (UV2.x > 0.5 ? 0.5 : 1.0);
	float grow = length(MODEL_MATRIX[0].xyz);
	vec3 center = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(center + p * grow, 1.0);
}

vec3 rainbow(float at) {
	return 0.62 + 0.38 * cos(TAU * at + vec3(0.0, 2.1, 4.2));
}

void fragment() {
	vec3 col = vec3(1.0, 0.99, 0.97);
	if (tone == 1) {
		col = rainbow(UV.x * 0.07 - age * 0.12);
	} else if (tone == 2) {
		vec3 flash = mod(floor(age * 10.0), 2.0) > 0.5 ? vec3(1.0) : vec3(1.0, 0.5, 0.75);
		col = mix(vec3(1.0, 0.88, 0.35), flash, exp(-age * 1.6));
	} else if (tone == 3) {
		col = vec3(0.42, 0.62, 1.0);
	} else if (tone == 4) {
		col = vec3(1.0, 0.36, 0.28);
	} else if (tone == 5) {
		col = vec3(0.78, 0.9, 0.95);
	} else if (tone == 6) {
		col = mix(vec3(1.0, 0.9, 0.55), vec3(1.0, 0.75, 0.82), 0.5 + 0.5 * sin(age * 1.5 - UV.x * 0.3));
	} else if (tone == 7) {
		col = vec3(0.68, 0.64, 0.86);
	}
	ALBEDO = UV2.x > 0.5 ? BACKDROP * 0.6 : to_linear(col) * brightness;
	ALPHA = visible_amount;
}
