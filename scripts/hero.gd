extends CharacterBody3D
## Tamilan â€” player hero. Procedural rig + animation, weapon combat, dodge, Rage and four elemental powers.

const FX = preload("res://scripts/fx.gd")
const DATA = preload("res://scripts/world_data.gd")

var game
var max_hp: float = 100.0
var hp: float = 100.0
var max_fury: float = 100.0
var fury: float = 25.0
var fury_active: bool = false
var fury_time: float = 0.0
const FURY_DURATION: float = 10.0
var _fury_notified: bool = false

var unlocked: Array = []
var current_element: String = ""
var power_cd: float = 0.0
const POWER_COOLDOWN: float = 5.0
var power_element: String = ""

var dead: bool = false
var control_enabled: bool = true
var hit_iframes: float = 0.0
var speed_base: float = 7.0
var cam_yaw: float = 0.0
var cam_pitch: float = 0.17

# action state
var action: String = ""
var action_t: float = 0.0
var action_dur: float = 0.0
var hit_time: float = 0.0
var hit_done: bool = false
var queued_attack: String = ""
var combo_step: int = 0
var combo_next: int = 1
var combo_reset_t: float = 0.0
var lunge_vel: Vector3 = Vector3.ZERO
var finisher_target = null
var _dodge_fx_t: float = 0.0
var _step_t: float = 0.0
var _is_moving: bool = false

# vertical movement
var vy: float = 0.0
var grounded: bool = true

# cutscene posing
var cutscene_pose: String = ""
var cutscene_t: float = 0.0
var cutscene_element: String = ""

# animation helpers
var anim_t: float = 0.0
var run_phase: float = 0.0
var move_blend: float = 0.0
var dead_t: float = 0.0

# rig nodes
var visual: Node3D
var hips: Node3D
var torso: Node3D
var head: Node3D
var arm_l: Node3D
var elbow_l: Node3D
var arm_r: Node3D
var elbow_r: Node3D
var leg_l: Node3D
var knee_l: Node3D
var leg_r: Node3D
var knee_r: Node3D
var cloth_front: Node3D
var cloth_back: Node3D
var cape_l: Node3D
var cape_r: Node3D
var weapon: Node3D
var blade_base: Node3D
var blade_tip: Node3D
var rune_mat: StandardMaterial3D
var blade_light: OmniLight3D
var trail
var aura_particles: CPUParticles3D
var weapon_name: String = "chain_blade"
var _vel_spear: Node3D = null
var _imported_model: Node3D = null
var _imported_anim: AnimationPlayer = null
var vel_thrown: bool = false
var _vel_cd: float = 0.0
var mat_skin: StandardMaterial3D
var mat_skin_dark: StandardMaterial3D
var mat_hair: StandardMaterial3D
var mat_cloth: StandardMaterial3D
var mat_gold: StandardMaterial3D
var mat_armor: StandardMaterial3D
var mat_leather: StandardMaterial3D
var mat_steel: StandardMaterial3D

const LIGHT_DUR := [0.0, 0.48, 0.50, 0.64]
const LIGHT_HIT := [0.0, 0.17, 0.18, 0.27]
const LIGHT_DMG := [0.0, 18.0, 21.0, 34.0]
const LIGHT_REACH := [0.0, 3.1, 3.2, 3.6]
const LIGHT_LUNGE := [0.0, 10.5, 11.5, 14.5]
const LIGHT_STAGGER := [0.0, 12.0, 14.0, 26.0]
const HEAVY_DUR: float = 0.90
const HEAVY_HIT: float = 0.45
const HEAVY_DMG: float = 48.0
const HEAVY_REACH: float = 4.3
const HEAVY_LUNGE: float = 12.0


func _ready() -> void:
	_build_rig()
	_build_effects()
	_update_ws_visuals()


func _input(event: InputEvent) -> void:
	if dead or not control_enabled or game == null or game.state != game.State.PLAY:
		return
	if event is InputEventMouseMotion:
		cam_yaw -= event.relative.x * 0.0024
		cam_pitch = clampf(cam_pitch + event.relative.y * 0.0017, -0.12, 0.52)
	elif event is InputEventMouseButton and event.pressed:
		# keep the mouse captured during play
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ============================================================ helpers

func forward_dir() -> Vector3:
	return Vector3(-sin(rotation.y), 0.0, -cos(rotation.y))


func camera_forward() -> Vector3:
	return Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))


func camera_right() -> Vector3:
	return Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))


func input_world_dir() -> Vector3:
	var ix: float = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var iy: float = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	var v: Vector3 = camera_right() * ix - camera_forward() * iy
	if v.length_squared() > 1.0:
		v = v.normalized()
	return v


func _face_direction(dir: Vector3, weight: float = 1.0) -> void:
	if dir.length_squared() < 0.0001:
		return
	var target_yaw: float = atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(weight, 0.0, 1.0))


func aim_direction() -> Vector3:
	# soft auto-aim towards the nearest living enemy in a forward cone, otherwise camera forward
	if game != null:
		var target = game.find_attack_target(global_position, camera_forward(), 9.0)
		if target != null:
			var d: Vector3 = target.global_position - global_position
			d.y = 0.0
			if d.length_squared() > 0.01:
				return d.normalized()
	return camera_forward()



func _try_throw_vel() -> void:
	if weapon_name != "vel" or vel_thrown or _vel_cd > 0.0 or game == null :
		return
	_vel_cd = 1.2
	vel_thrown = true
	var dir := forward_dir()
	game.spawn_vel_throw(self, global_position + Vector3(0,1.2,0) + dir * 1.0, dir)
	game.play_sfx("whoosh_heavy", -6.0)
	game.hud.show_hint("Vel thrown! It will return.", 1.2)

func on_vel_returned() -> void:
	vel_thrown = false
	game.play_sfx("pickup", -8.0)
func unlock_weapon(name: String) -> void:
	weapon_name = name
	if name != "vel" or weapon == null or _vel_spear != null:
		return
	# Sacred Vel (spear) bestowed by Yail
	_vel_spear = Node3D.new()
	_vel_spear.name = "VelSpear"
	weapon.add_child(_vel_spear)
	var gold := FX.mat(Color(1.0, 0.82, 0.32), 0.22, 0.95, Color(1.0,0.7,0.2), 1.2)
	var steel := FX.mat(Color(0.9, 0.92, 0.95), 0.16, 0.95)
	FX.cylinder(_vel_spear, 0.04, 0.035, 2.6, Vector3(0, -0.4, 0), FX.mat(Color(0.45,0.24,0.1),0.7), Vector3.ZERO, 8, "Shaft")
	FX.cone(_vel_spear, 0.12, 0.75, Vector3(0, -1.95, 0), steel, Vector3(PI,0,0), 6, "VelTip")
	FX.cone(_vel_spear, 0.08, 0.35, Vector3(0, -2.35, 0), gold, Vector3(PI,0,0), 6, "VelTipGold")
	FX.torus(_vel_spear, 0.08, 0.12, Vector3(0, -1.45, 0), gold, Vector3.ZERO, Vector3(1,0.4,1), "Ring")
	FX.torus(_vel_spear, 0.06, 0.09, Vector3(0, -1.3, 0), gold, Vector3.ZERO, Vector3(1,0.4,1), "Ring2")
	if blade_tip != null:
		blade_tip.position = Vector3(0, -2.5, 0)
	if blade_base != null:
		blade_base.position = Vector3(0, -0.8, 0)

func get_element_color() -> Color:
	if current_element != "" and DATA.ELEMENTS.has(current_element):
		return DATA.ELEMENTS[current_element]["color"]
	return Color(0.95, 0.8, 0.52)


func _dmg(base: float) -> float:
	return base * (1.35 if fury_active else 1.0)


func is_invulnerable() -> bool:
	if dead:
		return true
	if hit_iframes > 0.0:
		return true
	if action == "dodge" and action_t >= 0.04 and action_t <= 0.34:
		return true
	if action == "finisher" or action == "power":
		return true
	return false


func is_busy_attacking() -> bool:
	return action in ["light1", "light2", "light3", "heavy", "power", "finisher"]


# ============================================================ lifecycle / configuration

func place(pos: Vector3, yaw: float = 0.0) -> void:
	position = pos
	rotation.y = yaw
	cam_yaw = 0.0
	cam_pitch = 0.17
	_clear_action()
	dead = false
	dead_t = 0.0
	vy = 0.0
	grounded = true


func unlock_element(el: String) -> void:
	if not unlocked.has(el):
		unlocked.append(el)
	current_element = el
	power_cd = 0.0
	_update_ws_visuals()


func set_cutscene(pose: String, element: String = "") -> void:
	_clear_action()
	cutscene_pose = pose
	cutscene_t = 0.0
	cutscene_element = element if element != "" else current_element
	if pose == "roll":
		FX.burst(game.fx_root, Vector3(position.x + 1.5, 0.2, position.z), Color(1.0, 0.55, 0.25), {"amount": 36, "speed_min": 2.0, "speed_max": 8.0, "scale_min": 0.08, "scale_max": 0.2, "lifetime": 0.9, "gravity": Vector3(0, -5.0, 0)})
		FX.ring(game.fx_root, Vector3(position.x, 0.06, position.z), Color(1.0, 0.62, 0.28), 0.6, 7.5, 0.7, 1.5, 0.2)
		FX.spikes(game.fx_root, Vector3(position.x, 0.03, position.z), "earth", 10, 1.8, 6.2)


func cancel_for_cutscene() -> void:
	_clear_action()
	cutscene_pose = ""
	cutscene_t = 0.0


func restore_stats(new_hp: float, new_fury: float, keep_fury_active: bool = false) -> void:
	hp = clampf(new_hp, 1.0, max_hp)
	fury = clampf(new_fury, 0.0, max_fury)
	fury_active = keep_fury_active and fury_time > 0.0
	if not fury_active and aura_particles != null:
		aura_particles.emitting = false
	_update_ws_visuals()


func _clear_action() -> void:
	action = ""
	action_t = 0.0
	action_dur = 0.0
	hit_time = 0.0
	hit_done = false
	queued_attack = ""
	lunge_vel = Vector3.ZERO
	finisher_target = null
	_dodge_fx_t = 0.0


func _update_timers(delta: float) -> void:
	hit_iframes = maxf(0.0, hit_iframes - delta)
	power_cd = maxf(0.0, power_cd - delta)
	combo_reset_t = maxf(0.0, combo_reset_t - delta)
	if combo_reset_t <= 0.0 and action == "":
		combo_next = 1
		combo_step = 0
	if fury_active:
		fury_time -= delta
		if fury_time <= 0.0:
			fury_active = false
			fury_time = 0.0
			if aura_particles != null:
				aura_particles.emitting = false
			_update_ws_visuals()


func _apply_vertical(delta: float) -> void:
	if not grounded or vy > 0.0:
		vy -= 23.0 * delta
		position.y += vy * delta
		if position.y <= 0.0:
			position.y = 0.0
			vy = 0.0
			if not grounded:
				grounded = true
				if game != null:
					FX.burst(game.fx_root, Vector3(position.x, 0.1, position.z), Color(0.7, 0.62, 0.55), {"amount": 10, "speed_min": 1.0, "speed_max": 3.0, "scale_min": 0.05, "scale_max": 0.11, "lifetime": 0.5, "gravity": Vector3(0, -2.0, 0), "additive": false})
					game.play_sfx("land", -8)


