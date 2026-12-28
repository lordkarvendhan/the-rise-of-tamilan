extends Node
class_name CombatController
## Modular third-person melee combat controller (God of War-inspired)
## States: Idle, Move, LightCombo(4-hit), HeavyAttack, BlockParry, Dodge, RageMode

signal state_changed(old_state: StringName, new_state: StringName)
signal combo_window_opened(step: int)
signal combo_window_closed(step: int)
signal hit_landed(target: Node, damage: float, stun: float, heavy: bool)
signal finisher_ready(target: Node)

enum State { IDLE, MOVE, LIGHT_COMBO, HEAVY_ATTACK, BLOCK_PARRY, DODGE, RAGE_MODE, FINISHER, HURT, DEAD }

@export var owner_body_path: NodePath
@export var camera_path: NodePath
@export var anim_player_path: NodePath

# --- tuning
@export var light_chain_max: int = 4
@export var light_damage: float = 14.0
@export var heavy_damage: float = 32.0
@export var light_stun: float = 8.0
@export var heavy_stun: float = 18.0
@export var shield_stun: float = 28.0
@export var dodge_duration: float = 0.42
@export var dodge_iframes: Vector2 = Vector2(0.04, 0.30) # start/end
@export var parry_window: float = 0.18
@export var block_stamina_cost: float = 8.0
@export var rage_duration: float = 8.0

# --- runtime
var state: State = State.IDLE
var state_t: float = 0.0
var combo_step: int = 0
var queued_action: StringName = &""
var can_queue: bool = false
var rage_active: bool = false
var rage_t: float = 0.0

# refs
var body: CharacterBody3D
var cam: Camera3D
var anim: AnimationPlayer

# hitstop
var _hitstop_left: float = 0.0
var _hitstop_cached: Array[Dictionary] = []
var _shake_trauma: float = 0.0
var _fov_base: float = 60.0
var _fov_punch: float = 0.0

# timers for combo windows (seconds)
const LIGHT_WINDOWS := [
	{"windup": 0.10, "hit": 0.16, "recover": 0.42, "cancel_from": 0.24},
	{"windup": 0.10, "hit": 0.18, "recover": 0.46, "cancel_from": 0.26},
	{"windup": 0.12, "hit": 0.20, "recover": 0.52, "cancel_from": 0.30},
	{"windup": 0.14, "hit": 0.24, "recover": 0.62, "cancel_from": 0.38}, # finisher hit of chain
]
const HEAVY_WINDOW := {"windup": 0.22, "hit": 0.28, "recover": 0.70, "cancel_from": 0.48}

func _ready() -> void:
	if owner_body_path != NodePath():
		body = get_node_or_null(owner_body_path) as CharacterBody3D
	if camera_path != NodePath():
		cam = get_node_or_null(camera_path) as Camera3D
		if cam:
			_fov_base = cam.fov

func _physics_process(delta: float) -> void:
	_update_hitstop(delta)
	_update_camera_juice(delta)
	if _hitstop_left > 0.0:
		return # freeze gameplay/animation timing during hitstop
	state_t += delta
	if rage_active:
		rage_t -= delta
		if rage_t <= 0.0:
			rage_active = false
	_update_state(delta)

func change_state(next: State) -> void:
	if next == state:
		return
	var prev := state
	state = next
	state_t = 0.0
	can_queue = false
	queued_action = &""
	emit_signal("state_changed", State.keys()[prev], State.keys()[next])

# ---------------- input API (call from your player script) ----------------
func request_move(is_moving: bool) -> void:
	if state in [State.HURT, State.DEAD, State.FINISHER, State.DODGE, State.LIGHT_COMBO, State.HEAVY_ATTACK, State.BLOCK_PARRY, State.RAGE_MODE]:
		return
	change_state(State.MOVE if is_moving else State.IDLE)

func request_light_attack() -> void:
	if state in [State.HURT, State.DEAD, State.FINISHER]:
		return
	if state == State.LIGHT_COMBO:
		if can_queue:
			queued_action = &"light"
		return
	if state in [State.IDLE, State.MOVE, State.DODGE]:
		combo_step = 0
		change_state(State.LIGHT_COMBO)

