extends RefCounted
## Builds the environment, terrain, distant Himalaya backdrop and chapter-specific set dressing.

const FX = preload("res://scripts/fx.gd")
const DATA = preload("res://scripts/world_data.gd")
const KIT = preload("res://scripts/world_kit.gd")
const DECOR = [
	null,
	preload("res://scripts/decor_ch1.gd"),
	preload("res://scripts/decor_ch2.gd"),
	preload("res://scripts/decor_ch3.gd"),
	preload("res://scripts/decor_ch4.gd")
]

static func build(chapter: int, mode: String = "play") -> Dictionary:
	var root := Node3D.new()
	root.name = "World_Chapter_%d" % chapter
	var theme: Dictionary = DATA.THEMES[chapter]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7000 + chapter * 131
	_build_environment(root, chapter, theme)
	_build_ground(root, chapter, theme)
	_build_mountains(root, chapter, theme, rng)
	_build_cliffs(root, chapter, theme, rng)
	DECOR[chapter].decorate(root, mode)
	return {"root": root, "theme": theme}

static func _build_environment(root: Node3D, chapter: int, theme: Dictionary) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = theme["sky_top"]
	sky_mat.sky_horizon_color = theme["sky_horizon"]
	sky_mat.sky_curve = 0.11
	sky_mat.sky_energy_multiplier = float(theme["sky_energy"])
	sky_mat.ground_bottom_color = theme["ground_bottom"]
	sky_mat.ground_horizon_color = theme["ground_horizon"]
	sky_mat.ground_curve = 0.06
	sky_mat.ground_energy_multiplier = 0.9
	sky_mat.sun_angle_max = 10.0
	sky_mat.sun_curve = 0.08
	sky.sky_material = sky_mat
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = theme["ambient"]
	env.ambient_light_energy = float(theme["ambient_energy"])
	env.ambient_light_sky_contribution = 0.35
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = float(theme["exposure"])
	env.tonemap_white = 6.0

	env.glow_enabled = true
	env.glow_normalized = false
	env.glow_intensity = float(theme["glow"])
	env.glow_strength = 1.05
	env.glow_bloom = 0.12
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 0.95
	env.glow_hdr_scale = 2.0
	for i in range(1, 7):
		env.set("glow_levels/%d" % i, 1.0 if i >= 2 and i <= 5 else 0.55)

	env.fog_enabled = true
	env.fog_light_color = theme["fog_color"]
	env.fog_light_energy = 0.85
	env.fog_density = float(theme["fog_density"])
	env.fog_sky_affect = float(theme["fog_sky_affect"])
	env.fog_aerial_perspective = 0.35
	env.fog_height = 26.0
	env.fog_height_density = 0.012

	env.volumetric_fog_enabled = bool(theme["vol_fog"])
	env.volumetric_fog_density = float(theme["vol_density"])
	env.volumetric_fog_albedo = theme["vol_albedo"]
	env.volumetric_fog_emission = theme["vol_emission"]
	env.volumetric_fog_emission_energy = 1.0
	env.volumetric_fog_anisotropy = 0.62
	env.volumetric_fog_length = 96.0
	env.volumetric_fog_detail_spread = 2.2
	env.volumetric_fog_ambient_inject = 0.35
	env.volumetric_fog_sky_affect = 0.25

	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.7
	env.ssao_power = 1.5
	env.ssao_detail = 0.5
	env.ssao_light_affect = 0.15

	env.ssil_enabled = false
	env.ssr_enabled = false
	env.sdfgi_enabled = false

	env.adjustment_enabled = true
	env.adjustment_saturation = float(theme["sat"])
	env.adjustment_contrast = float(theme["contrast"])
	env.adjustment_brightness = 1.0

	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	root.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = theme["sun_rot"]
	sun.light_color = theme["sun_color"]
	sun.light_energy = float(theme["sun_energy"])
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 92.0
	sun.directional_shadow_fade_start = 0.82
	sun.directional_shadow_split_1 = 0.09
	sun.directional_shadow_split_2 = 0.24
	sun.directional_shadow_split_3 = 0.52
	sun.shadow_bias = 0.045
	sun.shadow_normal_bias = 1.6
	sun.shadow_blur = 1.3
	sun.light_angular_distance = 1.2
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY
	root.add_child(sun)

