extends Node3D
## Enemy sorcerers, rakshasa warriors and juggernauts that serve Yail.
## Configure fields before add_child(); _ready() builds stats, rig and effects.

const FX = preload("res://scripts/fx.gd")

var game
var kind: String = "rakshasa"
var chapter: int = 1
var elite: bool = false
var is_add: bool = false
var spawn_pos: Vector3 = Vector3.ZERO

var display_name: String = "Rakshasa"
var radius: float = 0.85
var max_hp: float = 70.0
var hp: float = 70.0
var alive: bool = true
var damage: float = 12.0
var speed: float = 4.0
var accent: Color = Color(1.0, 0.5, 0.2)
var stagger_max: float = 36.0
var stagger: float = 0.0
var is_boss: bool = false
var is_finishable_kind: bool = true

# status
var state: String = "spawn"
var state_t: float = 0.0
var state_dur: float = 0.8
var spawn_t: float = 0.0
const SPAWN_DUR: float = 0.85
var age: float = 0.0
var dead_t: float = 0.0
var flash: float = 0.0
var frozen_t: float = 0.0
var burn_t: float = 0.0
var burn_dps: float = 0.0
var burn_tick: float = 0.0
var knock_vel: Vector3 = Vector3.ZERO
var lunge_vel: Vector3 = Vector3.ZERO
var attack_hit_done: bool = false
var cast_cd: float = 1.6
var shots_left: int = 0
var shot_timer: float = 0.0
var cast_volley: int = 3
var hover: float = 0.0
var strafe_dir: float = 1.0
var strafe_t: float = 0.0
var _spawn_sound_played: bool = false
var _dead_sound_played: bool = false

# rig
var visual: Node3D
var rig_root: Node3D
var body: Node3D
var head: Node3D
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var weapon: Node3D
var orb: MeshInstance3D
var orb_light: OmniLight3D
var rune_rings: Array = []
var skin_mat: StandardMaterial3D
var armor_mat: StandardMaterial3D
var accent_mat: StandardMaterial3D
var cloth_mat: StandardMaterial3D
var frozen_shell: MeshInstance3D
var frozen_rings: Node3D
var burn_fx: CPUParticles3D
var _cast_glow: float = 0.0
var _frozen_mats: Array = []


func _ready() -> void:
	position = spawn_pos
	_setup_stats()
	_build_rig()
	_try_attach_imported_model()
	_build_status_fx()
	if game != null and not game.enemies.has(self):
		game.enemies.append(self)
	# spawn burst
	if game != null and game.fx_root != null:
		FX.ring(game.fx_root, Vector3(position.x, 0.07, position.z), accent, 0.3, 2.4 * radius, 0.6, 1.3, 0.16)
		FX.pillar(game.fx_root, Vector3(position.x, 0.02, position.z), accent, 0.6 * radius, 4.2, 0.55, 0.0, 0.5)
		FX.burst(game.fx_root, Vector3(position.x, 0.4, position.z), accent, {"amount": 20, "speed_min": 1.0, "speed_max": 4.5, "scale_min": 0.06, "scale_max": 0.16, "lifetime": 0.7, "gravity": Vector3(0, 1.0, 0)})


func _setup_stats() -> void:
	accent = _accent_for(chapter)
	if elite:
		accent = accent.lerp(Color(1.0, 0.84, 0.42), 0.55)
	match kind:
		"sorcerer":
			radius = 0.78
			max_hp = 30.0 + chapter * 6.0
			damage = 5.0 + chapter * 0.9
			speed = 2.8 + chapter * 0.08
			stagger_max = 20.0
			is_finishable_kind = true
			display_name = ["", "Ash-Bound Sorcerer", "Wind-Caller", "Ember Warlock", "Ice Oracle"][clamp(chapter, 1, 4)]
			cast_volley = 3 if chapter >= 3 else 2
			cast_cd = 1.8
		"brute":
			radius = 1.45
			max_hp = 90.0 + chapter * 14.0
			damage = 9.0 + chapter * 1.1
			speed = 2.2 + chapter * 0.08
			stagger_max = 96.0
			is_finishable_kind = true
			display_name = ["", "Ogre Juggernaut", "Peak Colossus", "Magma Brute", "Glacier Tyrant"][clamp(chapter, 1, 4)]
		_:
			kind = "rakshasa"
			radius = 0.88
			max_hp = 38.0 + chapter * 7.0
			damage = 6.0 + chapter * 0.8
			speed = 3.2 + chapter * 0.1
			stagger_max = 24.0
			is_finishable_kind = true
			display_name = ["", "Ash Rakshasa", "Mist Prowler", "Cinder Fiend", "Frost Revenant"][clamp(chapter, 1, 4)]
	if elite:
		max_hp *= 1.65
		damage *= 1.22
		radius *= 1.08
		display_name = "Elite " + display_name
	if is_add:
		max_hp *= 0.7
		damage *= 0.8
	hp = max_hp
	if kind == "sorcerer":
		cast_cd = 0.9 + randf_range(0.0, 0.6)


func _accent_for(ch: int) -> Color:
	match ch:
		2: return Color(0.42, 0.84, 1.0)
		3: return Color(1.0, 0.38, 0.13)
		4: return Color(0.66, 0.5, 1.0)
		_: return Color(1.0, 0.5, 0.2)


func forward_dir() -> Vector3:
	return Vector3(-sin(rotation.y), 0.0, -cos(rotation.y))


func get_center() -> Vector3:
	return global_position + Vector3(0, 1.2 * minf(1.4, radius), 0)


# ============================================================ rigs

func _mat_common() -> void:
	skin_mat = FX.mat(Color(0.23, 0.12, 0.115), 0.72)
	armor_mat = FX.mat(Color(0.085, 0.08, 0.095), 0.5, 0.62)
	cloth_mat = FX.mat(Color(0.10, 0.06, 0.10), 0.9)
	accent_mat = FX.mat(accent, 0.4, 0.2, accent, 1.8)
	_frozen_mats = [skin_mat, armor_mat, cloth_mat]




func _try_attach_imported_model() -> void:
	var ML = load("res://scripts/model_loader.gd")
	if ML == null or visual == null:
		return
	var path := "res://assets/models/%s.glb" % kind
	var m = ML.try_attach(visual, path, 1.0, 180.0)
	if m != null:
		for c in visual.get_children():
			if c != m:
				c.visible = false
func _build_rig() -> void:
	_mat_common()
	visual = Node3D.new()
	visual.name = "Visual"
	add_child(visual)
	rig_root = Node3D.new()
	rig_root.name = "RigRoot"
	visual.add_child(rig_root)
	match kind:
		"sorcerer": _build_sorcerer()
		"brute": _build_brute()
		_: _build_rakshasa()
	# soft accent under-light
	var li := OmniLight3D.new()
	li.light_color = accent
	li.light_energy = 0.75 if kind != "brute" else 1.1
	li.omni_range = 3.8 + radius
	li.shadow_enabled = false
	li.position = Vector3(0, 1.4, 0)
	rig_root.add_child(li)


