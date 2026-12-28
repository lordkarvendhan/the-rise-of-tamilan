extends RefCounted
## Chapter IV — HIMAVAT: snowbound citadel, ice crystals, aurora, stars and Yail's rune arena.

const FX = preload("res://scripts/fx.gd")
const DATA = preload("res://scripts/world_data.gd")
const KIT = preload("res://scripts/world_kit.gd")

static func decorate(root: Node3D, mode: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4409
	var theme: Dictionary = DATA.THEMES[4]
	var accent: Color = Color(0.62, 0.5, 1.0)
	var mats: Dictionary = KIT.materials(theme, accent)
	mats["stone"] = FX.mat(Color(0.13, 0.16, 0.25), 0.78, 0.15)
	mats["stone_dark"] = FX.mat(Color(0.055, 0.07, 0.12), 0.82, 0.2)
	mats["stone_light"] = FX.mat(Color(0.26, 0.31, 0.43), 0.72, 0.15)
	mats["trim"] = FX.mat(Color(0.58, 0.62, 0.74), 0.3, 0.86, Color(0.35, 0.5, 1.0), 0.25)
	mats["gold"] = FX.mat(Color(0.74, 0.66, 0.42), 0.32, 0.88)

	# ---------------- pre-arena road: snowbound pillars and ice
	var road_braziers: Array = [
		Vector3(-9.25, 0, 46.6), Vector3(9.25, 0, 46.6), Vector3(-9.25, 0, 21.0), Vector3(9.25, 0, 21.0),
		Vector3(-9.35, 0, 11.8), Vector3(9.35, 0, 11.8), Vector3(-9.25, 0, -10.5), Vector3(9.25, 0, -10.5)
	]
	for i in road_braziers.size():
		KIT.brazier(root, road_braziers[i], Color(0.5, 0.58, 1.0), mats, 1.3, i % 2 == 0, 0.9)
	KIT.arch(root, 10.4, mats, 9.0, 7.0, true, mats["glow"], 0.92)
	KIT.arch(root, -20.0, mats, 9.1, 7.5, true, mats["glow"], 1.04)
	for p in [Vector3(-9.8, 0, 18.0), Vector3(9.8, 0, 18.0), Vector3(-9.8, 0, 4.0), Vector3(9.8, 0, 4.0),
			Vector3(-9.8, 0, -8.0), Vector3(9.8, 0, -8.0), Vector3(-9.8, 0, -12.0), Vector3(9.8, 0, -12.0)]:
		KIT.pillar(root, p, rng.randf_range(5.6, 7.0), mats, rng.randf() > 0.72, 0.95)
	# ice crystal clusters and snowy boulders along the approach
	var road_ice: Array = [
		Vector3(-10.8, 0, 56.0), Vector3(10.9, 0, 51.5), Vector3(-11.0, 0, 39.0), Vector3(11.0, 0, 31.0),
		Vector3(-11.2, 0, 24.5), Vector3(11.2, 0, 14.5), Vector3(-11.0, 0, 1.0), Vector3(11.0, 0, -3.0),
		Vector3(-11.2, 0, -16.0), Vector3(11.2, 0, -22.5), Vector3(-11.0, 0, -24.0)
	]
	for i in road_ice.size():
		KIT.ice_cluster(root, road_ice[i], rng, mats, rng.randf_range(0.75, 1.25), rng.randi_range(4, 6))
	for i in 14:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var z: float = lerpf(60.0, -18.0, float(i) / 13.0) + rng.randf_range(-1.4, 1.4)
		KIT.boulder(root, Vector3(side * rng.randf_range(10.2, 13.6), 0, z), rng, theme, rng.randf_range(0.7, 1.2), 0.95)

	# frozen waterfalls
	KIT.waterfall(root, Vector3(-13.9, 6.6, 13.5), 2.8, 14.5, PI / 2.0, Color(0.55, 0.78, 1.0, 1.0), 0.34)
	KIT.waterfall(root, Vector3(13.9, 6.2, 34.0), 2.4, 13.0, -PI / 2.0, Color(0.55, 0.78, 1.0, 1.0), 0.42)
	# frozen cascade behind the citadel
	KIT.waterfall(root, Vector3(14.8, 13.0, -61.0), 5.0, 28.0, -PI / 2.0, Color(0.45, 0.65, 1.0, 1.0), 0.25)

	# ---------------- Yail's citadel
	_build_citadel(root, mats, accent, rng)

	# ---------------- boss arena boundaries, rune circle, ice
	_rune_circle(root, DATA.BOSS_CENTER, accent, mats)
	var arena_pillar_z: Array = [-26.8, -37.5, -48.5, -60.0]
	for i in arena_pillar_z.size():
		for side in [-1.0, 1.0]:
			var pp := Vector3(side * 19.6, 0, arena_pillar_z[i])
			KIT.pillar(root, pp, 10.6, mats, false, 1.35)
			# violet rune band on each arena pillar
			FX.torus(root, 0.62, 0.76, pp + Vector3(0, 4.6, 0), mats["glow"], Vector3.ZERO, Vector3(1.3, 0.6, 1.3))
			FX.torus(root, 0.62, 0.76, pp + Vector3(0, 7.6, 0), mats["glow_soft"], Vector3.ZERO, Vector3(1.3, 0.5, 1.3))
	var arena_brazier_z: Array = [-32.0, -43.5, -55.0]
	for i in arena_brazier_z.size():
		for side in [-1.0, 1.0]:
			KIT.brazier(root, Vector3(side * 18.0, 0, arena_brazier_z[i]), Color(0.52, 0.52, 1.0), mats, 1.95, i == 1 and side > 0.0 or i == 0 and side < 0.0, 1.35)
	var arena_ice: Array = [
		Vector3(-21.5, 0, -25.5), Vector3(21.8, 0, -27.5), Vector3(-22.0, 0, -37.0), Vector3(22.2, 0, -40.0),
		Vector3(-21.8, 0, -50.0), Vector3(22.0, 0, -52.0), Vector3(-21.5, 0, -62.0), Vector3(21.6, 0, -63.0),
		Vector3(-18.3, 0, -29.5), Vector3(18.4, 0, -57.0)
	]
	for i in arena_ice.size():
		KIT.ice_cluster(root, arena_ice[i], rng, mats, rng.randf_range(1.0, 1.7), rng.randi_range(4, 7))
	# guardian statues flank the inner arena
	_guardian(root, Vector3(-22.2, 0, -58.8), mats, mats["glow"], 1.0)
	_guardian(root, Vector3(22.2, 0, -58.8), mats, mats["glow"], -1.0)

	# ---------------- winter sky: aurora, stars, falling snow
	KIT.aurora(root, 3)
	FX.ambient(root, Vector3(0, 68.0, -90.0), Color(0.8, 0.88, 1.0), Vector3(150.0, 14.0, 95.0), 150, 14.0, {
		"direction": Vector3.UP, "spread": 180.0, "gravity": Vector3.ZERO, "speed_min": 0.0, "speed_max": 0.08,
		"scale_min": 0.28, "scale_max": 0.62, "damping_min": 0.0, "damping_max": 0.0, "angular_min": 0.0, "angular_max": 0.0
	})
	FX.ambient(root, Vector3(0, 4.6, -2.0), Color(0.9, 0.94, 1.0), Vector3(16.5, 5.5, 58.0), 150, 8.5, {
		"direction": Vector3(0.32, -1.0, 0.12), "spread": 20.0, "gravity": Vector3(0.22, -0.55, 0.08),
		"speed_min": 0.8, "speed_max": 2.2, "scale_min": 0.035, "scale_max": 0.085, "additive": false,
		"damping_min": 0.0, "damping_max": 0.1, "angular_min": -90.0, "angular_max": 90.0,
		"color_end": Color(0.9, 0.94, 1.0, 0.0)
	})
	# low glittering ice motes
	FX.ambient(root, Vector3(0, 2.6, -2.0), Color(0.62, 0.8, 1.0), Vector3(15.0, 2.4, 58.0), 42, 7.0, {
		"direction": Vector3(0.5, 0.1, -0.35), "spread": 40.0, "gravity": Vector3(0.15, 0.08, -0.05),
		"speed_min": 0.4, "speed_max": 1.3, "scale_min": 0.03, "scale_max": 0.07,
		"damping_min": 0.0, "damping_max": 0.08, "angular_min": -60.0, "angular_max": 60.0
	})

static func _rune_circle(root: Node3D, center: Vector3, accent: Color, mats: Dictionary) -> void:
	var circle := Node3D.new()
	circle.name = "YailRuneCircle"
	root.add_child(circle)
	circle.position = center + Vector3(0, 0.07, 0)
	var glow_primary: StandardMaterial3D = FX.additive_mat(Color(accent.r, accent.g, accent.b, 0.9))
	var glow_soft: StandardMaterial3D = FX.additive_mat(Color(0.35, 0.72, 1.0, 0.55))
	var glow_dim: StandardMaterial3D = FX.additive_mat(Color(accent.r, accent.g, accent.b, 0.35))
	# concentric rings
	FX.torus(circle, 0.972, 1.0, Vector3.ZERO, glow_primary, Vector3.ZERO, Vector3(9.8, 0.02, 9.8))
	FX.torus(circle, 0.955, 1.0, Vector3.ZERO, glow_soft, Vector3.ZERO, Vector3(7.4, 0.02, 7.4))
	FX.torus(circle, 0.93, 1.0, Vector3.ZERO, glow_primary, Vector3.ZERO, Vector3(3.6, 0.02, 3.6))
	# twelve outer rune stones
	for i in 12:
		var a: float = TAU * float(i) / 12.0
		var dir := Vector3(sin(a), 0, cos(a))
		FX.box(circle, Vector3(0.3, 0.02, 1.5), dir * 8.65, glow_primary, Vector3(0, a, 0))
		FX.box(circle, Vector3(0.9, 0.02, 0.16), dir * 8.15 + Vector3(cos(a), 0, -sin(a)) * 0.0, glow_soft, Vector3(0, a, 0))
	# eight inner star-rays
	for i in 8:
		var a2: float = TAU * float(i) / 8.0 + 0.2
		var dir2 := Vector3(sin(a2), 0, cos(a2))
		FX.box(circle, Vector3(0.16, 0.02, 3.0), dir2 * 5.2, glow_soft, Vector3(0, a2, 0))
		FX.box(circle, Vector3(0.6, 0.02, 0.14), dir2 * 6.2 + Vector3(cos(a2), 0, -sin(a2)) * 0.35, glow_dim, Vector3(0, a2, 0.5))
	# central seal
	FX.cylinder(circle, 2.4, 2.4, 0.02, Vector3(0, 0.0, 0), FX.additive_mat(Color(accent.r, accent.g, accent.b, 0.12)), Vector3.ZERO, 24)
	FX.torus(circle, 0.78, 1.0, Vector3.ZERO, glow_soft, Vector3.ZERO, Vector3(1.9, 0.05, 1.9))
	FX.box(circle, Vector3(0.45, 0.03, 2.6), Vector3.ZERO, glow_primary, Vector3(0, 0.0, 0))
	FX.box(circle, Vector3(2.6, 0.03, 0.45), Vector3.ZERO, glow_primary, Vector3(0, 0.0, 0))
	# slow breathing emissive glow
	var li := FX.FlickerLight.new(Vector3(0, 2.2, 0), accent, 1.3, 19.0)
	circle.add_child(li)

static func _build_citadel(root: Node3D, mats: Dictionary, accent: Color, rng: RandomNumberGenerator) -> void:
	var c := Node3D.new()
	c.name = "Citadel"
	root.add_child(c)
	var wall: Material = mats["stone"]
	var dark: Material = mats["stone_dark"]
	var light: Material = mats["stone_light"]
	var trim: Material = mats["trim"]
	var glow: Material = mats["glow"]
	var glow_soft: Material = mats["glow_soft"]
	var banner: Material = FX.mat(Color(0.22, 0.1, 0.3), 0.85)
	var banner2: Material = FX.mat(Color(0.44, 0.15, 0.22), 0.85)

	# curtain wall
	FX.box(c, Vector3(72.0, 28.0, 5.0), Vector3(0, 14.0, -73.0), dark)
	FX.box(c, Vector3(70.0, 1.0, 5.4), Vector3(0, 27.4, -73.0), trim)
	# battlements
	for i in 15:
		var bx: float = -35.0 + float(i) * 5.0
		FX.box(c, Vector3(2.8, 2.2, 5.4), Vector3(bx, 28.7, -73.0), wall)
	# central gatehouse tower
	FX.box(c, Vector3(16.0, 38.0, 9.0), Vector3(0, 19.0, -73.5), wall)
	FX.box(c, Vector3(17.2, 1.2, 9.8), Vector3(0, 30.0, -73.5), trim)
	FX.box(c, Vector3(15.0, 1.0, 9.0), Vector3(0, 37.8, -73.5), dark)
	FX.cone(c, 9.2, 12.5, Vector3(0, 44.0, -73.5), dark, Vector3(0, PI / 8.0, 0), 6)
	FX.cone(c, 5.2, 7.5, Vector3(0, 48.2, -73.5), dark, Vector3(0, PI / 8.0, 0), 6)
	FX.cylinder(c, 0.04, 0.22, 6.2, Vector3(0, 54.0, -73.5), mats["gold"], Vector3.ZERO, 6)
	FX.sphere(c, 0.42, Vector3(0, 55.0, -73.5), glow, Vector3(1, 1.6, 1))
	# flanking towers
	for side in [-1.0, 1.0]:
		FX.box(c, Vector3(11.0, 40.0, 10.5), Vector3(side * 21.0, 20.0, -73.5), wall)
		FX.box(c, Vector3(12.2, 1.1, 11.4), Vector3(side * 21.0, 32.0, -73.5), trim)
		FX.box(c, Vector3(10.2, 0.9, 9.8), Vector3(side * 21.0, 40.0, -73.5), dark)
		FX.cone(c, 6.6, 10.5, Vector3(side * 21.0, 45.5, -73.5), dark, Vector3(0, PI / 8.0, 0), 6)
		FX.cone(c, 3.8, 6.0, Vector3(side * 21.0, 49.3, -73.5), dark, Vector3(0, PI / 8.0, 0), 6)
		FX.sphere(c, 0.35, Vector3(side * 21.0, 53.0, -73.5), glow, Vector3(1, 1.5, 1))
		# outer watch towers
		FX.box(c, Vector3(10.0, 32.0, 9.0), Vector3(side * 37.0, 16.0, -73.5), wall)
		FX.box(c, Vector3(11.0, 1.0, 10.0), Vector3(side * 37.0, 27.0, -73.5), trim)
		FX.cone(c, 6.4, 11.0, Vector3(side * 37.0, 35.5, -73.5), dark, Vector3(0, PI / 8.0, 0), 6)

	# gate portal and glowing arch
	FX.box(c, Vector3(10.4, 15.2, 0.8), Vector3(0, 7.6, -69.7), FX.mat(Color(0.012, 0.014, 0.03), 1.0))
	FX.box(c, Vector3(1.1, 15.2, 1.1), Vector3(-5.6, 7.6, -69.3), light)
	FX.box(c, Vector3(1.1, 15.2, 1.1), Vector3(5.6, 7.6, -69.3), light)
	FX.box(c, Vector3(12.2, 1.1, 1.2), Vector3(0, 15.2, -69.3), light)
	FX.torus(c, 4.55, 5.2, Vector3(0, 8.5, -69.1), glow, Vector3(PI / 2.0, 0, 0), Vector3(1.0, 1.0, 1.28))
	FX.box(c, Vector3(0.26, 13.4, 0.35), Vector3(0, 7.4, -69.2), glow)
	FX.box(c, Vector3(0.7, 0.3, 0.4), Vector3(0, 8.2, -69.1), glow)
	for i in 4:
		for side in [-1.0, 1.0]:
			FX.box(c, Vector3(1.1, 0.2, 0.25), Vector3(side * 3.4, 4.0 + i * 2.3, -69.25), glow_soft)
	# banners hanging from the gatehouse
	for side in [-1.0, 1.0]:
		FX.box(c, Vector3(2.2, 11.0, 0.14), Vector3(side * 10.8, 20.0, -68.9), banner)
		FX.box(c, Vector3(2.4, 0.35, 0.2), Vector3(side * 10.8, 25.6, -68.85), trim)
		FX.box(c, Vector3(2.4, 0.3, 0.2), Vector3(side * 10.8, 14.6, -68.85), trim)
		FX.sphere(c, 0.9, Vector3(side * 10.8, 20.5, -68.75), glow, Vector3(1.0, 1.3, 0.12), "Sigil")
		FX.torus(c, 0.9, 1.15, Vector3(side * 10.8, 20.5, -68.72), mats["gold"], Vector3(PI / 2.0, 0, 0))
		FX.box(c, Vector3(2.6, 9.0, 0.14), Vector3(side * 29.0, 17.0, -70.35), banner2)
		FX.box(c, Vector3(2.8, 0.3, 0.2), Vector3(side * 29.0, 21.55, -70.3), trim)

	# broad steps leading up to the gate (outside the arena boundary)
	FX.box(c, Vector3(25.0, 0.3, 2.4), Vector3(0, 0.15, -66.2), light)
	FX.box(c, Vector3(20.0, 0.55, 2.2), Vector3(0, 0.28, -67.7), wall)
	FX.box(c, Vector3(15.0, 0.8, 2.0), Vector3(0, 0.4, -69.0), light)

	# cold braziers flanking the gate
	for side in [-1.0, 1.0]:
		KIT.brazier(c, Vector3(side * 7.2, 0, -65.8), Color(0.55, 0.5, 1.0), mats, 2.6, true, 1.7, true)
	var gate_light1: OmniLight3D = FX.FlickerLight.new(Vector3(-5.0, 9.0, -65.0), accent, 2.2, 22.0)
	c.add_child(gate_light1)
	var gate_light2: OmniLight3D = FX.FlickerLight.new(Vector3(5.0, 9.0, -65.0), Color(0.4, 0.6, 1.0), 1.8, 22.0)
	c.add_child(gate_light2)

static func _guardian(root: Node3D, pos: Vector3, mats: Dictionary, glow_mat: Material, facing: float) -> void:
	var g := Node3D.new()
	g.name = "Guardian"
	root.add_child(g)
	g.position = pos
	g.rotation.y = -0.38 * facing
	var dark: Material = mats["stone_dark"]
	var stone: Material = mats["stone_light"]
	FX.box(g, Vector3(4.4, 3.6, 4.4), Vector3(0, 1.8, 0), dark)
	FX.box(g, Vector3(3.8, 0.5, 3.8), Vector3(0, 3.85, 0), mats["trim"])
	# robed colossus
	FX.cylinder(g, 1.2, 1.85, 7.2, Vector3(0, 7.6, 0), stone, Vector3.ZERO, 8)
	FX.sphere(g, 1.75, Vector3(0, 11.2, 0), stone, Vector3(1.2, 0.95, 0.9))
	FX.sphere(g, 0.95, Vector3(0, 13.2, 0.1), dark, Vector3(1.0, 1.12, 0.95))
	# horns
	FX.cone(g, 0.42, 3.4, Vector3(-0.85, 14.9, 0.0), dark, Vector3(0.35, 0, -0.55), 6)
	FX.cone(g, 0.42, 3.4, Vector3(0.85, 14.9, 0.0), dark, Vector3(0.35, 0, 0.55), 6)
	FX.cone(g, 0.3, 2.4, Vector3(0.0, 15.2, 0.1), dark, Vector3.ZERO, 6)
	# burning eyes and chest sigil
	FX.sphere(g, 0.13, Vector3(-0.33, 13.35, 0.86), glow_mat, Vector3(1.4, 0.7, 0.5))
	FX.sphere(g, 0.13, Vector3(0.33, 13.35, 0.86), glow_mat, Vector3(1.4, 0.7, 0.5))
	FX.torus(g, 0.45, 0.62, Vector3(0, 11.4, 1.45), glow_mat, Vector3(PI / 2.0, 0, 0))
	# great stone sword planted before it
	FX.box(g, Vector3(0.7, 7.0, 0.26), Vector3(2.3, 5.6, 1.6), stone, Vector3(0.08, 0, -0.06))
	FX.box(g, Vector3(2.2, 0.4, 0.5), Vector3(2.2, 9.2, 1.6), dark, Vector3(0.08, 0, -0.06))
	FX.cone(g, 0.34, 1.3, Vector3(2.45, 11.1, 1.6), stone, Vector3(0.08, 0, -0.06), 4)
	FX.torus(g, 0.6, 0.8, Vector3(0, 7.8, 1.75), glow_mat, Vector3(PI / 2.0, 0, 0), Vector3(1.0, 1.4, 1.0))
