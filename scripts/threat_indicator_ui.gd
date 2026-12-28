extends Control
class_name ThreatIndicatorUI
## Radial threat arc around player/screen center.
## Yellow = parryable, Red = unblockable/off-screen attack windup.

@export var hero_path: NodePath
@export var camera_path: NodePath
@export var radius: float = 120.0
@export var arc_width: float = 10.0

var hero: Node3D
var cam: Camera3D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _process(_delta: float) -> void:
	if hero == null and hero_path != NodePath():
		hero = get_node_or_null(hero_path) as Node3D
	if cam == null and camera_path != NodePath():
		cam = get_node_or_null(camera_path) as Camera3D
	queue_redraw()

func _draw() -> void:
	if hero == null or cam == null:
		return
	var center := get_viewport_rect().size * 0.5
	# subtle base ring
	draw_arc(center, radius, 0, TAU, 48, Color(1,1,1,0.06), 1.5)

	var game = get_tree().current_scene
	if game == null:
		return
	# Enemy windups
	if "enemies" in game:
		for e in game.enemies:
			if e == null or not is_instance_valid(e):
				continue
			if e.has_method("is_alive_enemy") and not e.is_alive_enemy():
				continue
			var st := String(e.state) if "state" in e else ""
			if st not in ["windup", "cast", "charge", "slam", "attack", "shoot"]:
				continue
			var attack_type := _classify_attack(e, st) # "parryable" or "unblockable"
			_draw_threat_for_world_pos(e.global_position + Vector3(0,1.5,0), center, attack_type)

	# Projectiles are unblockable threats
	if "projectiles" in game:
		for p in game.projectiles:
			if p == null or not is_instance_valid(p):
				continue
			_draw_threat_for_world_pos(p.global_position, center, "unblockable")

func _classify_attack(enemy: Node, state: String) -> String:
	# Heuristic: casts/aoe/slam = unblockable (red), melee windup = parryable (yellow)
	if state in ["cast", "slam", "shoot"]:
		return "unblockable"
	# allow enemy to declare explicitly
	if enemy.has_method("is_unblockable_attack") and enemy.is_unblockable_attack():
		return "unblockable"
	if enemy.has_method("is_parryable_attack") and enemy.is_parryable_attack():
		return "parryable"
	return "parryable" if state in ["windup", "attack", "charge"] else "unblockable"

func _draw_threat_for_world_pos(world_pos: Vector3, center: Vector2, attack_type: String) -> void:
	var behind := cam.is_position_behind(world_pos)
	var screen_pos: Vector2
	if behind:
		# mirror behind-camera point
		var to := world_pos - cam.global_position
		var local := cam.global_transform.basis.inverse() * to
		screen_pos = center + Vector2(-local.x, -local.y).normalized() * 1000.0
	else:
		screen_pos = cam.unproject_position(world_pos)

	var dir := screen_pos - center
	if dir.length() < 0.001:
		dir = Vector2(0, -1)
	var ang := dir.angle()

	var color := Color(1.0, 0.85, 0.2, 0.9) if attack_type == "parryable" else Color(1.0, 0.2, 0.2, 0.95)
	var arc_span := 0.45 # radians
	# draw arc on ring in threat direction
	draw_arc(center, radius, ang - arc_span * 0.5, ang + arc_span * 0.5, 16, color, arc_width)
	# draw outer pointer
	var tip := center + Vector2.RIGHT.rotated(ang) * (radius + 18.0)
	var left := center + Vector2.RIGHT.rotated(ang - 0.12) * (radius + 2.0)
	var right := center + Vector2.RIGHT.rotated(ang + 0.12) * (radius + 2.0)
	draw_colored_polygon(PackedVector2Array([tip, left, right]), color)

	# if offscreen, make it more visible
	var on_screen := not behind and screen_pos.x >= 0 and screen_pos.x <= get_viewport_rect().size.x and screen_pos.y >= 0 and screen_pos.y <= get_viewport_rect().size.y
	if not on_screen:
		draw_arc(center, radius + 4.0, ang - arc_span * 0.6, ang + arc_span * 0.6, 16, Color(color.r, color.g, color.b, 0.35), 2.0)
