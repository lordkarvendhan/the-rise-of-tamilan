extends Node3D
## YAIL — THE SUPREME SORCERER. Final boss: a colossal four-armed sorcerer-demon
## with three phases: the Supreme Sorcerer, the Frozen Tyrant, and the Avatar of the Abyss.

const FX = preload("res://scripts/fx.gd")
const DATA = preload("res://scripts/world_data.gd")

var game
var is_boss: bool = true
var is_finishable_kind: bool = false
var display_name: String = "YAIL — THE YALI GUARDIAN"
var radius: float = 3.45
var max_hp: float = 760.0
var hp: float = 760.0
var alive: bool = true
var active: bool = false
var defeated: bool = false
var finisher_done: bool = false
var phase: int = 1
var defeated_t: float = 0.0

var state: String = "dormant"
var state_t: float = 0.0
var state_dur: float = 1.0
var cooldown: float = 1.2
var pattern_i: int = 0
var age: float = 0.0
var flash: float = 0.0
var frozen_t: float = 0.0
var burn_t: float = 0.0
var burn_dps: float = 0.0
var burn_tick: float = 0.0
var burn_fx: CPUParticles3D
var poise: float = 0.0
var poise_max: float = 220.0
var did_summon: bool = false
var hit_done: bool = false
var cast_count: int = 0
var cast_timer: float = 0.0
var spiral_angle: float = 0.0
var hover: float = 4.35
var accent: Color = Color(0.72, 0.42, 1.0)
var accent2: Color = Color(1.0, 0.3, 0.62)
var target_accent: Color = Color(0.72, 0.42, 1.0)
var target_accent2: Color = Color(1.0, 0.3, 0.62)
var strafe_dir: float = 1.0
var strafe_t: float = 0.0
var _awaken_t: float = 0.0

# rig
var visual: Node3D
var rig_root: Node3D
var body: Node3D
var head: Node3D
var arm_ul: Node3D
var fore_ul: Node3D
var arm_ur: Node3D
var fore_ur: Node3D
var arm_ll: Node3D
var fore_ll: Node3D
var arm_lr: Node3D
var fore_lr: Node3D
var weapon: Node3D
var orb: MeshInstance3D
var orb_light: OmniLight3D
var wings: Node3D
var wing_l: Node3D
var wing_r: Node3D
var halo1: MeshInstance3D
var halo2: MeshInstance3D
var halo_root: Node3D
var orbit_root: Node3D
var shards: Array = []
var tendrils: Array = []
var claw_orbs: Array = []
var core: MeshInstance3D
var core_light: OmniLight3D
var base_ring: MeshInstance3D
var base_ring2: MeshInstance3D
var skin_mat: StandardMaterial3D
var armor_mat: StandardMaterial3D
var robe_mat: StandardMaterial3D
var trim_mat: StandardMaterial3D
var gold_mat: StandardMaterial3D
var accent_mat: StandardMaterial3D
var accent2_mat: StandardMaterial3D
var wing_mat: StandardMaterial3D
var halo_mat: StandardMaterial3D
var shard_mat: StandardMaterial3D
var bone_mat: StandardMaterial3D
var _flash_mats: Array = []
var wing_spread: float = 0.25
var _wing_boost: float = 0.0
var _dissolve_t: float = 0.0


func _ready() -> void:
	_build_rig()
	_build_aura()
	_set_palette(1, true)
	if game != null and game.fx_root != null:
		burn_fx = FX.make_particles(self, Vector3(0, 4.0, 0), Color(1.0, 0.45, 0.14), {
			"one_shot": false, "auto_free": false, "local_coords": false, "amount": 46, "lifetime": 0.8,
			"shape": "sphere", "radius": 2.2, "direction": Vector3.UP, "spread": 30.0,
			"gravity": Vector3(0, 2.2, 0), "speed_min": 1.2, "speed_max": 4.0, "scale_min": 0.2, "scale_max": 0.55,
			"color_end": Color(0.5, 0.05, 0.01, 0.0)
		})
		burn_fx.emitting = false


func _set_palette(p: int, instant: bool = false) -> void:
	match p:
		2:
			target_accent = Color(0.44, 0.82, 1.0)
			target_accent2 = Color(0.82, 0.96, 1.0)
		3:
			target_accent = Color(1.0, 0.3, 0.14)
			target_accent2 = Color(1.0, 0.78, 0.32)
		_:
			target_accent = Color(0.72, 0.42, 1.0)
			target_accent2 = Color(1.0, 0.3, 0.62)
	if instant:
		accent = target_accent
		accent2 = target_accent2
		_apply_color_state()


func _apply_color_state() -> void:
	if accent_mat != null:
		accent_mat.emission = accent
		accent_mat.albedo_color = accent * 0.5
		accent_mat.emission_energy_multiplier = 2.3
	if accent2_mat != null:
		accent2_mat.emission = accent2
		accent2_mat.albedo_color = accent2 * 0.5
		accent2_mat.emission_energy_multiplier = 2.6
	if core != null:
		core.material_override = FX.glow_mat(accent.lerp(accent2, 0.35), 3.2)
	if orb != null:
		orb.material_override = FX.glow_mat(accent2.lerp(Color.WHITE, 0.3), 3.4)
	if core_light != null:
		core_light.light_color = accent
	if orb_light != null:
		orb_light.light_color = accent2
	if halo_mat != null:
		halo_mat.albedo_color = Color(accent.r, accent.g, accent.b, 0.62)
	if shard_mat != null:
		shard_mat.albedo_color = Color(accent2.r, accent2.g, accent2.b, 0.85)
	if wing_mat != null:
		wing_mat.albedo_color = Color(accent.r * 0.8, accent.g * 0.8, accent2.b, 0.55)
	for o in claw_orbs:
		if o != null:
			o.material_override = FX.glow_mat(accent.lerp(accent2, 0.4), 2.8)
	if base_ring != null:
		base_ring.material_override = FX.additive_mat(accent, 0.55)
	if base_ring2 != null:
		base_ring2.material_override = FX.additive_mat(accent2, 0.42)


# ============================================================ procedural rig



func _try_attach_imported_model() -> void:
	var ML = load("res://scripts/model_loader.gd")
	if ML == null or visual == null:
		return
	var m = ML.try_attach(visual, "res://assets/models/yail.glb", 1.0, 180.0)
	if m != null:
		for c in visual.get_children():
			if c != m:
				c.visible = false
func _build_rig() -> void:
	visual = Node3D.new()
	visual.name = "Visual"
	visual.scale = Vector3.ONE * 1.5
	add_child(visual)
	rig_root = Node3D.new()
	rig_root.name = "RigRoot"
	rig_root.position.y = hover
	visual.add_child(rig_root)
	skin_mat = FX.mat(Color(0.25, 0.24, 0.39), 0.56, 0.12)
	armor_mat = FX.mat(Color(0.065, 0.06, 0.095), 0.38, 0.78)
	robe_mat = FX.mat(Color(0.045, 0.035, 0.075), 0.9)
	trim_mat = FX.mat(Color(0.17, 0.13, 0.25), 0.55, 0.45)
	gold_mat = FX.mat(Color(0.62, 0.5, 0.28), 0.32, 0.88)
	bone_mat = FX.mat(Color(0.74, 0.7, 0.6), 0.55)
	accent_mat = FX.mat(Color(0.4, 0.2, 0.6), 0.4, 0.2, accent, 2.2)
	accent2_mat = FX.mat(Color(0.5, 0.2, 0.4), 0.35, 0.15, accent2, 2.6)
	wing_mat = FX.additive_mat(accent, 0.55, true)
	halo_mat = FX.additive_mat(accent, 0.6)
	shard_mat = FX.additive_mat(accent2, 0.85)
	_flash_mats = [skin_mat, armor_mat, robe_mat]

	body = Node3D.new()
	body.name = "Body"
	rig_root.add_child(body)
	_build_lower_body()
	_build_torso()
	_build_arms()
	_build_head()
	_build_wings()
	_build_halo_and_orbit()

	core_light = OmniLight3D.new()
	core_light.light_color = accent
	core_light.light_energy = 2.8
	core_light.omni_range = 14.0
	core_light.shadow_enabled = false
	core_light.position = Vector3(0, 0.7, -1.2)
	body.add_child(core_light)


func _build_lower_body() -> void:
	# armoured girdle with hanging skull talismans
	FX.torus(body, 0.72, 0.96, Vector3(0, -0.32, 0), armor_mat, Vector3.ZERO, Vector3(1.05, 0.52, 0.9), "Girdle")
	FX.torus(body, 0.74, 0.84, Vector3(0, -0.28, 0), gold_mat, Vector3.ZERO, Vector3(1.08, 0.36, 0.92), "GirdleTrim")
	FX.sphere(body, 0.22, Vector3(0, -0.3, -0.78), gold_mat, Vector3(1, 1.1, 0.6), "BeltJewel")
	FX.sphere(body, 0.13, Vector3(0, -0.3, -0.9), FX.glow_mat(Color(1, 1, 1), 0.1), Vector3(1, 1.2, 0.5), "BeltJewelGlow")
	# long layered skirt of shadow cloth
	FX.cylinder(body, 0.7, 1.48, 2.35, Vector3(0, -1.4, 0), robe_mat, Vector3.ZERO, 14, "Skirt")
	FX.cylinder(body, 0.66, 1.2, 1.4, Vector3(0, -0.9, 0), trim_mat, Vector3.ZERO, 12, "SkirtArmor")
	for i in 8:
		var a: float = TAU * float(i) / 8.0 + 0.2
		var long: bool = i % 2 == 0
		var tip := Node3D.new()
		tip.name = "Tatter%d" % i
		body.add_child(tip)
		tip.position = Vector3(cos(a) * 1.18, -2.42, sin(a) * 1.18)
		tip.set_meta("angle", a)
		FX.cone(tip, 0.38 if long else 0.3, 1.55 if long else 1.1, Vector3(0, -0.5, 0), robe_mat if i % 2 == 0 else trim_mat, Vector3(PI, 0, 0), 6, "TatterCloth")
		FX.box(tip, Vector3(0.08, 0.5, 0.05), Vector3(0, -0.25, -0.3), accent_mat, Vector3.ZERO, "TatterRune")
		tendrils.append(tip)
	# front tabard with a great sigil of the abyss
	FX.box(body, Vector3(0.62, 1.9, 0.07), Vector3(0, -1.42, -1.12), robe_mat, Vector3(0.18, 0, 0), "Tabard")
	FX.torus(body, 0.2, 0.28, Vector3(0, -1.0, -1.28), accent_mat, Vector3(PI / 2.0 + 0.18, 0, 0), Vector3(1, 1.1, 0.5), "TabardSigil")
	FX.cylinder(body, 0.04, 0.06, 1.5, Vector3(0, -2.05, -1.3), gold_mat, Vector3(0.18, 0, 0), 6, "TabardRod")
	# dark root-like leg silhouettes within the robe
	for sx in [-1.0, 1.0]:
		FX.box(body, Vector3(0.3, 2.2, 0.34), Vector3(sx * 0.42, -1.55, 0.16), FX.mat(Color(0.03, 0.025, 0.055), 0.9), Vector3(0, 0, sx * 0.08), "LegShadow")