# ============================================================ physics loop

func _physics_process(delta: float) -> void:
	if game == null:
		return
	_update_timers(delta)
	if dead:
		dead_t += delta
	_animate(delta)
	if dead:
		return
	if not control_enabled or game.state != game.State.PLAY:
		if action != "" and action != "finisher":
			_clear_action()
		_update_cutscene(delta)
		return

	_apply_vertical(delta)

	if action != "":
		_advance_action(delta)
		if not dead and action != "":
			_handle_buffers()
	else:
		_handle_movement(delta)
		_handle_actions()


func _update_cutscene(delta: float) -> void:
	cutscene_t += delta
	if cutscene_pose == "walk_north":
		rotation.y = 0.0
		var next: Vector3 = position + Vector3(0, 0, -1.55 * delta)
		position = next
		run_phase += delta * 5.2
		_is_moving = true
	elif cutscene_pose == "walk_to":
		var target: Vector3 = game.cutscene_walk_target
		var d: Vector3 = target - position
		d.y = 0.0
		if d.length() > 0.25:
			var dir: Vector3 = d.normalized()
			position += dir * minf(d.length(), 2.2 * delta)
			_face_direction(dir, 0.2)
			run_phase += delta * 6.0
			_is_moving = true
		else:
			_is_moving = false
	else:
		_is_moving = false


func _handle_movement(delta: float) -> void:
	var dir: Vector3 = input_world_dir()
	var sp: float = speed_base * (1.14 if fury_active else 1.0)
	if dir.length_squared() > 0.01:
		var step: Vector3 = dir * sp * delta
		var next: Vector3 = game.clamp_player_position(position + step)
		position.x = next.x
		position.z = next.z
		_face_direction(dir, clampf(16.0 * delta, 0.0, 1.0))
		_is_moving = true
		run_phase += delta * (10.5 if fury_active else 9.4) * clampf(dir.length(), 0.4, 1.0)
		_step_t -= delta
		if _step_t <= 0.0 and grounded:
			_step_t = 0.33
			game.play_sfx("step", -17.0)
			if game.fx_root != null:
				FX.burst(game.fx_root, Vector3(position.x, 0.06, position.z), Color(0.65, 0.58, 0.5), {"amount": 3, "speed_min": 0.4, "speed_max": 1.2, "scale_min": 0.04, "scale_max": 0.09, "lifetime": 0.45, "gravity": Vector3(0, -0.8, 0), "additive": false, "auto_free": true})
		# fire trail while Rage burns
		if fury_active and randf() < 0.5:
			FX.burst(game.fx_root, Vector3(position.x, 0.12, position.z), Color(1.0, 0.42, 0.12), {"amount": 2, "speed_min": 0.4, "speed_max": 1.5, "scale_min": 0.04, "scale_max": 0.1, "lifetime": 0.55, "gravity": Vector3(0, 1.0, 0), "auto_free": true})
	else:
		_is_moving = false


func _handle_actions() -> void:
	if Input.is_action_just_pressed("attack_light"):
		_start_attack("light", combo_next if combo_reset_t > 0.0 else 1)
	elif Input.is_action_just_pressed("attack_heavy"):
		_start_attack("heavy", 1)
	elif Input.is_action_just_pressed("dodge"):
		_start_dodge()
	elif Input.is_action_just_pressed("jump"):
		if grounded:
			vy = 7.4
			grounded = false
			game.play_sfx("jump", -8)
	elif Input.is_action_just_pressed("power"):
		_start_power()
	elif Input.is_action_just_pressed("finisher"):
		var target = game.try_finisher()
		if target != null and is_instance_valid(target):
			_start_finisher(target)
	if Input.is_action_just_pressed("fury"):
		_try_fury()
	if Input.is_key_pressed(KEY_E):
		_try_throw_vel()
	for i in 4:
		if Input.is_action_just_pressed("element_%d" % (i + 1)):
			_try_switch(i)


func _handle_buffers() -> void:
	if action in ["light1", "light2", "light3", "heavy"]:
		if Input.is_action_just_pressed("attack_light"):
			queued_attack = "light"
		elif Input.is_action_just_pressed("attack_heavy"):
			queued_attack = "heavy"
		elif Input.is_action_just_pressed("dodge") and action_t > 0.2:
			_start_dodge()
	if action != "dodge":
		if Input.is_action_just_pressed("fury"):
			_try_fury()
		for i in 4:
			if Input.is_action_just_pressed("element_%d" % (i + 1)):
				_try_switch(i)


func _advance_action(delta: float) -> void:
	_vel_cd = maxf(0.0, _vel_cd - delta)
	action_t += delta
	if lunge_vel.length_squared() > 0.01:
		var nxt: Vector3 = game.clamp_player_position(position + Vector3(lunge_vel.x, 0, lunge_vel.z) * delta)
		position.x = nxt.x
		position.z = nxt.z
		lunge_vel = lunge_vel.lerp(Vector3.ZERO, clampf(7.5 * delta, 0.0, 1.0))
	if action == "dodge":
		_dodge_fx_t -= delta
		if _dodge_fx_t <= 0.0 and game.fx_root != null:
			_dodge_fx_t = 0.055
			FX.burst(game.fx_root, Vector3(position.x, 0.35, position.z), get_element_color() if current_element != "" else Color(0.8, 0.78, 0.7), {"amount": 5, "speed_min": 0.3, "speed_max": 1.2, "scale_min": 0.05, "scale_max": 0.12, "lifetime": 0.4, "gravity": Vector3(0, 0.2, 0), "auto_free": true})
	match action:
		"light1", "light2", "light3", "heavy":
			if not hit_done and action_t >= hit_time:
				hit_done = true
				_do_melee_hit(action)
		"power":
			if not hit_done and action_t >= 0.56:
				hit_done = true
				_execute_power(power_element)
		"finisher":
			_advance_finisher(delta)
	if action != "" and action_t >= action_dur:
		_finish_action()


func _finish_action() -> void:
	var prev: String = action
	if prev in ["light1", "light2", "light3"]:
		if queued_attack == "light":
			_start_attack("light", (combo_step % 3) + 1)
			return
		elif queued_attack == "heavy":
			_start_attack("heavy", 1)
			return
		_clear_action()
		combo_reset_t = 0.85
	elif prev == "heavy":
		if queued_attack == "light":
			_start_attack("light", 1)
			return
		_clear_action()
		combo_reset_t = 0.85
	else:
		_clear_action()


# ============================================================ basic actions

func _start_attack(kind: String, step: int = 1) -> void:
	queued_attack = ""
	action_t = 0.0
	hit_done = false
	finisher_target = null
	var dir: Vector3 = aim_direction()
	_face_direction(dir, 1.0)
	if kind == "light":
		combo_step = clamp(step, 1, 3)
		action = "light%d" % combo_step
		action_dur = float(LIGHT_DUR[combo_step])
		hit_time = float(LIGHT_HIT[combo_step])
		lunge_vel = dir * float(LIGHT_LUNGE[combo_step])
		game.play_sfx("swing_light", -10.0 if combo_step < 3 else -8.0)
		if game.has_method("play_voice"):
			game.play_voice(["ha1","ha2","ha3"][randi() % 3], -1.0)
	else:
		combo_step = 1
		combo_next = 1
		action = "heavy"
		action_dur = HEAVY_DUR
		hit_time = HEAVY_HIT
		lunge_vel = dir * HEAVY_LUNGE
		game.play_sfx("swing_heavy", -8.0)
		if game.has_method("play_voice"):
			game.play_voice(["ha2","ha3","ha1"][randi() % 3], 0.0)


func _start_dodge() -> void:
	var dir: Vector3 = input_world_dir()
	if dir.length_squared() < 0.01:
		dir = -forward_dir()
	dir = dir.normalized()
	_clear_action()
	action = "dodge"
	action_dur = 0.42
	hit_time = 0.0
	lunge_vel = dir * 16.5
	_dodge_fx_t = 0.0
	_face_direction(dir, 0.8)
	game.play_sfx("dodge", -4.0)


func _start_power() -> void:
	if current_element == "":
		game.on_power_denied("No element answers yet. Free the earth first.")
		return
	if power_cd > 0.0:
		game.play_sfx("ui_deny", -6.0)
		return
	if not grounded:
		return
	_clear_action()
	action = "power"
	action_dur = 1.05
	hit_time = 0.56
	power_element = current_element
	power_cd = POWER_COOLDOWN
	var dir: Vector3 = camera_forward()
	if game != null:
		var target = game.find_attack_target(global_position, camera_forward(), 9.0)
		if target != null:
			var d: Vector3 = target.global_position - global_position
			d.y = 0.0
			if d.length_squared() > 0.01:
				dir = d.normalized()
	_face_direction(dir, 1.0)
	game.play_sfx("power_charge", -3.0)


func _try_fury() -> void:
	if fury_active or fury < max_fury - 0.1 or dead:
		return
	fury = 0.0
	_fury_notified = false
	fury_active = true
	fury_time = FURY_DURATION
	if aura_particles != null:
		aura_particles.emitting = true
	var col: Color = Color(1.0, 0.42, 0.12)
	if game.fx_root != null:
		FX.ring(game.fx_root, Vector3(position.x, 0.07, position.z), col, 0.5, 5.5, 0.55, 1.5, 0.2)
		FX.ring(game.fx_root, Vector3(position.x, 0.07, position.z), Color(1.0, 0.8, 0.4), 0.3, 3.4, 0.4, 1.4, 0.14)
		FX.pillar(game.fx_root, Vector3(position.x, 0.02, position.z), col, 0.9, 5.5, 0.7, 0.0, 0.55)
		FX.burst(game.fx_root, Vector3(position.x, 0.6, position.z), col, {"amount": 46, "speed_min": 2.0, "speed_max": 9.0, "scale_min": 0.07, "scale_max": 0.18, "lifetime": 0.8, "gravity": Vector3(0, 2.5, 0)})
	game.add_shake(0.35)
	game.play_sfx("fury", -1.0)
	_update_ws_visuals()
	game.on_fury_started()


func _try_switch(idx: int) -> void:
	if idx < 0 or idx >= DATA.ELEMENT_ORDER.size():
		return
	var el: String = DATA.ELEMENT_ORDER[idx]
	if not unlocked.has(el):
		game.play_sfx("ui_deny", -8.0)
		game.on_locked_element_hint(el)
		return
	if el == current_element:
		return
	current_element = el
	_update_ws_visuals()
	var color: Color = DATA.ELEMENTS[el]["color"]
	if game.fx_root != null:
		FX.ring(game.fx_root, Vector3(position.x, 0.55, position.z), color, 0.25, 1.6, 0.32, 1.1, 0.1)
		FX.burst(game.fx_root, Vector3(position.x, 1.0, position.z), color, {"amount": 14, "speed_min": 0.8, "speed_max": 2.6, "scale_min": 0.04, "scale_max": 0.1, "lifetime": 0.55, "gravity": Vector3(0, 0.6, 0)})
	game.play_sfx("element_switch", -4.0)


