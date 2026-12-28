shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 crust_color : source_color = vec3(0.07, 0.025, 0.02);
uniform vec3 lava_color : source_color = vec3(1.0, 0.25, 0.02);
uniform vec3 hot_color : source_color = vec3(1.0, 0.82, 0.32);
uniform float glow = 2.4;
uniform float flow_speed = 0.12;

varying vec3 wpos;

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
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * vnoise(p); p = p * 2.07 + vec2(5.2, 1.3); a *= 0.5; }
	return v;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * flow_speed;
	vec2 p = wpos.xz;
	float f1 = fbm(p * 0.22 + vec2(t, -t * 0.6));
	float f2 = fbm(p * 0.75 - vec2(t * 1.4, t * 0.9) + f1 * 1.6);
	float heat = smoothstep(0.34, 0.72, f1 * 0.55 + f2 * 0.55);
	vec3 col = mix(crust_color, lava_color, smoothstep(0.2, 0.75, heat));
	col = mix(col, hot_color, smoothstep(0.72, 0.98, heat + (f2 - 0.5) * 0.33));
	ALBEDO = col * 0.85;
	ROUGHNESS = 0.55;
	EMISSION = col * glow * (0.3 + heat);
}