func _build_torso() -> void:
	# abdomen and layered cuirass
	FX.sphere(body, 0.62, Vector3(0, 0.06, 0.02), skin_mat, Vector3(1.08, 0.95, 0.88), "Abdomen", 14)
	FX.sphere(body, 0.9, Vector3(0, 0.62, 0.02), armor_mat, Vector3(1.26, 1.0, 0.88), "Chest", 16)
	FX.sphere(body, 0.54, Vector3(-0.4, 0.82, -0.42), armor_mat, Vector3(1.05, 0.8, 0.6), "PecL", 12)
	FX.sphere(body, 0.54, Vector3(0.4, 0.82, -0.42), armor_mat, Vector3(1.05, 0.8, 0.6), "PecR", 12)
	FX.box(body, Vector3(1.24, 0.1, 0.16), Vector3(0, 0.6, -0.72), gold_mat, Vector3(0.1, 0, 0), "ChestBar")
	FX.torus(body, 0.24, 0.32, Vector3(0, 0.68, -0.83), gold_mat, Vector3(PI / 2.0 + 0.08, 0, 0), Vector3(1, 1, 0.6), "CoreHousing")
	core = FX.sphere(body, 0.27, Vector3(0, 0.68, -0.86), FX.glow_mat(accent, 3.2), Vector3(1, 1, 0.6), "Core", 16)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# segmented spine ridge
	for i in 4:
		FX.cone(body, 0.17, 0.5, Vector3(0, 0.35 - i * 0.34, 0.72 + i * 0.03), armor_mat, Vector3(0.7 + i * 0.1, 0, 0), 6, "SpineSpike")
	# high gorget and shoulder yokes
	FX.torus(body, 0.34, 0.52, Vector3(0, 1.22, 0), trim_mat, Vector3.ZERO, Vector3(1.1, 0.55, 1.0), "Gorget")
	for sx in [-1.0, 1.0]:
		FX.sphere(body, 0.56, Vector3(sx * 1.28, 1.12, 0.0), armor_mat, Vector3(1.15, 0.82, 1.05), "Pauldron", 14)
		FX.sphere(body, 0.44, Vector3(sx * 1.5, 1.32, 0.0), trim_mat, Vector3(1.05, 0.72, 1.0), "PauldronTop", 12)
		FX.torus(body, 0.36, 0.48, Vector3(sx * 1.32, 1.12, 0.0), accent_mat, Vector3(0, 0, PI / 2.0), Vector3(1, 1.0, 0.9), "PauldronSigil")
		FX.cone(body, 0.2, 0.95, Vector3(sx * 1.72, 1.82, 0.06), armor_mat, Vector3(0.15, 0, sx * -0.62), 7, "PauldronSpike")
		FX.cone(body, 0.14, 0.7, Vector3(sx * 1.46, 1.78, 0.34), armor_mat, Vector3(0.55, 0, sx * -0.34), 6, "PauldronSpike2")
		FX.cone(body, 0.13, 0.62, Vector3(sx * 1.6, 1.68, -0.25), armor_mat, Vector3(-0.45, 0, sx * -0.4), 6, "PauldronSpike3")
	# necklace of iron beads
	for i in 7:
		var a: float = lerpf(-0.95, 0.95, float(i) / 6.0)
		FX.sphere(body, 0.075, Vector3(sin(a) * 0.62, 1.12 - cos(a) * 0.3, -0.56 - cos(a) * 0.1), accent_mat, Vector3.ONE, "Bead", 8)


func _build_arm(side: float, upper_y: float, upper_name: String, fore_name: String, lower: bool) -> Array:
	var size: float = 0.82 if not lower else 0.72
	var arm := Node3D.new()
	arm.name = upper_name
	body.add_child(arm)
	arm.position = Vector3(side * (1.34 if not lower else 1.12), upper_y, -0.02 if not lower else -0.12)
	FX.sphere(arm, 0.31, Vector3.ZERO, skin_mat, Vector3.ONE, "ShoulderBall", 12)
	FX.cylinder(arm, 0.25, 0.2, size, Vector3(0, -size * 0.5, 0), skin_mat, Vector3.ZERO, 10, "UpperArm")
	FX.torus(arm, 0.2, 0.27, Vector3(0, -size * 0.62, 0), armor_mat, Vector3.ZERO, Vector3(1, 0.5, 1), "Armlet")
	var fore := Node3D.new()
	fore.name = fore_name
	arm.add_child(fore)
	fore.position = Vector3(0, -size, 0)
	FX.sphere(fore, 0.25, Vector3.ZERO, armor_mat, Vector3.ONE, "Elbow", 10)
	FX.cylinder(fore, 0.22, 0.17, size + 0.05, Vector3(0, -(size + 0.05) * 0.5, 0), armor_mat, Vector3.ZERO, 10, "Forearm")
	FX.cylinder(fore, 0.17, 0.22, 0.36, Vector3(0, -size * 0.55, 0), skin_mat, Vector3.ZERO, 9, "Cuff")
	FX.torus(fore, 0.17, 0.23, Vector3(0, -size * 0.66, 0), accent_mat, Vector3.ZERO, Vector3(1, 0.5, 1), "BracerRune")
	FX.sphere(fore, 0.23, Vector3(0, -size - 0.2, 0), skin_mat, Vector3(1.0, 0.92, 1.15), "Hand", 10)
	for c in 3:
		FX.cone(fore, 0.065, 0.36, Vector3(-0.13 + c * 0.13, -size - 0.46, -0.06), armor_mat, Vector3(0.2, 0, (c - 1) * 0.16), 5, "Claw")
	return [arm, fore]


func _build_arms() -> void:
	var a1: Array = _build_arm(-1.0, 0.82, "ArmUL", "ForeUL", false)
	arm_ul = a1[0]; fore_ul = a1[1]
	var a2: Array = _build_arm(1.0, 0.82, "ArmUR", "ForeUR", false)
	arm_ur = a2[0]; fore_ur = a2[1]
	var a3: Array = _build_arm(-1.0, 0.24, "ArmLL", "ForeLL", true)
	arm_ll = a3[0]; fore_ll = a3[1]
	var a4: Array = _build_arm(1.0, 0.24, "ArmLR", "ForeLR", true)
	arm_lr = a4[0]; fore_lr = a4[1]
	# claw orbs hovering over the lower hands
	for i in 2:
		var fore: Node3D = fore_ll if i == 0 else fore_lr
		var o: MeshInstance3D = FX.sphere(fore, 0.22, Vector3(0, -1.22, -0.1), FX.glow_mat(accent, 2.8), Vector3.ONE, "ClawOrb", 12)
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		claw_orbs.append(o)
	# serpent tail (yali) + magical core (keep names for animation references)
	weapon = Node3D.new()
	weapon.name = "SerpentTail"
	body.add_child(weapon)
	weapon.position = Vector3(0, -0.2, 0.9)
	FX.cylinder(weapon, 0.18, 0.12, 1.2, Vector3(0, 0.1, 0.6), skin_mat, Vector3(1.2, 0, 0), 10, "TailA")
	FX.cylinder(weapon, 0.12, 0.08, 1.0, Vector3(0, -0.45, 1.45), skin_mat, Vector3(1.55, 0, 0), 10, "TailB")
	FX.cylinder(weapon, 0.08, 0.04, 0.9, Vector3(0, -0.95, 2.0), skin_mat, Vector3(1.85, 0, 0), 10, "TailC")
	FX.cone(weapon, 0.12, 0.45, Vector3(0, -1.35, 2.45), accent2_mat, Vector3(2.0, 0, 0), 6, "TailTip")
	orb = FX.sphere(weapon, 0.28, Vector3(0, 0.35, 0.55), FX.glow_mat(accent2, 3.0), Vector3.ONE, "CoreOrb", 14)
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	orb_light = OmniLight3D.new()
	orb_light.light_color = accent2
	orb_light.light_energy = 2.0
	orb_light.omni_range = 8.0
	orb_light.shadow_enabled = false
	orb_light.position = Vector3(0, 0.35, 0.55)
	weapon.add_child(orb_light)


