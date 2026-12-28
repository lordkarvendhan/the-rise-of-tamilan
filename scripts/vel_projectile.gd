extends Node3D

const FX = preload("res://scripts/fx.gd")

var game = null
var dir: Vector3 = Vector3.FORWARD
var speed: float = 28.0
var damage: float = 55.0
var owner_hero = null
var state: String = "fly" # fly, return
var travel: float = 0.0
var max_dist: float = 18.0

func setup(game_ref, hero_ref, origin: Vector3, direction: Vector3) -> void:
	game = game_ref
	owner_hero = hero_ref
	global_position = origin
	dir = direction.normalized()
	look_at(global_position + dir, Vector3.UP)

func _ready() -> void:
	var gold := FX.mat(Color(1.0,0.82,0.32),0.22,0.95, Color(1.0,0.7,0.2),1.2)
	var steel := FX.mat(Color(0.9,0.92,0.95),0.16,0.95)
	FX.cylinder(self, 0.04, 0.035, 2.2, Vector3(0,0,0), FX.mat(Color(0.45,0.24,0.1),0.7), Vector3(PI/2,0,0), 8, "Shaft")
	FX.cone(self, 0.11, 0.65, Vector3(0,0,-1.35), steel, Vector3(-PI/2,0,0), 6, "Tip")
	FX.cone(self, 0.08, 0.3, Vector3(0,0,-1.7), gold, Vector3(-PI/2,0,0), 6, "TipGold")

func _physics_process(delta: float) -> void:
	if game == null:
		queue_free(); return
	if state == "fly":
		var step = dir * speed * delta
		global_position += step
		travel += step.length()
		_hit_enemies()
		if travel >= max_dist:
			state = "return"
	elif state == "return":
		if owner_hero == null or not is_instance_valid(owner_hero):
			queue_free(); return
		var target = owner_hero.global_position + Vector3(0,1.2,0)
		var to = target - global_position
		var d = to.length()
		if d < 1.0:
			if owner_hero.has_method("on_vel_returned"):
				owner_hero.on_vel_returned()
			queue_free(); return
		global_position += to.normalized() * speed * 1.3 * delta
		look_at(global_position + to.normalized(), Vector3.UP)
		_hit_enemies()

func _hit_enemies() -> void:
	if game == null: return
	for e in game.enemies:
		if e == null or not is_instance_valid(e) or not e.is_alive_enemy():
			continue
		if global_position.distance_to(e.get_center() if e.has_method("get_center") else e.global_position) < 1.6:
			var killed = e.take_damage(damage, global_position, {"knockback": 6.0, "source": "vel"})
			if killed == 0:
				game.spawn_impact(e.global_position + Vector3(0,1,0), "fire", false)
			if state == "fly":
				state = "return"
			return
	# boss
	if game.yail != null and is_instance_valid(game.yail) and game.yail.has_method("is_alive_boss") and game.yail.is_alive_boss():
		if global_position.distance_to(game.yail.global_position + Vector3(0,2.5,0)) < 3.0:
			game.yail.take_damage(damage * 0.8, global_position, {"knockback": 4.0, "source": "vel"})
			state = "return"
