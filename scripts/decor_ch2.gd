extends RefCounted
## Chapter II — VINDHYA HEIGHTS: misty green pass, prayer flags, pines, waterfall and a wind-bitten rope bridge.

const FX = preload("res://scripts/fx.gd")
const DATA = preload("res://scripts/world_data.gd")
const KIT = preload("res://scripts/world_kit.gd")

static func decorate(root: Node3D, mode: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2203
	var theme: Dictionary = DATA.THEMES[2]
	var mats: Dictionary = KIT.materials(theme, Color(0.45, 0.85, 1.0))
	mats["stone"] = FX.mat(Color(0.36, 0.4, 0.38), 0.92)
	mats["stone_dark"] = FX.mat(Color(0.17, 0.2, 0.21), 0.95)
	mats["stone_light"] = FX.mat(Color(0.52, 0.55, 0.5), 0.9)
	mats["trim"] = FX.mat(Color(0.42, 0.5, 0.42), 0.45, 0.55)

	# ---------------- pines climbing both flanks
	var pine_count: int = 42
	for i in pine_count:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var x: float = side * rng.randf_range(10.2, 14.2)
		var z: float = lerpf(64.0, -60.0, (float(i) + rng.randf_range(0.0, 0.8)) / float(pine_count))
		if absf(z - 0.5) < 4.5 and side > 0.0:
			z -= 6.0
		KIT.pine(root, Vector3(x, 0, z), rng, rng.randf_range(0.8, 1.3), 0.0)
	# a few secluded pines closer to the edge of the road
	for p in [Vector3(-9.9, 0, 51.5), Vector3(9.9, 0, 36.5), Vector3(10.1, 0, 14.5), Vector3(-10.0, 0, -25.0), Vector3(10.0, 0, -43.0), Vector3(-9.9, 0, -48.5)]:
		KIT.pine(root, p, rng, rng.randf_range(0.62, 0.85), 0.0)

	# ---------------- wind-carved rock spires
	for p in [Vector3(-12.6, 0, 53.0), Vector3(12.7, 0, 41.0), Vector3(12.5, 0, 19.0), Vector3(-12.8, 0, 8.0),
			Vector3(-12.6, 0, -9.0), Vector3(12.8, 0, -31.0), Vector3(-12.7, 0, -39.0), Vector3(12.5, 0, -52.0)]:
		KIT.add_peak(root, p, rng.randf_range(2.2, 3.2), rng.randf_range(10.0, 16.0), rng, theme, 0.55, 8, 5, 0.26, 0.66, 1.0, KIT.vcol_material())
	for i in 16:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var z: float = lerpf(60.0, -55.0, float(i) / 15.0) + rng.randf_range(-2.0, 2.0)
		KIT.boulder(root, Vector3(side * rng.randf_range(9.7, 12.2), 0, z), rng, theme, rng.randf_range(0.7, 1.2), 0.3)

	# ---------------- waterfall cascading from the eastern cliff
	KIT.waterfall(root, Vector3(14.0, 6.6, -2.0), 3.0, 14.5, -PI / 2.0, Color(0.68, 0.86, 1.0, 1.0), 2.7)
	KIT.waterfall(root, Vector3(-13.9, 5.6, -36.0), 2.3, 11.5, PI / 2.0, Color(0.68, 0.86, 1.0, 1.0), 2.2)
	FX.make_particles(root, Vector3(12.8, 0.4, -2.0), Color(0.8, 0.9, 1.0), {
		"one_shot": false, "amount": 28, "lifetime": 1.8, "shape": "sphere", "radius": 0.8,
		"direction": Vector3(-0.4, 0.7, 0.0), "spread": 60.0, "gravity": Vector3(0.1, -0.2, 0.0),
		"speed_min": 0.8, "speed_max": 2.6, "scale_min": 0.25, "scale_max": 0.55, "additive": false,
		"damping_min": 0.4, "damping_max": 1.0, "local_coords": false, "auto_free": false,
		"color_end": Color(0.8, 0.9, 1.0, 0.0)
	})

	# ---------------- prayer flags across the pass
	KIT.flags_line(root, 47.6, 9.3, 7.4, mats, 1.1)
	KIT.flags_line(root, 18.6, 9.3, 7.2, mats, 1.0)
	KIT.flags_line(root, -32.0, 9.3, 7.4, mats, 1.1)
	KIT.flags_line(root, -53.2, 9.3, 7.6, mats, 1.0)

	# ---------------- the wind-bitten bridge (z = 3 .. -17)
	var wood: Material = mats["wood"]
	var rope: Material = mats["rope"]
	var plank_zs: Array = []
	var z_plank: float = 3.2
	while z_plank > -17.8:
		plank_zs.append(z_plank)
		z_plank -= 0.88
	for i in plank_zs.size():
		var pz: float = plank_zs[i]
		var wobble: float = 0.18 * sin(float(i) * 1.3)
		FX.box(root, Vector3(16.6, 0.09, 0.74), Vector3(wobble, 0.045, pz), wood, Vector3(0, rng.randf_range(-0.02, 0.02), rng.randf_range(-0.015, 0.015)))
		if i % 2 == 0:
			FX.box(root, Vector3(0.16, 0.11, 0.8), Vector3(8.25, 0.1, pz), mats["wood_dark"])
			FX.box(root, Vector3(0.16, 0.11, 0.8), Vector3(-8.25, 0.1, pz), mats["wood_dark"])
	for side in [-1.0, 1.0]:
		var prev_top := Vector3.ZERO
		var post_z: float = 3.2
		var idx: int = 0
		while post_z > -18.0:
			var px: float = side * 9.05
			FX.cylinder(root, 0.13, 0.17, 1.5, Vector3(px, 0.75, post_z), mats["wood_dark"], Vector3.ZERO, 7)
			FX.sphere(root, 0.17, Vector3(px, 1.54, post_z), mats["gold"], Vector3(1, 0.7, 1))
			var top := Vector3(side * 8.9, 1.22 - (0.14 if idx % 2 == 0 else 0.0), post_z)
			if idx > 0:
				KIT.cylinder_between(root, prev_top, top, 0.05, rope, 6)
				KIT.cylinder_between(root, Vector3(prev_top.x, 0.65, prev_top.z), Vector3(top.x, 0.65, top.z), 0.04, rope, 6)
				# tattered cloth strips tied to the rail
				if idx % 3 == 1:
					var fm: StandardMaterial3D = FX.mat([Color(0.72, 0.2, 0.14), Color(0.9, 0.82, 0.65), Color(0.18, 0.42, 0.7)][idx % 3], 0.9)
					fm.cull_mode = BaseMaterial3D.CULL_DISABLED
					FX.box(root, Vector3(0.34, 0.62, 0.03), Vector3(top.x - side * 0.25, 1.02, post_z + 1.2), fm, Vector3(0.1, 0.3, side * 0.25))
			prev_top = top
			post_z -= 4.2
			idx += 1

	# ---------------- shrines and ruined sky-stones
	KIT.arch(root, 10.6, mats, 8.9, 6.6, true, mats["glow"], 0.9)
	KIT.arch(root, -20.0, mats, 9.1, 7.3, true, mats["glow"], 1.0)
	KIT.portal_arch(root, -57.2, mats, Color(0.45, 0.86, 1.0), mats["glow"])
	for p in [Vector3(-9.8, 0, 20.0), Vector3(9.8, 0, -1.0), Vector3(-9.8, 0, -8.0), Vector3(9.8, 0, -34.0), Vector3(-9.8, 0, -45.0), Vector3(9.8, 0, -46.0), Vector3(-10.2, 0, 35.0)]:
		var h: float = rng.randf_range(3.6, 6.8)
		KIT.pillar(root, p, h, mats, rng.randf() > 0.55, 0.95)

	# ---------------- cyan spirit braziers
	var brazier_spots: Array = [
		Vector3(-9.25, 0, 46.6), Vector3(9.25, 0, 46.6), Vector3(-9.25, 0, 21.0), Vector3(9.25, 0, 21.0),
		Vector3(-9.4, 0, 11.8), Vector3(9.4, 0, 11.8), Vector3(-9.3, 0, -11.0), Vector3(9.3, 0, -11.0),
		Vector3(-9.25, 0, -30.8), Vector3(9.25, 0, -30.8), Vector3(-9.25, 0, -50.8), Vector3(9.25, 0, -50.8)
	]
	for i in brazier_spots.size():
		KIT.brazier(root, brazier_spots[i], Color(0.45, 0.84, 1.0), mats, 1.3, i % 2 == 0, 0.85)

	# ---------------- blowing leaves and drifting mist
	FX.ambient(root, Vector3(0, 4.2, -2.0), Color(0.86, 0.74, 0.42), Vector3(15.0, 5.0, 58.0), 64, 6.5, {
		"direction": Vector3(1.0, 0.12, -0.38), "spread": 34.0, "gravity": Vector3(0.35, -0.3, -0.2),
		"speed_min": 1.4, "speed_max": 4.2, "scale_min": 0.045, "scale_max": 0.12, "additive": false,
		"damping_min": 0.0, "damping_max": 0.2, "angular_min": -220.0, "angular_max": 220.0,
		"color_end": Color(0.86, 0.74, 0.42, 0.0)
	})
	FX.ambient(root, Vector3(0, 4.0, -2.0), Color(0.82, 0.93, 1.0), Vector3(14.0, 4.0, 58.0), 46, 10.0, {
		"direction": Vector3(0.85, 0.05, -0.3), "spread": 28.0, "gravity": Vector3(0.15, 0.03, -0.08),
		"speed_min": 0.4, "speed_max": 1.2, "scale_min": 0.02, "scale_max": 0.055,
		"damping_min": 0.0, "damping_max": 0.05, "angular_min": -40.0, "angular_max": 40.0
	})