func _build_head() -> void:
	head = Node3D.new()
	head.name = "Head"
	body.add_child(head)
	head.position = Vector3(0, 1.86, -0.12)
	FX.cylinder(head, 0.28, 0.36, 0.42, Vector3(0, -0.28, 0.02), skin_mat, Vector3.ZERO, 10, "Neck")
	FX.sphere(head, 0.5, Vector3(0, 0.14, 0), skin_mat, Vector3(0.94, 1.1, 0.98), "Skull", 18)
	# gaunt cheekbones and heavy jaw
	FX.sphere(head, 0.28, Vector3(0, -0.18, -0.28), skin_mat, Vector3(1.18, 0.78, 0.85), "Jaw", 12)
	FX.sphere(head, 0.2, Vector3(0, -0.34, -0.36), armor_mat, Vector3(1.15, 0.6, 0.7), "ChinGuard")
	FX.box(head, Vector3(0.38, 0.11, 0.12), Vector3(0, -0.25, -0.49), FX.mat(Color(0.035, 0.02, 0.035), 0.75), Vector3(0.12, 0, 0), "Mouth")
	for i in 7:
		var fx_: float = -0.16 + i * 0.053
		FX.cone(head, 0.028, 0.17, Vector3(fx_, -0.2, -0.52), FX.glow_mat(Color(0.85, 0.9, 1.0), 0.45), Vector3(PI, 0, 0), 4, "FangTop")
		FX.cone(head, 0.022, 0.11, Vector3(fx_ + 0.025, -0.29, -0.505), FX.glow_mat(Color(0.8, 0.86, 1.0), 0.35), Vector3(0, 0, 0), 4, "FangBottom")
	for sx in [-1.0, 1.0]:
		FX.sphere(head, 0.105, Vector3(sx * 0.2, 0.2, -0.43), FX.glow_mat(Color(1, 1, 1), 0.1), Vector3(1.55, 0.58, 0.5), "EyeSocket", 10)
		FX.sphere(head, 0.065, Vector3(sx * 0.2, 0.2, -0.475), FX.glow_mat(accent2, 4.2), Vector3(1.8, 0.62, 0.5), "EyeGlow", 10)
		FX.box(head, Vector3(0.32, 0.085, 0.14), Vector3(sx * 0.21, 0.35, -0.43), armor_mat, Vector3(0, 0, sx * -0.42), "BrowRidge")
		FX.box(head, Vector3(0.07, 0.26, 0.1), Vector3(sx * 0.11, 0.39, -0.47), armor_mat, Vector3(0, 0, sx * -0.18), "BrowSpike")
		FX.torus(head, 0.13, 0.17, Vector3(sx * 0.47, 0.02, 0.0), gold_mat, Vector3(0, 0, PI / 2.0), Vector3(1, 0.9, 1), "EarRing")
		FX.torus(head, 0.17, 0.2, Vector3(sx * 0.47, -0.2, 0.0), gold_mat, Vector3(0, 0, PI / 2.0), Vector3(1, 0.9, 1), "EarRing2")
		# great swept horns
		FX.cone(head, 0.15, 0.85, Vector3(sx * 0.48, 0.46, 0.04), armor_mat, Vector3(0.18, 0, sx * -0.85), 7, "HornBase")
		FX.cone(head, 0.1, 0.85, Vector3(sx * 0.98, 0.78, 0.02), armor_mat, Vector3(0.25, 0, sx * -0.35), 7, "HornMid")
		FX.cone(head, 0.06, 0.75, Vector3(sx * 1.26, 1.14, -0.02), accent2_mat, Vector3(-0.1, 0, sx * 0.25), 6, "HornTip")
		# elephant tusks (yali)
		FX.cone(head, 0.09, 0.75, Vector3(sx * 0.34, -0.12, -0.45), bone_mat, Vector3(0.45, 0, sx * 0.35), 6, "Tusk")
		FX.cone(head, 0.05, 0.35, Vector3(sx * 0.52, -0.28, -0.62), bone_mat, Vector3(0.7, 0, sx * 0.5), 5, "TuskTip")
	# third eye, vertical, on the brow
	FX.sphere(head, 0.085, Vector3(0, 0.43, -0.455), FX.glow_mat(accent, 4.0), Vector3(0.55, 1.45, 0.4), "ThirdEye", 10)
	FX.torus(head, 0.11, 0.14, Vector3(0, 0.43, -0.44), gold_mat, Vector3(0, 0, 0), Vector3(0.7, 1.2, 0.5), "ThirdEyeRim")
	# crown: five great iron-gold prongs
	for i in 5:
		var a: float = (i - 2) * 0.36
		var h: float = 1.25 - absf(i - 2) * 0.2
		FX.cone(head, 0.115, h, Vector3(sin(a) * 0.4, 0.68 + h * 0.34, -0.06 - cos(a) * 0.12), armor_mat, Vector3(-0.1, 0, -a * 0.75), 6, "CrownProng")
		FX.sphere(head, 0.085, Vector3(sin(a) * 0.4, 0.62, -0.22 - absf(a) * 0.06), accent2_mat if i == 2 else accent_mat, Vector3.ONE, "CrownJewel", 8)
	FX.torus(head, 0.36, 0.46, Vector3(0, 0.56, -0.04), gold_mat, Vector3.ZERO, Vector3(1, 0.42, 1), "CrownBand")
	# yali trunk (elephant trait)
	var trunk := Node3D.new()
	trunk.name = "Trunk"
	head.add_child(trunk)
	trunk.position = Vector3(0, -0.18, -0.62)
	FX.cylinder(trunk, 0.16, 0.11, 0.55, Vector3(0, -0.18, -0.18), skin_mat, Vector3(0.75, 0, 0), 10, "TrunkA")
	FX.cylinder(trunk, 0.11, 0.08, 0.48, Vector3(0, -0.48, -0.42), skin_mat, Vector3(1.05, 0, 0), 10, "TrunkB")
	FX.cylinder(trunk, 0.08, 0.06, 0.38, Vector3(0, -0.74, -0.72), skin_mat, Vector3(1.35, 0, 0), 10, "TrunkC")
	FX.sphere(trunk, 0.09, Vector3(0, -0.9, -0.88), skin_mat, Vector3(1.1,0.8,1.2), "TrunkTip", 10)
	# wild mane (lion trait)
	var hair_mat := FX.mat(Color(0.78, 0.56, 0.22), 0.7, 0.05, Color(0.8, 0.35, 0.1), 0.2)
	for i in 12:
		var a2: float = (i - 5.5) * 0.24
		var len_: float = 1.2 + (1.0 - absf(i - 5.5) / 5.5) * 0.8
		FX.cone(head, 0.18, len_, Vector3(sin(a2) * 0.48, 0.2 - len_ * 0.28, 0.18 + absf(a2) * 0.10), hair_mat, Vector3(PI - 0.45, 0, -a2 * 0.9), 6, "Mane")
	for i in 6:
		var a3: float = (i - 2.5) * 0.35
		FX.cone(head, 0.14, 0.9, Vector3(sin(a3) * 0.3, 0.65, 0.05 + absf(a3)*0.06), hair_mat, Vector3(-0.8, 0, -a3*0.6), 6, "CrownMane")


func _build_wings() -> void:
	wings = Node3D.new()
	wings.name = "Wings"
	body.add_child(wings)
	wings.position = Vector3(0, 0.95, 0.42)
	wing_l = Node3D.new()
	wing_l.name = "WingL"
	wings.add_child(wing_l)
	wing_r = Node3D.new()
	wing_r.name = "WingR"
	wings.add_child(wing_r)
	for side in [-1.0, 1.0]:
		var w: Node3D = wing_l if side < 0 else wing_r
		# wing arm bones
		FX.cylinder(w, 0.15, 0.1, 1.7, Vector3(side * 0.78, 0.36, 0.0), armor_mat, Vector3(0, 0, side * -0.72), 7, "WingBoneA")
		FX.cylinder(w, 0.1, 0.06, 2.1, Vector3(side * 2.1, 1.1, 0.0), armor_mat, Vector3(0, 0, side * -0.35), 7, "WingBoneB")
		# membrane: a fan of long spectral feathers
		for i in 7:
			var k: float = float(i) / 6.0
			var feather_len: float = lerpf(3.4, 1.6, absf(k - 0.25) * 1.25)
			var ang: float = lerpf(0.15, 1.15, k) + 0.4
			var px: float = side * (0.7 + k * 2.5)
			var py: float = 0.55 + k * 1.05
			var mat_f: StandardMaterial3D = FX.additive_mat(accent if i % 2 == 0 else accent2, 0.32 + 0.16 * (1.0 - k), true)
			mat_f.vertex_color_use_as_albedo = false
			mat_f.cull_mode = BaseMaterial3D.CULL_DISABLED
			var feather: MeshInstance3D = FX.cone(w, 0.34 + 0.2 * (1.0 - k), feather_len, Vector3(px + side * sin(k) * feather_len * 0.3, py + cos(k) * feather_len * 0.36, 0.16 + k * 0.12), mat_f, Vector3(0.25, 0, side * (ang - 0.3)), 5, "Feather")
			feather.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# trailing tatters
		for j in 3:
			var tm: StandardMaterial3D = FX.additive_mat(accent.lerp(accent2, 0.5), 0.24, false)
			tm.cull_mode = BaseMaterial3D.CULL_DISABLED
			var tail_m: MeshInstance3D = FX.cone(w, 0.28, 2.2 - j * 0.35, Vector3(side * (1.2 + j * 0.55), -0.9 - j * 0.2, 0.2), tm, Vector3(2.6, 0, side * (0.25 + j * 0.2)), 5, "WingTatter")
			tail_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_halo_and_orbit() -> void:
	halo_root = Node3D.new()
	halo_root.name = "HaloRoot"
	body.add_child(halo_root)
	halo_root.position = Vector3(0, 1.6, 0.75)
	halo1 = FX.torus(halo_root, 1.55, 1.64, Vector3.ZERO, halo_mat, Vector3(0.12, 0, 0), Vector3(1.25, 1.25, 1.0), "HaloOuter")
	halo1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo2 = FX.torus(halo_root, 1.08, 1.14, Vector3.ZERO, halo_mat, Vector3(PI / 2.0 - 0.25, 0, 0.3), Vector3(1.3, 1.3, 1.0), "HaloInner")
	halo2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# floating rune shards orbiting the body
	orbit_root = Node3D.new()
	orbit_root.name = "Orbit"
	body.add_child(orbit_root)
	orbit_root.position = Vector3(0, 0.8, 0)
	for i in 8:
		var a: float = TAU * float(i) / 8.0
		var s: MeshInstance3D = FX.box(orbit_root, Vector3(0.13, 0.52, 0.13), Vector3(cos(a) * 2.1, sin(a * 2.0) * 0.4, sin(a) * 2.1), shard_mat, Vector3(0, -a, 0.3), "Shard")
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shards.append(s)
	# crown of floating crown-shards around the head, slowly rotating
	orbit_root.set_meta("shard_angles", range(8))


func _build_aura() -> void:
	# ground rings under the hovering titan (world space, parented to boss root)
	base_ring = FX.torus(self, 2.7, 3.02, Vector3(0, 0.09, 0), FX.additive_mat(accent, 0.55), Vector3.ZERO, Vector3(1, 0.4, 1), "BaseRing")
	base_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base_ring2 = FX.torus(self, 1.6, 1.82, Vector3(0, 0.11, 0), FX.additive_mat(accent2, 0.42), Vector3.ZERO, Vector3(1, 0.4, 1), "BaseRing2")
	base_ring2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if game != null and game.fx_root != null:
		# ambient dark motes rising from the robe
		FX.make_particles(self, Vector3(0, 2.0, 0), accent, {
			"one_shot": false, "auto_free": false, "local_coords": false, "amount": 42, "lifetime": 3.2,
			"shape": "sphere", "radius": 2.8, "direction": Vector3.UP, "spread": 60.0,
			"gravity": Vector3(0, 0.6, 0), "speed_min": 0.3, "speed_max": 1.2, "scale_min": 0.08, "scale_max": 0.24,
			"damping_min": 0.3, "damping_max": 0.8, "color_end": Color(accent.r, accent.g, accent.b, 0.0)
		})


