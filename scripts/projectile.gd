extends Node3D
## Dark-sorcery projectile hurled by enemy sorcerers and Yail.

const FX = preload("res://scripts/fx.gd")

var game
var velocity: Vector3 = Vector3.ZERO
var damage: float = 10.0
var color: Color = Color(0.75, 0.35, 1.0)
var size: float = 0.42
var life: float = 6.5
var hit_radius: float = 1.25
var age: float = 0.0
var dead: bool = false
var source = null
var wave_phase: float = 0.0
var wave_amp: float = 0.0
var wave_freq: float = 5.0
var _base_vel: Vector3 = Vector3.ZERO
var _side: Vector3 = Vector3.ZERO
var _core: MeshInstance3D
var _shell: MeshInstance3D
var _light: OmniLight3D
var _spin: float = 0.0
var pierce: bool = false


func setup(game_ref, pos: Vector3, vel: Vector3, dmg: float, col: Color, sz: float = 0.42, lifetime: float = 6.5, src = null) -> void:
	game = game_ref
	position = pos
	velocity = vel
	_base_vel = vel
	damage = dmg
	color = col
	size = sz
	life = lifetime
	source = src
	hit_radius = 1.25 + sz * 0.45


func _ready() -> void:
	_core = FX.sphere(self, size, Vector3.ZERO, FX.glow_mat(color.lerp(Color.WHITE, 0.35), 3.2), Vector3.ONE, "Core", 12)
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shell = FX.sphere(self, size * 1.75, Vector3.ZERO, FX.additive_mat(color, 0.5), Vector3.ONE, "Shell", 12)
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light = OmniLight3D.new()
	_light.light_color = color
	_light.light_energy = 1.5
	_light.omni_range = 4.5
	_light.shadow_enabled = false
	add_child(_light)
	FX.make_particles(self, Vector3.ZERO, color.lerp(Color.WHITE, 0.15), {
		"one_shot": false, "auto_free": false, "local_coords": false, "amount": 16, "lifetime": 0.55,
		"shape": "sphere", "radius": size * 0.7, "direction": Vector3.ZERO, "spread": 180.0,
		"gravity": Vector3.ZERO, "speed_min": 0.05, "speed_max": 0.35, "scale_min": 0.14, "scale_max": 0.42,
		"damping_min": 0.6, "damping_max": 1.6, "additive": true, "color_end": Color(color.r, color.g, color.b, 0.0)
	})
	if wave_amp > 0.0:
		_side = velocity.normalized().cross(Vector3.UP).normalized()
		if _side.length() < 0.1:
			_side = Vector3.RIGHT


func _physics_process(delta: float) -> void:
	if dead:
		return
	age += delta
	if age >= life:
		_die(false)
		return
	_spin += delta * 6.0
	if _shell != null:
		_shell.scale = Vector3.ONE * (1.0 + 0.1 * sin(age * 12.0))
		_shell.rotation.y = _spin
	if wave_amp > 0.0:
		# weave along a sinusoidal path perpendicular to travel
		var perp: Vector3 = _base_vel.normalized().cross(Vector3.UP).normalized()
		if perp.length() < 0.1:
			perp = _side
		var w: float = cos(age * wave_freq) * wave_amp * wave_freq
		velocity = _base_vel + perp * w
	position += velocity * delta
	if position.y < 0.35:
		position.y = 0.35
	# arena / world escape check
	if game != null and game.has_method("is_point_in_combat_area") and not game.is_point_in_combat_area(position):
		# allow projectiles to chase for a brief grace period after leaving an enemy, then expire
		if age > 2.4:
			_die(false)
			return
	if game == null or not game.is_play_active():
		return
	var hero_pos: Vector3 = game.get_hero_position()
	var flat := Vector3(hero_pos.x - position.x, 0.0, hero_pos.z - position.z)
	var hero_center: Vector3 = Vector3(hero_pos.x, hero_pos.y + 1.05, hero_pos.z)
	var dist3: float = position.distance_to(hero_center)
	if flat.length() < hit_radius and absf(position.y - hero_center.y) < 1.9:
		if game.is_hero_invulnerable():
			return
		var dealt: float = game.damage_hero(damage, position, 3.5)
		if dealt >= 0.0:
			_die(true)
		return


func _die(hit: bool) -> void:
	if dead:
		return
	dead = true
	var col: Color = color
	if game != null and game.fx_root != null:
		FX.burst(game.fx_root, position, col.lerp(Color.WHITE, 0.2), {
			"amount": 18 if hit else 8, "speed_min": 1.5, "speed_max": 5.0, "scale_min": 0.08, "scale_max": 0.2,
			"lifetime": 0.5, "gravity": Vector3(0, -2.0, 0), "color_end": Color(col.r, col.g, col.b, 0.0)
		})
		if hit:
			FX.ring(game.fx_root, Vector3(position.x, 0.08, position.z), col, 0.2, 1.8, 0.28, 1.1, 0.1)
	game.remove_projectile(self)
	queue_free()