func _build_rakshasa() -> void:
	rig_root.position.y = 0.0
	# legs: bent, digitigrade
	for sx in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.name = "LegL" if sx < 0 else "LegR"
		rig_root.add_child(leg)
		leg.position = Vector3(sx * 0.25, 0.92, 0)
		if sx < 0:
			leg_l = leg
		else:
			leg_r = leg
		FX.cylinder(leg, 0.15, 0.2, 0.48, Vector3(0, -0.23, 0.03), skin_mat, Vector3.ZERO, 8)
		FX.sphere(leg, 0.16, Vector3(0, -0.48, -0.05), armor_mat, Vector3(1, 0.9, 1))
		FX.cylinder(leg, 0.11, 0.15, 0.44, Vector3(0, -0.7, 0.03), armor_mat, Vector3.ZERO, 8)
		# clawed foot
		FX.box(leg, Vector3(0.24, 0.12, 0.42), Vector3(0, -0.88, -0.1), skin_mat, Vector3.ZERO)
		for c in 3:
			FX.cone(leg, 0.045, 0.2, Vector3(-0.08 + c * 0.08, -0.88, -0.34), armor_mat, Vector3(-PI / 2.0 - 0.2, 0, 0), 5)
	# body
	body = Node3D.new()
	body.name = "Body"
	rig_root.add_child(body)
	body.position = Vector3(0, 1.16, 0)
	FX.sphere(body, 0.43, Vector3(0, 0.16, 0.04), skin_mat, Vector3(1.12, 1.25, 0.86), "Abdomen", 12)
	# hunched chest / cuirass
	FX.sphere(body, 0.52, Vector3(0, 0.58, 0.0), armor_mat, Vector3(1.24, 0.92, 0.9), "Chest", 14)
	FX.box(body, Vector3(0.5, 0.56, 0.1), Vector3(0, 0.58, -0.45), skin_mat, Vector3(0.12, 0, 0), "ChestHide")
	FX.torus(body, 0.24, 0.32, Vector3(0, 0.6, -0.48), accent_mat, Vector3(PI / 2.0 - 0.1, 0, 0), Vector3(1, 0.8, 0.5), "ChestSigil")
	for i in 3:
		FX.cone(body, 0.11, 0.42, Vector3(0, 0.7 - i * 0.2, 0.46 + i * 0.02), armor_mat, Vector3(0.9 + i * 0.15, 0, 0), 6, "SpineSpike")
	# shoulder spikes
	for sx in [-1.0, 1.0]:
		FX.sphere(body, 0.27, Vector3(sx * 0.6, 0.86, 0), armor_mat, Vector3(1.05, 0.8, 1.0), "Pauldron")
		FX.cone(body, 0.12, 0.46, Vector3(sx * 0.68, 1.08, 0.02), armor_mat, Vector3(0, 0, sx * -0.5), 6)
		FX.cone(body, 0.09, 0.34, Vector3(sx * 0.56, 1.06, 0.14), armor_mat, Vector3(0.35, 0, sx * -0.25), 6)
		FX.torus(body, 0.17, 0.23, Vector3(sx * 0.62, 0.86, 0), accent_mat, Vector3(0, 0, PI / 2.0), Vector3(1, 1, 0.8))
	# arms — long and knotted
	arm_l = Node3D.new()
	arm_l.name = "ArmL"
	body.add_child(arm_l)
	arm_l.position = Vector3(-0.62, 0.74, 0)
	FX.cylinder(arm_l, 0.16, 0.13, 0.52, Vector3(0, -0.25, 0), skin_mat, Vector3.ZERO, 8)
	FX.sphere(arm_l, 0.15, Vector3(0, -0.52, 0), armor_mat, Vector3.ONE)
	FX.cylinder(arm_l, 0.14, 0.11, 0.52, Vector3(0, -0.78, 0), skin_mat, Vector3.ZERO, 8)
	FX.torus(arm_l, 0.12, 0.16, Vector3(0, -0.74, 0), accent_mat, Vector3.ZERO, Vector3(1, 0.45, 1))
	FX.sphere(arm_l, 0.17, Vector3(0, -1.08, 0), skin_mat, Vector3(1.0, 0.9, 1.15), "HandL")
	for c in 3:
		FX.cone(arm_l, 0.045, 0.26, Vector3(-0.1 + c * 0.1, -1.27, -0.05), armor_mat, Vector3(0.15, 0, (c - 1) * 0.15), 5, "ClawL")
	arm_r = Node3D.new()
	arm_r.name = "ArmR"
	body.add_child(arm_r)
	arm_r.position = Vector3(0.62, 0.74, 0)
	FX.cylinder(arm_r, 0.16, 0.13, 0.52, Vector3(0, -0.25, 0), skin_mat, Vector3.ZERO, 8)
	FX.sphere(arm_r, 0.15, Vector3(0, -0.52, 0), armor_mat, Vector3.ONE)
	FX.cylinder(arm_r, 0.14, 0.11, 0.52, Vector3(0, -0.78, 0), skin_mat, Vector3.ZERO, 8)
	FX.torus(arm_r, 0.12, 0.16, Vector3(0, -0.74, 0), accent_mat, Vector3.ZERO, Vector3(1, 0.45, 1))
	FX.sphere(arm_r, 0.17, Vector3(0, -1.08, 0), skin_mat, Vector3(1.0, 0.9, 1.15), "HandR")
	# spiked mace
	weapon = Node3D.new()
	weapon.name = "Weapon"
	arm_r.add_child(weapon)
	weapon.position = Vector3(0, -1.1, 0)
	weapon.rotation.x = 0.55
	FX.cylinder(weapon, 0.055, 0.075, 1.2, Vector3(0, -0.38, 0), FX.mat(Color(0.13, 0.09, 0.07), 0.86), Vector3.ZERO, 7, "Haft")
	FX.sphere(weapon, 0.27, Vector3(0, -1.06, 0), armor_mat, Vector3(1.0, 0.92, 1.0), "MaceHead")
	FX.torus(weapon, 0.25, 0.32, Vector3(0, -1.06, 0), accent_mat, Vector3.ZERO, Vector3(1, 0.4, 1))
	for i in 7:
		var a: float = TAU * float(i) / 7.0
		FX.cone(weapon, 0.095, 0.36, Vector3(cos(a) * 0.3, -1.06 + sin(a * 2.0) * 0.08, sin(a) * 0.3), armor_mat, Vector3(0, 0, 0), 5, "Spike")
		weapon.get_child(weapon.get_child_count() - 1).rotation = Vector3(sin(a) * 1.2, 0, -cos(a) * 1.2)
	# head
	head = Node3D.new()
	head.name = "Head"
	body.add_child(head)
	head.position = Vector3(0, 1.08, -0.1)
	FX.sphere(head, 0.3, Vector3(0, 0.0, 0), skin_mat, Vector3(1.0, 0.95, 1.05), "Skull")
	FX.box(head, Vector3(0.34, 0.2, 0.32), Vector3(0, -0.14, -0.26), skin_mat, Vector3(0.15, 0, 0), "Snout")
	FX.box(head, Vector3(0.3, 0.11, 0.06), Vector3(0, -0.25, -0.4), FX.mat(Color(0.04, 0.025, 0.03), 0.7), Vector3(0.15, 0, 0), "Mouth")
	for sx in [-1.0, 1.0]:
		FX.sphere(head, 0.062, Vector3(sx * 0.145, 0.03, -0.27), FX.glow_mat(accent, 3.2), Vector3(1.3, 0.65, 0.6), "Eye")
		FX.box(head, Vector3(0.17, 0.045, 0.07), Vector3(sx * 0.15, 0.12, -0.265), armor_mat, Vector3(0, 0, sx * -0.35), "BrowRidge")
		FX.cone(head, 0.05, 0.24, Vector3(sx * 0.15, -0.2, -0.42), FX.mat(Color(0.82, 0.76, 0.62), 0.5), Vector3(0.2, 0, sx * 0.08), 5, "Tusk")
		# curved horns
		FX.cone(head, 0.1, 0.52, Vector3(sx * 0.28, 0.3, 0.02), armor_mat, Vector3(0.15, 0, sx * -0.58), 6, "HornBase")
		FX.cone(head, 0.06, 0.4, Vector3(sx * 0.48, 0.5, 0.0), armor_mat, Vector3(0.3, 0, sx * -0.15), 6, "HornTip")
	FX.box(head, Vector3(0.06, 0.3, 0.5), Vector3(0, 0.28, 0.05), FX.mat(Color(0.05, 0.045, 0.05), 0.8), Vector3.ZERO, "Crest")
	# tattered waist cloth
	FX.box(rig_root, Vector3(0.32, 0.62, 0.04), Vector3(0, 0.6, 0.38), cloth_mat, Vector3(0.16, 0, 0), "Loincloth")
	FX.torus(rig_root, 0.36, 0.46, Vector3(0, 0.95, 0), armor_mat, Vector3.ZERO, Vector3(1, 0.4, 0.86), "Girdle")