# ============================================================ combat API

func forward_dir() -> Vector3:
	return Vector3(-sin(rotation.y), 0.0, -cos(rotation.y))


func get_center() -> Vector3:
	return global_position + Vector3(0, 3.6, 0)


func can_finish() -> bool:
	return defeated and not finisher_done


func is_targetable() -> bool:
	return active and alive and not defeated and state != "phase_transition"


func is_alive_enemy() -> bool:
	return alive and active and not defeated


func wake_up() -> void:
	if state == "dormant" or state == "awaken":
		state = "awaken"
		state_t = 0.0
		state_dur = 3.4
		active = false
		_awaken_t = 0.0
		_wing_boost = 1.0


func begin_fight() -> void:
	active = true
	state = "intro_roar"
	state_t = 0.0
	state_dur = 1.6
	cooldown = 1.4
	pattern_i = 0
	hit_done = false
	_wing_boost = 1.0


func take_damage(amount: float, source_pos: Vector3, opts: Dictionary = {}) -> float:
	if not alive or not active or defeated:
		return 0.0
	if state == "phase_transition" or state == "awaken" or state == "intro_roar":
		return 0.0
	var mult: float = 1.0
	if frozen_t > 0.0:
		mult *= 1.2
	if phase == 3:
		mult *= 0.9
	var dmg: float = minf(amount * mult, hp)
	hp -= dmg
	flash = 1.0
	poise += float(opts.get("stagger", 0.0)) * 0.55 + dmg * 0.18
	if float(opts.get("burn", 0.0)) > 0.0:
		burn_t = maxf(burn_t, 5.0)
		burn_dps = maxf(burn_dps, float(opts["burn"]) * 0.4)
		if burn_fx != null:
			burn_fx.emitting = true
	if float(opts.get("freeze", 0.0)) > 0.0:
		frozen_t = maxf(frozen_t, float(opts["freeze"]) * 0.42)
	if hp <= 0.0:
		hp = 0.0
		_defeat(source_pos)
		return dmg
	# phase thresholds
	if phase == 1 and hp <= max_hp * 0.66:
		_enter_phase(2)
	elif phase == 2 and hp <= max_hp * 0.33:
		_enter_phase(3)
	elif state != "phase_transition" and poise >= poise_max and state != "staggered":
		poise = 0.0
		state = "staggered"
		state_t = 0.0
		state_dur = 1.6
		hit_done = false
		cast_count = 0
		if game != null:
			game.play_sfx("roar", -4.0)
			game.add_shake(0.35)
			if game.fx_root != null:
				FX.ring(game.fx_root, Vector3(position.x, 0.12, position.z), accent2, 1.5, 6.5, 0.6, 1.4, 0.22)
	return dmg


func take_finisher(hero_ref) -> void:
	if finisher_done or not defeated:
		return
	finisher_done = true
	_dissolve_t = 0.0
	if game != null:
		game.on_boss_executed(self)
		var fxr = game.fx_root
		if fxr != null:
			# Yail is defeated (not killed) and bestows the sacred Vel
			FX.ring(fxr, Vector3(position.x, 0.15, position.z), Color(1.0, 0.86, 0.5), 2.0, 16.0, 1.0, 2.0, 0.28)
			FX.ring(fxr, Vector3(position.x, 0.15, position.z), Color(0.7, 1.0, 0.8), 1.5, 10.0, 0.8, 1.4, 0.2)
			FX.pillar(fxr, Vector3(position.x, 0.05, position.z), Color(1.0, 0.85, 0.35), 2.2, 16.0, 1.4, 0.0, 0.9)
			FX.burst(fxr, Vector3(position.x, 3.0, position.z), Color(1.0, 0.9, 0.55), {"amount": 70, "speed_min": 2.0, "speed_max": 8.0, "scale_min": 0.1, "scale_max": 0.3, "lifetime": 1.4, "gravity": Vector3(0, 1.0, 0), "shape": "sphere", "radius": 2.0, "color_end": Color(1.0, 0.8, 0.3, 0.0)})
		game.add_shake(0.6)
		game.play_sfx("power_unlock", 0.0)


func _enter_phase(p: int) -> void:
	phase = p
	state = "phase_transition"
	state_t = 0.0
	state_dur = 3.0
	hit_done = false
	cast_count = 0
	poise = 0.0
	burn_t = 0.0
	frozen_t = 0.0
	if burn_fx != null:
		burn_fx.emitting = false
	_wing_boost = 1.0
	_set_palette(p)
	if game != null:
		game.on_boss_phase(self, p)
		game.play_sfx("boss_phase", 0.0)
		game.add_shake(0.9)
		var fxr = game.fx_root
		if fxr != null:
			var col: Color = target_accent
			FX.ring(fxr, Vector3(position.x, 0.15, position.z), col, 2.0, 20.0, 1.1, 1.8, 0.28)
			FX.ring(fxr, Vector3(position.x, 0.15, position.z), target_accent2, 1.2, 13.0, 0.85, 1.6, 0.2, false, 0.12)
			FX.pillar(fxr, Vector3(position.x, 0.05, position.z), col, 3.4, 18.0, 1.2, 0.0, 0.8)
			FX.burst(fxr, Vector3(position.x, 4.0, position.z), col.lerp(Color.WHITE, 0.2), {"amount": 90, "speed_min": 4.0, "speed_max": 15.0, "scale_min": 0.1, "scale_max": 0.3, "lifetime": 1.4, "gravity": Vector3.ZERO, "shape": "sphere", "radius": 2.6, "color_end": Color(col.r, col.g, col.b, 0.0)})
			if p == 3:
				FX.spikes(fxr, Vector3(0, 0.04, -44.0), "ice", 14, 5.0, 15.5, 9191)
				game.spawn_enemy("rakshasa", Vector3(-6.0, 0, -47.0), false, true)
				game.spawn_enemy("rakshasa", Vector3(6.0, 0, -47.0), false, true)


func _defeat(source_pos: Vector3) -> void:
	hp = 0.0
	alive = false
	defeated = true
	active = false
	state = "defeated"
	defeated_t = 0.0
	burn_t = 0.0
	frozen_t = 0.0
	if burn_fx != null:
		burn_fx.emitting = false
	if game != null:
		game.on_boss_defeated(self)
		game.play_sfx("boss_phase", 0.0)
		game.add_shake(1.1)
		var fxr = game.fx_root
		if fxr != null:
			FX.ring(fxr, Vector3(position.x, 0.15, position.z), Color(0.85, 0.9, 1.0), 1.5, 24.0, 1.3, 2.0, 0.3)
			FX.pillar(fxr, Vector3(position.x, 0.05, position.z), Color(0.85, 0.9, 1.0), 3.6, 20.0, 1.4, 0.0, 0.85)
			FX.burst(fxr, Vector3(position.x, 4.2, position.z), Color(0.8, 0.85, 1.0), {"amount": 110, "speed_min": 4.0, "speed_max": 17.0, "scale_min": 0.1, "scale_max": 0.34, "lifetime": 1.6, "gravity": Vector3(0, -1.0, 0), "shape": "sphere", "radius": 2.4, "color_end": Color(0.7, 0.8, 1.0, 0.0)})


func apply_burn(delta: float) -> void:
	if burn_t <= 0.0:
		return
	burn_t -= delta
	burn_tick -= delta
	if burn_tick <= 0.0 and active and alive and state != "phase_transition":
		burn_tick = 0.5
		var dmg: float = minf(burn_dps * 0.5, hp)
		if dmg > 0.0:
			hp -= dmg
			flash = maxf(flash, 0.45)
			if game != null and game.has_method("on_boss_dot"):
				game.on_boss_dot(self, dmg, Color(1.0, 0.45, 0.14))
			if hp <= 0.0:
				hp = 0.0
				_defeat(global_position + Vector3(0, 0, 1.0))
				return
			if phase == 1 and hp <= max_hp * 0.66:
				_enter_phase(2)
			elif phase == 2 and hp <= max_hp * 0.33:
				_enter_phase(3)
	if burn_t <= 0.0 and burn_fx != null:
		burn_fx.emitting = false


# ============================================================ AI loop

func _physics_process(delta: float) -> void:
	age += delta
	flash = maxf(0.0, flash - delta * 4.5)
	_update_colors(delta)
	if not alive:
		defeated_t += delta
		if finisher_done:
			_dissolve_t += delta
		_animate(delta)
		return
	apply_burn(delta)
	if not alive:
		_animate(delta)
		return
	if frozen_t > 0.0:
		frozen_t = maxf(0.0, frozen_t - delta)
	if not active:
		if state == "awaken":
			state_t += delta
			if state_t >= state_dur:
				state = "ready"
				state_t = 0.0
		_animate(delta)
		return
	if game == null:
		_animate(delta)
		return
	if not game.is_play_active():
		_animate(delta)
		return
	poise = maxf(0.0, poise - delta * 5.0)
	var slow: float = 0.55 if frozen_t > 0.0 else 1.0
	state_t += delta * (slow if state in ["drift", "cast", "orbs", "spiral", "recover", "intro_roar"] else 1.0)
	var hero_pos: Vector3 = game.get_hero_position()
	var to_hero := Vector3(hero_pos.x - position.x, 0.0, hero_pos.z - position.z)
	var dist: float = maxf(0.001, to_hero.length())
	var dir_to_hero: Vector3 = to_hero / dist
	var desired_yaw: float = atan2(-dir_to_hero.x, -dir_to_hero.z)
	match state:
		"intro_roar":
			_face_yaw(desired_yaw, delta, 2.5)
			if state_t >= state_dur:
				_set_state("drift", 0.0)
				cooldown = 1.0
		"drift":
			_drift(delta, dir_to_hero, dist, desired_yaw)
		"orbs", "spiral":
			_face_yaw(desired_yaw, delta, 2.8)
			_do_orbs(delta, hero_pos, state == "spiral")
			if state_t >= state_dur:
				_set_state("recover", _recover_dur())
		"staff_sweep":
			_face_yaw(desired_yaw, delta, 1.6)
			_do_staff_sweep(hero_pos, dist)
			if state_t >= state_dur:
				_set_state("recover", _recover_dur())
		"meteors":
			_face_yaw(desired_yaw, delta, 2.2)
			_do_meteors(delta, hero_pos)
			if state_t >= state_dur:
				_set_state("recover", _recover_dur())
		"slam":
			_face_yaw(desired_yaw, delta, 2.0)
			_do_slam(hero_pos, dist)
			if state_t >= state_dur:
				_set_state("recover", _recover_dur())
		"summon":
			_face_yaw(desired_yaw, delta, 2.0)
			_do_summon()
			if state_t >= state_dur:
				_set_state("recover", _recover_dur())
		"recover":
			_face_yaw(desired_yaw, delta, 2.5)
			if state_t >= state_dur:
				_set_state("drift", 0.0)
		"staggered":
			if state_t >= state_dur:
				_set_state("drift", 0.0)
				cooldown = 0.9
		"phase_transition":
			if state_t >= state_dur:
				if phase == 2 and hp <= max_hp * 0.33:
					_enter_phase(3)
				else:
					_set_state("recover", 0.65)
					cooldown = 0.7
		_:
			_set_state("drift", 0.0)
			cooldown = 0.9
	_animate(delta)