static func _build_ground(root: Node3D, chapter: int, theme: Dictionary) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(170.0, 250.0)
	mesh.subdivide_width = 4
	mesh.subdivide_depth = 4
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/ground.gdshader")
	sm.set_shader_parameter("color_a", theme["g_a"])
	sm.set_shader_parameter("color_b", theme["g_b"])
	sm.set_shader_parameter("color_c", theme["g_c"])
	sm.set_shader_parameter("path_color", theme["g_path"])
	sm.set_shader_parameter("snow_color", theme["g_snow"])
	sm.set_shader_parameter("snow_strength", float(theme["snow"]))
	sm.set_shader_parameter("crack_color", theme["crack_color"])
	sm.set_shader_parameter("crack_glow", float(theme["crack_glow"]))
	sm.set_shader_parameter("noise_scale", 0.105)
	sm.set_shader_parameter("path_width", float(theme["path_width"]))
	sm.set_shader_parameter("path_sway", float(theme["path_sway"]))
	sm.set_shader_parameter("roughness", float(theme["g_rough"]))
	sm.set_shader_parameter("specular_amount", float(theme["g_spec"]))
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	mi.mesh = mesh
	mi.material_override = sm
	mi.position = Vector3(0, 0, -14.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

static func _build_mountains(root: Node3D, chapter: int, theme: Dictionary, rng: RandomNumberGenerator) -> void:
	var holder := Node3D.new()
	holder.name = "HimalayanBackdrop"
	root.add_child(holder)
	var mat: StandardMaterial3D = KIT.vcol_material(1.0)
	# far northern wall of peaks — the Himalayas
	var back_count: int = 11
	for i in back_count:
		var x: float = lerpf(-145.0, 145.0, float(i) / float(back_count - 1)) + rng.randf_range(-9.0, 9.0)
		var z: float = rng.randf_range(-238.0, -188.0)
		var height: float = rng.randf_range(66.0, 122.0)
		var radius: float = rng.randf_range(30.0, 46.0)
		if chapter == 4:
			height *= 1.16
			radius *= 1.08
		KIT.add_peak(holder, Vector3(x, 0, z), radius, height, rng, theme, 1.0, 11, 6, 0.24, -1.0, 1.0, mat)
	# a dominant central massif directly north
	if chapter == 4:
		KIT.add_peak(holder, Vector3(-28.0, 0, -250.0), 54.0, 156.0, rng, theme, 1.05, 12, 6, 0.22, 0.3, 1.0, mat)
		KIT.add_peak(holder, Vector3(46.0, 0, -265.0), 50.0, 142.0, rng, theme, 1.05, 12, 6, 0.22, 0.32, 1.0, mat)
	else:
		KIT.add_peak(holder, Vector3(22.0, 0, -255.0), 48.0, 132.0, rng, theme, 1.0, 12, 6, 0.24, -1.0, 1.0, mat)
	# mid-distance ranges on the east and (mostly) the west
	for side_i in 2:
		var side: float = -1.0 if side_i == 0 else 1.0
		var n: int = 7
		for i in n:
			var z2: float = 55.0 - float(i) * 32.0 + rng.randf_range(-10.0, 10.0)
			if chapter == 1 and side < 0.0:
				# keep the western sea horizon open for the sunset; mountains stay far across the bay
				if z2 > -90.0:
					continue
				KIT.add_peak(holder, Vector3(-135.0 + rng.randf_range(-18.0, 18.0), 0, z2), rng.randf_range(26.0, 38.0), rng.randf_range(40.0, 68.0), rng, theme, 0.9, 10, 5, 0.25, -1.0, 1.0, mat)
				continue
			var x2: float = side * rng.randf_range(62.0, 118.0)
			var h2: float = rng.randf_range(46.0, 92.0)
			var r2: float = rng.randf_range(24.0, 38.0)
			if chapter == 4:
				h2 *= 1.22
			KIT.add_peak(holder, Vector3(x2, 0, z2), r2, h2, rng, theme, 1.0, 10, 5, 0.25, -1.0, 1.0, mat)
	# nearer snow-dusted shoulders
	for side_i in 2:
		var side: float = -1.0 if side_i == 0 else 1.0
		for i in 8:
			if chapter == 1 and side < 0.0 and i < 5:
				continue
			var z3: float = 60.0 - float(i) * 19.0 + rng.randf_range(-5.0, 5.0)
			var x3: float = side * rng.randf_range(34.0, 50.0)
			if chapter == 4 and z3 < -18.0:
				x3 = side * rng.randf_range(44.0, 60.0)
			KIT.add_peak(holder, Vector3(x3, 0, z3), rng.randf_range(13.0, 21.0), rng.randf_range(22.0, 42.0), rng, theme, 0.9, 9, 5, 0.26, -1.0, 0.95, mat)

static func _build_cliffs(root: Node3D, chapter: int, theme: Dictionary, rng: RandomNumberGenerator) -> void:
	var holder := Node3D.new()
	holder.name = "Cliffs"
	root.add_child(holder)
	var mat: StandardMaterial3D = KIT.vcol_material(0.97)
	var z: float = 68.0
	while z > -70.0:
		for side_i in 2:
			var side: float = -1.0 if side_i == 0 else 1.0
			if chapter == 1 and side < 0.0 and z > -13.0:
				# open sea on the west side of Kumarikandam
				continue
			var in_boss_arena: bool = chapter == 4 and z < -19.0
			var base_x: float = 24.8 if in_boss_arena else 15.2
			var cx: float = side * (base_x + rng.randf_range(0.0, 3.8))
			var cz: float = z + rng.randf_range(-2.6, 2.6)
			var height: float = rng.randf_range(7.0, 14.0) * (1.3 if in_boss_arena else 1.0)
			var radius: float = rng.randf_range(2.5, 4.2) * (1.25 if in_boss_arena else 1.0)
			var snow_scale: float = 0.82 if chapter == 4 else (0.45 if chapter == 2 else 0.25)
			var sl_override: float = -1.0 if chapter != 3 else 2.0
			KIT.add_peak(holder, Vector3(cx, 0, cz), radius, height, rng, theme, snow_scale, 8, 5, 0.28, sl_override, 0.95, mat)
			# a second, lower shoulder for a less repetitive skyline
			if rng.randf() > 0.35:
				var cx2: float = side * (base_x + rng.randf_range(-1.2, 1.8))
				KIT.add_peak(holder, Vector3(cx2, 0, cz + rng.randf_range(-3.0, 3.0)), radius * 0.62, height * 0.55, rng, theme, snow_scale, 7, 4, 0.3, sl_override, 0.85, mat)
		z -= rng.randf_range(7.0, 9.5)
	# scattered rocks just outside the clear walking lane
	for i in 26:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var rz: float = lerpf(62.0, -56.0, float(i) / 25.0) + rng.randf_range(-1.8, 1.8)
		if chapter == 1 and side < 0.0 and rz > -13.0:
			continue
		if chapter == 4 and rz < -21.0:
			continue
		var rx: float = side * rng.randf_range(10.6, 13.4)
		KIT.add_rock(holder, Vector3(rx, 0, rz), rng.randf_range(0.6, 1.2), rng.randf_range(0.5, 1.1), rng, theme, 0.7 if chapter == 4 else 0.3, mat)
