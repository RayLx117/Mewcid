// The overlapping squares. Each one is a flat rectangle facing the camera, pinned
// to a point on the white model. scripts/squares.gd moves the points; everything
// else (size, colour, fading, sliding) is worked out here.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

uniform float square_size = 1.0;
uniform float opacity = 0.85;
uniform float softness = 0.15;
uniform float stray = 0.5;
uniform sampler2D mask_tex : filter_nearest, repeat_disable;
uniform sampler2D mirror_mask : filter_nearest, repeat_disable;

varying flat vec4 tint;
varying flat vec2 edge; // soft border width, as a fraction of width and height
varying vec2 corner;

// How much of a point can be seen past the rest of the cat, 0..1. Whole squares fade
// out behind the cat instead of being cut along its round surface.
float unhidden(vec3 v, mat4 proj, bool mirror) {
	float seen = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec4 clip = proj * vec4(v + vec3(float(x), float(y), 0.0) * 0.045, 1.0);
			vec2 uv = clip.xy / clip.w * 0.5 + 0.5;
			float d = mirror ? textureLod(mirror_mask, uv, 0.0).r : textureLod(mask_tex, uv, 0.0).r;
			seen += (d <= 0.0001 || d * MASK_DEPTH_RANGE > -v.z - 0.16) ? 1.0 : 0.0;
		}
	}
	return smoothstep(0.15, 0.75, seen / 9.0);
}

void vertex() {
	bool mirror = (CAMERA_VISIBLE_LAYERS & LAYER_MIRROR) != 0u;
	// Packed by squares.gd: normal in column 0, eye/nose size in column 2.
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 normal = normalize(MODEL_MATRIX[0].xyz);
	vec2 fixed_size = MODEL_MATRIX[2].xy;
	float seed = INSTANCE_CUSTOM.x;
	int kind = int(INSTANCE_CUSTOM.y + 0.5);
	float base = INSTANCE_CUSTOM.z * square_size;
	float strayness = INSTANCE_CUSTOM.w;
	vec3 body_pos = COLOR.rgb;

	vec3 v = (VIEW_MATRIX * vec4(center, 1.0)).xyz;
	vec3 n = (VIEW_MATRIX * vec4(normal, 0.0)).xyz;
	float facing = dot(n, normalize(-v));
	vec2 size;
	float alpha;
	vec3 col;
	corner = VERTEX.xy * 2.0;

	if (kind == KIND_FUR) {
		// Each square lives for a while, fades out, and comes back a bit different.
		float life = square_time * mix(0.12, 0.28, fract(seed * 7.3)) + seed * 13.0;
		float age = fract(life);
		vec3 h = hash33(vec3(seed * 911.0, floor(life) * 3.0, 5.0));
		vec3 h2 = hash33(vec3(floor(life) * 7.0, 19.0, seed * 577.0));

		float s = base * mix(0.7, 1.35, h.x) * mix(1.0, 0.6, strayness);
		float aspect = exp2(mix(-0.7, 0.7, h.y));
		size = s * vec2(sqrt(aspect), 1.0 / sqrt(aspect));

		alpha = smoothstep(0.0, 0.3, age) * smoothstep(1.0, 0.7, age);
		alpha *= smoothstep(-0.3, 0.1, facing);
		alpha *= unhidden(v, PROJECTION_MATRIX, mirror);
		alpha *= opacity * mix(1.0, 0.75, strayness);

		vec2 slide = (h2.xy - 0.5) * base * mix(0.25, 0.6, age);
		// Pull ordinary squares in so they poke out only a little; push strays out.
		slide += n.xy * (strayness * stray * mix(0.05, 0.3, h.z) - (1.0 - strayness) * 0.36 * s);
		v.xy += slide;

		float phase = body_phase(body_pos) + (h.z - 0.5) * color_mix;
		col = palette(phase);
		col = mix(col, vec3(0.8, 0.76, 0.84), 0.3 * h2.z * h2.z);
		col *= mix(0.8, 1.12, h2.x) * brightness;
		v += normalize(-v) * 0.05;
	} else {
		size = fixed_size * vec2(clamp(facing * 1.15, 0.0, 1.0), 1.0);
		alpha = smoothstep(0.05, 0.25, facing) * unhidden(v, PROJECTION_MATRIX, mirror);
		if (kind == KIND_EYE_WHITE) {
			col = vec3(0.95);
		} else if (kind == KIND_PUPIL) {
			col = vec3(0.03, 0.04, 0.05);
		} else {
			col = to_linear(vec3(0.10, 0.22, 0.80));
		}
		v += normalize(-v) * 0.06;
	}

	tint = vec4(col, alpha);
	float border = kind == KIND_FUR ? softness * min(size.x, size.y) : 0.012;
	edge = clamp(vec2(border) / max(size, vec2(1e-4)) * 2.0, vec2(0.001), vec2(1.0));
	v.xy += VERTEX.xy * size;
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}

void fragment() {
	vec2 border = smoothstep(vec2(0.0), max(edge, fwidth(corner)), 1.0 - abs(corner));
	// A faint diagonal sheen keeps big squares from looking flat.
	ALBEDO = tint.rgb * (1.0 + 0.07 * (corner.y - corner.x));
	ALPHA = tint.a * border.x * border.y;
}
