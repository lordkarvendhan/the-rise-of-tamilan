extends StaticBody3D

const FX = preload("res://scripts/fx.gd")

@export var hp: float = 35.0
@export var kind: String = "rock" # rock, wood, house
var max_hp: float = 35.0
var alive: bool = true
var game = null
var radius: float = 1.2
var accent: Color = Color(0.55, 0.45, 0.35)

func setup(game_ref, hp_val: float, kind_val: String, col: Color, r: float = 1.2) -> void:
	game = game_ref
	max_hp = hp_val
	hp = hp_val
	kind = kind_val
	accent = col
	radius = r

func is_alive_enemy() -> bool:
	return false

func is_targetable() -> bool:
	return alive

func take_damage(amount: float, _source_pos: Vector3, opts: Dictionary = {}) -> float:
	if not alive:
		return 0.0
	var dmg: float = amount
	if kind == "rock" and not bool(opts.get("heavy", false)) and float(opts.get("stagger", 0.0)) < 30.0:
		dmg *= 0.6
	hp -= dmg
	if hp <= 0.0:
		_destroy()
		return dmg
	# small chip feedback
	if game != null and game.fx_root != null:
		FX.burst(game.fx_root, global_position + Vector3(0, 0.6, 0), accent, {"amount": 8, "speed_min": 0.8, "speed_max": 3.5, "scale_min": 0.04, "scale_max": 0.12, "lifetime": 0.5, "gravity": Vector3(0, -6.0, 0)})
	return dmg

func _destroy() -> void:
	if not alive:
		return
	alive = false
	if game != null and game.fx_root != null:
		var col := accent
		FX.burst(game.fx_root, global_position + Vector3(0, 0.8, 0), col, {"amount": 28, "speed_min": 2.0, "speed_max": 8.0, "scale_min": 0.06, "scale_max": 0.22, "lifetime": 1.0, "gravity": Vector3(0, -9.0, 0), "extents": Vector3(0.8, 0.5, 0.8)})
		FX.burst(game.fx_root, global_position + Vector3(0, 0.4, 0), Color(0.25, 0.2, 0.16), {"amount": 16, "speed_min": 1.0, "speed_max": 4.0, "scale_min": 0.08, "scale_max": 0.18, "lifetime": 1.1, "gravity": Vector3(0, -7.0, 0), "additive": false})
		FX.ring(game.fx_root, Vector3(global_position.x, 0.08, global_position.z), col, 0.2, 2.2, 0.35, 0.9, 0.12)
	if game != null and game.has_method("play_sfx"):
		game.play_sfx("slam_heavy", -6.0)
	# drop debris pieces with simple gravity scriptless bodies? just visual vanish
	visible = false
	collision_layer = 0
	collision_mask = 0
	queue_free()