func _update_ws_visuals() -> void:
	var col: Color = get_element_color()
	if fury_active:
		col = Color(1.0, 0.4, 0.12)
	if rune_mat != null:
		rune_mat.emission = col
		rune_mat.emission_energy_multiplier = 2.4 if fury_active else 1.7
		rune_mat.albedo_color = Color(col.r * 0.7, col.g * 0.7, col.b * 0.7)
	if blade_light != null:
		blade_light.light_color = col
		blade_light.light_energy = 1.2 if fury_active else 0.7
	if trail != null:
		trail.base_color = col.lerp(Color.WHITE, 0.25)
		trail.strength_mult = 1.25 if fury_active else 1.0


# ============================================================ melee / powers / finisher

func _do_melee_hit(which: String) -> void:
	var dmg: float = 0.0
	var reach: float = 3.0
	var half_angle: float = 62.0
	var knock: float = 5.0
	var stagger: float = 12.0
	var is_heavy: bool = false
	if which == "heavy":
		dmg = HEAVY_DMG; reach = HEAVY_REACH; half_angle = 82.0; knock = 10.0; stagger = 48.0; is_heavy = true
	else:
		var idx: int = int(which.substr(5))
		dmg = float(LIGHT_DMG[idx]); reach = float(LIGHT_REACH[idx]); stagger = float(LIGHT_STAGGER[idx])
		half_angle = 62.0 + (idx - 1) * 4.0
		knock = 4.5 + idx * 1.2
		is_heavy = idx == 3
	var fwd: Vector3 = forward_dir()
	var hits: int = game.player_melee(global_position, fwd, reach, cos(deg_to_rad(half_angle)), _dmg(dmg), knock, is_heavy, stagger, current_element)
	var col: Color = get_element_color()
	var gp := Vector3(position.x + fwd.x * 1.7, 0.06, position.z + fwd.z * 1.7)
	if which == "heavy" or which == "light3":
		if game.fx_root != null:
			FX.ring(game.fx_root, gp, col, 0.35, 3.6 if which == "heavy" else 2.7, 0.38, 1.25, 0.16)
			FX.burst(game.fx_root, gp + Vector3(0, 0.15, 0), Color(0.72, 0.64, 0.55), {"amount": 18, "speed_min": 1.5, "speed_max": 5.5, "scale_min": 0.06, "scale_max": 0.15, "lifetime": 0.65, "gravity": Vector3(0, -6.0, 0), "additive": false, "extents": Vector3(1.0, 0.15, 0.6)})
			if which == "heavy":
				FX.ring(game.fx_root, gp, col, 0.2, 1.9, 0.5, 0.9, 0.12, true)
		game.play_sfx("slam_heavy" if which == "heavy" else "slam_light", -3.0)
		game.add_shake(0.42 if which == "heavy" else 0.24)
	if hits > 0:
		game.add_shake(0.1 if not is_heavy else 0.22)


func _execute_power(el: String) -> void:
	if game == null:
		return
	var d: Dictionary = DATA.ELEMENTS[el]
	var col: Color = d["color"]
	var center: Vector3 = global_position
	var parent: Node = game.fx_root
	var radius: float = 9.0
	var damage: float = 40.0
	var knock: float = 8.0
	var stagger: float = 25.0
	var opts: Dictionary = {}
	match el:
		"earth":
			radius = 8.8; damage = 46.0; knock = 10.0; stagger = 55.0
			opts = {"burn": 0.0, "freeze": 0.0}
			FX.ring(parent, Vector3(center.x, 0.07, center.z), col, 0.7, 9.2, 0.6, 1.6, 0.24)
			FX.ring(parent, Vector3(center.x, 0.07, center.z), Color(1.0, 0.86, 0.55), 0.4, 6.4, 0.45, 1.4, 0.16, false, 0.06)
			FX.ring(parent, Vector3(center.x, 0.07, center.z), col, 0.5, 6.8, 0.5, 1.1, 0.18, false, 0.12)
			FX.ring(parent, Vector3(center.x, 0.1, center.z), col, 0.5, 4.6, 0.45, 1.0, 0.16, true)
			FX.spikes(parent, Vector3(center.x, 0.03, center.z), "earth", 11, 1.9, 7.0, 5151)
			FX.pillar(parent, Vector3(center.x, 0.02, center.z), col, 1.2, 6.0, 0.65, 0.0, 0.7)
			FX.burst(parent, Vector3(center.x, 0.25, center.z), col, {"amount": 56, "speed_min": 2.5, "speed_max": 11.0, "scale_min": 0.07, "scale_max": 0.2, "lifetime": 0.95, "gravity": Vector3(0, -11.0, 0), "extents": Vector3(3.5, 0.2, 3.5)})
			FX.burst(parent, Vector3(center.x, 0.5, center.z), Color(0.45, 0.34, 0.24), {"amount": 28, "speed_min": 2.0, "speed_max": 7.0, "scale_min": 0.1, "scale_max": 0.24, "lifetime": 1.1, "gravity": Vector3(0, -8.0, 0), "additive": false, "extents": Vector3(2.5, 0.2, 2.5)})
			game.play_sfx("power_earth", 0.0)
			game.add_shake(0.7)
		"air":
			radius = 11.2; damage = 30.0; knock = 18.0; stagger = 22.0
			opts = {"burn": 0.0, "freeze": 0.0}
			FX.ring(parent, Vector3(center.x, 0.07, center.z), col, 0.6, 11.6, 0.5, 1.5, 0.2)
			FX.ring(parent, Vector3(center.x, 0.07, center.z), Color(0.9, 0.98, 1.0), 0.5, 8.4, 0.42, 1.4, 0.14, false, 0.05)
			FX.ring(parent, Vector3(center.x, 0.07, center.z), col, 0.4, 7.0, 0.42, 1.3, 0.16, false, 0.11)
			FX.ring(parent, Vector3(center.x, 0.12, center.z), col, 0.5, 6.0, 0.48, 1.1, 0.2, true)
			FX.ring(parent, Vector3(center.x, 0.12, center.z), col, 0.5, 5.0, 0.42, 0.9, 0.14, true, 0.04, PI / 2.0)
			FX.pillar(parent, Vector3(center.x, 0.02, center.z), col, 1.0, 6.5, 0.55, 0.0, 0.55)
			FX.burst(parent, Vector3(center.x, 0.8, center.z), col, {"amount": 66, "speed_min": 4.0, "speed_max": 15.0, "scale_min": 0.04, "scale_max": 0.13, "lifetime": 0.8, "gravity": Vector3(0, 0.8, 0), "damping_min": 1.0, "damping_max": 3.0, "extents": Vector3(0.8, 0.8, 0.8)})
			game.clear_enemy_projectiles(center, 16.0)
			game.play_sfx("power_air", 0.0)
			game.add_shake(0.45)
		"fire":
			radius = 9.2; damage = 52.0; knock = 8.0; stagger = 24.0
			opts = {"burn": 12.0, "freeze": 0.0}
			FX.ring(parent, Vector3(center.x, 0.07, center.z), col, 0.6, 9.6, 0.55, 1.6, 0.22)
			FX.ring(parent, Vector3(center.x, 0.07, center.z), Color(1.0, 0.82, 0.42), 0.5, 7.2, 0.48, 1.4, 0.16, false, 0.05)
			FX.ring(parent, Vector3(center.x, 0.1, center.z), col, 0.5, 5.2, 0.45, 1.0, 0.16, true)
			FX.pillar(parent, Vector3(center.x, 0.02, center.z), col, 1.3, 7.0, 0.7, 0.0, 0.75)
			var rng := RandomNumberGenerator.new()
			rng.seed = 7711
			for i in 7:
				var a: float = TAU * float(i) / 7.0 + rng.randf_range(-0.25, 0.25)
				var r: float = rng.randf_range(2.2, 7.4)
				FX.pillar(parent, Vector3(center.x + cos(a) * r, 0.02, center.z + sin(a) * r), col if i % 2 == 0 else Color(1.0, 0.78, 0.36), rng.randf_range(0.55, 1.0), rng.randf_range(3.4, 6.2), 0.7, i * 0.045, 0.7)
			FX.burst(parent, Vector3(center.x, 0.5, center.z), col, {"amount": 62, "speed_min": 2.5, "speed_max": 10.0, "scale_min": 0.08, "scale_max": 0.22, "lifetime": 1.0, "gravity": Vector3(0, 2.2, 0), "extents": Vector3(2.5, 0.3, 2.5), "color_end": Color(0.3, 0.04, 0.01, 0.0)})
			FX.burst(parent, Vector3(center.x, 0.3, center.z), Color(1.0, 0.75, 0.3), {"amount": 34, "speed_min": 3.0, "speed_max": 9.0, "scale_min": 0.04, "scale_max": 0.1, "lifetime": 0.8, "gravity": Vector3(0, -3.0, 0), "extents": Vector3(2.0, 0.2, 2.0)})
			game.play_sfx("power_fire", 0.0)
			game.add_shake(0.55)
		"water":
			radius = 9.6; damage = 38.0; knock = 6.0; stagger = 38.0
			opts = {"burn": 0.0, "freeze": 2.3}
			FX.ring(parent, Vector3(center.x, 0.07, center.z), col, 0.6, 10.0, 0.55, 1.5, 0.22)
			FX.ring(parent, Vector3(center.x, 0.07, center.z), Color(0.9, 0.98, 1.0), 0.5, 7.6, 0.46, 1.5, 0.16, false, 0.05)
			FX.ring(parent, Vector3(center.x, 0.1, center.z), col, 0.5, 5.0, 0.45, 1.1, 0.16, true)
			FX.spikes(parent, Vector3(center.x, 0.03, center.z), "ice", 12, 1.8, 7.0, 8228)
			FX.pillar(parent, Vector3(center.x, 0.02, center.z), col, 1.0, 5.5, 0.6, 0.0, 0.55)
			FX.burst(parent, Vector3(center.x, 0.7, center.z), Color(0.72, 0.9, 1.0), {"amount": 58, "speed_min": 2.0, "speed_max": 9.0, "scale_min": 0.05, "scale_max": 0.15, "lifetime": 0.9, "gravity": Vector3(0, -4.0, 0), "extents": Vector3(2.5, 0.5, 2.5)})
			FX.burst(parent, Vector3(center.x, 1.0, center.z), Color(0.55, 1.0, 0.75), {"amount": 24, "speed_min": 0.6, "speed_max": 2.4, "scale_min": 0.05, "scale_max": 0.12, "lifetime": 1.1, "gravity": Vector3(0, 1.8, 0), "extents": Vector3(0.7, 0.8, 0.7)})
			game.play_sfx("power_water", 0.0)
			game.add_shake(0.42)
	opts["power_element"] = el
	var hits: int = game.player_aoe(center, radius, _dmg(damage), el, knock, stagger, opts)
	game.on_hero_power(el, center, radius)
	# keep the hero planted while channelling
	if hits > 0:
		game.play_sfx("power_impact", -2.0)


func _start_finisher(target) -> void:
	_clear_action()
	action = "finisher"
	action_t = 0.0
	action_dur = 0.95
	hit_time = 0.36
	hit_done = false
	finisher_target = target
	var d: Vector3 = target.global_position - global_position
	d.y = 0.0
	if d.length_squared() > 0.01:
		_face_direction(d.normalized(), 1.0)
	game.play_sfx("finisher_whoosh", -2.0)


