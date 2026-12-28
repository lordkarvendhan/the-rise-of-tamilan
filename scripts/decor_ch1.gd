extends RefCounted
## Chapter I — KUMARIKANDAM: burning shore village, palms, ruined temple road and the western sea.

const FX = preload("res://scripts/fx.gd")
const DATA = preload("res://scripts/world_data.gd")
const KIT = preload("res://scripts/world_kit.gd")

static func decorate(root: Node3D, mode: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1107
	var theme: Dictionary = DATA.THEMES[1]
	var mats: Dictionary = KIT.materials(theme, Color(0.96, 0.68, 0.3))

	# ---------------- the western sea
	var water_mat := ShaderMaterial.new()
	water_mat.shader = load("res://shaders/water.gdshader")
	water_mat.set_shader_parameter("deep_color", Color(0.02, 0.055, 0.11))
	water_mat.set_shader_parameter("shallow_color", Color(0.16, 0.25, 0.34))
	water_mat.set_shader_parameter("foam_color", Color(1.0, 0.72, 0.55))
	water_mat.set_shader_parameter("wave_speed", 0.8)
	water_mat.set_shader_parameter("wave_strength", 0.7)
	water_mat.set_shader_parameter("foam_amount", 0.45)
	water_mat.set_shader_parameter("emission_boost", 0.18)
	var sea_mesh := PlaneMesh.new()
	sea_mesh.size = Vector2(76.0, 240.0)
	sea_mesh.subdivide_width = 8
	sea_mesh.subdivide_depth = 24
	var sea := MeshInstance3D.new()
	sea.name = "Sea"
	sea.mesh = sea_mesh
	sea.material_override = water_mat
	sea.position = Vector3(-48.0, 0.09, -14.0)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sea)

	# shoreline foam and wet sand edge
	var foam_mat: StandardMaterial3D = FX.additive_mat(Color(1.0, 0.8, 0.68), 0.5)
	var foam1: MeshInstance3D = FX.box(root, Vector3(0.9, 0.02, 190.0), Vector3(-10.25, 0.1, -8.0), foam_mat)
	foam1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var foam2_mat: StandardMaterial3D = FX.additive_mat(Color(1.0, 0.8, 0.68), 0.22)
	var foam2: MeshInstance3D = FX.box(root, Vector3(0.35, 0.02, 190.0), Vector3(-11.3, 0.1, -8.0), foam2_mat)
	foam2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	FX.box(root, Vector3(1.4, 0.18, 150.0), Vector3(-10.9, -0.02, -8.0), FX.mat(Color(0.23, 0.17, 0.13), 0.6, 0.05))

	# sea stacks rising from the sunset water
	var stack_mat: StandardMaterial3D = KIT.vcol_material()
	KIT.add_peak(root, Vector3(-26.0, 0.0, -16.0), 5.0, 17.0, rng, {"peak_a": Color(0.10, 0.08, 0.12), "peak_b": Color(0.22, 0.16, 0.19), "peak_c": Color(0.3, 0.24, 0.24), "snow_line": 2.0, "peak_snow": 0.0}, 0.0, 9, 5, 0.3, 2.0, 1.0, stack_mat)
	KIT.add_peak(root, Vector3(-35.0, 0.0, -42.0), 7.0, 24.0, rng, {"peak_a": Color(0.10, 0.08, 0.12), "peak_b": Color(0.20, 0.15, 0.19), "peak_c": Color(0.28, 0.22, 0.24), "snow_line": 2.0, "peak_snow": 0.0}, 0.0, 9, 5, 0.32, 2.0, 1.0, stack_mat)
	KIT.add_peak(root, Vector3(-19.0, 0.0, 24.0), 2.6, 8.0, rng, {"peak_a": Color(0.10, 0.08, 0.12), "peak_b": Color(0.22, 0.16, 0.19), "peak_c": Color(0.3, 0.24, 0.24), "snow_line": 2.0, "peak_snow": 0.0}, 0.0, 8, 4, 0.3, 2.0, 1.0, stack_mat)

	# ---------------- palms along the shore
	var palm_spots: Array = [
		Vector3(-9.7, 0, 61.0), Vector3(-9.5, 0, 45.5), Vector3(-9.8, 0, 31.0),
		Vector3(-9.6, 0, 15.0), Vector3(-9.9, 0, 1.5), Vector3(-9.7, 0, -29.0),
		Vector3(-9.8, 0, -43.0), Vector3(11.6, 0, 41.0), Vector3(11.4, 0, -34.0)
	]
	for p in palm_spots:
		KIT.palm(root, p, rng, rng.randf_range(6.2, 8.0))

	# ---------------- burning village (the home of Tamilan)
	KIT.hut(root, Vector3(5.8, 0, 50.0), 1.16, rng, true, true)
	KIT.hut(root, Vector3(-6.9, 0, 58.0), 0.94, rng, true, false)
	KIT.hut(root, Vector3(7.2, 0, 58.4), 0.8, rng, false, false)
	# broken cart wheel, pots and scattered timber around the home (walkable logs)
	var wood: Material = mats["wood"]
	var wood_dark: Material = mats["wood_dark"]
	for i in 5:
		var a: float = rng.randf_range(0.0, TAU)
		var lp := Vector3(3.0 + cos(a) * 1.8, 0.1, 54.2 + sin(a) * 1.2)
		var lsize := Vector3(0.18, 0.16, rng.randf_range(1.6, 2.8))
		FX.box(root, lsize, lp, wood, Vector3(rng.randf_range(-0.2, 0.2), a, rng.randf_range(-0.1, 0.1)))
		var sb := StaticBody3D.new()
		sb.position = lp
		sb.rotation = Vector3(rng.randf_range(-0.2, 0.2), a, rng.randf_range(-0.1, 0.1))
		root.add_child(sb)
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = lsize
		col.shape = sh
		sb.add_child(col)
	FX.torus(root, 0.48, 0.58, Vector3(-3.6, 0.5, 54.0), wood_dark, Vector3(0.2, 0.4, 1.35))
	# destructible rocks/houses props
	var Destructible = load("res://scripts/destructible.gd")
	for rp in [Vector3(-2.5,0,46.5), Vector3(4.2,0,61.0), Vector3(-7.5,0,40.0)]:
		var d = Node3D.new()
		d.set_script(Destructible)
		root.add_child(d)
		d.global_position = rp
		d.setup(null, 35.0)
		d.build_rock()
	FX.cylinder(root, 0.28, 0.2, 0.55, Vector3(3.2, 0.28, 55.6), FX.mat(Color(0.25, 0.13, 0.08), 0.8))
	FX.cylinder(root, 0.22, 0.16, 0.42, Vector3(3.75, 0.21, 55.9), FX.mat(Color(0.3, 0.16, 0.1), 0.8), Vector3(0, 0, 1.2))
	# the two memorial silhouettes; shown in menu and intro, never during play
	var mem: Node3D = KIT.memorial(root, Vector3(1.85, 0, 52.7))
	mem.visible = mode != "play"

	# ---------------- ruined temple road
	KIT.arch(root, 5.5, mats, 9.1, 7.6, false, mats["glow"], 1.0, true)
	KIT.arch(root, -20.0, mats, 9.1, 7.4, true, mats["glow"], 1.0)
	KIT.portal_arch(root, -57.2, mats, Color(0.96, 0.68, 0.3), mats["glow"])
	var pillar_spots: Array = [
		{"x": -9.7, "z": 17.0, "h": 6.8, "broken": false}, {"x": 9.7, "z": 17.0, "h": 6.8, "broken": true},
		{"x": -9.7, "z": -4.5, "h": 7.0, "broken": false}, {"x": 9.7, "z": -4.5, "h": 5.0, "broken": true},
		{"x": -9.8, "z": -37.0, "h": 6.5, "broken": true}, {"x": 9.8, "z": -37.0, "h": 6.8, "broken": false},
		{"x": -9.7, "z": -49.0, "h": 6.2, "broken": false}, {"x": 9.7, "z": -49.0, "h": 6.2, "broken": false},
		{"x": 12.6, "z": 23.0, "h": 4.0, "broken": true}, {"x": -11.8, "z": -52.0, "h": 3.2, "broken": true}
	]
	for p in pillar_spots:
		KIT.pillar(root, Vector3(p["x"], 0, p["z"]), float(p["h"]), mats, bool(p["broken"]), 0.95)
	# the Vel — the spear of the ancient Tamil war god — stands watch beside the road
	_vel_monument(root, Vector3(10.9, 0, -11.5), mats)

	# fallen lintel and rubble outside the walkable strip
	FX.box(root, Vector3(5.5, 0.8, 1.3), Vector3(-11.8, 0.4, 6.0), mats["stone"], Vector3(0.08, 0.35, 0.22))
	FX.box(root, Vector3(2.2, 0.7, 1.1), Vector3(11.6, 0.35, 5.0), mats["stone_dark"], Vector3(-0.1, -0.5, 0.1))

	# ---------------- braziers down the road
	var brazier_spots: Array = [
		{"p": Vector3(-9.25, 0, 46.8), "l": true}, {"p": Vector3(9.25, 0, 46.8), "l": false},
		{"p": Vector3(-9.25, 0, 21.0), "l": false}, {"p": Vector3(9.25, 0, 21.0), "l": true},
		{"p": Vector3(-9.25, 0, 11.5), "l": false}, {"p": Vector3(9.25, 0, 11.5), "l": true},
		{"p": Vector3(-9.25, 0, -10.5), "l": true}, {"p": Vector3(9.25, 0, -10.5), "l": false},
		{"p": Vector3(-9.25, 0, -32.0), "l": false}, {"p": Vector3(9.25, 0, -32.0), "l": true},
		{"p": Vector3(-9.25, 0, -50.5), "l": true}, {"p": Vector3(9.25, 0, -50.5), "l": false}
	]
	for b in brazier_spots:
		KIT.brazier(root, b["p"], Color(1.0, 0.52, 0.2), mats, 1.25, bool(b["l"]), 0.85)

	# ---------------- drifting ash and embers from the village
	FX.ambient(root, Vector3(0, 4.5, -2.0), Color(1.0, 0.6, 0.3), Vector3(13.0, 5.0, 58.0), 80, 9.0, {
		"direction": Vector3(0.75, 0.2, -0.65), "spread": 38.0, "gravity": Vector3(0.32, 0.1, -0.28),
		"speed_min": 0.5, "speed_max": 1.7, "scale_min": 0.025, "scale_max": 0.08,
		"damping_min": 0.0, "damping_max": 0.12, "angular_min": -140.0, "angular_max": 140.0
	})
	# heavier grey ash flakes for the village stretch
	FX.ambient(root, Vector3(0, 3.2, 48.0), Color(0.55, 0.47, 0.42), Vector3(8.0, 3.0, 14.0), 45, 7.0, {
		"direction": Vector3(0.5, -0.25, -0.4), "spread": 45.0, "gravity": Vector3(0.45, -0.25, -0.2),
		"speed_min": 0.5, "speed_max": 1.4, "scale_min": 0.05, "scale_max": 0.13, "additive": false,
		"damping_min": 0.0, "damping_max": 0.15, "angular_min": -180.0, "angular_max": 180.0,
		"color_end": Color(0.55, 0.47, 0.42, 0.0)
	})