func request_heavy_attack() -> void:
	if state in [State.HURT, State.DEAD, State.FINISHER, State.HEAVY_ATTACK]:
		return
	if state == State.LIGHT_COMBO and can_queue:
		queued_action = &"heavy"
		return
	if state in [State.IDLE, State.MOVE, State.DODGE]:
		change_state(State.HEAVY_ATTACK)

func request_block(is_pressed: bool) -> void:
	if state in [State.HURT, State.DEAD, State.FINISHER, State.RAGE_MODE]:
		return
	if is_pressed:
		if state in [State.IDLE, State.MOVE]:
			change_state(State.BLOCK_PARRY)
	else:
		if state == State.BLOCK_PARRY:
			change_state(State.IDLE)

func request_dodge() -> void:
	if state in [State.HURT, State.DEAD, State.FINISHER]:
		return
	# Dodge cancel allowed during recovery windows
	if state in [State.LIGHT_COMBO, State.HEAVY_ATTACK]:
		var cancel_from := _current_cancel_from()
		if state_t < cancel_from:
			return
	change_state(State.DODGE)

func request_rage() -> void:
	if rage_active or state in [State.HURT, State.DEAD, State.FINISHER]:
		return
	rage_active = true
	rage_t = rage_duration
	change_state(State.RAGE_MODE)

# ---------------- state update ----------------
func _update_state(_delta: float) -> void:
	match state:
		State.IDLE:
			_play_anim("Idle")
		State.MOVE:
			_play_anim("Run")
		State.DODGE:
			_play_anim("Dodge")
			if state_t >= dodge_duration:
				change_state(State.IDLE)
		State.BLOCK_PARRY:
			_play_anim("Block")
			# parry is active only at start window; block remains after
		State.RAGE_MODE:
			_play_anim("Power")
			if state_t >= 0.8:
				change_state(State.IDLE)
		State.LIGHT_COMBO:
			_update_light_combo()
		State.HEAVY_ATTACK:
			_update_heavy_attack()
		State.FINISHER:
			_play_anim("Finisher")
			if state_t >= 1.4:
				change_state(State.IDLE)

func _update_light_combo() -> void:
	var step = clampi(combo_step, 0, light_chain_max - 1)
	var w = LIGHT_WINDOWS[step]
	_play_anim("Attack")
	var t := state_t
	if t >= w["windup"] and t <= w["hit"]:
		_do_attack_hit(light_damage * (1.0 + step * 0.08), light_stun * (1.0 + step * 0.1), false)
	if t >= w["cancel_from"]:
		can_queue = true
		emit_signal("combo_window_opened", step + 1)
	if t >= w["recover"]:
		emit_signal("combo_window_closed", step + 1)
		if queued_action == &"heavy":
			change_state(State.HEAVY_ATTACK)
			return
		if queued_action == &"light" and combo_step < light_chain_max - 1:
			combo_step += 1
			state_t = 0.0
			can_queue = false
			queued_action = &""
			return
		combo_step = 0
		change_state(State.IDLE)

func _update_heavy_attack() -> void:
	var w = HEAVY_WINDOW
	_play_anim("AttackHeavy")
	var t := state_t
	if t >= w["windup"] and t <= w["hit"]:
		_do_attack_hit(heavy_damage * (1.2 if rage_active else 1.0), heavy_stun, true)
	if t >= w["cancel_from"]:
		can_queue = true
	if t >= w["recover"]:
		change_state(State.IDLE)

func _current_cancel_from() -> float:
	if state == State.LIGHT_COMBO:
		return float(LIGHT_WINDOWS[clampi(combo_step,0,light_chain_max-1)]["cancel_from"])
	if state == State.HEAVY_ATTACK:
		return float(HEAVY_WINDOW["cancel_from"])
	return 999.0

# ---------------- combat / hitstop / stun ----------------
var _hit_consumed_this_state: bool = false
func _set_state_hit_consumed(v: bool) -> void:
	_hit_consumed_this_state = v

func _do_attack_hit(damage: float, stun: float, heavy: bool) -> void:
	if _hit_consumed_this_state:
		return
	# Consumer should raycast/overlap and call apply_hit_to_target() on actual contact.
	# We mark consumed when your weapon overlap confirms hit.
	pass