func _advance_finisher(delta: float) -> void:
	if not hit_done and finisher_target != null and is_instance_valid(finisher_target):
		var d: Vector3 = finisher_target.global_position - global_position
		d.y = 0.0
		var dist: float = d.length()
		if dist > 2.3 and action_t < hit_time:
			var dir: Vector3 = d / dist
			var nxt: Vector3 = game.clamp_player_position(position + dir * 13.0 * delta)
			position.x = nxt.x
			position.z = nxt.z
			_face_direction(dir, 0.3)
	if not hit_done and action_t >= hit_time:
		hit_done = true
		var target = finisher_target
		var col: Color = get_element_color()
		if target != null and is_instance_valid(target):
			var tp: Vector3 = target.global_position
			if target.has_method("take_finisher"):
				target.take_finisher(self)
			if game.fx_root != null:
				FX.ring(game.fx_root, Vector3(tp.x, 0.07, tp.z), col, 0.4, 5.2, 0.55, 1.7, 0.22)
				FX.ring(game.fx_root, Vector3(tp.x, 0.07, tp.z), Color(1.0, 0.92, 0.8), 0.3, 3.4, 0.4, 1.5, 0.16)
				FX.pillar(game.fx_root, Vector3(tp.x, 0.02, tp.z), col, 1.1, 6.5, 0.65, 0.0, 0.7)
				FX.burst(game.fx_root, Vector3(tp.x, 1.0, tp.z), col, {"amount": 52, "speed_min": 3.0, "speed_max": 11.0, "scale_min": 0.07, "scale_max": 0.2, "lifetime": 0.9, "gravity": Vector3(0, -3.0, 0)})
		game.add_shake(0.65)
		game.play_sfx("finisher_impact", 0.0)
		game.heal_hero(10.0, true)
		gain_fury(14.0)


# ============================================================ state callbacks

func gain_fury(amount: float) -> void:
	if fury_active or dead:
		return
	fury = clampf(fury + amount, 0.0, max_fury)
	if fury >= max_fury - 0.01 and not _fury_notified:
		_fury_notified = true
		if game != null:
			game.on_fury_ready()


func on_damage_dealt(amount: float) -> void:
	if dead or amount <= 0.0:
		return
	if fury_active:
		if game != null:
			game.heal_hero(amount * 0.16, true)
	else:
		gain_fury(amount * 0.42)


func on_hurt(source_pos: Vector3, knockback: float, amount: float) -> void:
	if dead:
		return
	gain_fury(5.0)
	if action == "power" or action == "finisher":
		return
	var away: Vector3 = global_position - source_pos
	away.y = 0.0
	if away.length_squared() < 0.01:
		away = -forward_dir()
	away = away.normalized()
	_clear_action()
	action = "hurt"
	action_t = 0.0
	action_dur = 0.34
	hit_time = 0.0
	combo_next = 1
	lunge_vel = away * knockback * 1.25


func on_death() -> void:
	if dead:
		return
	_clear_action()
	dead = true
	dead_t = 0.0
	control_enabled = false
	if aura_particles != null:
		aura_particles.emitting = false


# ============================================================ procedural rig

func _joint(parent: Node, pos: Vector3, node_name: String = "Joint") -> Node3D:
	var n := Node3D.new()
	n.name = node_name
	parent.add_child(n)
	n.position = pos
	return n


func _limb(parent: Node, top_r: float, bottom_r: float, length: float, material: Material, sides: int = 8) -> MeshInstance3D:
	return FX.cylinder(parent, top_r, bottom_r, length, Vector3(0, -length * 0.5, 0), material, Vector3.ZERO, sides, "Limb")





func _apply_skin_shader(root: Node3D) -> void:
	var shader: Shader = load("res://shaders/skin.gdshader")
	if shader == null:
		return
	var stack: Array = [root]
	while stack.size() > 0:
		var n = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var mesh := mi.mesh
			if mesh == null:
				continue
			var surface_count := mesh.get_surface_count()
			for si in range(surface_count):
				var src: Material = mi.get_active_material(si)
				if src == null:
					src = mesh.surface_get_material(si)
				var albedo := Color(0.45, 0.30, 0.22, 1.0)
				var metallic := 0.0
				var rough := 0.48
				var mname := String(src.resource_name).to_lower() if src != null else ""
				var nname := String(mi.name).to_lower()
				var is_skin := true
				if src is StandardMaterial3D:
					var sm := src as StandardMaterial3D
					albedo = sm.albedo_color
					metallic = sm.metallic
					rough = sm.roughness
					if sm.metallic > 0.45 or mname.find("gold") != -1 or mname.find("steel") != -1 or mname.find("armor") != -1 or mname.find("cloth") != -1 or mname.find("leather") != -1 or mname.find("hair") != -1:
						is_skin = false
				if mname.find("skin") != -1 or nname.find("head") != -1 or nname.find("arm") != -1 or nname.find("leg") != -1 or nname.find("body") != -1 or nname.find("torso") != -1:
					is_skin = true
				if nname.find("blade") != -1 or nname.find("weapon") != -1 or nname.find("cloth") != -1 or nname.find("boot") != -1 or nname.find("belt") != -1 or nname.find("hair") != -1 or nname.find("eye") != -1:
					is_skin = false
				if not is_skin:
					continue
				var mat := ShaderMaterial.new()
				mat.shader = shader
				mat.set_shader_parameter("albedo", albedo)
				mat.set_shader_parameter("roughness", rough)
				mat.set_shader_parameter("metallic", metallic)
				mat.set_shader_parameter("subsurface", 0.6)
				mat.set_shader_parameter("subsurface_color", Color(0.9, 0.28, 0.14))
				mat.set_shader_parameter("rim", 0.38)
				mat.set_shader_parameter("rim_tint", 0.7)
				mat.set_shader_parameter("rim_color", Color(1.0, 0.72, 0.55))
				mat.set_shader_parameter("detail_normal_scale", 1.2)
				mat.set_shader_parameter("detail_uv_scale", 10.0)
				mat.set_shader_parameter("sweat_amount", 0.2)
				mat.set_shader_parameter("blood_amount", 0.0)
				mat.set_shader_parameter("dirt_amount", 0.05)
				mi.set_surface_override_material(si, mat)

func set_battle_grime(sweat: float, blood: float, dirt: float) -> void:
	if _imported_model == null:
		return
	var stack: Array = [_imported_model]
	while stack.size() > 0:
		var n = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			for si in range(mi.get_surface_override_material_count()):
				var m = mi.get_surface_override_material(si)
				if m is ShaderMaterial:
					var sm := m as ShaderMaterial
					sm.set_shader_parameter("sweat_amount", clampf(sweat,0.0,1.0))
					sm.set_shader_parameter("blood_amount", clampf(blood,0.0,1.0))
					sm.set_shader_parameter("dirt_amount", clampf(dirt,0.0,1.0))
func _try_attach_imported_model() -> void:
	var ML = load("res://scripts/model_loader.gd")
	if ML == null or visual == null:
		return
	var m = ML.try_attach(visual, "res://assets/models/tamilan.glb", 1.0, 0.0)
	if m != null:
		_imported_model = m
		var ap = m.find_child("AnimationPlayer", true, false)
		if ap is AnimationPlayer:
			_imported_anim = ap
		_apply_skin_shader(m)
		for c in visual.get_children():
			if c == m:
				continue
			if String(c.name).to_lower().find('trail') != -1:
				continue
			c.visible = false
