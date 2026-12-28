extends RefCounted
## Chapter III — AGNI GORGE: basalt canyon, rivers of lava, burning braziers and charred dead trees.

const FX = preload("res://scripts/fx.gd")
const DATA = preload("res://scripts/world_data.gd")
const KIT = preload("res://scripts/world_kit.gd")

static func decorate(root: Node3D, mode: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3307
	var theme: Dictionary = DATA.THEMES[3]
	var mats: Dictionary = KIT.materials(theme, Color(1.0, 0.42, 0.14))
	mats["stone"] = FX.mat(Color(0.11, 0.10, 0.115), 0.86, 0.1)
	mats["stone_dark"] = FX.mat(Color(0.055, 0.05, 0.06), 0.9, 0.15)
	mats["stone_light"] = FX.mat(Color(0.23, 0.16, 0.15), 0.85, 0.1)
	mats["trim"] = FX.mat(Color(0.52, 0.25, 0.10), 0.4, 0.8, Color(1.0, 0.3, 0.05), 0.45)
	mats["gold"] = FX.mat(Color(0.72, 0.38, 0.14), 0.36, 0.82, Color(1.0, 0.35, 0.08), 0.4)

	# ---------------- two rivers of molten rock
	var lava_mat := ShaderMaterial.new()
	lava_mat.shader = load("res://shaders/lava.gdshader")
	lava_mat.set_shader_parameter("crust_color", Color(0.055, 0.02, 0.015))
	lava_mat.set_shader_parameter("lava_color", Color(1.0, 0.23, 0.025))
	lava_mat.set_shader_parameter("hot_color", Color(1.0, 0.82, 0.34))
	lava_mat.set_shader_parameter("glow", 2.7)
	lava_mat.set_shader_parameter("flow_speed", 0.15)
	for side in [-1.0, 1.0]:
		var pm := PlaneMesh.new()
		pm.size = Vector2(30.0, 190.0)
		pm.subdivide_width = 2
		pm.subdivide_depth = 6
		var lava := MeshInstance3D.new()
		lava.name = "LavaRiver"
		lava.mesh = pm
		lava.material_override = lava_mat
		lava.position = Vector3(side * 26.0, 0.08, -6.0)
		lava.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(lava)
		# bank ledges
		FX.box(root, Vector3(1.3, 0.34, 170.0), Vector3(side * 10.9, 0.06, -4.0), mats["stone_dark"])
		FX.box(root, Vector3(0.55, 0.2, 170.0), Vector3(side * 11.58, -0.02, -4.0), FX.mat(Color(0.16, 0.08, 0.06), 0.85))

	# ---------------- basalt colonnades flanking the road
	var basalt_mat: Material = FX.mat(Color(0.075, 0.07, 0.085), 0.82, 0.18)
	var basalt_edge: Material = FX.mat(Color(0.13, 0.11, 0.125), 0.78, 0.2)
	var count_cols: int = 34
	for i in count_cols:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var z: float = lerpf(62.0, -60.0, (float(i) + rng.randf_range(0.0, 0.7)) / float(count_cols))
		var cluster_size: int = rng.randi_range(1, 3)
		for c in cluster_size:
			var cx: float = side * (rng.randf_range(11.9, 15.2) + c * rng.randf_range(0.7, 1.2))
			var height: float = rng.randf_range(2.6, 7.8) * (0.7 if c > 0 else 1.0)
			var rad: float = rng.randf_range(0.55, 1.05)
			FX.cylinder(root, rad * 0.92, rad, height, Vector3(cx, height * 0.5, z + rng.randf_range(-1.1, 1.1)), basalt_mat if c == 0 else basalt_edge, Vector3(rng.randf_range(-0.05, 0.05), rng.randf_range(0, TAU), rng.randf_range(-0.06, 0.06)), 6)
	# a few soaring basalt fangs
	for p in [Vector3(-13.6, 0, 49.0), Vector3(13.8, 0, 33.0), Vector3(13.5, 0, 7.0), Vector3(-13.8, 0, -8.0), Vector3(-13.4, 0, -35.0), Vector3(13.6, 0, -47.0)]:
		KIT.add_peak(root, p, rng.randf_range(1.8, 2.6), rng.randf_range(10.0, 16.0), rng, theme, 0.0, 7, 5, 0.28, 2.0, 0.95, KIT.vcol_material(0.86))

	# edge boulders that separate the walking path from the lava
	for i in 22:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var z: float = lerpf(60.0, -57.0, float(i) / 21.0) + rng.randf_range(-1.2, 1.2)
		KIT.add_rock(root, Vector3(side * rng.randf_range(9.4, 10.4), 0, z), rng.randf_range(0.5, 0.95), rng.randf_range(0.4, 0.9), rng, theme, 0.0, FX.mat(Color(0.085, 0.075, 0.085), 0.9, 0.1))

	# ---------------- dead trees clawing out of the rock
	var char_mat: Material = FX.mat(Color(0.055, 0.045, 0.048), 0.95)
	for p in [Vector3(-11.8, 0, 55.0), Vector3(11.9, 0, 44.0), Vector3(-11.7, 0, 27.0), Vector3(11.7, 0, 13.0),
			Vector3(-11.6, 0, -3.0), Vector3(-11.8, 0, -28.0), Vector3(11.9, 0, -27.0), Vector3(11.7, 0, -40.0),
			Vector3(-11.8, 0, -48.0), Vector3(11.6, 0, 57.0)]:
		KIT.dead_tree(root, p, rng, rng.randf_range(0.8, 1.25), char_mat)

	# ---------------- ruined obsidian gates
	KIT.arch(root, 7.2, mats, 9.1, 7.2, false, null, 0.95, true)
	KIT.arch(root, -20.0, mats, 9.1, 7.5, true, mats["glow"], 1.02)
	KIT.portal_arch(root, -57.2, mats, Color(1.0, 0.42, 0.14), mats["glow"])
	for p in [Vector3(-9.8, 0, 18.0), Vector3(9.8, 0, 18.0), Vector3(-9.8, 0, -5.0), Vector3(9.8, 0, -5.0),
			Vector3(-9.8, 0, -37.0), Vector3(9.8, 0, -37.0), Vector3(-9.8, 0, -49.0), Vector3(9.8, 0, -49.0)]:
		KIT.pillar(root, p, rng.randf_range(5.0, 7.0), mats, rng.randf() > 0.6, 0.95)

	# ---------------- fire braziers and molten vents
	var brazier_spots: Array = [
		Vector3(-9.25, 0, 46.6), Vector3(9.25, 0, 46.6), Vector3(-9.25, 0, 21.0), Vector3(9.25, 0, 21.0),
		Vector3(-9.3, 0, 11.5), Vector3(9.3, 0, 11.5), Vector3(-9.25, 0, -10.5), Vector3(9.25, 0, -10.5),
		Vector3(-9.25, 0, -31.0), Vector3(9.25, 0, -31.0), Vector3(-9.25, 0, -50.5), Vector3(9.25, 0, -50.5)
	]
	for i in brazier_spots.size():
		KIT.brazier(root, brazier_spots[i], Color(1.0, 0.42, 0.14), mats, 1.45, i % 2 == 0, 1.0)
	# roaring vents set beyond the edge rocks
	for vp in [Vector3(-11.0, 0.3, 8.0), Vector3(11.2, 0.3, -15.0), Vector3(-11.1, 0.3, -43.0), Vector3(11.0, 0.3, 37.0)]:
		FX.make_fire(root, vp, 2.2, Color(1.0, 0.36, 0.1), false)
	# lava's warm under-light
	for lp in [Vector3(-10.6, 1.2, 16.0), Vector3(10.6, 1.2, -24.0)]:
		var li: OmniLight3D = FX.FlickerLight.new(lp, Color(1.0, 0.35, 0.1), 1.2, 13.0)
		root.add_child(li)

	# ---------------- rising embers and heat ash
	FX.ambient(root, Vector3(0, 3.6, -2.0), Color(1.0, 0.44, 0.13), Vector3(14.0, 4.5, 58.0), 110, 4.6, {
		"direction": Vector3(0.35, 1.0, -0.2), "spread": 42.0, "gravity": Vector3(0.25, 0.55, -0.12),
		"speed_min": 0.7, "speed_max": 2.6, "scale_min": 0.03, "scale_max": 0.095,
		"damping_min": 0.0, "damping_max": 0.25, "angular_min": -160.0, "angular_max": 160.0
	})
	FX.ambient(root, Vector3(0, 4.4, -2.0), Color(0.32, 0.24, 0.22), Vector3(14.0, 5.0, 58.0), 36, 8.0, {
		"direction": Vector3(0.5, 0.25, -0.55), "spread": 32.0, "gravity": Vector3(0.3, 0.06, -0.22),
		"speed_min": 0.6, "speed_max": 1.6, "scale_min": 0.06, "scale_max": 0.16, "additive": false,
		"damping_min": 0.0, "damping_max": 0.1, "angular_min": -80.0, "angular_max": 80.0,
		"color_end": Color(0.32, 0.24, 0.22, 0.0)
	})
