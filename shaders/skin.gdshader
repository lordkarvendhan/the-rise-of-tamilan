shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 albedo : source_color = vec4(0.45, 0.30, 0.22, 1.0);
uniform float roughness : hint_range(0.0,1.0) = 0.48;
uniform float specular : hint_range(0.0,1.0) = 0.45;
uniform float metallic : hint_range(0.0,1.0) = 0.0;
uniform float normal_strength : hint_range(0.0,2.0) = 0.8;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float detail_normal_scale : hint_range(0.0,3.0) = 1.2;
uniform float detail_uv_scale : hint_range(0.1,30.0) = 8.0;

uniform float subsurface : hint_range(0.0,1.0) = 0.55;
uniform vec3 subsurface_color : source_color = vec3(0.85, 0.25, 0.12);

uniform float rim : hint_range(0.0,2.0) = 0.35;
uniform float rim_tint : hint_range(0.0,1.0) = 0.6;
uniform vec3 rim_color : source_color = vec3(1.0, 0.72, 0.55);

uniform float sweat_amount : hint_range(0.0,1.0) = 0.15;
uniform float blood_amount : hint_range(0.0,1.0) = 0.0;
uniform float dirt_amount : hint_range(0.0,1.0) = 0.05;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p){
	p = fract(p*vec2(123.34, 456.21));
	p += dot(p, p+45.32);
	return fract(p.x*p.y);
}

float noise(vec2 p){
	vec2 i=floor(p); vec2 f=fract(p);
	float a=hash(i);
	float b=hash(i+vec2(1.0,0.0));
	float c=hash(i+vec2(0.0,1.0));
	float d=hash(i+vec2(1.0,1.0));
	vec2 u=f*f*(3.0-2.0*f);
	return mix(a,b,u.x) + (c-a)*u.y*(1.0-u.x) + (d-b)*u.x*u.y;
}

void fragment() {
	vec2 uv_detail = UV * detail_uv_scale;
	vec3 dn = texture(detail_normal, uv_detail).rgb * 2.0 - 1.0;
	// fallback micro detail if texture is flat/missing
	float n1 = noise(UV*40.0);
	float n2 = noise(UV*120.0);
	vec3 micro = normalize(vec3((n1-0.5)*0.15, (n2-0.5)*0.15, 1.0));
	vec3 mixed_n = normalize(mix(vec3(0.0,0.0,1.0), dn + micro*0.3, detail_normal_scale*0.35));

	float sweat = smoothstep(0.45, 0.9, noise(UV*18.0 + vec2(TIME*0.02,0.0))) * sweat_amount;
	float grime = smoothstep(0.55, 0.95, noise(UV*10.0 + 3.7)) * dirt_amount;
	float blood = smoothstep(0.72, 0.96, noise(UV*14.0 + 7.1)) * blood_amount;

	vec3 col = albedo.rgb;
	col = mix(col, col * vec3(0.45,0.35,0.28), grime*0.6);
	col = mix(col, vec3(0.35,0.03,0.03), blood*0.75);

	ALBEDO = col;
	METALLIC = metallic;
	ROUGHNESS = clamp(roughness - sweat*0.28 + grime*0.08 + blood*0.12, 0.05, 1.0);
	SPECULAR = specular + sweat*0.15;
	NORMAL_MAP = mixed_n * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = normal_strength;

	// SSS-ish response
	SSS_STRENGTH = subsurface;
	SSS_TRANSMITTANCE_COLOR = vec4(subsurface_color, 1.0);
	SSS_TRANSMITTANCE_DEPTH = 0.35;
	SSS_TRANSMITTANCE_BOILOFF = 0.1;

	// Rim highlight for muscular silhouette
	RIM = rim;
	RIM_TINT = rim_tint;
	// slight wet sheen boost
	ALBEDO += vec3(0.02) * sweat;
	EMISSION = rim_color * pow(1.0 - clamp(dot(NORMAL, VIEW),0.0,1.0), 4.0) * rim * 0.08;
}