func _set_state(s: String, dur: float) -> void:
	state = s
	state_t = 0.0
	state_dur = dur
	hit_done = false
	cast_count = 0
	cast_timer = 0.35


func _recover_dur() -> float:
	return [0.0, 0.55, 0.46, 0.38][phase]


func _face_yaw(target_yaw: float, delta: float, rate: float) -> void:
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(rate * delta, 0.0, 1.0))


func _drift(delta: float, dir_to_hero: Vector3, dist: float, desired_yaw: float) -> void:
	_face_yaw(desired_yaw, delta, 2.2)
	cooldown -= delta
	strafe_t -= delta
	if strafe_t <= 0.0:
		strafe_t = randf_range(2.0, 4.0)
		strafe_dir = -strafe_dir if randf() > 0.3 else strafe_dir
	var ideal: float = [0.0, 9.0, 7.8, 6.8][phase]
	var radial: Vector3 = Vector3.ZERO
	if dist > ideal + 1.5:
		radial = dir_to_hero
	elif dist < ideal - 1.5:
		radial = -dir_to_hero
	var side := Vector3(-dir_to_hero.z, 0.0, dir_to_hero.x) * strafe_dir * 0.85
	var sp: float = [0.0, 2.5, 3.0, 3.5][phase] * (0.55 if frozen_t > 0.0 else 1.0)
	var next: Vector3 = position + (radial + side) * sp * delta
	next.x = clampf(next.x, -8.5, 8.5)
	next.z = clampf(next.z, -53.0, -35.0)
	next.y = 0.0
	position = next
	if cooldown <= 0.0:
		_choose_attack(dist)


func _choose_attack(dist: float) -> void:
	var seq: Array
	match phase:
		1: seq = ["orbs", "staff_sweep", "orbs", "summon", "staff_sweep", "orbs", "staff_sweep"]
		2: seq = ["meteors", "staff_sweep", "orbs", "slam", "meteors", "orbs", "staff_sweep", "slam"]
		_: seq = ["spiral", "meteors", "slam", "spiral", "staff_sweep", "summon", "meteors", "spiral", "slam"]
	var pick: String = seq[pattern_i % seq.size()]
	pattern_i += 1
	if pick == "summon" and (did_summon or phase == 2):
		pick = "spiral" if phase == 3 else "orbs"
	if dist > 13.5 and pick in ["staff_sweep", "slam"]:
		pick = "spiral" if phase == 3 else "meteors" if phase == 2 else "orbs"
	match pick:
		"orbs":
			_set_state("orbs", 0.55 + [0, 4, 5, 6][phase] * [0.0, 0.2, 0.17, 0.15][phase] + 0.3)
			cast_timer = 0.35
			var hp: Vector3 = game.get_hero_position() + Vector3(0, 1.1, 0)
			_ring_at(3.2, [0, 1.0, 0.9, 0.8][phase], accent, 6.0)
			play_sfx("cast_charge", -5.0)
		"spiral":
			_set_state("spiral", 9 * 0.145 + 0.55)
			cast_timer = 0.3
			spiral_angle = randf() * TAU
			_ring_at(3.5, 1.0, accent, 7.0)
			play_sfx("cast_charge", -4.0)
		"staff_sweep":
			_set_state("staff_sweep", [0.0, 1.35, 1.15, 0.95][phase])
			_ring_at(10.6, 0.55, accent2, 9.0, true)
			play_sfx("enemy_windup", -3.0)
		"meteors":
			_set_state("meteors", 2.9)
			cast_timer = 0.55
			play_sfx("cast_charge", -4.0)
		"slam":
			_set_state("slam", [0.0, 1.8, 1.6, 1.35][phase])
			_ring_at(9.0, 0.65, accent2, 10.5)
			play_sfx("enemy_windup", -2.0)
		"summon":
			_set_state("summon", 2.1)
			play_sfx("summon", -2.0)
		_:
			_set_state("drift", 0.0)
			cooldown = 1.0


func _ring_at(end_radius: float, dur: float, col: Color, thickness: float = 6.0, warn: bool = false) -> void:
	if game != null and game.fx_root != null:
		FX.ring(game.fx_root, Vector3(position.x, 0.1, position.z), col, 1.2, end_radius, dur, 1.0 if warn else 1.25, thickness * 0.02)


func _do_orbs(delta: float, hero_pos: Vector3, spiral: bool) -> void:
	cast_timer -= delta
	if cast_timer > 0.0:
		return
	if spiral:
		if cast_count >= 9:
			return
		cast_timer = 0.145
		spiral_angle += 0.38
		for s in [-1.0, 1.0]:
			_fire_orb(hero_pos, spiral_angle * s + (0.1 * cast_count), 1.0, 0.58)
		cast_count += 1
	else:
		var count: int = [0, 3, 4, 4][phase]
		if cast_count >= count:
			return
		cast_timer = [0.0, 0.2, 0.17, 0.15][phase]
		var fan: float = 0.0 if phase == 1 else (0.16 if cast_count % 2 == 0 else -0.16)
		_fire_orb(hero_pos, fan + randf_range(-0.035, 0.035), 1.0, 0.55 + 0.03 * phase)
		cast_count += 1


func _fire_orb(hero_pos: Vector3, fan: float, speed_mult: float = 1.0, size: float = 0.58) -> void:
	if game == null:
		return
	var fwd: Vector3 = forward_dir()
	var from: Vector3 = global_position + fwd * 2.8 + Vector3(0, 4.5, 0) + fwd.cross(Vector3.UP) * 0.9
	var target: Vector3 = Vector3(hero_pos.x, hero_pos.y + 1.15, hero_pos.z)
	var dir: Vector3 = (target - from).normalized().rotated(Vector3.UP, fan)
	var sp: float = (9.0 + phase * 1.0) * speed_mult
	var dmg: float = [0.0, 8.0, 10.0, 12.0][phase]
	var opts: Dictionary = {}
	if phase == 3:
		opts["wave_amp"] = 0.8
		opts["wave_freq"] = 4.8
	game.spawn_enemy_orb(self, from, dir * sp, dmg, accent.lerp(accent2, 0.35), size, 7.5, opts)
	play_sfx("orb_fire", -9.0)
	if game.fx_root != null:
		FX.burst(game.fx_root, from, accent2, {"amount": 10, "speed_min": 0.5, "speed_max": 2.5, "scale_min": 0.08, "scale_max": 0.2, "lifetime": 0.4, "gravity": Vector3.ZERO})


func _do_staff_sweep(hero_pos: Vector3, dist: float) -> void:
	if hit_done:
		return
	if state_t >= state_dur * 0.55:
		hit_done = true
		if game.fx_root != null:
			var c := Vector3(position.x, 0.14, position.z)
			FX.ring(game.fx_root, c, accent2, 1.5, 11.0, 0.42, 1.7, 0.24)
			FX.ring(game.fx_root, c, accent, 0.8, 8.0, 0.34, 1.3, 0.16, false, 0.04)
			FX.ring(game.fx_root, c + Vector3(0, 0.08, 0), accent, 1.0, 7.0, 0.4, 1.1, 0.16, true, 0.0, 0.4)
			FX.burst(game.fx_root, Vector3(position.x, 1.0, position.z), accent2, {"amount": 46, "speed_min": 5.0, "speed_max": 14.0, "scale_min": 0.1, "scale_max": 0.28, "lifetime": 0.7, "gravity": Vector3(0, -1.0, 0), "shape": "sphere", "radius": 2.2})
		play_sfx("boss_wave", -2.0)
		game.add_shake(0.6)
		if dist <= 10.8:
			game.damage_hero([0.0, 10.0, 12.0, 14.0][phase], position, 10.0, "boss_sweep")


func _do_meteors(delta: float, hero_pos: Vector3) -> void:
	cast_timer -= delta
	if cast_timer > 0.0:
		return
	var total: int = 7 if phase == 3 else 5
	if cast_count >= total:
		return
	cast_timer = 0.21
	var target: Vector2
	if cast_count == 0:
		target = Vector2(hero_pos.x, hero_pos.z)
	else:
		var ang: float = randf() * TAU
		var rr: float = randf_range(2.2, 8.0 if phase == 3 else 6.5)
		target = Vector2(hero_pos.x + cos(ang) * rr, hero_pos.z + sin(ang) * rr)
	target.x = clampf(target.x, -14.5, 14.5)
	target.y = clampf(target.y, -61.0, -27.0)
	var r: float = 2.75 if phase == 2 else 2.55
	var pos := Vector3(target.x, 0.0, target.y)
	FX.delayed_blast(game.fx_root, game, pos, r, 1.15, [0.0, 0.0, 20.0, 24.0][phase], accent if phase == 2 else accent.lerp(Color(1.0, 0.4, 0.15), 0.6), true, 8.0, "boss_meteor")
	if game.fx_root != null:
		FX.ring(game.fx_root, pos + Vector3(0, 0.06, 0), accent2, r * 0.8, r * 1.05, 1.1, 0.8, 0.08)
		FX.pillar(game.fx_root, pos + Vector3(0, 14.0, 0), accent2, 0.7, -14.0, 0.5, 0.55, 0.55)
	cast_count += 1
	play_sfx("cast_charge", -12.0)