func _build_rig() -> void:
	mat_skin = FX.mat(Color(0.50, 0.29, 0.18), 0.55)
	mat_skin.subsurf_scatter_enabled = true
	mat_skin.subsurf_scatter_strength = 0.45
	mat_skin.subsurf_scatter_skin_mode = true
	mat_skin.subsurf_scatter_transmittance_color = Color(0.9, 0.28, 0.14)
	mat_skin.subsurf_scatter_transmittance_depth = 0.25
	mat_skin.rim_enabled = true
	mat_skin.rim = 0.35
	mat_skin.rim_tint = 0.7
	mat_skin_dark = FX.mat(Color(0.36, 0.20, 0.13), 0.58)
	mat_skin_dark.subsurf_scatter_enabled = true
	mat_skin_dark.subsurf_scatter_strength = 0.35
	mat_skin_dark.subsurf_scatter_skin_mode = true
	mat_skin_dark.subsurf_scatter_transmittance_color = Color(0.9, 0.28, 0.14)
	mat_skin_dark.rim_enabled = true
	mat_skin_dark.rim = 0.25
	mat_hair = FX.mat(Color(0.035, 0.027, 0.025), 0.52)
	mat_cloth = FX.mat(Color(0.34, 0.06, 0.05), 0.84)
	mat_gold = FX.mat(Color(0.88, 0.66, 0.28), 0.3, 0.86)
	mat_armor = FX.mat(Color(0.115, 0.105, 0.12), 0.42, 0.68)
	mat_leather = FX.mat(Color(0.16, 0.095, 0.06), 0.86)
	mat_steel = FX.mat(Color(0.72, 0.75, 0.80), 0.2, 0.94)
	rune_mat = FX.mat(Color(0.95, 0.8, 0.52), 0.32, 0.3, Color(0.95, 0.8, 0.52), 1.7)
	var ivory := FX.mat(Color(0.86, 0.8, 0.68), 0.5)
	var cloth_dark := FX.mat(Color(0.2, 0.035, 0.03), 0.86)
	var eye_mat := FX.mat(Color(0.95, 0.86, 0.66), 0.3, 0.0, Color(1.0, 0.7, 0.35), 0.7)

	visual = Node3D.new()
	visual.name = "Visual"
	add_child(visual)
	var rig_root := Node3D.new()
	rig_root.name = "RigRoot"
	visual.add_child(rig_root)

	hips = _joint(rig_root, Vector3(0, 1.08, 0), "Hips")
	# --- waist, dhoti and belt
	FX.cylinder(hips, 0.235, 0.30, 0.5, Vector3(0, -0.2, 0), mat_cloth, Vector3.ZERO, 10, "DhotiWrap")
	FX.torus(hips, 0.255, 0.325, Vector3(0, 0.03, 0), mat_gold, Vector3.ZERO, Vector3(1.0, 0.42, 1.0), "Belt")
	FX.sphere(hips, 0.075, Vector3(0, 0.04, -0.3), mat_gold, Vector3(1.0, 1.25, 0.55), "BeltJewel")
	FX.box(hips, Vector3(0.34, 0.07, 0.06), Vector3(0, 0.16, 0.26), mat_gold, Vector3.ZERO, "BackBuckle")
	cloth_front = _joint(hips, Vector3(0, -0.02, -0.275), "ClothFront")
	FX.box(cloth_front, Vector3(0.24, 0.64, 0.035), Vector3(0, -0.32, 0), mat_cloth, Vector3.ZERO, "DhotiFlap")
	FX.box(cloth_front, Vector3(0.26, 0.08, 0.045), Vector3(0, -0.62, 0), mat_gold)
	FX.box(cloth_front, Vector3(0.05, 0.58, 0.05), Vector3(0.08, -0.31, -0.005), mat_gold)
	cloth_back = _joint(hips, Vector3(0, -0.02, 0.275), "ClothBack")
	FX.box(cloth_back, Vector3(0.36, 0.72, 0.035), Vector3(0, -0.36, 0), cloth_dark, Vector3.ZERO, "DhotiBack")
	FX.box(cloth_back, Vector3(0.38, 0.07, 0.045), Vector3(0, -0.7, 0), mat_gold)

	# --- legs
	leg_l = _joint(hips, Vector3(-0.19, -0.08, 0), "LegL")
	_limb(leg_l, 0.155, 0.125, 0.46, mat_cloth, 9)
	FX.torus(leg_l, 0.12, 0.165, Vector3(0, -0.3, 0), mat_gold, Vector3.ZERO, Vector3(1, 0.36, 1))
	knee_l = _joint(leg_l, Vector3(0, -0.46, 0), "KneeL")
	FX.sphere(knee_l, 0.125, Vector3.ZERO, mat_leather, Vector3(1, 0.8, 1))
	_limb(knee_l, 0.125, 0.095, 0.46, mat_skin, 9)
	# greave and gold anklet
	FX.cylinder(knee_l, 0.112, 0.132, 0.27, Vector3(0, -0.2, 0), mat_armor, Vector3.ZERO, 9, "Greave")
	FX.box(knee_l, Vector3(0.05, 0.26, 0.04), Vector3(0, -0.2, -0.125), mat_gold)
	FX.torus(knee_l, 0.1, 0.14, Vector3(0, -0.37, 0), mat_gold, Vector3.ZERO, Vector3(1, 0.42, 1))
	FX.box(knee_l, Vector3(0.185, 0.115, 0.34), Vector3(0, -0.46, -0.09), mat_leather, Vector3.ZERO, "FootL")
	FX.box(knee_l, Vector3(0.195, 0.06, 0.14), Vector3(0, -0.44, -0.2), mat_gold)
	leg_r = _joint(hips, Vector3(0.19, -0.08, 0), "LegR")
	_limb(leg_r, 0.155, 0.125, 0.46, mat_cloth, 9)
	FX.torus(leg_r, 0.12, 0.165, Vector3(0, -0.3, 0), mat_gold, Vector3.ZERO, Vector3(1, 0.36, 1))
	knee_r = _joint(leg_r, Vector3(0, -0.46, 0), "KneeR")
	FX.sphere(knee_r, 0.125, Vector3.ZERO, mat_leather, Vector3(1, 0.8, 1))
	_limb(knee_r, 0.125, 0.095, 0.46, mat_skin, 9)
	FX.cylinder(knee_r, 0.112, 0.132, 0.27, Vector3(0, -0.2, 0), mat_armor, Vector3.ZERO, 9, "Greave")
	FX.box(knee_r, Vector3(0.05, 0.26, 0.04), Vector3(0, -0.2, -0.125), mat_gold)
	FX.torus(knee_r, 0.1, 0.14, Vector3(0, -0.37, 0), mat_gold, Vector3.ZERO, Vector3(1, 0.42, 1))
	FX.box(knee_r, Vector3(0.185, 0.115, 0.34), Vector3(0, -0.46, -0.09), mat_leather, Vector3.ZERO, "FootR")
	FX.box(knee_r, Vector3(0.195, 0.06, 0.14), Vector3(0, -0.44, -0.2), mat_gold)

	# --- torso
	torso = _joint(hips, Vector3(0, 0.1, 0), "Torso")
	FX.capsule(torso, 0.215, 0.5, Vector3(0, 0.22, 0), mat_skin, Vector3(1.12, 1.0, 0.82), Vector3.ZERO, "Abdomen")
	# muscled cuirass
	FX.box(torso, Vector3(0.64, 0.46, 0.38), Vector3(0, 0.45, 0), mat_armor, Vector3.ZERO, "Cuirass")
	FX.sphere(torso, 0.27, Vector3(-0.17, 0.48, -0.16), mat_armor, Vector3(1.0, 0.78, 0.55), "PecL")
	FX.sphere(torso, 0.27, Vector3(0.17, 0.48, -0.16), mat_armor, Vector3(1.0, 0.78, 0.55), "PecR")
	FX.box(torso, Vector3(0.68, 0.06, 0.41), Vector3(0, 0.25, 0), mat_gold, Vector3.ZERO, "CuirassTrim")
	FX.box(torso, Vector3(0.13, 0.44, 0.05), Vector3(0, 0.46, -0.21), mat_gold, Vector3(0, 0, 0.62))
	FX.box(torso, Vector3(0.13, 0.44, 0.05), Vector3(0, 0.46, -0.215), mat_gold, Vector3(0, 0, -0.62))
	FX.torus(torso, 0.085, 0.12, Vector3(0, 0.49, -0.215), FX.glow_mat(Color(1.0, 0.72, 0.32), 1.1), Vector3(PI / 2.0, 0, 0), Vector3.ONE, "ChestRune")
	FX.sphere(torso, 0.055, Vector3(0, 0.49, -0.225), FX.glow_mat(Color(1.0, 0.8, 0.45), 1.8), Vector3(1, 1, 0.6))
	# back plate and short waist cape
	FX.box(torso, Vector3(0.56, 0.48, 0.16), Vector3(0, 0.46, 0.16), mat_armor)
	FX.box(torso, Vector3(0.3, 0.62, 0.04), Vector3(0, -0.02, 0.25), cloth_dark, Vector3(0.12, 0, 0), "WaistCape")
	FX.box(torso, Vector3(0.32, 0.07, 0.05), Vector3(0, -0.33, 0.29), mat_gold, Vector3(0.12, 0, 0))
	# shoulder pauldrons
	for sx in [-1.0, 1.0]:
		FX.sphere(torso, 0.21, Vector3(sx * 0.42, 0.6, 0), mat_gold, Vector3(1.05, 0.62, 1.0), "Pauldron")
		FX.box(torso, Vector3(0.34, 0.07, 0.4), Vector3(sx * 0.46, 0.57, 0), mat_armor, Vector3(0, 0, sx * -0.24))
		FX.box(torso, Vector3(0.07, 0.28, 0.34), Vector3(sx * 0.5, 0.52, 0), cloth_dark, Vector3(0, 0, sx * -0.2), "ShoulderCloth")
		# cape strips flowing from the shoulders
		var cape := _joint(torso, Vector3(sx * 0.26, 0.55, 0.2), "CapeL" if sx < 0 else "CapeR")
		if sx < 0:
			cape_l = cape
		else:
			cape_r = cape
		FX.box(cape, Vector3(0.34, 1.18, 0.035), Vector3(0, -0.59, 0.05), cloth_dark, Vector3(-0.1, 0, 0), "CapeCloth")
		FX.box(cape, Vector3(0.36, 0.09, 0.04), Vector3(0, -1.15, 0.11), mat_cloth, Vector3(-0.1, 0, 0))
		FX.box(cape, Vector3(0.05, 0.9, 0.04), Vector3(sx * 0.01, -0.55, 0.075), mat_gold, Vector3(-0.1, 0, 0))
	# neck + necklaces
	FX.cylinder(torso, 0.095, 0.12, 0.17, Vector3(0, 0.72, 0), mat_skin, Vector3.ZERO, 9, "Neck")
	FX.torus(torso, 0.16, 0.215, Vector3(0, 0.67, -0.02), mat_gold, Vector3(0.22, 0, 0), Vector3(1, 0.42, 0.9), "Torque")
	FX.torus(torso, 0.17, 0.215, Vector3(0, 0.6, -0.04), FX.mat(Color(0.95, 0.8, 0.45), 0.35, 0.55), Vector3(0.28, 0, 0), Vector3(1, 0.42, 0.9), "Chain")

	# --- head
	head = _joint(torso, Vector3(0, 0.78, 0), "Head")
	FX.sphere(head, 0.165, Vector3(0, 0.14, 0), mat_skin, Vector3(0.93, 1.08, 0.96), "Skull")
	FX.box(head, Vector3(0.24, 0.17, 0.1), Vector3(0, 0.05, -0.13), mat_skin_dark, Vector3.ZERO, "Jaw")
	# hair, topknot and gold hair-band
	FX.sphere(head, 0.176, Vector3(0, 0.19, 0.035), mat_hair, Vector3(0.96, 0.94, 1.0), "Hair")
	FX.sphere(head, 0.075, Vector3(0, 0.36, 0.1), mat_hair, Vector3(0.9, 1.15, 0.9), "TopKnot")
	FX.torus(head, 0.052, 0.082, Vector3(0, 0.3, 0.095), mat_gold, Vector3.ZERO, Vector3(1, 0.6, 1), "HairBand")
	FX.box(head, Vector3(0.05, 0.19, 0.05), Vector3(0, 0.39, 0.1), mat_hair, Vector3(0.1, 0, 0))
	# face
	FX.box(head, Vector3(0.24, 0.032, 0.04), Vector3(0, 0.195, -0.15), mat_hair, Vector3.ZERO, "Brow")
	FX.box(head, Vector3(0.052, 0.02, 0.02), Vector3(-0.058, 0.168, -0.16), eye_mat)
	FX.box(head, Vector3(0.052, 0.02, 0.02), Vector3(0.058, 0.168, -0.16), eye_mat)
	FX.cone(head, 0.032, 0.1, Vector3(0, 0.12, -0.178), mat_skin, Vector3(-0.28, 0, 0), 5, "Nose")
	FX.box(head, Vector3(0.11, 0.022, 0.03), Vector3(0, 0.075, -0.17), mat_hair, Vector3(0, 0, 0.18), "MoustacheL")
	FX.box(head, Vector3(0.11, 0.022, 0.03), Vector3(0, 0.075, -0.17), mat_hair, Vector3(0, 0, -0.18), "MoustacheR")
	FX.cone(head, 0.085, 0.19, Vector3(0, -0.02, -0.125), mat_hair, Vector3(-0.14, 0, 0), 7, "Beard")
	FX.box(head, Vector3(0.03, 0.09, 0.05), Vector3(-0.175, 0.13, 0), mat_skin_dark)
	FX.box(head, Vector3(0.03, 0.09, 0.05), Vector3(0.175, 0.13, 0), mat_skin_dark)
	FX.torus(head, 0.045, 0.07, Vector3(-0.19, 0.04, 0), mat_gold, Vector3(0, 0, PI / 2.0), Vector3(1, 1, 0.6), "EarringL")
	FX.torus(head, 0.045, 0.07, Vector3(0.19, 0.04, 0), mat_gold, Vector3(0, 0, PI / 2.0), Vector3(1, 1, 0.6), "EarringR")
	# sacred tripundra on the forehead
	FX.box(head, Vector3(0.13, 0.018, 0.02), Vector3(0, 0.235, -0.163), ivory, Vector3.ZERO, "AshMark1")
	FX.box(head, Vector3(0.15, 0.018, 0.02), Vector3(0, 0.212, -0.171), ivory, Vector3.ZERO, "AshMark2")
	FX.box(head, Vector3(0.11, 0.018, 0.02), Vector3(0, 0.19, -0.17), ivory, Vector3.ZERO, "AshMark3")
	FX.sphere(head, 0.022, Vector3(0, 0.212, -0.182), FX.glow_mat(Color(1.0, 0.3, 0.12), 1.6), Vector3.ONE, "ThirdEye")

	# --- arms
	arm_l = _joint(torso, Vector3(-0.43, 0.54, 0), "ArmL")
	FX.cylinder(arm_l, 0.13, 0.12, 0.34, Vector3(0, -0.17, 0), mat_skin, Vector3.ZERO, 9)
	FX.sphere(arm_l, 0.148, Vector3(0, -0.1, 0), mat_armor, Vector3(1.0, 0.85, 1.0), "UpperArmorL")
	elbow_l = _joint(arm_l, Vector3(0, -0.55, 0), "ElbowL")
	FX.sphere(elbow_l, 0.115, Vector3.ZERO, mat_skin_dark)
	_limb(elbow_l, 0.11, 0.088, 0.5, mat_skin, 9)
	FX.cylinder(elbow_l, 0.1, 0.122, 0.24, Vector3(0, -0.3, 0), mat_armor, Vector3.ZERO, 9, "BracerL")
	FX.box(elbow_l, Vector3(0.04, 0.24, 0.035), Vector3(0, -0.3, -0.115), mat_gold)
	FX.torus(elbow_l, 0.085, 0.118, Vector3(0, -0.19, 0), mat_gold, Vector3.ZERO, Vector3(1, 0.45, 1))
	FX.sphere(elbow_l, 0.105, Vector3(0, -0.525, 0), mat_skin_dark, Vector3(1.0, 1.1, 1.0), "HandL")
	arm_r = _joint(torso, Vector3(0.43, 0.54, 0), "ArmR")
	FX.cylinder(arm_r, 0.13, 0.12, 0.34, Vector3(0, -0.17, 0), mat_skin, Vector3.ZERO, 9)
	FX.sphere(arm_r, 0.148, Vector3(0, -0.1, 0), mat_armor, Vector3(1.0, 0.85, 1.0), "UpperArmorR")
	elbow_r = _joint(arm_r, Vector3(0, -0.55, 0), "ElbowR")
	FX.sphere(elbow_r, 0.115, Vector3.ZERO, mat_skin_dark)
	_limb(elbow_r, 0.11, 0.088, 0.5, mat_skin, 9)
	FX.cylinder(elbow_r, 0.1, 0.122, 0.24, Vector3(0, -0.3, 0), mat_armor, Vector3.ZERO, 9, "BracerR")
	FX.box(elbow_r, Vector3(0.04, 0.24, 0.035), Vector3(0, -0.3, -0.115), mat_gold)
	FX.torus(elbow_r, 0.085, 0.118, Vector3(0, -0.19, 0), mat_gold, Vector3.ZERO, Vector3(1, 0.45, 1))
	FX.sphere(elbow_r, 0.105, Vector3(0, -0.525, 0), mat_skin_dark, Vector3(1.0, 1.1, 1.0), "HandR")

	# --- greatsword: "Kumari" â€” the blade of the south
	weapon = _joint(elbow_r, Vector3(0, -0.535, 0), "Weapon")
	var chaos_metal := FX.mat(Color(0.72, 0.58, 0.28), 0.28, 0.9)
	var chaos_edge := FX.mat(Color(0.95, 0.82, 0.45), 0.18, 0.95, Color(1.0, 0.45, 0.15), 0.6)
	FX.cylinder(weapon, 0.04, 0.05, 0.42, Vector3(0, 0.04, 0), mat_leather, Vector3.ZERO, 8, "Grip")
	for i in 4:
		FX.torus(weapon, 0.042, 0.06, Vector3(0, -0.1 + i * 0.08, 0), chaos_metal, Vector3.ZERO, Vector3(1, 0.5, 1))
	FX.sphere(weapon, 0.075, Vector3(0, 0.28, 0), chaos_metal, Vector3(1, 0.85, 1), "Pommel")
	FX.box(weapon, Vector3(0.34, 0.09, 0.14), Vector3(0, -0.19, 0), chaos_metal, Vector3.ZERO, "Guard")
	FX.cone(weapon, 0.085, 0.24, Vector3(-0.2, -0.12, 0), chaos_metal, Vector3(0, 0, 0.85), 6, "QuillonL")
	FX.cone(weapon, 0.085, 0.24, Vector3(0.2, -0.12, 0), chaos_metal, Vector3(0, 0, -0.85), 6, "QuillonR")
	FX.box(weapon, Vector3(0.18, 1.45, 0.06), Vector3(0, -0.98, 0), chaos_metal, Vector3.ZERO, "Blade")
	FX.box(weapon, Vector3(0.06, 1.35, 0.075), Vector3(0, -0.95, 0), chaos_edge, Vector3.ZERO, "RuneChannel")
	for sx in [-1.0, 1.0]:
		FX.box(weapon, Vector3(0.03, 1.2, 0.09), Vector3(sx * 0.085, -0.95, 0), FX.mat(Color(1.0, 0.85, 0.45), 0.16, 0.9, Color(1.0,0.35,0.1), 0.8), Vector3(0, 0, 0), "Edge")
	FX.cone(weapon, 0.12, 0.38, Vector3(0, -1.9, 0), FX.mat(Color(1.0, 0.85, 0.45), 0.14, 0.95, Color(1.0,0.35,0.1), 0.8), Vector3(PI, 0, 0), 4, "BladeTip")
	# chain links (visual)
	for i in 6:
		FX.torus(weapon, 0.035, 0.055, Vector3(0.0, 0.35 + i*0.09, 0.06 + i*0.02), chaos_metal, Vector3(0.4, 0.2*i, PI/2), Vector3(1,1,1), "Chain")
	blade_base = _joint(weapon, Vector3(0, -0.32, 0), "BladeBase")
	blade_tip = _joint(weapon, Vector3(0, -2.05, 0), "BladeTip")
	# sword idle rotation
	rig_root.rotation = Vector3.ZERO
	rig_root.position = Vector3.ZERO
	weapon.rotation.x = 1.05
	weapon.rotation.z = 0.0


