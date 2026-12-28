extends Node
class_name EnemyStunComponent
## Attach to an enemy. Tracks Health + Stun gauges and exposes finisher readiness.

signal stun_changed(current: float, max_stun: float)
signal stunned()
signal finisher_started()
signal finisher_finished()

@export var max_health: float = 120.0
@export var max_stun: float = 100.0
@export var stun_decay_per_sec: float = 10.0
@export var stun_decay_delay: float = 2.0

var health: float
var stun: float = 0.0
var stun_ready: bool = false
var finisher_invulnerable: bool = false
var _since_last_stun: float = 999.0

func _ready() -> void:
	health = max_health

func _process(delta: float) -> void:
	if stun_ready:
		return
	_since_last_stun += delta
	if _since_last_stun >= stun_decay_delay and stun > 0.0:
		stun = maxf(0.0, stun - stun_decay_per_sec * delta)
		emit_signal("stun_changed", stun, max_stun)

func apply_damage(amount: float) -> bool:
	if finisher_invulnerable:
		return false
	health = maxf(0.0, health - amount)
	return health <= 0.0

func add_stun(amount: float, source: StringName = &"") -> void:
	if stun_ready:
		return
	# Bare-handed/shield attacks can pass larger amount from caller
	stun = clampf(stun + amount, 0.0, max_stun)
	_since_last_stun = 0.0
	emit_signal("stun_changed", stun, max_stun)
	if stun >= max_stun:
		stun_ready = true
		emit_signal("stunned")

func can_execute_finisher() -> bool:
	return stun_ready and not finisher_invulnerable

func begin_finisher() -> void:
	if not can_execute_finisher():
		return
	finisher_invulnerable = true
	emit_signal("finisher_started")

func end_finisher(kill: bool = true) -> void:
	finisher_invulnerable = false
	stun_ready = false
	stun = 0.0
	emit_signal("stun_changed", stun, max_stun)
	emit_signal("finisher_finished")
	if kill:
		health = 0.0
