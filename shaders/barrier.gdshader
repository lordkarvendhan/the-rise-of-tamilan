shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform float intensity = 2.0;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float base_alpha = 0.12;

varying vec3 lp;
varying vec2 buv;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	lp = VERTEX;
	buv = UV;
}

void fragment() {
	float t = TIME;
	float x = buv.x * 12.0;
	float y = buv.y * 6.0;
	// ancient lattice + rising glyph bands
	float vline = smoothstep(0.93, 0.99, abs(sin(x * 1.8 + sin(y * 1.3 + t * 0.6) * 0.8)));
	float hline = smoothstep(0.92, 0.99, abs(sin(y * 2.4 - t * 0.4)));
	float glyph = step(0.62, hash21(floor(vec2(x * 2.0, y * 2.0)) + floor(vec2(t * 1.6, 0.0))));
	glyph *= smoothstep(0.55, 0.95, vnoise(vec2(x * 3.0, y * 3.0 - t * 1.2)));
	float rising = 0.5 + 0.5 * sin(y * 3.2 - t * 2.2 + sin(x * 0.8) * 1.5);
	float edge = smoothstep(0.0, 0.06, buv.x) * smoothstep(0.0, 0.06, 1.0 - buv.x);
	float top = smoothstep(0.0, 0.12, 1.0 - buv.y);
	float bottom = smoothstep(0.0, 0.05, buv.y);

	float a = base_alpha + vline * 0.28 + hline * 0.1 + glyph * 0.55 + rising * 0.08;
	a *= edge * top * bottom;

	// dissolve from the centre outward with noisy holes
	float dn = vnoise(buv * vec2(10.0, 5.0) + vec2(t * 2.0, 0.0));
	float hole = smoothstep(dn - 0.15, dn + 0.15, dissolve * 1.35 - (1.0 - abs(buv.x - 0.5) * 1.2) * 0.3);
	a *= (1.0 - hole * (1.0 - 0.15 * glyph));

	ALBEDO = tint.rgb * intensity * (0.55 + glyph * 1.6 + vline * 0.7 + rising * 0.25);
	ALPHA = clamp(a * (1.0 - dissolve * 0.7), 0.0, 1.0);
}