func _build_effects() -> void:
	var parent: Node = get_parent()
	if parent == null:
		return
	# blade trail
	trail = FX.BladeTrail.new()
	trail.name = "BladeTrail"
	parent.add_child(trail)
	if game != null and game.fx_root != null:
		# re-home persistent trail to fx root so it survives world reloads
		parent.remove_child(trail)
		game.fx_root.add_child(trail)
	# Rage aura
	aura_particles = FX.make_particles(self, Vector3(0, 1.0, 0), Color(1.0, 0.42, 0.12), {
		"one_shot": false, "auto_free": false, "local_coords": false, "amount": 42, "lifetime": 0.75,
		"shape": "box", "extents": Vector3(0.45, 0.95, 0.45), "direction": Vector3.UP, "spread": 20.0,
		"gravity": Vector3(0, 3.0, 0), "speed_min": 1.4, "speed_max": 3.6, "scale_min": 0.07, "scale_max": 0.18,
		"damping_min": 0.2, "damping_max": 0.8, "angular_min": -90.0, "angular_max": 90.0,
		"color_end": Color(0.6, 0.08, 0.02, 0.0)
	})
	aura_particles.emitting = false
	blade_light = OmniLight3D.new()
	blade_light.name = "BladeLight"
	blade_light.omni_range = 6.0
	blade_light.light_energy = 0.7
	blade_light.light_color = Color(0.95, 0.8, 0.52)
	blade_light.shadow_enabled = false
	aura_particles.add_child(blade_light)
	blade_light.position = Vector3(0, 0.3, 0)


# ============================================================ procedural animation

func _ease_rot(node: Node3D, target: Vector3, delta: float, rate: float = 16.0) -> void:
	var k: float = 1.0 - exp(-rate * delta)
	node.rotation.x = lerp_angle(node.rotation.x, target.x, k)
	node.rotation.y = lerp_angle(node.rotation.y, target.y, k)
	node.rotation.z = lerp_angle(node.rotation.z, target.z, k)


func _ease_val(node: Node3D, axis: String, target: float, delta: float, rate: float = 16.0) -> void:
	var k: float = 1.0 - exp(-rate * delta)
	match axis:
		"x": node.position.x = lerpf(node.position.x, target, k)
		"y": node.position.y = lerpf(node.position.y, target, k)
		"z": node.position.z = lerpf(node.position.z, target, k)


func _update_imported_anim() -> void:
	if _imported_anim == null or not is_instance_valid(_imported_anim):
		return
	var want := "Idle"
	if dead:
		want = "Hit"
	elif action == "finisher":
		want = "Finisher"
	elif action == "power":
		want = "Power"
	elif action in ["attack_l", "attack_r", "attack_h"]:
		want = "Attack"
	elif action == "dodge":
		want = "Dodge"
	elif action == "hurt":
		want = "Hit"
	elif not is_on_floor():
		want = "Jump"
	elif velocity.length() > 0.4:
		want = "Run"
	else:
		want = "Idle"
	if _imported_anim.has_animation(want):
		if _imported_anim.current_animation != want:
			_imported_anim.play(want)
	else:
		var names = _imported_anim.get_animation_list()
		if names.size() > 0 and _imported_anim.current_animation != names[0]:
			_imported_anim.play(names[0])

