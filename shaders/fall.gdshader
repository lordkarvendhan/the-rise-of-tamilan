shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.65, 0.85, 1.0, 1.0);
uniform float speed = 2.6;
uniform float density = 26.0;
uniform float intensity = 1.3;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	float col_id = floor(uv.x * density);
	float r = hash21(vec2(col_id, 3.7));
	float local_x = fract(uv.x * density) - 0.5;
	float width = mix(0.22, 0.5, hash21(vec2(col_id, 9.1)));
	float streak = smoothstep(width, width * 0.25, abs(local_x));
	float fall = fract(uv.y * 1.4 - TIME * speed * (0.45 + r * 0.8) + r * 5.0);
	float seg = smoothstep(0.0, 0.12, fall) * (1.0 - smoothstep(0.55, 0.92, fall));
	float edge = smoothstep(0.0, 0.12, uv.x) * smoothstep(0.0, 0.12, 1.0 - uv.x);
	float ends = smoothstep(0.0, 0.1, uv.y) * smoothstep(0.0, 0.16, 1.0 - uv.y);
	float a = streak * seg * edge * ends * (0.5 + r * 0.5);
	ALBEDO = tint.rgb * intensity;
	ALPHA = clamp(a, 0.0, 1.0);
}
