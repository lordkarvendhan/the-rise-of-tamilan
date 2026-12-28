shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 color_a : source_color = vec3(0.32, 0.25, 0.20);
uniform vec3 color_b : source_color = vec3(0.52, 0.40, 0.30);
uniform vec3 color_c : source_color = vec3(0.18, 0.15, 0.14);
uniform vec3 path_color : source_color = vec3(0.46, 0.36, 0.27);
uniform vec3 snow_color : source_color = vec3(0.85, 0.90, 1.0);
uniform vec3 crack_color : source_color = vec3(1.0, 0.35, 0.05);
uniform float snow_strength = 0.0;
uniform float crack_glow = 0.0;
uniform float noise_scale = 0.11;
uniform float path_width = 5.2;
uniform float path_sway = 1.3;
uniform float roughness = 0.9;
uniform float specular_amount = 0.22;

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
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(17.3, 9.1);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float n = fbm(p * noise_scale);
	float n2 = fbm(p * noise_scale * 4.3 + vec2(13.0, 7.0));
	float n3 = vnoise(p * 1.7);
	vec3 col = mix(color_a, color_b, smoothstep(0.32, 0.72, n));
	col = mix(col, color_c, smoothstep(0.55, 0.82, n2) * 0.55);
	col *= 0.86 + 0.24 * n3;

	// worn path that meanders north
	float center = sin(wpos.z * 0.065) * path_sway + sin(wpos.z * 0.021 + 1.4) * path_sway * 0.8;
	float d = abs(wpos.x - center);
	float path = 1.0 - smoothstep(path_width * 0.3, path_width, d);
	float pebble = 0.82 + 0.3 * n3;
	col = mix(col, path_color * pebble, path * 0.62);

	// snow drifts
	float snow = smoothstep(0.38, 0.68, n2 + 0.18 * n) * snow_strength;
	col = mix(col, snow_color, clamp(snow, 0.0, 1.0));

	// glowing cracks (volcanic realm)
	float crack_band = abs(n2 - 0.5);
	float cracks = (1.0 - smoothstep(0.0, 0.045, crack_band)) * smoothstep(0.35, 0.6, n);
	cracks += (1.0 - smoothstep(0.0, 0.02, abs(n3 - 0.5))) * 0.35 * smoothstep(0.5, 0.8, snow_strength);

	ALBEDO = col;
	ROUGHNESS = clamp(roughness - snow * 0.3, 0.08, 1.0);
	SPECULAR = specular_amount + snow * 0.28;
	METALLIC = 0.0;
	EMISSION = crack_color * cracks * crack_glow;
}