func _build_sorcerer() -> void:
	rig_root.position.y = 0.0
	body = Node3D.new()
	body.name = "Body"
	rig_root.add_child(body)
	body.position = Vector3(0, 1.35, 0)
	# floating robed lower half — tattered cone strips
	var robe_dark := FX.mat(Color(0.07, 0.045, 0.11), 0.92)
	var robe_mid := FX.mat(Color(0.15, 0.08, 0.22), 0.88)
	FX.cone(body, 0.62, 1.45, Vector3(0, -0.72, 0), robe_dark, Vector3(PI, 0, 0), 10, "RobeLower")
	FX.cylinder(body, 0.3, 0.55, 0.9, Vector3(0, -0.02, 0), robe_mid, Vector3.ZERO, 10, "RobeTorso")
	for i in 5:
		var a: float = TAU * float(i) / 5.0 + 0.4
		FX.cone(body, 0.16, 0.95, Vector3(cos(a) * 0.38, -1.25, sin(a) * 0.38), robe_dark if i % 2 == 0 else cloth_mat, Vector3(PI + sin(a) * 0.16, 0, -cos(a) * 0.16), 5, "Tatter")
		FX.box(body, Vector3(0.06, 0.8, 0.04), Vector3(cos(a + 0.5) * 0.5, -0.55, sin(a + 0.5) * 0.5), accent_mat, Vector3(sin(a) * 0.2, 0, -cos(a) * 0.2), "RobeEdge")
	FX.torus(body, 0.36, 0.5, Vector3(0, 0.12, 0), armor_mat, Vector3.ZERO, Vector3(1, 0.42, 1), "Sash")
	FX.sphere(body, 0.4, Vector3(0, 0.58, 0), robe_mid, Vector3(1.08, 1.0, 0.82), "Chest")
	# chest sigil
	FX.torus(body, 0.14, 0.2, Vector3(0, 0.62, -0.34), accent_mat, Vector3(PI / 2.0, 0, 0), Vector3.ONE, "Sigil")
	FX.sphere(body, 0.075, Vector3(0, 0.62, -0.37), FX.glow_mat(accent, 3.0), Vector3(1, 1, 0.6))
	# high collar and pauldrons
	for sx in [-1.0, 1.0]:
		FX.cone(body, 0.2, 0.7, Vector3(sx * 0.34, 0.98, 0.1), robe_dark, Vector3(-0.3, 0, sx * -0.45), 7, "Collar")
		FX.sphere(body, 0.23, Vector3(sx * 0.5, 0.82, 0), armor_mat, Vector3(1.0, 0.72, 1.0), "Pauldron")
		FX.torus(body, 0.2, 0.28, Vector3(sx * 0.52, 0.84, 0), accent_mat, Vector3(0, 0, PI / 2.0), Vector3(1, 0.8, 1))
	# arms
	arm_l = Node3D.new()
	arm_l.name = "ArmL"
	body.add_child(arm_l)
	arm_l.position = Vector3(-0.5, 0.78, 0)
	FX.cylinder(arm_l, 0.13, 0.17, 0.62, Vector3(0, -0.28, 0), robe_mid, Vector3.ZERO, 8)
	FX.cylinder(arm_l, 0.11, 0.14, 0.46, Vector3(0, -0.78, -0.08), robe_dark, Vector3(-0.2, 0, 0), 8)
	FX.sphere(arm_l, 0.1, Vector3(0, -1.02, -0.16), skin_mat, Vector3(0.9, 0.8, 1.2), "HandL")
	FX.sphere(arm_l, 0.06, Vector3(0, -1.02, -0.28), FX.glow_mat(accent, 2.6), Vector3(1, 1, 1), "PalmGlowL")
	arm_r = Node3D.new()
	arm_r.name = "ArmR"
	body.add_child(arm_r)
	arm_r.position = Vector3(0.5, 0.78, 0)
	FX.cylinder(arm_r, 0.13, 0.17, 0.62, Vector3(0, -0.28, 0), robe_mid, Vector3.ZERO, 8)
	FX.cylinder(arm_r, 0.11, 0.14, 0.46, Vector3(0, -0.78, -0.12), robe_dark, Vector3(-0.3, 0, 0), 8)
	FX.sphere(arm_r, 0.1, Vector3(0, -1.02, -0.22), skin_mat, Vector3(0.9, 0.8, 1.2), "HandR")
	# staff
	weapon = Node3D.new()
	weapon.name = "Weapon"
	arm_r.add_child(weapon)
	weapon.position = Vector3(0, -1.02, -0.22)
	weapon.rotation.x = 0.12
	FX.cylinder(weapon, 0.055, 0.075, 2.35, Vector3(0, 0.25, 0), FX.mat(Color(0.12, 0.08, 0.07), 0.82), Vector3.ZERO, 7, "Staff")
	FX.torus(weapon, 0.16, 0.24, Vector3(0, 1.46, 0), accent_mat, Vector3.ZERO, Vector3(1, 0.5, 1), "StaffCrown")
	FX.torus(weapon, 0.2, 0.29, Vector3(0, 1.62, 0), accent_mat, Vector3(PI / 2.0, 0, 0), Vector3(1, 1.05, 1), "StaffHalo")
	for i in 3:
		var a2: float = TAU * float(i) / 3.0
		FX.cone(weapon, 0.07, 0.42, Vector3(cos(a2) * 0.18, 1.78, sin(a2) * 0.18), armor_mat, Vector3(sin(a2) * 0.4, 0, -cos(a2) * 0.4), 5, "StaffProng")
	orb = FX.sphere(weapon, 0.2, Vector3(0, 1.58, 0), FX.glow_mat(accent, 3.2), Vector3.ONE, "StaffOrb", 14)
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	orb_light = OmniLight3D.new()
	orb_light.light_color = accent
	orb_light.light_energy = 2.0
	orb_light.omni_range = 7.0
	orb_light.shadow_enabled = false
	weapon.add_child(orb_light)
	orb_light.position = Vector3(0, 1.58, 0)
	# floating rune fragments orbiting the body
	for i in 4:
		var ring := Node3D.new()
		body.add_child(ring)
		ring.position = Vector3(0, 0.3 + i * 0.28, 0)
		ring.rotation = Vector3(0.2 * (i - 1.5), 0, 0.25 * (i - 1.5))
		var tm: MeshInstance3D = FX.torus(ring, 0.6 + 0.13 * i, 0.66 + 0.13 * i, Vector3.ZERO, FX.additive_mat(accent, 0.55), Vector3.ZERO, Vector3(1, 1, 1), "RuneRing")
		tm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.set_meta("speed", (0.5 + 0.17 * i) * (1.0 if i % 2 == 0 else -1.0))
		ring.set_meta("base_rot", ring.rotation)
		rune_rings.append(ring)
	# head: hooded void with burning eyes
	head = Node3D.new()
	head.name = "Head"
	body.add_child(head)
	head.position = Vector3(0, 1.14, 0)
	FX.sphere(head, 0.27, Vector3(0, 0.04, 0), FX.mat(Color(0.03, 0.02, 0.05), 0.9), Vector3(0.94, 1.1, 0.96), "HoodFace")
	FX.cone(head, 0.36, 0.88, Vector3(0, 0.34, 0.14), robe_dark, Vector3(-0.38, 0, 0), 9, "HoodPeak")
	FX.torus(head, 0.27, 0.35, Vector3(0, 0.08, 0), robe_mid, Vector3(0.25, 0, 0), Vector3(1, 0.75, 1), "HoodRim")
	FX.sphere(head, 0.05, Vector3(-0.095, 0.05, -0.235), FX.glow_mat(accent, 4.0), Vector3(1.6, 0.6, 0.5), "EyeL")
	FX.sphere(head, 0.05, Vector3(0.095, 0.05, -0.235), FX.glow_mat(accent, 4.0), Vector3(1.6, 0.6, 0.5), "EyeR")
	# crown of dark iron prongs
	for i in 3:
		var ang: float = (i - 1) * 0.55
		FX.cone(head, 0.055, 0.52, Vector3(sin(ang) * 0.26, 0.52, 0.02 + absf(ang) * 0.08), armor_mat, Vector3(-0.12, 0, -ang * 0.7), 5, "CrownProng")


