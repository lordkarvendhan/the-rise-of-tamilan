shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 deep_color : source_color = vec3(0.015, 0.06, 0.12);
uniform vec3 shallow_color : source_color = vec3(0.08, 0.28, 0.36);
uniform vec3 foam_color : source_color = vec3(1.0, 0.78, 0.62);
uniform float wave_speed = 0.85;
uniform float wave_strength = 0.55;
uniform float foam_amount = 0.55;
uniform float emission_boost = 0.2;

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

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * wave_speed;
	float w1 = sin(wpos.x * 0.32 + wpos.z * 0.18 + t);
	float w2 = sin(wpos.z * 0.55 - t * 1.3 + wpos.x * 0.11);
	float w3 = sin((wpos.x + wpos.z) * 0.95 + t * 1.9);
	float w = (w1 * 0.5 + w2 * 0.32 + w3 * 0.18) * wave_strength;
	float n = vnoise(wpos.xz * 0.45 + vec2(t * 0.15, -t * 0.1));

	vec3 col = mix(deep_color, shallow_color, clamp(w + 0.5 + (n - 0.5) * 0.35, 0.0, 1.0));
	float foam = smoothstep(0.78, 0.96, 0.5 + 0.5 * sin(wpos.z * 0.85 + sin(wpos.x * 0.6 + t) * 2.2 - t * 1.6));
	foam *= smoothstep(0.35, 0.75, n + 0.25);
	col = mix(col, foam_color, foam * foam_amount);

	ALBEDO = col;
	ROUGHNESS = 0.12 + foam * 0.25;
	SPECULAR = 0.75;
	METALLIC = 0.25;
	EMISSION = col * emission_boost + foam_color * foam * 0.22;
	NORMAL_MAP_DEPTH = 0.6;
}