func apply_hit_to_target(target: Node, base_damage: float, base_stun: float, heavy: bool, contact_dir: Vector3 = Vector3.FORWARD) -> void:
	if target == null:
		return
	var damage := base_damage
	var stun := base_stun
	if rage_active:
		damage *= 1.25
		stun *= 1.15
	# target API expected: take_damage(dmg, source_pos, opts) / add_stun(amount)
	if target.has_method("add_stun"):
		target.call("add_stun", stun)
	if target.has_method("take_damage"):
		target.call("take_damage", damage, body.global_position if body else Vector3.ZERO, {"heavy": heavy, "stun": stun})
	emit_signal("hit_landed", target, damage, stun, heavy)
	# combat juice
	trigger_hitstop(5 if heavy else 2, body, target)
	trigger_camera_juice(0.25 if heavy else 0.10, 3.0 if heavy else 1.2, contact_dir)

func trigger_hitstop(duration_frames: int, attacker: Node = null, target: Node = null) -> void:
	# 4–6 frames @ 60fps ~= 0.066–0.1s
	var seconds := float(clampi(duration_frames, 1, 8)) / 60.0
	_hitstop_left = maxf(_hitstop_left, seconds)
	# freeze anim players on attacker/target
	_hitstop_cached.clear()
	for n in [attacker, target]:
		if n == null: continue
		var ap := _find_anim_player(n)
		if ap:
			_hitstop_cached.append({"ap": ap, "speed": ap.speed_scale})
			ap.speed_scale = 0.0
	if body:
		var apb := _find_anim_player(body)
		if apb:
			var exists := false
			for c in _hitstop_cached:
				if c["ap"] == apb: exists = true
			if not exists:
				_hitstop_cached.append({"ap": apb, "speed": apb.speed_scale})
				apb.speed_scale = 0.0

func _update_hitstop(delta: float) -> void:
	if _hitstop_left <= 0.0:
		return
	_hitstop_left -= delta
	if _hitstop_left <= 0.0:
		for c in _hitstop_cached:
			var ap := c.get("ap") as AnimationPlayer
			if ap and is_instance_valid(ap):
				ap.speed_scale = float(c.get("speed", 1.0))
		_hitstop_cached.clear()

func trigger_camera_juice(shake_amount: float, fov_punch: float, direction: Vector3 = Vector3.FORWARD) -> void:
	_shake_trauma = clampf(_shake_trauma + shake_amount, 0.0, 1.0)
	_fov_punch = maxf(_fov_punch, fov_punch)
	# directional shake stored in camera meta for camera rig to consume
	if cam:
		cam.set_meta("shake_dir", direction.normalized())
		cam.set_meta("shake_trauma", _shake_trauma)

func _update_camera_juice(delta: float) -> void:
	if cam == null:
		return
	_shake_trauma = maxf(0.0, _shake_trauma - delta * 1.8)
	_fov_punch = maxf(0.0, _fov_punch - delta * 12.0)
	var t := _shake_trauma * _shake_trauma
	var dir := Vector3.RIGHT
	if cam.has_meta("shake_dir"):
		var d = cam.get_meta("shake_dir")
		if d is Vector3: dir = d
	var offset := Vector3(
		sin(Time.get_ticks_msec() * 0.06) * t * 0.08,
		cos(Time.get_ticks_msec() * 0.07) * t * 0.06,
		0.0
	) + dir * t * 0.05
	cam.h_offset = offset.x
	cam.v_offset = offset.y
	cam.fov = lerpf(cam.fov, _fov_base + _fov_punch, 0.35)

func is_dodge_invulnerable() -> bool:
	return state == State.DODGE and state_t >= dodge_iframes.x and state_t <= dodge_iframes.y

func is_parry_active() -> bool:
	return state == State.BLOCK_PARRY and state_t <= parry_window

func is_blocking() -> bool:
	return state == State.BLOCK_PARRY and state_t > parry_window

func _play_anim(name: String) -> void:
	if anim and anim.has_animation(name):
		if anim.current_animation != name:
			anim.play(name)

func _find_anim_player(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var found := _find_anim_player(c)
		if found: return found
	return null