func _build_brute() -> void:
	var sc: float = 1.42
	body = Node3D.new()
	body.name = "Body"
	rig_root.add_child(body)
	body.position = Vector3(0, 1.38 * sc, 0)
	body.scale = Vector3.ONE * sc
	var hide := FX.mat(Color(0.26, 0.16, 0.14), 0.78)
	var hide_dark := FX.mat(Color(0.14, 0.09, 0.09), 0.85)
	# tree-trunk legs
	for sx in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.name = "LegL" if sx < 0 else "LegR"
		body.add_child(leg)
		leg.position = Vector3(sx * 0.36, -0.28, 0)
		if sx < 0:
			leg_l = leg
		else:
			leg_r = leg
		FX.cylinder(leg, 0.24, 0.3, 0.62, Vector3(0, -0.28, 0), hide_dark, Vector3.ZERO, 9)
		FX.sphere(leg, 0.25, Vector3(0, -0.58, -0.04), armor_mat, Vector3(1.0, 0.85, 1.05), "Knee")
		FX.cylinder(leg, 0.2, 0.27, 0.55, Vector3(0, -0.86, 0.02), armor_mat, Vector3.ZERO, 8)
		FX.box(leg, Vector3(0.46, 0.22, 0.72), Vector3(0, -1.13, -0.16), hide_dark, Vector3.ZERO, "Foot")
		FX.box(leg, Vector3(0.5, 0.13, 0.3), Vector3(0, -1.08, -0.44), armor_mat, Vector3.ZERO, "ToeCap")
	# colossal torso
	FX.sphere(body, 0.78, Vector3(0, 0.38, 0.05), hide, Vector3(1.28, 1.12, 0.95), "Belly", 14)
	FX.sphere(body, 0.86, Vector3(0, 0.9, 0.0), armor_mat, Vector3(1.28, 0.85, 0.95), "Chest", 14)
	FX.box(body, Vector3(0.95, 0.85, 0.2), Vector3(0, 0.88, -0.7), hide, Vector3(0.12, 0, 0), "ChestHide")
	FX.torus(body, 0.34, 0.46, Vector3(0, 0.9, -0.75), accent_mat, Vector3(PI / 2.0 - 0.1, 0, 0), Vector3(1, 0.9, 0.5), "ChestSigil")
	FX.torus(body, 0.62, 0.76, Vector3(0, 0.24, 0.0), armor_mat, Vector3.ZERO, Vector3(1.05, 0.5, 0.9), "Girdle")
	# huge pauldrons with tusks/spikes
	for sx in [-1.0, 1.0]:
		FX.sphere(body, 0.42, Vector3(sx * 0.95, 1.25, 0), armor_mat, Vector3(1.12, 0.8, 1.02), "Pauldron")
		FX.cone(body, 0.2, 0.8, Vector3(sx * 1.08, 1.6, 0.03), armor_mat, Vector3(0, 0, sx * -0.5), 6, "ShoulderSpike")
		FX.cone(body, 0.14, 0.55, Vector3(sx * 0.88, 1.58, 0.22), armor_mat, Vector3(0.35, 0, sx * -0.25), 6)
		FX.torus(body, 0.27, 0.36, Vector3(sx * 0.97, 1.25, 0), accent_mat, Vector3(0, 0, PI / 2.0), Vector3(1, 1, 0.85))
	# arms
	arm_l = Node3D.new()
	arm_l.name = "ArmL"
	body.add_child(arm_l)
	arm_l.position = Vector3(-0.98, 1.12, 0)
	FX.cylinder(arm_l, 0.26, 0.21, 0.7, Vector3(0, -0.34, 0), hide, Vector3.ZERO, 9)
	FX.cylinder(arm_l, 0.21, 0.26, 0.68, Vector3(0, -1.0, 0), armor_mat, Vector3.ZERO, 9)
	FX.sphere(arm_l, 0.27, Vector3(0, -1.38, 0), hide_dark, Vector3(1.0, 0.92, 1.12), "FistL")
	FX.torus(arm_l, 0.22, 0.3, Vector3(0, -1.25, 0), accent_mat, Vector3.ZERO, Vector3(1, 0.45, 1))
	arm_r = Node3D.new()
	arm_r.name = "ArmR"
	body.add_child(arm_r)
	arm_r.position = Vector3(0.98, 1.12, 0)
	FX.cylinder(arm_r, 0.26, 0.21, 0.7, Vector3(0, -0.34, 0), hide, Vector3.ZERO, 9)
	FX.cylinder(arm_r, 0.21, 0.26, 0.68, Vector3(0, -1.0, 0), armor_mat, Vector3.ZERO, 9)
	FX.sphere(arm_r, 0.27, Vector3(0, -1.38, 0), hide_dark, Vector3(1.0, 0.92, 1.12), "FistR")
	# great stone-fire hammer
	weapon = Node3D.new()
	weapon.name = "Weapon"
	arm_r.add_child(weapon)
	weapon.position = Vector3(0, -1.38, 0)
	weapon.rotation.x = 0.62
	FX.cylinder(weapon, 0.075, 0.1, 1.7, Vector3(0, -0.55, 0), FX.mat(Color(0.12, 0.085, 0.07), 0.86), Vector3.ZERO, 8, "Haft")
	FX.box(weapon, Vector3(0.84, 0.62, 1.0), Vector3(0, -1.5, 0), armor_mat, Vector3.ZERO, "HammerHead")
	FX.box(weapon, Vector3(0.9, 0.16, 1.06), Vector3(0, -1.5, 0), accent_mat, Vector3.ZERO, "HammerBand")
	FX.box(weapon, Vector3(0.7, 0.14, 0.86), Vector3(0, -1.78, 0), accent_mat, Vector3.ZERO, "HammerFace")
	for i in 3:
		FX.cone(weapon, 0.16, 0.46, Vector3(-0.3 + i * 0.3, -1.24, 0.0), armor_mat, Vector3.ZERO, 6, "HammerSpike")
	# small snarling head sunk between the shoulders
	head = Node3D.new()
	head.name = "Head"
	body.add_child(head)
	head.position = Vector3(0, 1.42, -0.22)
	FX.sphere(head, 0.36, Vector3.ZERO, hide, Vector3(1.08, 0.9, 1.0), "Skull")
	FX.box(head, Vector3(0.42, 0.26, 0.38), Vector3(0, -0.16, -0.3), hide_dark, Vector3(0.15, 0, 0), "Jaw")
	FX.box(head, Vector3(0.38, 0.12, 0.08), Vector3(0, -0.29, -0.47), FX.mat(Color(0.04, 0.025, 0.03), 0.7), Vector3(0.15, 0, 0), "Mouth")
	for sx in [-1.0, 1.0]:
		FX.sphere(head, 0.06, Vector3(sx * 0.16, 0.04, -0.32), FX.glow_mat(accent, 3.4), Vector3(1.3, 0.65, 0.6), "Eye")
		FX.cone(head, 0.075, 0.42, Vector3(sx * 0.2, -0.22, -0.46), FX.mat(Color(0.84, 0.78, 0.64), 0.5), Vector3(0.15, 0, sx * 0.1), 5, "Tusk")
		FX.cone(head, 0.13, 0.62, Vector3(sx * 0.34, 0.28, 0.05), armor_mat, Vector3(0.12, 0, sx * -0.62), 6, "Horn")
		FX.cone(head, 0.08, 0.4, Vector3(sx * 0.52, 0.5, 0.05), armor_mat, Vector3(0.3, 0, sx * -0.12), 6, "HornTip")
	# molten cracks on the back
	for i in 3:
		FX.box(body, Vector3(0.08, 0.5, 0.06), Vector3(-0.3 + i * 0.3, 0.9, 0.78), accent_mat, Vector3(0.15, 0, 0.15 * (i - 1)), "BackCrack")


func _build_status_fx() -> void:
	# frozen shell (icy glass casing + orbit ring)
	frozen_shell = FX.sphere(self, 1.05 * radius, Vector3(0, 1.15 * minf(1.4, radius), 0), FX.additive_mat(Color(0.55, 0.85, 1.0, 0.34)), Vector3(1.0, 1.25, 1.0), "FrozenShell", 14)
	frozen_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frozen_shell.visible = false
	frozen_rings = Node3D.new()
	frozen_rings.name = "FrozenRings"
	add_child(frozen_rings)
	var fm: StandardMaterial3D = FX.additive_mat(Color(0.65, 0.9, 1.0, 0.8))
	FX.torus(frozen_rings, 0.72 * radius, 0.84 * radius, Vector3(0, 0.25, 0), fm, Vector3.ZERO, Vector3(1, 0.5, 1))
	FX.torus(frozen_rings, 0.5 * radius, 0.6 * radius, Vector3(0, 1.55 * minf(1.3, radius), 0), fm, Vector3.ZERO, Vector3(1, 0.5, 1))
	frozen_rings.visible = false
	# burn aura
	if game != null and game.fx_root != null:
		burn_fx = FX.make_particles(self, Vector3(0, 0.9 * radius, 0), Color(1.0, 0.45, 0.14), {
			"one_shot": false, "auto_free": false, "local_coords": false, "amount": 22, "lifetime": 0.6,
			"shape": "sphere", "radius": 0.55 * radius, "direction": Vector3.UP, "spread": 24.0,
			"gravity": Vector3(0, 2.0, 0), "speed_min": 1.0, "speed_max": 2.6, "scale_min": 0.12, "scale_max": 0.3,
			"color_end": Color(0.5, 0.05, 0.01, 0.0)
		})
		burn_fx.emitting = false