func _do_slam(hero_pos: Vector3, dist: float) -> void:
	if hit_done:
		return
	if state_t >= state_dur * 0.56:
		hit_done = true
		if game.fx_root != null:
			var c := Vector3(position.x, 0.14, position.z)
			FX.ring(game.fx_root, c, accent2, 2.0, 15.0, 0.6, 1.9, 0.32)
			FX.ring(game.fx_root, c, Color(1.0, 0.96, 0.9), 1.2, 10.0, 0.45, 1.5, 0.2, false, 0.05)
			FX.pillar(game.fx_root, Vector3(position.x, 0.05, position.z), accent2, 2.8, 15.0, 0.7, 0.0, 0.8)
			FX.burst(game.fx_root, Vector3(position.x, 0.5, position.z), accent, {"amount": 70, "speed_min": 5.0, "speed_max": 16.0, "scale_min": 0.1, "scale_max": 0.3, "lifetime": 0.9, "gravity": Vector3(0, -6.0, 0), "extents": Vector3(4.5, 0.4, 4.5)})
			# ring of frozen/abyssal eruptions that punish standing still
			for i in 6:
				var a: float = TAU * float(i) / 6.0 + 0.3
				var p := Vector3(position.x + cos(a) * 7.6, 0.0, position.z + sin(a) * 7.6)
				p.x = clampf(p.x, -15.0, 15.0)
				p.z = clampf(p.z, -62.0, -26.0)
				FX.delayed_blast(game.fx_root, game, p, 2.2, 0.55, 14.0, accent, true, 7.0, "boss_meteor")
		play_sfx("boss_slam", 0.0)
		game.add_shake(0.9)
		var hero_grounded: bool = true
		if game.hero != null and is_instance_valid(game.hero):
			hero_grounded = game.hero.grounded
		if dist <= 12.8 and hero_grounded:
			game.damage_hero([0.0, 0.0, 12.0, 14.0][phase], position, 12.0, "boss_slam")
		_wing_boost = 1.2


func _do_summon() -> void:
	if hit_done:
		return
	if state_t >= 0.85:
		hit_done = true
		if game != null:
			var count: int = 3 if phase == 3 else 2
			var kinds: Array = ["rakshasa", "sorcerer", "rakshasa"]
			for i in count:
				var k: String = kinds[i % kinds.size()]
				var side: float = -1.0 if i % 2 == 0 else 1.0
				var sp := Vector3(position.x + side * (5.0 + i * 1.2), 0.0, position.z + 5.0 + i * 1.5)
				if game.fx_root != null:
					FX.ring(game.fx_root, sp + Vector3(0, 0.07, 0), accent, 0.5, 3.2, 0.6, 1.4, 0.18)
					FX.pillar(game.fx_root, sp + Vector3(0, 0.03, 0), accent2, 0.9, 5.0, 0.6, 0.0, 0.6)
				game.spawn_enemy(k, sp, false, true)
			play_sfx("boss_roar", -6.0)
		did_summon = true


func play_sfx(sound: String, db: float = 0.0) -> void:
	if game != null and game.has_method("play_sfx"):
		game.play_sfx(sound, db)


# ============================================================ animation

func _update_colors(delta: float) -> void:
	if Vector3(accent.r, accent.g, accent.b).distance_to(Vector3(target_accent.r, target_accent.g, target_accent.b)) > 0.002 or Vector3(accent2.r, accent2.g, accent2.b).distance_to(Vector3(target_accent2.r, target_accent2.g, target_accent2.b)) > 0.002:
		accent = accent.lerp(target_accent, clampf(delta * 2.2, 0.0, 1.0))
		accent2 = accent2.lerp(target_accent2, clampf(delta * 2.2, 0.0, 1.0))
		_apply_color_state()
	# per-frame halo / wing alpha based on phase and combat state
	var base_a: float = 0.5 + 0.1 * phase + (0.15 if state == "phase_transition" else 0.0)
	if halo_mat != null:
		halo_mat.albedo_color = Color(accent.r, accent.g, accent.b, clampf(base_a, 0.0, 0.95))
	if core_light != null:
		core_light.light_energy = 2.4 + 0.5 * phase + (1.8 if state == "phase_transition" else 0.0) + 0.4 * sin(age * 4.0)
	if wing_mat != null:
		wing_mat.albedo_color = Color(accent.r * 0.85, accent.g * 0.85, accent2.b, clampf(0.32 + 0.3 * wing_spread, 0.0, 0.9))


