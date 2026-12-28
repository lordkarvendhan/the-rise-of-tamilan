extends Node3D

const FX = preload("res://scripts/fx.gd")

@export var heal_amount: float = 35.0
@export var hidden_chest: bool = false
var game = null
var used: bool = false
var _t: float = 0.0
var _base_y: float = 0.0
var _glow: MeshInstance3D = null
var _area: Area3D = null

func setup(game_ref, amount: float = 35.0, hidden: bool = false) -> void:
	game = game_ref
	heal_amount = amount
	hidden_chest = hidden

func _ready() -> void:
	_base_y = position.y
	# chest body
	var wood := FX.mat(Color(0.28, 0.16, 0.08), 0.86)
	var gold := FX.mat(Color(0.92, 0.72, 0.28), 0.28, 0.9, Color(1.0, 0.75, 0.3), 0.8)
	var stone := FX.mat(Color(0.26, 0.24, 0.24), 0.82)
	FX.box(self, Vector3(1.0, 0.62, 0.72), Vector3(0, 0.31, 0), wood)
	FX.box(self, Vector3(1.04, 0.18, 0.76), Vector3(0, 0.68, 0), wood)
	FX.box(self, Vector3(1.08, 0.08, 0.1), Vector3(0, 0.35, 0.36), gold)
	FX.box(self, Vector3(1.08, 0.08, 0.1), Vector3(0, 0.35, -0.36), gold)
	FX.box(self, Vector3(0.1, 0.5, 0.76), Vector3(-0.5, 0.35, 0), gold)
	FX.box(self, Vector3(0.1, 0.5, 0.76), Vector3(0.5, 0.35, 0), gold)
	_glow = FX.sphere(self, 0.18, Vector3(0, 0.95, 0), FX.glow_mat(Color(0.45, 1.0, 0.55), 2.2), Vector3.ONE, "Glow", 10)
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if hidden_chest:
		# subtle marker so it's discoverable but still hidden
		FX.ring(self, Vector3(0, 0.03, 0), Color(0.5, 1.0, 0.6), 0.15, 0.8, 1.2, 0.25, 0.05)
	_area = Area3D.new()
	_area.name = "PickupArea"
	add_child(_area)
	var col := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.6
	col.shape = sh
	col.position = Vector3(0, 0.7, 0)
	_area.add_child(col)
	_area.body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	if used:
		return
	_t += delta
	position.y = _base_y + sin(_t * 2.2) * 0.04
	if _glow != null and is_instance_valid(_glow):
		_glow.position.y = 0.95 + sin(_t * 3.0) * 0.08

func _on_body_entered(body: Node) -> void:
	if used or game == null:
		return
	if body == null or not body.is_in_group("hero"):
		# fallback name check
		if body == null or body.name != "Tamilan":
			return
	_open()

func try_pickup(hero_pos: Vector3) -> bool:
	if used:
		return false
	if global_position.distance_to(hero_pos) <= 1.8:
		_open()
		return true
	return false

func _open() -> void:
	if used:
		return
	used = true
	if game != null and game.has_method("heal_hero"):
		game.heal_hero(heal_amount, false)
		if game.has_method("play_sfx"):
			game.play_sfx("unlock", -4.0)
		if game.has_method("play_voice"):
			game.play_voice("power_awakens", -2.0)
		if game.hud != null:
			game.hud.show_banner("HEALTH CHEST", "+%d health" % int(heal_amount), 1.8, Color(0.45, 1.0, 0.55))
	if game != null and game.fx_root != null:
		FX.burst(game.fx_root, global_position + Vector3(0, 0.8, 0), Color(0.5, 1.0, 0.6), {"amount": 24, "speed_min": 1.0, "speed_max": 4.0, "scale_min": 0.05, "scale_max": 0.14, "lifetime": 0.8})
		FX.ring(game.fx_root, Vector3(global_position.x, 0.08, global_position.z), Color(0.5, 1.0, 0.6), 0.2, 2.4, 0.35, 1.0, 0.1)
	queue_free()