# ============================================================ combat / status API

func is_alive_enemy() -> bool:
	return alive


func can_finish() -> bool:
	if not alive or is_boss or not is_finishable_kind or state == "spawn" and spawn_t < 0.6:
		return false
	if hp <= max_hp * 0.34:
		return true
	if stagger >= stagger_max * 0.62:
		return true
	if frozen_t > 0.35:
		return true
	return state == "stagger"


func take_damage(amount: float, source_pos: Vector3, opts: Dictionary = {}) -> float:
	if not alive:
		return 0.0
	if state == "spawn" and spawn_t < 0.45:
		return 0.0
	var mult: float = 1.0
	if frozen_t > 0.0:
		mult *= 1.3
	if kind == "brute" and not opts.get("heavy", false):
		mult *= 0.9
	var dmg: float = minf(amount * mult, hp)
	hp -= dmg
	flash = 1.0
	stagger += float(opts.get("stagger", 0.0)) * (0.62 if kind == "brute" else 1.0)
	# knockback
	var dir: Vector3 = global_position - source_pos
	dir.y = 0.0
	if dir.length_squared() < 0.001:
		dir = -forward_dir()
	var kb: float = float(opts.get("knock", 0.0))
	if kb > 0.0 and kind != "brute":
		knock_vel += dir.normalized() * kb * (0.55 if frozen_t > 0.0 else 1.0)
	elif kb > 0.0:
		knock_vel += dir.normalized() * kb * 0.22
	# status riders
	if float(opts.get("burn", 0.0)) > 0.0:
		burn_t = maxf(burn_t, 4.2)
		burn_dps = maxf(burn_dps, float(opts["burn"]) * 0.36)
		if burn_fx != null:
			burn_fx.emitting = true
	if float(opts.get("freeze", 0.0)) > 0.0 and kind != "brute":
		frozen_t = maxf(frozen_t, float(opts["freeze"]))
		stagger += 12.0
	if game != null:
		if game.has_method("on_enemy_damage_feedback"):
			game.on_enemy_damage_feedback(self, dmg, opts)
	if hp <= 0.0:
		_die(source_pos, true)
		return dmg
	# interrupt / stagger
	if stagger >= stagger_max:
		stagger = 0.0
		state = "stagger"
		state_t = 0.0
		state_dur = 1.05 if kind == "brute" else 0.85
		attack_hit_done = false
		shots_left = 0
		lunge_vel = Vector3.ZERO
	return dmg


func apply_knockback(dir: Vector3, force: float) -> void:
	if not alive or kind == "brute":
		force *= 0.25
	knock_vel += dir * force


func take_finisher(hero_ref) -> void:
	if not alive:
		return
	var sp: Vector3 = hero_ref.global_position if hero_ref != null and is_instance_valid(hero_ref) else global_position + Vector3(0, 0, 1)
	# cinematic finishers always execute regular foes
	var dmg: float = maxf(hp, max_hp * 0.45) + 30.0
	hp = 0.0
	flash = 1.0
	_die(sp, true, true)


func _die(source_pos: Vector3, killed: bool = true, executed: bool = false) -> void:
	if not alive:
		return
	alive = false
	hp = 0.0
	state = "dead"
	dead_t = 0.0
	frozen_t = 0.0
	burn_t = 0.0
	knock_vel = Vector3.ZERO
	lunge_vel = Vector3.ZERO
	if frozen_shell != null:
		frozen_shell.visible = false
	if frozen_rings != null:
		frozen_rings.visible = false
	if burn_fx != null:
		burn_fx.emitting = false
	# death VFX
	if game != null and game.fx_root != null:
		var cpos: Vector3 = Vector3(position.x, 0.1, position.z)
		FX.burst(game.fx_root, Vector3(position.x, 1.0, position.z), accent.lerp(Color.WHITE, 0.25), {"amount": 34 if not executed else 60, "speed_min": 2.0, "speed_max": 8.0, "scale_min": 0.07, "scale_max": 0.22, "lifetime": 0.9, "gravity": Vector3(0, -2.0, 0), "extents": Vector3(0.4, 0.8, 0.4)})
		FX.ring(game.fx_root, cpos, accent, 0.3, 3.0 * radius, 0.5, 1.1, 0.14)
		if executed:
			FX.pillar(game.fx_root, cpos - Vector3(0, 0.08, 0), accent.lerp(Color(1.0, 0.86, 0.5), 0.5), 1.2 * radius, 7.5, 0.75, 0.0, 0.8)
			FX.spikes(game.fx_root, Vector3(position.x, 0.03, position.z), "earth", 7, 1.4, 4.2, 3100 + int(position.x * 13.0))
			game.add_shake(0.5)
	if game != null and game.has_method("on_enemy_killed"):
		game.on_enemy_killed(self, executed)


func _apply_burn(delta: float) -> void:
	if burn_t <= 0.0:
		return
	burn_t -= delta
	burn_tick -= delta
	if burn_tick <= 0.0:
		burn_tick = 0.5
		var dmg: float = minf(burn_dps * 0.5, hp)
		if dmg > 0.0:
			hp -= dmg
			flash = maxf(flash, 0.5)
			if game != null and game.has_method("on_enemy_dot"):
				game.on_enemy_dot(self, dmg, Color(1.0, 0.45, 0.14))
			if hp <= 0.0:
				_die(global_position + Vector3(0, 0, 1.0), false)
				return
	if burn_t <= 0.0 and burn_fx != null:
		burn_fx.emitting = false


# ============================================================ main loop

func _physics_process(delta: float) -> void:
	age += delta
	flash = maxf(0.0, flash - delta * 5.5)
	if not alive:
		dead_t += delta
		_animate(delta)
		if dead_t > 1.45:
			queue_free()
		return
	if state == "spawn":
		spawn_t += delta
		_animate(delta)
		if spawn_t >= SPAWN_DUR:
			state = "chase"
			state_t = 0.0
		return
	_apply_burn(delta)
	if not alive:
		_animate(delta)
		return
	# knockback & lunge always resolve
	_apply_motion(delta)
	if frozen_t > 0.0:
		frozen_t -= delta
		state_t += delta * 0.25
		_animate(delta)
		return
	if game == null or not game.is_play_active():
		_animate(delta)
		return
	var hero_pos: Vector3 = game.get_hero_position()
	var to_hero := Vector3(hero_pos.x - position.x, 0.0, hero_pos.z - position.z)
	var dist: float = maxf(0.001, to_hero.length())
	var dir_to_hero: Vector3 = to_hero / dist
	var desired_yaw: float = atan2(-dir_to_hero.x, -dir_to_hero.z)

	match state:
		"stagger":
			state_t += delta
			_face_yaw(desired_yaw, delta, 4.0)
			if state_t >= state_dur:
				state = "chase"
				state_t = 0.0
		"windup":
			state_t += delta
			_face_yaw(desired_yaw, delta, 6.0)
			if state_t >= state_dur:
				state = "strike"
				state_t = 0.0
				state_dur = 0.26 if kind != "brute" else 0.34
				attack_hit_done = false
				lunge_vel = forward_dir() * (8.5 if kind != "brute" else 4.5)
		"strike":
			state_t += delta
			if not attack_hit_done:
				attack_hit_done = true
				_do_melee_hit()
			if state_t >= state_dur:
				state = "recover"
				state_t = 0.0
				state_dur = 0.6 if kind == "rakshasa" else (0.95 if kind == "brute" else 0.5)
				lunge_vel = Vector3.ZERO
		"recover":
			state_t += delta
			_face_yaw(desired_yaw, delta, 4.0)
			if state_t >= state_dur:
				state = "chase"
				state_t = 0.0
		"cast":
			state_t += delta
			_face_yaw(desired_yaw, delta, 7.0)
			if shots_left > 0:
				shot_timer -= delta
				if shot_timer <= 0.0:
					shot_timer = 0.17
					_fire_orb(hero_pos)
					shots_left -= 1
			if state_t >= state_dur and shots_left <= 0:
				state = "recover"
				state_t = 0.0
				state_dur = 0.55
		_:
			_chase(delta, hero_pos, dir_to_hero, dist, desired_yaw)

	_animate(delta)