func _animate(delta: float) -> void:
	_update_imported_anim()
	anim_t += delta
	var rig: Node3D = visual.get_node("RigRoot")
	var base_hips_y: float = 1.08
	var hips_y: float = base_hips_y
	var root_pos := Vector3.ZERO
	var root_rot := Vector3.ZERO
	var torso_rot := Vector3(-0.03 + 0.025 * sin(anim_t * 1.7), 0.03 * sin(anim_t * 0.9), 0.0)
	var head_rot := Vector3(0.05 + 0.02 * sin(anim_t * 1.3), -0.03 * sin(anim_t * 0.7), 0.0)
	var a_l := Vector3(0.08 + 0.04 * sin(anim_t * 1.8), 0.0, -0.17)
	var e_l := 0.22
	var a_r := Vector3(0.32 + 0.04 * sin(anim_t * 1.8), 0.0, 0.34)
	var e_r := 0.62
	var w_r := Vector3(1.02, 0.0, 0.0)
	var l_l := Vector3(0.03, 0.0, 0.05)
	var k_l := 0.06
	var l_r := Vector3(-0.03, 0.0, -0.05)
	var k_r := 0.06
	var c_f := 0.04 + 0.025 * sin(anim_t * 1.9)
	var c_b := -0.05
	var c_cape := -0.1
	var feet_plant: bool = true
	var direct_rig: bool = false
	var trail_power: float = 0.0
	var trail_phase: float = 0.0

	if dead:
		_is_moving = false
		var d: float = clampf(dead_t / 1.0, 0.0, 1.0)
		var ds: float = smoothstep(0.0, 1.0, d)
		root_rot.x = ds * 1.42
		root_pos.y = ds * 0.16
		hips_y = lerpf(base_hips_y, base_hips_y - 0.28, ds)
		torso_rot = Vector3(-0.25 * (1.0 - ds) + 0.1 * ds, 0.0, 0.05 * ds)
		head_rot = Vector3(-0.15, 0.3 * ds, 0.0)
		a_l = Vector3(0.25, 0.0, -1.05 * ds - 0.15)
		e_l = 0.45
		a_r = Vector3(0.35, 0.0, 0.95 * ds + 0.3)
		e_r = 0.5
		w_r = Vector3(0.45, 0.0, 0.4)
		l_l = Vector3(0.25, 0.0, 0.15)
		k_l = 0.5
		l_r = Vector3(0.1, 0.0, -0.12)
		k_r = 0.32
		direct_rig = true
	elif cutscene_pose != "":
		_is_moving = false
		match cutscene_pose:
			"kneel":
				var br: float = sin(cutscene_t * 1.6) * 0.012
				hips_y = 0.6
				l_l = Vector3(1.3, 0.0, 0.1)
				k_l = -2.08
				l_r = Vector3(0.98, 0.0, -0.1)
				k_r = -1.7
				torso_rot = Vector3(-0.42 + br, 0.0, 0.0)
				head_rot = Vector3(-0.3 + br, 0.0, 0.0)
				a_l = Vector3(0.4, 0.0, -0.28)
				e_l = 0.6
				a_r = Vector3(0.52, 0.0, 0.24)
				e_r = 0.5
				w_r = Vector3(0.12, 0.0, 0.0)
				c_f = 0.22
				c_b = -0.35
				c_cape = -0.16
				feet_plant = false
			"power", "unlock":
				root_pos.y = 0.16 + 0.055 * sin(cutscene_t * 3.1)
				hips_y = base_hips_y - 0.08
				l_l = Vector3(0.22, 0.0, 0.16)
				k_l = -0.32
				l_r = Vector3(-0.14, 0.0, -0.16)
				k_r = -0.28
				var roar: float = 0.5 + 0.5 * sin(cutscene_t * 4.2)
				a_l = Vector3(0.4, 0.0, -1.28 - 0.12 * roar)
				e_l = 0.32 + 0.1 * roar
				a_r = Vector3(0.4, 0.0, 1.28 + 0.12 * roar)
				e_r = 0.32 + 0.1 * roar
				w_r = Vector3(1.15, 0.0, 0.2)
				torso_rot = Vector3(0.28 + 0.05 * roar, 0.0, 0.0)
				head_rot = Vector3(-0.42 - 0.08 * roar, 0.0, 0.0)
				c_f = 0.32 + 0.1 * roar
				c_b = -0.45 - 0.12 * roar
				c_cape = -0.55 - 0.18 * roar
				feet_plant = false
			"roar":
				hips_y = base_hips_y - 0.06
				l_l = Vector3(0.12, 0.0, 0.2)
				k_l = -0.25
				l_r = Vector3(-0.12, 0.0, -0.2)
				k_r = -0.25
				var rr: float = 0.5 + 0.5 * sin(cutscene_t * 5.0)
				a_l = Vector3(-0.32, 0.0, -1.02 - 0.1 * rr)
				e_l = 0.55
				a_r = Vector3(-0.25, 0.0, 1.02 + 0.1 * rr)
				e_r = 0.6
				w_r = Vector3(0.85, 0.0, 0.35)
				torso_rot = Vector3(0.26 + 0.05 * rr, 0.0, 0.0)
				head_rot = Vector3(-0.45 - 0.08 * rr, 0.0, 0.0)
				c_b = -0.62
				c_cape = -0.7
				feet_plant = false
			"bow":
				torso_rot = Vector3(-0.32, 0.0, 0.0)
				head_rot = Vector3(-0.42, 0.0, 0.0)
				a_l = Vector3(0.1, 0.0, -0.12)
				a_r = Vector3(0.3, 0.0, 0.3)
				e_r = 0.7
				w_r = Vector3(0.7, 0.0, 0.0)
			"look_sky":
				torso_rot = Vector3(0.18, 0.0, 0.0)
				head_rot = Vector3(-0.55, 0.0, 0.0)
				a_l = Vector3(0.06, 0.0, -0.2)
				a_r = Vector3(0.3, 0.0, 0.35)
				e_r = 0.7
				w_r = Vector3(0.8, 0.0, 0.0)
			"walk_north", "walk_to":
				# walking is driven by _update_cutscene; _is_moving is set there
				_is_moving = _is_moving or true
			_:
				pass
	elif action != "":
		var p: float = clampf(action_t / max(0.01, action_dur), 0.0, 1.0)
		match action:
			"light1":
				var wind: float = smoothstep(0.0, 0.28, p)
				var sw: float = smoothstep(0.26, 0.56, p)
				var rec: float = smoothstep(0.62, 1.0, p)
				hips_y = base_hips_y - 0.06 * sw + 0.06 * rec
				torso_rot.y = lerpf(-0.68, 0.72, sw) * (1.0 - rec)
				torso_rot.x = -0.1 - 0.12 * sw + 0.22 * rec
				head_rot.y = -0.25 * torso_rot.y
				a_r = Vector3(lerpf(0.95, 1.42, wind), 0.0, lerpf(0.35, 1.15, wind) * (1.0 - sw) + (-0.3) * sw)
				a_r.z = lerpf(0.8, 1.05, wind) * (1.0 - sw) + (-0.42) * sw
				a_r.z += 0.42 * rec
				a_r.x = 1.4 - 0.25 * rec
				e_r = lerpf(0.72, 1.35, wind) * (1.0 - sw) + 0.12 * sw + 0.45 * rec
				w_r = Vector3(1.38, 0.0, 0.1)
				a_l = Vector3(-0.35 + 0.5 * sw, 0.0, -0.55 - 0.15 * sw)
				e_l = 0.65
				l_l = Vector3(0.3 * sw, 0.0, 0.08)
				k_l = 0.25
				l_r = Vector3(-0.3 * sw, 0.0, -0.1)
				k_r = 0.2
				c_b = -0.25 - 0.35 * sw
				c_cape = -0.2 - 0.4 * sw
				trail_power = 1.0
				trail_phase = p
				feet_plant = false
			"light2":
				var wind2: float = smoothstep(0.0, 0.28, p)
				var sw2: float = smoothstep(0.24, 0.56, p)
				var rec2: float = smoothstep(0.62, 1.0, p)
				hips_y = base_hips_y - 0.07 * sw2 + 0.07 * rec2
				torso_rot.y = lerpf(0.62, -0.72, sw2) * (1.0 - rec2)
				torso_rot.x = -0.1 - 0.1 * sw2 + 0.2 * rec2
				head_rot.y = -0.25 * torso_rot.y
				a_r.x = 1.28 + 0.15 * sw2 - 0.2 * rec2
				a_r.z = lerpf(0.25, -0.62, wind2) * (1.0 - sw2) + 1.0 * sw2 + 0.1 * rec2
				e_r = lerpf(0.7, 1.45, wind2) * (1.0 - sw2) + 0.1 * sw2 + 0.5 * rec2
				w_r = Vector3(1.3, 0.0, -0.15 + 0.3 * sw2)
				a_l = Vector3(0.35, 0.0, -0.72 - 0.2 * sw2)
				e_l = 0.5
				l_l = Vector3(-0.25 * sw2, 0.0, 0.1)
				k_l = 0.2
				l_r = Vector3(0.35 * sw2, 0.0, -0.1)
				k_r = 0.25
				c_b = -0.2 - 0.32 * sw2
				c_cape = -0.15 - 0.38 * sw2
				trail_power = 1.0
				trail_phase = p
				feet_plant = false
			"light3":
				var wind3: float = smoothstep(0.0, 0.3, p)
				var sw3: float = smoothstep(0.26, 0.56, p)
				var rec3: float = smoothstep(0.66, 1.0, p)
				hips_y = base_hips_y + 0.06 * wind3 - 0.18 * sw3 + 0.12 * rec3
				torso_rot.y = lerpf(0.65, -0.85, sw3) * (1.0 - rec3)
				torso_rot.x = lerpf(-0.05, 0.3, wind3) * (1.0 - sw3) + (-0.52) * sw3 + 0.4 * rec3
				a_r.x = lerpf(0.9, 2.75, wind3) * (1.0 - sw3) + 0.9 * sw3 + 0.2 * rec3
				a_r.z = 0.25 + 0.15 * sw3
				e_r = lerpf(1.2, 0.35, wind3) * (1.0 - sw3) + 0.08 * sw3 + 0.5 * rec3
				w_r = Vector3(lerpf(1.1, 0.45, wind3), 0.0, 0.0)
				a_l = Vector3(lerpf(0.0, 2.3, wind3) * (1.0 - sw3) + 0.7 * sw3, 0.0, -0.35)
				e_l = 0.55
				l_l = Vector3(0.45 * sw3, 0.0, 0.12)
				k_l = 0.45 * sw3
				l_r = Vector3(-0.35 * sw3, 0.0, -0.12)
				k_r = 0.3 * sw3
				c_b = -0.15 - 0.5 * sw3
				c_cape = -0.15 - 0.55 * sw3
				trail_power = 1.25
				trail_phase = p
				feet_plant = false
			"heavy":
				var wind4: float = smoothstep(0.0, 0.42, p)
				var sw4: float = smoothstep(0.42, 0.62, p)
				var rec4: float = smoothstep(0.72, 1.0, p)
				hips_y = base_hips_y + 0.07 * wind4 - 0.24 * sw4 + 0.17 * rec4
				torso_rot.x = lerpf(0.0, 0.34, wind4) * (1.0 - sw4) + (-0.62) * sw4 + 0.34 * rec4
				torso_rot.y = 0.15 * wind4 * (1.0 - sw4) - 0.12 * sw4
				a_r.x = lerpf(1.0, 2.9, wind4) * (1.0 - sw4) + 0.88 * sw4 + 0.2 * rec4
				a_r.z = 0.2
				e_r = lerpf(0.7, 0.3, wind4) * (1.0 - sw4) + 0.06 * sw4 + 0.45 * rec4
				a_l.x = lerpf(0.1, 2.75, wind4) * (1.0 - sw4) + 0.85 * sw4 + 0.2 * rec4
				a_l.z = -0.22
				e_l = lerpf(0.6, 0.32, wind4) * (1.0 - sw4) + 0.1 * sw4 + 0.45 * rec4
				w_r = Vector3(lerpf(1.0, 0.4, wind4), 0.0, 0.0)
				l_l = Vector3(0.5 * sw4, 0.0, 0.16)
				k_l = 0.55 * sw4
				l_r = Vector3(-0.4 * sw4, 0.0, -0.16)
				k_r = 0.4 * sw4
				c_f = 0.1 + 0.25 * sw4
				c_b = -0.2 - 0.5 * sw4
				c_cape = -0.25 - 0.55 * sw4
				trail_power = 1.35
				trail_phase = p
				feet_plant = false
			"power":
				var ch: float = smoothstep(0.0, 0.42, p)
				var rel: float = smoothstep(0.44, 0.62, p)
				var rec5: float = smoothstep(0.72, 1.0, p)
				root_pos.y = 0.14 * ch * (1.0 - rel)
				hips_y = base_hips_y - 0.13 * rel + 0.13 * rec5
				a_l = Vector3(0.4 * ch * (1.0 - rel) + 0.55 * rel - 0.35 * rec5, 0.0, lerpf(-0.17, -1.35, ch) * (1.0 - rel) + (-0.35) * rel - 0.1 * rec5)
				e_l = lerpf(0.2, 0.28, ch) + 0.25 * rel
				a_r = Vector3(0.4 * ch * (1.0 - rel) + 0.5 * rel - 0.2 * rec5, 0.0, lerpf(0.34, 1.35, ch) * (1.0 - rel) + 0.32 * rel + 0.12 * rec5)
				e_r = lerpf(0.6, 0.28, ch) + 0.3 * rel
				w_r = Vector3(1.15, 0.0, 0.15)
				torso_rot.x = lerpf(0.0, 0.3, ch) * (1.0 - rel) + (-0.42) * rel + 0.35 * rec5
				head_rot.x = lerpf(0.0, -0.35, ch) * (1.0 - rel) - 0.2 * rel
				l_l = Vector3(0.18 + 0.25 * rel, 0.0, 0.16)
				k_l = -0.25 + 0.45 * rel
				l_r = Vector3(-0.1 - 0.2 * rel, 0.0, -0.16)
				k_r = -0.2 + 0.4 * rel
				c_b = -0.15 - 0.55 * ch
				c_cape = -0.15 - 0.65 * ch
				feet_plant = false
			"finisher":
				var wind5: float = smoothstep(0.0, 0.3, p)
				var sw5: float = smoothstep(0.3, 0.55, p)
				var rec6: float = smoothstep(0.68, 1.0, p)
				root_pos.y = 0.55 * sin(clampf((p - 0.2) / 0.5, 0.0, 1.0) * PI) * (1.0 if p > 0.2 and p < 0.7 else 0.0)
				hips_y = base_hips_y - 0.2 * sw5 + 0.2 * rec6
				torso_rot.x = lerpf(0.0, 0.35, wind5) * (1.0 - sw5) - 0.55 * sw5 + 0.35 * rec6
				torso_rot.y = lerpf(-0.5, 0.55, sw5) * (1.0 - rec6)
				a_r.x = lerpf(1.0, 2.95, wind5) * (1.0 - sw5) + 0.95 * sw5 + 0.15 * rec6
				a_r.z = 0.22
				e_r = lerpf(0.65, 0.3, wind5) * (1.0 - sw5) + 0.08 * sw5 + 0.4 * rec6
				a_l.x = lerpf(0.1, 2.5, wind5) * (1.0 - sw5) + 0.7 * sw5
				a_l.z = -0.22
				w_r = Vector3(lerpf(1.02, 0.4, wind5), 0.0, 0.0)
				l_l = Vector3(0.45 * sw5 + 0.35 * (1.0 - sw5) * wind5, 0.0, 0.15)
				k_l = -0.35 * (1.0 - sw5) * wind5 + 0.6 * sw5
				l_r = Vector3(-0.35 * sw5 - 0.25 * (1.0 - sw5) * wind5, 0.0, -0.15)
				k_r = 0.35 * (1.0 - sw5) * wind5 + 0.45 * sw5
				c_b = -0.2 - 0.6 * sw5
				c_cape = -0.2 - 0.7 * sw5
				trail_power = 1.5
				trail_phase = p
				feet_plant = false
			"dodge":
				var rp: float = clampf((p - 0.06) / 0.84, 0.0, 1.0)
				var roll_amt: float = smoothstep(0.0, 0.12, rp) * (1.0 - smoothstep(0.86, 1.0, rp))
				root_pos.y = 0.95 * roll_amt
				root_rot.x = -TAU * smoothstep(0.06, 0.94, rp)
				hips_y = base_hips_y - 0.95 * roll_amt - 0.22 * roll_amt
				torso_rot.x = -0.75 * roll_amt
				head_rot.x = -0.35 * roll_amt
				a_l = Vector3(0.95, 0.0, -0.45)
				a_r = Vector3(1.05, 0.0, 0.45)
				e_l = 1.35
				e_r = 1.25
				w_r = Vector3(0.15, 0.0, 0.0)
				l_l = Vector3(1.3, 0.0, 0.12)
				k_l = -2.0 * roll_amt
				l_r = Vector3(1.15, 0.0, -0.12)
				k_r = -1.85 * roll_amt
				c_b = -0.5
				direct_rig = true
				feet_plant = false
			"hurt":
				var hp: float = smoothstep(0.0, 0.3, p) * (1.0 - smoothstep(0.4, 1.0, p))
				torso_rot.x = 0.35 * hp
				torso_rot.y = 0.25 * hp
				head_rot.x = 0.35 * hp
				a_l = Vector3(0.45 * hp, 0.0, -0.5 - 0.25 * hp)
				e_l = 0.65
				a_r = Vector3(0.35 - 0.2 * hp, 0.0, 0.5 + 0.2 * hp)
				e_r = 0.8
				l_l = Vector3(-0.28 * hp, 0.0, 0.1)
				l_r = Vector3(0.32 * hp, 0.0, -0.12)
				k_l = 0.2 * hp
				k_r = 0.25 * hp
				c_b = -0.1 - 0.35 * hp
				feet_plant = false
	else:
		# locomotion blending
		var target_blend: float = 1.0 if _is_moving else 0.0
		move_blend = move_toward(move_blend, target_blend, delta * 7.5)
		if move_blend > 0.001:
			var ph: float = run_phase
			var idle_a_l := a_l
			var idle_e_l := e_l
			var idle_a_r := a_r
			var idle_e_r := e_r
			var idle_w_r := w_r
			var idle_l_l := l_l
			var idle_l_r := l_r
			var idle_t := torso_rot
			var idle_head := head_rot
			# run pose
			var s: float = sin(ph)
			var c: float = cos(ph)
			a_l = Vector3(0.12 - s * 0.95, 0.0, -0.22)
			e_l = 0.95 + 0.3 * maxf(0.0, -s)
			a_r = Vector3(0.45 + s * 0.42, 0.0, 0.3)
			e_r = 0.95 - 0.25 * maxf(0.0, s)
			w_r = Vector3(1.25, 0.0, -0.15)
			l_l = Vector3(s * 0.88 + 0.18, 0.0, 0.06)
			l_r = Vector3(-s * 0.88 + 0.12, 0.0, -0.06)
			k_l = -maxf(0.0, -c) * 1.05 - 0.15
			k_r = -maxf(0.0, c) * 1.05 - 0.15
			torso_rot = Vector3(-0.17 - 0.04 * absf(s), s * 0.14, 0.03 * s)
			head_rot = Vector3(0.11, -s * 0.08, 0.0)
			hips_y = base_hips_y + absf(s) * 0.055 - 0.045
			var mb: float = smoothstep(0.0, 1.0, move_blend)
			a_l = idle_a_l.lerp(a_l, mb)
			e_l = lerpf(idle_e_l, e_l, mb)
			a_r = idle_a_r.lerp(a_r, mb)
			e_r = lerpf(idle_e_r, e_r, mb)
			w_r = idle_w_r.lerp(w_r, mb)
			l_l = idle_l_l.lerp(l_l, mb)
			l_r = idle_l_r.lerp(l_r, mb)
			torso_rot = idle_t.lerp(torso_rot, mb)
			head_rot = idle_head.lerp(head_rot, mb)
			c_f += 0.16 * mb * (0.6 + 0.4 * sin(ph * 2.0))
			c_b = lerpf(c_b, -0.28, mb)
			c_cape = lerpf(c_cape, -0.36 - 0.1 * sin(ph * 2.0), mb)
			k_l = lerpf(0.06, k_l, mb)
			k_r = lerpf(0.06, k_r, mb)
			# flight phase: add both knees bending slightly
			k_l -= 0.18 * mb * (0.5 + 0.5 * c)
			k_r -= 0.18 * mb * (0.5 - 0.5 * c)
			feet_plant = false
		if not grounded:
			a_l = a_l.lerp(Vector3(0.7, 0.0, -0.55), 0.6)
			a_r = a_r.lerp(Vector3(0.7, 0.0, 0.55), 0.6)
			e_l = lerpf(e_l, 0.8, 0.6)
			e_r = lerpf(e_r, 0.8, 0.6)
			l_l = l_l.lerp(Vector3(0.55, 0.0, 0.1), 0.6)
			l_r = l_r.lerp(Vector3(-0.15, 0.0, -0.1), 0.6)
			k_l = lerpf(k_l, -0.85, 0.6)
			k_r = lerpf(k_r, -0.65, 0.6)
			feet_plant = false
		# Rage: wider, more aggressive stance and faster breathing
		if fury_active:
			var fk: float = 0.35 + 0.12 * sin(anim_t * 9.0)
			torso_rot.x -= fk * 0.4
			a_r.z += 0.18
			a_l.z -= 0.18
			c_cape -= 0.25
			c_b -= 0.2

	# --- apply rig transforms
	var smooth_rate: float = 22.0 if direct_rig else 17.0
	var k2: float = 1.0 if direct_rig else 1.0 - exp(-smooth_rate * delta)
	rig.rotation.x = lerp_angle(rig.rotation.x, root_rot.x, 1.0 if action == "dodge" or dead else k2)
	rig.rotation.y = lerp_angle(rig.rotation.y, root_rot.y, k2)
	rig.rotation.z = lerp_angle(rig.rotation.z, root_rot.z, k2)
	rig.position.x = lerpf(rig.position.x, root_pos.x, 1.0 if action == "dodge" or dead else k2)
	rig.position.y = lerpf(rig.position.y, root_pos.y, 1.0 if action == "dodge" or dead else k2)
	rig.position.z = lerpf(rig.position.z, root_pos.z, k2)
	hips.position.y = lerpf(hips.position.y, hips_y, k2)
	_ease_rot(torso, torso_rot, delta, smooth_rate)
	_ease_rot(head, head_rot, delta, smooth_rate)
	_ease_rot(arm_l, a_l, delta, smooth_rate)
	_ease_rot(arm_r, a_r, delta, smooth_rate)
	_ease_rot(elbow_l, Vector3(e_l, 0.0, 0.0), delta, smooth_rate)
	_ease_rot(elbow_r, Vector3(e_r, 0.0, 0.0), delta, smooth_rate)
	_ease_rot(weapon, w_r, delta, smooth_rate)
	_ease_rot(leg_l, l_l, delta, smooth_rate)
	_ease_rot(leg_r, l_r, delta, smooth_rate)
	_ease_rot(knee_l, Vector3(k_l, 0.0, 0.0), delta, smooth_rate)
	_ease_rot(knee_r, Vector3(k_r, 0.0, 0.0), delta, smooth_rate)
	_ease_rot(cloth_front, Vector3(c_f, 0.0, 0.0), delta, 13.0)
	_ease_rot(cloth_back, Vector3(c_b, 0.0, 0.0), delta, 11.0)
	_ease_rot(cape_l, Vector3(c_cape, 0.0, 0.06 + 0.04 * sin(anim_t * 2.3)), delta, 10.0)
	_ease_rot(cape_r, Vector3(c_cape, 0.0, -0.06 - 0.04 * sin(anim_t * 2.1)), delta, 10.0)

	# --- blade trail
	if trail != null:
		if trail_power > 0.0:
			var in_swing: bool = trail_phase > 0.22 and trail_phase < 0.72
			var arc: float = sin(clampf((trail_phase - 0.22) / 0.5, 0.0, 1.0) * PI)
			if in_swing:
				trail.push(blade_tip.global_position, blade_base.global_position, trail_power * arc)
	# footstep ground adapt: keep visual planted
	if feet_plant and grounded:
		pass


func _physics_process_post() -> void:
	pass