static func _vel_monument(root: Node3D, pos: Vector3, mats: Dictionary) -> void:
	var m := Node3D.new()
	m.name = "VelMonument"
	root.add_child(m)
	m.position = pos
	KIT.pillar_base_only(m, mats)
	# tall golden spear
	var gold: Material = mats["gold"]
	FX.cylinder(m, 0.12, 0.2, 5.6, Vector3(0, 3.75, 0), FX.mat(Color(0.74, 0.56, 0.24), 0.3, 0.9), Vector3.ZERO, 8)
	FX.torus(m, 0.34, 0.48, Vector3(0, 6.1, 0), mats["trim"], Vector3.ZERO, Vector3(1, 0.6, 1))
	# leaf-blade spearhead
	FX.sphere(m, 0.62, Vector3(0, 7.25, 0), FX.glow_mat(Color(0.98, 0.72, 0.32), 1.1), Vector3(0.62, 1.75, 0.3), "VelBlade", 4)
	FX.cone(m, 0.2, 1.1, Vector3(0, 8.55, 0), gold, Vector3.ZERO, 6)
	FX.torus(m, 0.58, 0.86, Vector3(0, 6.62, 0), gold, Vector3.ZERO, Vector3(1.0, 0.25, 1.0))
	var glow: OmniLight3D = FX.FlickerLight.new(Vector3(0, 7.2, 0), Color(1.0, 0.66, 0.3), 1.5, 8.0)
	m.add_child(glow)