func _chase(delta: float, hero_pos: Vector3, dir_to_hero: Vector3, dist: float, desired_yaw: float) -> void:
	state_t += delta
	cast_cd = maxf(0.0, cast_cd - delta)
	if kind == "sorcerer":
		_face_yaw(desired_yaw, delta, 5.5)
		strafe_t -= delta
		if strafe_t <= 0.0:
			strafe_t = randf_range(1.8, 3.6)
			strafe_dir = -strafe_dir if randf() > 0.25 else strafe_dir
		var move := Vector3.ZERO
		var ideal: float = 8.0
		if dist < 5.2:
			move = -dir_to_hero * speed
		elif dist > 11.5:
			move = dir_to_hero * speed
		else:
			var side := Vector3(-dir_to_hero.z, 0.0, dir_to_hero.x) * strafe_dir * 0.55
			move = side * speed
		var next: Vector3 = game.clamp_enemy_position(position + move * delta, self)
		# if clamped (cornered) slide sideways
		if next.distance_to(position) < 0.25 * speed * delta and move.length_squared() > 0.01:
			strafe_dir = -strafe_dir
			var side2 := Vector3(-dir_to_hero.z, 0.0, dir_to_hero.x) * strafe_dir
			next = game.clamp_enemy_position(position + side2 * speed * delta * 0.9 + dir_to_hero * speed * 0.45 * delta, self)
		position = next
		hover = 0.35 + sin(age * 2.3) * 0.1
		if cast_cd <= 0.0 and dist < 20.0:
			state = "cast"
			state_t = 0.0
			state_dur = 0.55 + cast_volley * 0.17
			shots_left = cast_volley
			shot_timer = 0.28
			cast_cd = maxf(1.4, 2.9 - chapter * 0.18) + randf_range(0.0, 0.5)
			game.play_sfx("cast_charge", -10.0)
	elif kind == "brute":
		_face_yaw(desired_yaw, delta, 2.8)
		if dist > 3.1:
			var sep := _separation()
			var next2: Vector3 = game.clamp_enemy_position(position + (dir_to_hero * speed + sep * 1.4) * delta, self)
			position = next2
		else:
			_begin_attack(1.0)
	else:
		_face_yaw(desired_yaw, delta, 7.0)
		var sep2 := _separation()
		if dist > 2.25:
			var step: Vector3 = (dir_to_hero * speed + sep2 * 1.8) * delta
			var next3: Vector3 = game.clamp_enemy_position(position + step, self)
			position = next3
		if dist <= 2.9:
			_begin_attack(0.56)


func _begin_attack(windup_time: float) -> void:
	state = "windup"
	state_t = 0.0
	state_dur = windup_time
	attack_hit_done = false
	if game == null:
		return
	var ring_r: float = 3.2 if kind == "rakshasa" else 5.2
	if game.fx_root != null:
		FX.ring(game.fx_root, Vector3(position.x, 0.08, position.z), accent if kind == "rakshasa" else Color(1.0, 0.35, 0.12), 0.35, ring_r, windup_time, 1.15, 0.14)
	game.play_sfx("enemy_windup", -12.0)


func _do_melee_hit() -> void:
	if game == null or not game.is_play_active():
		return
	var hp_pos: Vector3 = game.get_hero_position()
	var to_hero := Vector3(hp_pos.x - position.x, 0.0, hp_pos.z - position.z)
	var dist: float = to_hero.length()
	var fx_root = game.fx_root
	if kind == "brute":
		if fx_root != null:
			FX.ring(fx_root, Vector3(position.x + forward_dir().x * 1.8, 0.09, position.z + forward_dir().z * 1.8), Color(1.0, 0.45, 0.16), 0.5, 5.4, 0.5, 1.6, 0.24)
			FX.burst(fx_root, Vector3(position.x + forward_dir().x * 2.0, 0.25, position.z + forward_dir().z * 2.0), Color(0.5, 0.4, 0.34), {"amount": 34, "speed_min": 2.0, "speed_max": 7.0, "scale_min": 0.1, "scale_max": 0.26, "lifetime": 1.0, "gravity": Vector3(0, -8.0, 0), "additive": false, "extents": Vector3(1.8, 0.2, 1.8)})
			FX.spikes(fx_root, Vector3(position.x + forward_dir().x * 1.8, 0.03, position.z + forward_dir().z * 1.8), "earth", 7, 1.5, 4.6, 1900 + int(get_instance_id()) % 500)
		game.add_shake(0.7)
		game.play_sfx("slam_heavy", -1.0)
		if dist <= 5.2:
			game.damage_hero(damage, position, 11.0)
	else:
		if fx_root != null:
			var gp := Vector3(position.x + forward_dir().x * 1.6, 0.08, position.z + forward_dir().z * 1.6)
			FX.ring(fx_root, gp, accent, 0.3, 2.5, 0.3, 1.25, 0.14)
			FX.burst(fx_root, gp + Vector3(0, 0.2, 0), accent, {"amount": 12, "speed_min": 1.5, "speed_max": 4.5, "scale_min": 0.05, "scale_max": 0.13, "lifetime": 0.45, "gravity": Vector3(0, -3.0, 0)})
		game.play_sfx("enemy_swing", -7.0)
		if dist <= 3.25:
			var dot: float = (to_hero / maxf(0.001, dist)).dot(forward_dir())
			if dot > 0.15:
				game.damage_hero(damage, position, 7.0)


func _fire_orb(hero_pos: Vector3) -> void:
	if game == null:
		return
	var origin: Vector3 = global_position + Vector3(0, 1.95, 0) + forward_dir() * 0.55
	var chest: Vector3 = Vector3(hero_pos.x, hero_pos.y + 1.05, hero_pos.z)
	var dir: Vector3 = (chest - origin).normalized()
	# slight inaccuracy and strafing lead
	var spread: float = 0.045 + (0.02 if chapter >= 3 else 0.0)
	dir = dir.rotated(Vector3.UP, randf_range(-spread, spread))
	var sp: float = 11.5 + chapter * 0.7
	game.spawn_enemy_orb(self, origin, dir * sp, damage, accent, 0.4)
	game.play_sfx("orb_fire", -9.0)
	_cast_glow = 1.0
	if orb != null and game.fx_root != null:
		FX.burst(game.fx_root, origin, accent, {"amount": 8, "speed_min": 0.5, "speed_max": 2.0, "scale_min": 0.06, "scale_max": 0.14, "lifetime": 0.35, "gravity": Vector3.ZERO})


func _separation() -> Vector3:
	if game == null:
		return Vector3.ZERO
	var push := Vector3.ZERO
	for other in game.enemies:
		if other == self or not is_instance_valid(other) or not other.alive:
			continue
		var d: Vector3 = position - other.position
		d.y = 0.0
		var min_d: float = radius + other.radius + 0.35
		var l: float = d.length()
		if l < min_d and l > 0.001:
			push += d / l * (min_d - l) / min_d
	return push


func _face_yaw(target_yaw: float, delta: float, rate: float) -> void:
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(rate * delta, 0.0, 1.0))


func _apply_motion(delta: float) -> void:
	var dx: Vector3 = Vector3(lunge_vel.x, 0.0, lunge_vel.z) * delta
	var dk: Vector3 = Vector3(knock_vel.x, 0.0, knock_vel.z) * delta
	if dx.length_squared() > 0.000001 or dk.length_squared() > 0.000001:
		var nxt: Vector3 = game.clamp_enemy_position(position + dx + dk, self)
		position = nxt
	knock_vel = knock_vel.lerp(Vector3.ZERO, clampf(7.0 * delta, 0.0, 1.0))
	lunge_vel = lunge_vel.lerp(Vector3.ZERO, clampf(5.5 * delta, 0.0, 1.0))
	if knock_vel.length_squared() < 0.01:
		knock_vel = Vector3.ZERO


# ============================================================ animation