func _animate(delta: float) -> void:
	var t: float = age
	# hit flash
	if flash > 0.0:
		for m in _flash_mats:
			if m != null:
				m.emission_enabled = true
				m.emission = Color(1.0, 0.93, 0.86)
				m.emission_energy_multiplier = flash * 0.9
	else:
		for m in _flash_mats:
			if m != null:
				m.emission_enabled = false
	if halo_root != null:
		halo_root.visible = state != "dormant" and state != "awaken" or (state == "awaken" and state_t > 1.8)
	if base_ring != null:
		base_ring.visible = alive or finisher_done == false
		base_ring2.visible = base_ring.visible
		var br_s: float = 1.0 + 0.05 * sin(t * 2.4)
		base_ring.scale = Vector3(br_s, 0.4, br_s)
		base_ring.rotation.y = t * 0.25
		base_ring2.rotation.y = -t * 0.4

	var bob: float = 0.13 * sin(t * 1.35)
	var body_rot := Vector3(-0.02 + 0.03 * sin(t * 1.1), 0.0, 0.02 * sin(t * 0.7))
	var head_rot := Vector3(-0.03 + 0.04 * sin(t * 0.9), 0.07 * sin(t * 0.55), 0.0)
	var a_ul := Vector3(0.34 + 0.06 * sin(t * 1.5), 0.0, -0.52 - 0.05 * sin(t * 1.2))
	var f_ul := Vector3(0.6 + 0.08 * sin(t * 1.7), 0.0, 0.0)
	var a_ur := Vector3(0.3 + 0.04 * sin(t * 1.5), 0.0, 0.42 + 0.04 * sin(t * 1.2))
	var f_ur := Vector3(0.62 + 0.05 * sin(t * 1.7), 0.0, 0.0)
	var staff_pitch: float = 0.1 + 0.04 * sin(t * 1.3)
	var staff_roll: float = 0.0
	var a_ll := Vector3(0.42 + 0.08 * sin(t * 1.6 + 1.0), 0.0, -0.62 - 0.08 * sin(t * 1.3))
	var f_ll := Vector3(1.0 + 0.1 * sin(t * 1.9), 0.0, 0.0)
	var a_lr := Vector3(0.46 + 0.08 * sin(t * 1.6 + 2.0), 0.0, 0.6 + 0.08 * sin(t * 1.3 + 0.5))
	var f_lr := Vector3(1.02 + 0.1 * sin(t * 1.9 + 0.7), 0.0, 0.0)
	var wing_target: float = [0.0, 0.34, 0.44, 0.58][phase]
	var y_target: float = hover + bob
	var halo_visibility: bool = true
	_wing_boost = maxf(0.0, _wing_boost - delta * 0.75)

	if not alive or defeated:
		var ds: float = smoothstep(0.0, 1.0, clampf(defeated_t / 1.5, 0.0, 1.0))
		y_target = lerpf(hover, 1.95, ds)
		body_rot = Vector3(-0.58 * ds, 0.0, 0.16 * ds)
		head_rot = Vector3(-0.45 * ds, 0.15 * ds, 0.08 * ds)
		a_ul = Vector3(lerpf(0.34, 0.2, ds), 0.0, lerpf(-0.52, -0.2, ds))
		f_ul = Vector3(lerpf(0.6, 0.12, ds), 0.0, 0.0)
		a_ur = Vector3(lerpf(0.3, 0.25, ds), 0.0, lerpf(0.42, 0.26, ds))
		f_ur = Vector3(lerpf(0.62, 0.2, ds), 0.0, 0.0)
		staff_pitch = lerpf(0.1, -0.4, ds)
		a_ll = Vector3(lerpf(0.42, 0.05, ds), 0.0, lerpf(-0.62, -0.28, ds))
		f_ll = Vector3(lerpf(1.0, 0.25, ds), 0.0, 0.0)
		a_lr = Vector3(lerpf(0.46, 0.05, ds), 0.0, lerpf(0.6, 0.3, ds))
		f_lr = Vector3(lerpf(1.02, 0.25, ds), 0.0, 0.0)
		wing_target = 0.05
		if defeated_t > 1.2:
			halo_visibility = fmod(defeated_t * 9.0, 1.0) > 0.4 and defeated_t < 2.4
		if finisher_done:
			# Defeated, not killed: kneel and remain, offering the Vel
			var ddt: float = clampf(_dissolve_t / 1.2, 0.0, 1.0)
			visual.scale = Vector3.ONE * 1.5
			y_target = lerpf(y_target, 1.2, ddt)
			visual.visible = true
			halo_visibility = true
			body_rot.x = lerpf(-0.58, -0.25, ddt)
			head_rot = Vector3(lerpf(-0.45, -0.15, ddt), 0.0, 0.0)
			a_ul = Vector3(0.25, 0.0, -0.25)
			a_ur = Vector3(0.25, 0.0, 0.25)
			f_ul = Vector3(0.2, 0.0, 0.0)
			f_ur = Vector3(0.2, 0.0, 0.0)
			a_ll = Vector3(0.1, 0.0, -0.35)
			a_lr = Vector3(0.1, 0.0, 0.35)
			f_ll = Vector3(0.35, 0.0, 0.0)
			f_lr = Vector3(0.35, 0.0, 0.0)
			wing_target = 0.0
		if halo_root != null and not halo_visibility:
			halo_root.visible = false
		wing_target = 0.04
	elif state == "dormant":
		y_target = 1.5 + 0.05 * sin(t * 0.8)
		body_rot = Vector3(-0.34, 0.0, 0.0)
		head_rot = Vector3(-0.42, 0.0, 0.0)
		a_ul = Vector3(0.12, 0.0, -0.28); f_ul = Vector3(0.2, 0.0, 0.0)
		a_ur = Vector3(0.12, 0.0, 0.28); f_ur = Vector3(0.2, 0.0, 0.0)
		a_ll = Vector3(0.1, 0.0, -0.3); f_ll = Vector3(0.4, 0.0, 0.0)
		a_lr = Vector3(0.1, 0.0, 0.3); f_lr = Vector3(0.4, 0.0, 0.0)
		staff_pitch = 0.15
		wing_target = 0.02
		visual.scale = Vector3.ONE * 1.5
	elif state == "awaken":
		var p: float = smoothstep(0.0, 1.0, clampf(state_t / state_dur, 0.0, 1.0))
		y_target = lerpf(1.6, hover + bob, p) + 0.12 * sin(p * PI * 3.0) * (1.0 - p)
		body_rot = Vector3(lerpf(-0.34, 0.0, p) - 0.1 * sin(p * PI), 0.0, 0.0)
		head_rot = Vector3(lerpf(-0.42, 0.0, p) - 0.35 * sin(p * PI), 0.0, 0.0)
		a_ul = Vector3(lerpf(0.12, 0.34, p), 0.0, lerpf(-0.28, -0.6, p) - 0.4 * sin(p * PI))
		f_ul = Vector3(lerpf(0.2, 0.6, p), 0.0, 0.0)
		a_ur = Vector3(lerpf(0.12, 0.3, p), 0.0, lerpf(0.28, 0.55, p) + 0.4 * sin(p * PI))
		f_ur = Vector3(lerpf(0.2, 0.62, p), 0.0, 0.0)
		a_ll = Vector3(lerpf(0.1, 0.42, p), 0.0, lerpf(-0.3, -0.92, p))
		f_ll = Vector3(lerpf(0.4, 1.0, p), 0.0, 0.0)
		a_lr = Vector3(lerpf(0.1, 0.46, p), 0.0, lerpf(0.3, 0.9, p))
		f_lr = Vector3(lerpf(0.4, 1.02, p), 0.0, 0.0)
		staff_pitch = lerpf(0.15, 1.15, p)
		wing_target = lerpf(0.02, 0.62, p) + 0.35 * sin(p * PI)
		if halo_root != null:
			halo_root.visible = p > 0.45
		visual.scale = Vector3.ONE * 1.5
	else:
		visual.scale = Vector3.ONE * 1.5
		if state == "intro_roar":
			var p2: float = clampf(state_t / state_dur, 0.0, 1.0)
			var rr: float = sin(p2 * PI)
			y_target = hover + bob + 0.3 * rr
			body_rot = Vector3(0.2 * rr, 0.0, 0.0)
			head_rot = Vector3(0.5 * rr, 0.0, 0.0)
			var flail: float = 0.3 + 0.15 * sin(t * 26.0)
			a_ul = Vector3(0.35 - 0.1 * rr, 0.0, -0.6 - 0.8 * rr + flail * 0.2)
			f_ul = Vector3(0.5 + 0.2 * rr, 0.0, 0.0)
			a_ur = Vector3(0.3, 0.0, 0.55 + 0.8 * rr - flail * 0.2)
			f_ur = Vector3(0.55 + 0.2 * rr, 0.0, 0.0)
			staff_pitch = 0.4 + 0.4 * rr
			a_ll = Vector3(0.45 - 0.25 * rr, 0.0, -0.7 - 0.55 * rr)
			a_lr = Vector3(0.45 - 0.25 * rr, 0.0, 0.7 + 0.55 * rr)
			wing_target = 0.55 + 0.95 * rr
		elif state == "phase_transition":
			var p3: float = clampf(state_t / state_dur, 0.0, 1.0)
			var swell: float = sin(p3 * PI)
			y_target = hover + 0.6 * swell + 0.1 * sin(t * 17.0) * swell
			body_rot = Vector3(0.32 * swell, 0.0, 0.05 * sin(t * 9.0) * swell)
			head_rot = Vector3(0.48 * swell, 0.0, 0.0)
			a_ul = Vector3(0.3 - 0.2 * swell, 0.0, -0.6 - 1.0 * swell)
			f_ul = Vector3(0.4 + 0.2 * swell, 0.0, 0.0)
			a_ur = Vector3(0.3 - 0.2 * swell, 0.0, 0.55 + 1.0 * swell)
			f_ur = Vector3(0.4 + 0.2 * swell, 0.0, 0.0)
			staff_pitch = 0.1 + 0.6 * swell
			a_ll = Vector3(0.42 - 0.1 * swell, 0.0, -0.65 - 0.85 * swell)
			f_ll = Vector3(0.8 - 0.1 * swell, 0.0, 0.0)
			a_lr = Vector3(0.46 - 0.1 * swell, 0.0, 0.62 + 0.85 * swell)
			f_lr = Vector3(0.8 - 0.1 * swell, 0.0, 0.0)
			wing_target = 0.5 + 1.15 * swell
		elif state == "staggered":
			var p4: float = clampf(state_t / state_dur, 0.0, 1.0)
			var sag: float = sin(p4 * PI) ** 0.55
			y_target = hover - 1.25 * sag + 0.05 * sin(t * 14.0) * sag
			body_rot = Vector3(-0.36 * sag, 0.14 * sin(t * 7.0) * sag, 0.12 * sag)
			head_rot = Vector3(-0.42 * sag, 0.1 * sin(t * 6.0) * sag, 0.0)
			a_ul = Vector3(0.15, 0.0, -0.3 - 0.1 * sag); f_ul = Vector3(0.35, 0.0, 0.0)
			a_ur = Vector3(0.15, 0.0, 0.3 + 0.1 * sag); f_ur = Vector3(0.35, 0.0, 0.0)
			staff_pitch = -0.35 * sag
			a_ll = Vector3(0.1, 0.0, -0.34); f_ll = Vector3(0.5, 0.0, 0.0)
			a_lr = Vector3(0.1, 0.0, 0.34); f_lr = Vector3(0.5, 0.0, 0.0)
			wing_target = 0.08
		elif state in ["orbs", "spiral"]:
			var st: float = clampf(state_t / maxf(0.01, state_dur), 0.0, 1.0)
			var charge: float = 0.3 + 0.7 * minf(1.0, state_t / 0.35)
			body_rot = Vector3(-0.1, 0.08 * sin(t * 3.0), 0.0)
			head_rot = Vector3(-0.05, 0.0, 0.0)
			a_ur = Vector3(1.15 + 0.05 * sin(t * 8.0), 0.0, 0.16)
			f_ur = Vector3(0.5, 0.0, 0.0)
			staff_pitch = 1.22 + 0.05 * sin(t * 9.0)
			a_ul = Vector3(1.05 + 0.08 * sin(t * 6.0), 0.0, -0.2)
			f_ul = Vector3(0.55, 0.0, 0.0)
			a_ll = Vector3(0.35, 0.0, -0.95); f_ll = Vector3(0.85, 0.0, 0.0)
			a_lr = Vector3(0.35, 0.0, 0.95); f_lr = Vector3(0.85, 0.0, 0.0)
			wing_target = 0.6 + 0.15 * sin(t * 4.0)
			head_rot.x += 0.05 * charge
		elif state == "staff_sweep":
			var p5: float = clampf(state_t / state_dur, 0.0, 1.0)
			if p5 < 0.55:
				var w: float = smoothstep(0.0, 1.0, p5 / 0.55)
				body_rot = Vector3(-0.05, -0.6 * w, 0.05 * w)
				head_rot = Vector3(0.0, 0.35 * w, 0.0)
				a_ur = Vector3(0.55 - 0.25 * w, 0.0, 0.6 + 0.95 * w)
				f_ur = Vector3(0.4, 0.0, 0.0)
				staff_pitch = 1.15 - 0.3 * w
				a_ul = Vector3(0.7 + 0.2 * w, 0.0, -0.75)
				f_ul = Vector3(0.5, 0.0, 0.0)
				a_ll = Vector3(0.3, 0.0, -0.85); a_lr = Vector3(0.3, 0.0, 0.85)
				wing_target = 0.55 + 0.2 * w
			else:
				var p6: float = clampf((p5 - 0.55) / 0.45, 0.0, 1.0)
				var sw: float = sin(clampf(p6 / 0.55, 0.0, 1.0) * PI * 0.5)
				var settle: float = smoothstep(0.55, 1.0, p6)
				body_rot = Vector3(-0.06, lerpf(-0.6, 0.85, sw) * (1.0 - settle * 0.8), 0.03)
				head_rot = Vector3(-0.03, lerpf(0.3, -0.3, sw) * (1.0 - settle * 0.7), 0.0)
				a_ur = Vector3(lerpf(0.3, 1.35, sw) * (1.0 - settle * 0.5), 0.0, lerpf(1.55, 0.3, sw))
				f_ur = Vector3(0.4, 0.0, 0.0)
				staff_pitch = lerpf(0.85, 1.4, sw)
				a_ul = Vector3(0.8 * (1.0 - settle * 0.6), 0.0, -0.75)
				f_ul = Vector3(0.5, 0.0, 0.0)
				a_ll = Vector3(0.35, 0.0, lerpf(-0.85, -1.1, sw)); a_lr = Vector3(0.35, 0.0, lerpf(0.85, 0.7, sw))
				wing_target = 0.65 + 0.35 * sw
		elif state == "meteors":
			var mw: float = smoothstep(0.0, 0.25, state_t) * (1.0 - smoothstep(0.82, 1.0, clampf(state_t / state_dur, 0.0, 1.0)))
			y_target = hover + bob + 0.45 * mw
			body_rot = Vector3(0.18 * mw, 0.0, 0.03 * sin(t * 3.0))
			head_rot = Vector3(0.35 * mw, 0.0, 0.0)
			a_ul = Vector3(lerpf(0.34, 2.55, mw), 0.0, -0.5 - 0.3 * mw)
			f_ul = Vector3(lerpf(0.6, 0.25, mw), 0.0, 0.0)
			a_ur = Vector3(lerpf(0.3, 2.5, mw), 0.0, 0.44 + 0.3 * mw)
			f_ur = Vector3(lerpf(0.62, 0.25, mw), 0.0, 0.0)
			staff_pitch = 0.12 + 0.12 * sin(t * 7.0) * mw
			a_ll = Vector3(0.42, 0.0, -0.8 - 0.3 * mw); f_ll = Vector3(0.9, 0.0, 0.0)
			a_lr = Vector3(0.46, 0.0, 0.8 + 0.3 * mw); f_lr = Vector3(0.9, 0.0, 0.0)
			wing_target = 0.6 + 0.65 * mw
		elif state == "slam":
			var p7: float = clampf(state_t / state_dur, 0.0, 1.0)
			if p7 < 0.56:
				var up: float = smoothstep(0.0, 1.0, p7 / 0.56)
				y_target = hover + bob + 1.0 * up
				body_rot = Vector3(0.25 * up, 0.0, 0.0)
				head_rot = Vector3(0.3 * up, 0.0, 0.0)
				a_ul = Vector3(lerpf(0.34, 2.75, up), 0.0, -0.35)
				f_ul = Vector3(lerpf(0.6, 0.3, up), 0.0, 0.0)
				a_ur = Vector3(lerpf(0.3, 2.7, up), 0.0, 0.35)
				f_ur = Vector3(lerpf(0.62, 0.3, up), 0.0, 0.0)
				staff_pitch = 0.1
				a_ll = Vector3(lerpf(0.42, 1.2, up), 0.0, -0.8); a_lr = Vector3(lerpf(0.46, 1.2, up), 0.0, 0.8)
				wing_target = 0.6 + 0.8 * up
			else:
				var dn: float = clampf((p7 - 0.56) / 0.44, 0.0, 1.0)
				var smash: float = 1.0 - smoothstep(0.55, 1.0, dn)
				y_target = hover + bob - 1.25 * smash
				body_rot = Vector3(-0.42 * smash, 0.0, 0.0)
				head_rot = Vector3(-0.25 * smash, 0.0, 0.0)
				a_ul = Vector3(lerpf(2.75, 0.8, sin(clampf(dn / 0.3, 0.0, 1.0) * PI * 0.5)), 0.0, -0.22)
				f_ul = Vector3(0.35, 0.0, 0.0)
				a_ur = Vector3(lerpf(2.7, 0.8, sin(clampf(dn / 0.3, 0.0, 1.0) * PI * 0.5)), 0.0, 0.22)
				f_ur = Vector3(0.35, 0.0, 0.0)
				staff_pitch = 1.25
				a_ll = Vector3(0.5, 0.0, -0.75); a_lr = Vector3(0.5, 0.0, 0.75)
				wing_target = 0.6 + 0.6 * (1.0 - dn)
		elif state == "summon":
			var sw2: float = smoothstep(0.0, 0.3, state_t) * (1.0 - smoothstep(0.8, 1.0, clampf(state_t / state_dur, 0.0, 1.0)))
			y_target = hover + bob + 0.25 * sw2
			body_rot = Vector3(0.1 * sw2, 0.0, 0.0)
			head_rot = Vector3(0.12 * sw2, 0.12 * sin(t * 2.0), 0.0)
			a_ul = Vector3(0.4, 0.0, -0.65 - 0.45 * sw2); f_ul = Vector3(0.45 + 0.2 * sw2, 0.0, 0.0)
			a_ur = Vector3(0.95, 0.0, 0.5 + 0.35 * sw2); f_ur = Vector3(0.5, 0.0, 0.0)
			staff_pitch = 0.9 + 0.25 * sw2
			a_ll = Vector3(0.55 + 0.5 * sw2, 0.0, -0.9); f_ll = Vector3(1.05, 0.0, 0.0)
			a_lr = Vector3(0.55 + 0.5 * sw2, 0.0, 0.9); f_lr = Vector3(1.05, 0.0, 0.0)
			wing_target = 0.6 + 0.35 * sw2
		elif state == "recover":
			var rr2: float = sin(clampf(state_t / maxf(0.01, state_dur), 0.0, 1.0) * PI)
			body_rot.x -= 0.08 * rr2
			head_rot.x += 0.06 * rr2
			wing_target = 0.42 + 0.08 * rr2
		var drift_tilt: float = 0.0
		if state == "drift":
			drift_tilt = -strafe_dir * 0.07
			body_rot.z += drift_tilt
			a_ul.z -= 0.04 * strafe_dir
			a_ur.z -= 0.04 * strafe_dir
		wing_target = clampf(wing_target + _wing_boost * 0.85, 0.0, 1.75)

	# smooth blended wing spread
	wing_spread = lerpf(wing_spread, wing_target, clampf(delta * 3.2, 0.0, 1.0))
	var flap: float = 0.1 * sin(t * 1.9) * (0.4 + wing_spread)
	if wing_l != null and wing_r != null:
		wing_l.rotation.y = wing_spread * 1.05
		wing_l.rotation.z = -0.28 - wing_spread * 0.34 + flap
		wing_l.rotation.x = 0.08 * sin(t * 1.3)
		wing_r.rotation.y = -wing_spread * 1.05
		wing_r.rotation.z = 0.28 + wing_spread * 0.34 - flap
		wing_r.rotation.x = 0.08 * sin(t * 1.3 + 0.5)
		wings.scale = Vector3.ONE * lerpf(0.62, 1.0, clampf(wing_spread / 1.2, 0.0, 1.0))

	# apply rhythmic spine, head and arm transforms
	var k: float = 1.0 - exp(-9.0 * delta)
	rig_root.position.y = lerpf(rig_root.position.y, y_target, 1.0 - exp(-7.0 * delta))
	body.rotation.x = lerp_angle(body.rotation.x, body_rot.x, k)
	body.rotation.y = lerp_angle(body.rotation.y, body_rot.y, k)
	body.rotation.z = lerp_angle(body.rotation.z, body_rot.z, k)
	head.rotation.x = lerp_angle(head.rotation.x, head_rot.x, k)
	head.rotation.y = lerp_angle(head.rotation.y, head_rot.y, k)
	head.rotation.z = lerp_angle(head.rotation.z, head_rot.z, k)
	arm_ul.rotation.x = lerp_angle(arm_ul.rotation.x, a_ul.x, k)
	arm_ul.rotation.z = lerp_angle(arm_ul.rotation.z, a_ul.z, k)
	fore_ul.rotation.x = lerp_angle(fore_ul.rotation.x, f_ul.x, k)
	arm_ur.rotation.x = lerp_angle(arm_ur.rotation.x, a_ur.x, k)
	arm_ur.rotation.z = lerp_angle(arm_ur.rotation.z, a_ur.z, k)
	fore_ur.rotation.x = lerp_angle(fore_ur.rotation.x, f_ur.x, k)
	arm_ll.rotation.x = lerp_angle(arm_ll.rotation.x, a_ll.x, k)
	arm_ll.rotation.z = lerp_angle(arm_ll.rotation.z, a_ll.z, k)
	fore_ll.rotation.x = lerp_angle(fore_ll.rotation.x, f_ll.x, k)
	arm_lr.rotation.x = lerp_angle(arm_lr.rotation.x, a_lr.x, k)
	arm_lr.rotation.z = lerp_angle(arm_lr.rotation.z, a_lr.z, k)
	fore_lr.rotation.x = lerp_angle(fore_lr.rotation.x, f_lr.x, k)
	# staff stays near-vertical / aimable regardless of shoulder pitch
	weapon.rotation.x = lerp_angle(weapon.rotation.x, -(arm_ur.rotation.x + fore_ur.rotation.x) + staff_pitch, 1.0 - exp(-12.0 * delta))
	weapon.rotation.z = lerp_angle(weapon.rotation.z, -arm_ur.rotation.z * 0.85 + staff_roll, 1.0 - exp(-12.0 * delta))

	# halo, orbit, core, tendrils
	if halo_root != null and halo_root.visible:
		halo_root.rotation.y += delta * (0.45 + 0.25 * phase)
		halo_root.rotation.z = 0.1 * sin(t * 0.8)
		halo1.scale = Vector3(1.25, 1.25, 1.0) * (1.0 + 0.035 * sin(t * 2.6))
		halo2.rotation.z = t * 0.7
	if orbit_root != null:
		var orb_sp: float = 0.55 if state == "dormant" else (0.9 + 0.32 * phase + (1.6 if state == "phase_transition" or state == "orbs" or state == "spiral" else 0.0))
		orbit_root.rotation.y += delta * orb_sp
		orbit_root.position.y = 0.8 + 0.18 * sin(t * 1.6)
		for i in shards.size():
			var s: MeshInstance3D = shards[i]
			if s != null:
				s.position.y = sin(t * 2.0 + i * 0.9) * 0.42
				s.rotation.y = t * 0.6 + i
		for i in tendrils.size():
			var tip: Node3D = tendrils[i]
			if tip != null:
				var ang: float = tip.get_meta("angle")
				tip.rotation.x = 0.16 * sin(t * 1.7 + ang * 2.0) + (0.22 * wing_spread) * cos(ang)
				tip.rotation.z = 0.16 * cos(t * 1.4 + ang * 2.0) - (0.22 * wing_spread) * sin(ang)
		if core != null:
			var pulse: float = 1.0 + 0.1 * sin(t * 4.2) + (0.35 if state == "phase_transition" else 0.0) + (0.2 if state in ["orbs", "spiral"] else 0.0)
			core.scale = Vector3(1.0, 1.0, 0.6) * pulse
		if orb != null:
			var op: float = 1.0 + 0.12 * sin(t * 5.2) + (0.4 if state in ["orbs", "spiral", "staff_sweep"] else 0.0)
			orb.scale = Vector3.ONE * op
			if orb_light != null:
				orb_light.light_energy = 1.8 + 0.5 * sin(t * 5.2) + (2.2 if state in ["orbs", "spiral", "meteors", "slam"] else 0.0)
		for i in claw_orbs.size():
			if claw_orbs[i] != null:
				claw_orbs[i].scale = Vector3.ONE * (1.0 + 0.16 * sin(t * 4.5 + i * 1.7))
	if not alive:
		if core_light != null:
			core_light.light_energy = lerpf(core_light.light_energy, 0.25, clampf(delta * 2.0, 0.0, 1.0))
		if orb_light != null:
			orb_light.light_energy = lerpf(orb_light.light_energy, 0.15, clampf(delta * 2.0, 0.0, 1.0))
		if core != null:
			core.scale = Vector3(1.0, 1.0, 0.6) * maxf(0.35, 1.0 - defeated_t * 0.45)

