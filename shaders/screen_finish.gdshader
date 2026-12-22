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
	col = mix(col, col * mood.rgb * 1.7, mood.a * 0.3);
	vec2 c = SCREEN_UV - 0.5;
	col *= 1.0 - 0.3 * dot(c, c);
	COLOR = vec4(col, 1.0);
}