func _animate(delta: float) -> void:
	# hit flash & frozen / burn visuals
	if flash > 0.0:
		for m in _frozen_mats:
			if m != null:
				m.emission_enabled = true
				m.emission = Color(1.0, 0.92, 0.82)
				m.emission_energy_multiplier = flash * 1.3
	else:
		for m in _frozen_mats:
			if m != null and m != accent_mat:
				m.emission_enabled = false
	if frozen_shell != null:
		frozen_shell.visible = frozen_t > 0.0
		frozen_rings.visible = frozen_t > 0.0
		if frozen_t > 0.0:
			frozen_shell.rotation.y += delta * 0.8
			frozen_rings.rotation.y -= delta * 2.4

	if not alive:
		var d: float = clampf(dead_t / 0.9, 0.0, 1.0)
		var ds: float = smoothstep(0.0, 1.0, d)
		if kind == "sorcerer":
			rig_root.rotation.z = lerp_angle(rig_root.rotation.z, ds * 1.5, clampf(7.0 * delta, 0.0, 1.0))
			rig_root.position.y = lerpf(rig_root.position.y, hover - 2.2 * ds, clampf(5.0 * delta, 0.0, 1.0))
			rig_root.scale = Vector3.ONE * lerpf(1.0, 0.35, ds)
		else:
			rig_root.rotation.x = lerp_angle(rig_root.rotation.x, -1.35 * ds, clampf(6.0 * delta, 0.0, 1.0))
			rig_root.position.y = lerpf(rig_root.position.y, 0.12 * ds - 0.45 * ds * ds, clampf(5.0 * delta, 0.0, 1.0))
			rig_root.scale = Vector3.ONE * lerpf(1.0, 0.82, ds)
		if dead_t > 0.85:
			visual.scale = Vector3.ONE * lerpf(1.0, 0.72, smoothstep(0.85, 1.4, dead_t))
		return

	# spawn rise
	if state == "spawn":
		var sp: float = clampf(spawn_t / SPAWN_DUR, 0.0, 1.0)
		var e: float = smoothstep(0.0, 1.0, sp)
		rig_root.position.y = lerpf(-2.6, 0.0, e)
		rig_root.rotation.x = lerpf(0.5, 0.0, e)
		rig_root.scale = Vector3.ONE * lerpf(0.7, 1.0, e)
		if kind == "sorcerer":
			rig_root.position.y += 0.35 + sin(age * 2.3) * 0.1
			rig_root.rotation.x = 0.0
		return

	var t: float = age
	var st: float = state_t
	var p: float = clampf(st / maxf(0.01, state_dur), 0.0, 1.0)

	match kind:
		"sorcerer":
			_animate_sorcerer(delta, t, st, p)
		"brute":
			_animate_brute(delta, t, st, p)
		_:
			_animate_rakshasa(delta, t, st, p)


func _k(delta: float, rate: float = 14.0) -> float:
	return 1.0 - exp(-rate * delta)


func _lerp_rot(node: Node3D, target: Vector3, delta: float, rate: float = 14.0) -> void:
	var k: float = _k(delta, rate)
	node.rotation.x = lerp_angle(node.rotation.x, target.x, k)
	node.rotation.y = lerp_angle(node.rotation.y, target.y, k)
	node.rotation.z = lerp_angle(node.rotation.z, target.z, k)


func _animate_rakshasa(delta: float, t: float, st: float, p: float) -> void:
	rig_root.rotation.x = lerp_angle(rig_root.rotation.x, 0.0, _k(delta, 8.0))
	rig_root.position.y = lerpf(rig_root.position.y, 0.0, _k(delta, 8.0))
	rig_root.scale = rig_root.scale.lerp(Vector3.ONE, _k(delta, 8.0))
	var bob: float = 0.035 * sin(t * 3.4)
	var body_rot := Vector3(0.1 + 0.03 * sin(t * 1.9), 0.0, 0.0)
	var head_rot := Vector3(-0.06, 0.06 * sin(t * 1.1), 0.0)
	var a_l := Vector3(0.15 + 0.08 * sin(t * 2.1), 0.0, -0.22)
	var a_r := Vector3(0.2 - 0.08 * sin(t * 2.1), 0.0, 0.26)
	var l_l := Vector3(0.12, 0.0, 0.04)
	var l_r := Vector3(-0.12, 0.0, -0.04)
	var w_rot := Vector3(0.55 + 0.06 * sin(t * 2.0), 0.0, 0.0)
	var moving: bool = state == "chase" and game != null
	var chase_speed_k: float = 0.0
	if moving:
		var ph: float = t * 8.6
		var s: float = sin(ph)
		l_l = Vector3(s * 0.62 + 0.15, 0.0, 0.04)
		l_r = Vector3(-s * 0.62 + 0.15, 0.0, -0.04)
		a_l = Vector3(-s * 0.5 + 0.15, 0.0, -0.24)
		a_r = Vector3(s * 0.3 + 0.25, 0.0, 0.28)
		body_rot = Vector3(0.24 + 0.06 * absf(s), s * 0.12, 0.05 * s)
		chase_speed_k = 1.0
		bob = absf(s) * 0.07 - 0.03
	match state:
		"windup":
			var w: float = smoothstep(0.0, 1.0, p)
			body_rot = Vector3(0.1 + 0.2 * w, -0.45 * w, 0.0)
			head_rot = Vector3(-0.15, 0.25 * w, 0.0)
			a_r = Vector3(lerpf(0.3, 2.75, w), 0.0, lerpf(0.26, 0.5, w))
			w_rot = Vector3(lerpf(0.55, 0.2, w), 0.0, 0.0)
			a_l = Vector3(0.5 + 0.4 * w, 0.0, -0.55)
			l_l = Vector3(0.3 * w, 0.0, 0.1)
			l_r = Vector3(-0.25 * w, 0.0, -0.1)
		"strike":
			var s2: float = smoothstep(0.0, 0.55, p)
			body_rot = Vector3(0.1 + 0.45 * s2, 0.5 * s2, 0.0)
			a_r = Vector3(lerpf(2.75, 0.72, s2), 0.0, 0.2)
			w_rot = Vector3(lerpf(0.2, 0.65, s2), 0.0, 0.0)
			a_l = Vector3(0.9 - 0.5 * s2, 0.0, -0.6)
			l_l = Vector3(0.55, 0.0, 0.12)
			l_r = Vector3(-0.45, 0.0, -0.12)
			bob = -0.1 * s2
		"recover":
			var r: float = smoothstep(0.0, 1.0, p)
			body_rot = Vector3(0.55 - 0.4 * r, 0.4 * (1.0 - r), 0.0)
			a_r = Vector3(0.75 + 0.45 * r, 0.0, 0.25)
			w_rot = Vector3(0.65 - 0.1 * r, 0.0, 0.0)
			a_l = Vector3(0.4, 0.0, -0.5)
		"stagger":
			var sg: float = smoothstep(0.0, 0.25, p) * (1.0 - smoothstep(0.72, 1.0, p))
			body_rot = Vector3(0.1 + 0.5 * sg, 0.35 * sg, 0.15 * sg)
			head_rot = Vector3(-0.45 * sg, 0.2 * sg, 0.0)
			a_l = Vector3(0.2 + 1.1 * sg, 0.0, -0.3 - 0.7 * sg)
			a_r = Vector3(0.3 + 0.9 * sg, 0.0, 0.3 + 0.6 * sg)
			l_l = Vector3(-0.35 * sg + 0.1, 0.0, 0.12 * sg)
			l_r = Vector3(-0.4 * sg - 0.1, 0.0, -0.12 * sg)
			bob = -0.14 * sg
		_:
			pass
	body.position.y = lerpf(body.position.y, 1.16 + bob, _k(delta, 14.0))
	_lerp_rot(body, body_rot, delta, 12.0)
	_lerp_rot(head, head_rot, delta, 12.0)
	_lerp_rot(arm_l, a_l, delta, 14.0)
	_lerp_rot(arm_r, a_r, delta, 16.0)
	_lerp_rot(weapon, w_rot, delta, 15.0)
	_lerp_rot(leg_l, l_l, delta, 14.0)
	_lerp_rot(leg_r, l_r, delta, 14.0)


