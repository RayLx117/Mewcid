// Last pass over the finished picture: colour fringing, row glitches, vignette.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform float fringe = 0.5;
uniform float glitch = 0.5;
uniform float t = 0.0;
uniform vec4 mood = vec4(1.0, 1.0, 1.0, 0.0); // the cat's mood colours the whole world a little

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

global uniform vec4 look_through;

// Walls that let you see through are drawn with an even 4 by 4 pattern of pixels (even_steps() in look.gdshaderinc).
// Where the picture follows that pattern, the average of 4 by 4 pixels takes its place: a soft fade, no dots.
float even_steps(ivec2 at) {
	uvec2 p = uvec2(at) & uvec2(3u);
	uint x = p.x ^ p.y;
	return (float(((x & 1u) << 3u) | ((p.y & 1u) << 2u) | ((x & 2u)) | ((p.y & 2u) >> 1u)) + 0.5) / 16.0;
}

vec3 without_dots(vec2 uv, vec3 here) {
	ivec2 size = textureSize(screen_tex, 0);
	ivec2 at = ivec2(uv * vec2(size));
	vec3 sum = vec3(0.0);
	vec3 squares = vec3(0.0);
	vec3 along = vec3(0.0);
	for (int i = 0; i < 16; i++) {
		ivec2 p = clamp(at + ivec2(i % 4, i / 4) - ivec2(1), ivec2(0), size - 1);
		vec3 c = texelFetch(screen_tex, p, 0).rgb;
		sum += c;
		squares += c * c;
		along += c * (even_steps(p) - 0.5);
	}
	vec3 spread = max(squares / 16.0 - sum * sum / 256.0, 0.0);
	float follows = length(along / 16.0) / (0.288 * sqrt(spread.r + spread.g + spread.b) + 0.0004);
	return mix(here, sum / 16.0, smoothstep(0.22, 0.4, follows));
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float tick = floor(t * 9.0);
	if (hash(vec2(tick, 3.0)) < 0.22 * glitch) {
		float band = floor(uv.y * 46.0);
		if (hash(vec2(band, tick)) < 0.12) {
			uv.x += (hash(vec2(tick, band)) - 0.5) * 0.01;
		}
	}
	vec2 off = vec2(0.0016 + 0.004 * abs(uv.x - 0.5), 0.0) * fringe * 1.6;
	vec3 col;
	col.r = texture(screen_tex, uv - off).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv + off).b;
	if (look_through.w > 0.0) {
		col.r = without_dots(uv - off, col).r;
		col.g = without_dots(uv, col).g;
		col.b = without_dots(uv + off, col).b;
	}
	col = mix(col, col * mood.rgb * 1.7, mood.a * 0.3);
	vec2 c = SCREEN_UV - 0.5;
	col *= 1.0 - 0.3 * dot(c, c);
	COLOR = vec4(col, 1.0);
}