func _animate_sorcerer(delta: float, t: float, st: float, p: float) -> void:
	rig_root.scale = rig_root.scale.lerp(Vector3.ONE, _k(delta, 8.0))
	rig_root.rotation.z = lerp_angle(rig_root.rotation.z, 0.0, _k(delta, 6.0))
	rig_root.rotation.x = lerp_angle(rig_root.rotation.x, 0.0, _k(delta, 6.0))
	hover = 0.38 + sin(t * 2.2) * 0.12
	rig_root.position.y = lerpf(rig_root.position.y, hover, _k(delta, 6.0))
	var body_rot := Vector3(0.04 + 0.04 * sin(t * 1.7), 0.05 * sin(t * 0.8), 0.03 * sin(t * 1.3))
	var head_rot := Vector3(-0.05 + 0.04 * sin(t * 1.5), 0.08 * sin(t * 0.9), 0.0)
	var a_l := Vector3(0.42 + 0.08 * sin(t * 1.8), 0.0, -0.32)
	var a_r := Vector3(0.3 + 0.05 * sin(t * 1.8), 0.0, 0.28)
	var w_rot := Vector3(0.1, 0.0, 0.08)
	_cast_glow = maxf(0.0, _cast_glow - delta * 3.5)
	var charge: float = 0.0
	match state:
		"cast":
			charge = sin(clampf(st / 0.34, 0.0, 1.0) * PI * 0.5)
			body_rot = Vector3(-0.08, 0.0, 0.0)
			head_rot = Vector3(-0.12, 0.0, 0.0)
			a_l = Vector3(0.5, 0.0, -0.62 - 0.3 * charge)
			a_r = Vector3(0.62 + 0.28 * charge, 0.0, 0.24)
			w_rot = Vector3(0.1 + 0.18 * charge, 0.0, 0.06)
		"recover":
			var r: float = smoothstep(0.0, 1.0, p)
			a_l = Vector3(lerpf(0.9, 0.42, r), 0.0, lerpf(-0.7, -0.32, r))
			a_r = Vector3(lerpf(0.95, 0.3, r), 0.0, lerpf(0.34, 0.28, r))
			body_rot = Vector3(-0.06 * (1.0 - r), 0.0, 0.0)
		"stagger":
			var sg: float = smoothstep(0.0, 0.22, p) * (1.0 - smoothstep(0.7, 1.0, p))
			body_rot = Vector3(0.42 * sg, 0.3 * sg, 0.2 * sg)
			head_rot = Vector3(-0.3 * sg, 0.2 * sg, 0.1 * sg)
			a_l = Vector3(0.3 + 0.8 * sg, 0.0, -0.3 - 0.7 * sg)
			a_r = Vector3(0.2 + 0.6 * sg, 0.0, 0.3 + 0.5 * sg)
			rig_root.position.y -= 0.25 * sg
		_:
			pass
	# staff orb glows brighter while charging
	var glow_amt: float = 1.0 + 0.25 * sin(t * 5.0) + charge * 2.4 + _cast_glow * 2.0
	if orb != null:
		orb.scale = Vector3.ONE * (1.0 + charge * 0.55 + 0.08 * sin(t * 6.0))
		if orb_light != null:
			orb_light.light_energy = 1.4 + charge * 3.5 + _cast_glow * 3.0
	# orbit rune rings
	for ring in rune_rings:
		if ring != null:
			var br: Vector3 = ring.get_meta("base_rot")
			var sp: float = float(ring.get_meta("speed"))
			ring.rotation = Vector3(br.x + 0.18 * sin(t * 0.9 + float(ring.get_index())), t * sp, br.z + 0.15 * cos(t * 0.8 + float(ring.get_index())))
	body.position.y = lerpf(body.position.y, 1.35 + 0.05 * sin(t * 2.2), _k(delta, 7.0))
	_lerp_rot(body, body_rot, delta, 10.0)
	_lerp_rot(head, head_rot, delta, 10.0)
	_lerp_rot(arm_l, a_l, delta, 13.0)
	_lerp_rot(arm_r, a_r, delta, 13.0)
	_lerp_rot(weapon, w_rot, delta, 12.0)


func _animate_brute(delta: float, t: float, st: float, p: float) -> void:
	rig_root.rotation.x = lerp_angle(rig_root.rotation.x, 0.0, _k(delta, 7.0))
	rig_root.position.y = lerpf(rig_root.position.y, 0.0, _k(delta, 7.0))
	rig_root.scale = rig_root.scale.lerp(Vector3.ONE, _k(delta, 7.0))
	var bob: float = 0.06 * sin(t * 2.0)
	var body_rot := Vector3(0.14 + 0.03 * sin(t * 1.5), 0.0, 0.04 * sin(t * 1.2))
	var head_rot := Vector3(-0.12, 0.06 * sin(t * 0.9), 0.0)
	var a_l := Vector3(0.25 + 0.07 * sin(t * 1.9), 0.0, -0.38)
	var a_r := Vector3(0.32 - 0.06 * sin(t * 1.9), 0.0, 0.4)
	var l_l := Vector3(0.1, 0.0, 0.06)
	var l_r := Vector3(-0.1, 0.0, -0.06)
	var w_rot := Vector3(0.62 + 0.05 * sin(t * 2.0), 0.0, 0.1)
	if state == "chase" and game != null:
		var ph: float = t * 5.2
		var s: float = sin(ph)
		l_l = Vector3(s * 0.45 + 0.12, 0.0, 0.06)
		l_r = Vector3(-s * 0.45 + 0.12, 0.0, -0.06)
		a_l = Vector3(-s * 0.35 + 0.2, 0.0, -0.38)
		a_r = Vector3(s * 0.15 + 0.32, 0.0, 0.4)
		body_rot = Vector3(0.2, s * 0.1, 0.07 * s)
		bob = absf(s) * 0.09 - 0.05
	match state:
		"windup":
			var w: float = smoothstep(0.0, 1.0, p)
			body_rot = Vector3(0.14 + 0.25 * w, -0.25 * w, 0.05 * w)
			a_l = Vector3(0.3 + 0.9 * w, 0.0, -0.45)
			a_r = Vector3(0.35 + 2.3 * w, 0.0, 0.34)
			w_rot = Vector3(0.62 + 0.15 * w, 0.0, 0.05)
			head_rot = Vector3(-0.28 * w, 0.12 * w, 0.0)
			bob = 0.1 * w
		"strike":
			var s2: float = smoothstep(0.0, 0.6, p)
			body_rot = Vector3(0.35 + 0.5 * s2, 0.22 * s2, 0.0)
			a_l = Vector3(lerpf(1.2, 0.75, s2), 0.0, -0.3)
			a_r = Vector3(lerpf(2.65, 0.7, s2), 0.0, 0.24)
			w_rot = Vector3(lerpf(0.77, 0.8, s2), 0.0, 0.0)
			head_rot = Vector3(-0.1, 0.1 * s2, 0.0)
			bob = -0.3 * s2
		"recover":
			var r: float = smoothstep(0.0, 1.0, p)
			body_rot = Vector3(0.72 - 0.58 * r, 0.15 * (1.0 - r), 0.0)
			a_l = Vector3(0.8 - 0.55 * r, 0.0, -0.3)
			a_r = Vector3(0.72 - 0.4 * r, 0.0, 0.3)
			bob = -0.25 * (1.0 - r)
		"stagger":
			var sg: float = smoothstep(0.0, 0.2, p) * (1.0 - smoothstep(0.72, 1.0, p))
			body_rot = Vector3(0.14 + 0.42 * sg, 0.2 * sg, 0.12 * sg)
			head_rot = Vector3(-0.4 * sg, 0.15 * sg, 0.0)
			a_l = Vector3(0.25 + 0.95 * sg, 0.0, -0.4 - 0.5 * sg)
			a_r = Vector3(0.32 + 0.8 * sg, 0.0, 0.4 + 0.4 * sg)
			bob = -0.12 * sg
		_:
			pass
	body.position.y = lerpf(body.position.y, 1.96 + bob, _k(delta, 12.0))
	_lerp_rot(body, body_rot, delta, 10.0)
	_lerp_rot(head, head_rot, delta, 10.0)
	_lerp_rot(arm_l, a_l, delta, 12.0)
	_lerp_rot(arm_r, a_r, delta, 12.0)
	_lerp_rot(weapon, w_rot, delta, 12.0)
	_lerp_rot(leg_l, l_l, delta, 12.0)
	_lerp_rot(leg_r, l_r, delta, 12.0)
