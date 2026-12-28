extends Control
## Custom-drawn cinematic HUD, menus and title cards for The Rise of Tamilan.

signal action(id: String)

const DATA = preload("res://scripts/world_data.gd")
const GOLD := Color(0.92, 0.76, 0.46)
const GOLD_SOFT := Color(0.82, 0.66, 0.4, 0.85)
const PARCH := Color(0.94, 0.9, 0.82)
const DIM := Color(0.62, 0.6, 0.58)
const INK := Color(0.035, 0.03, 0.05)
const RED := Color(0.86, 0.24, 0.2)

var game
var mode: String = "none"
var return_mode: String = "main"
var highest_unlocked: int = 1
var chapter: int = 1
var show_gameplay: bool = false
var cutscene_mode: bool = false
var objective: String = ""
var tutorial_text: String = ""
var subtitle: String = ""
var subtitle_speaker: String = ""
var subtitle_t: float = 0.0
var subtitle_dur: float = 4.0
var hint: String = ""
var hint_t: float = 0.0
var banner: String = ""
var banner_sub: String = ""
var banner_t: float = 0.0
var banner_dur: float = 2.4
var banner_color: Color = GOLD
var title_card_t: float = 0.0
var title_card_dur: float = 5.5
var title_card_chapter: int = 1
var power_card_t: float = 0.0
var power_card_dur: float = 6.0
var power_card_el: String = ""
var boss_name: String = ""
var boss_hp: float = 0.0
var boss_max: float = 1.0
var boss_phase: int = 1
var boss_active: bool = false
var boss_hit_t: float = 0.0
var boss_ghost: float = 1.0
var letterbox: float = 0.0
var letterbox_target: float = 0.0
var fade: float = 0.0
var fade_target: float = 0.0
var fade_speed: float = 1.0
var damage_flash: float = 0.0
var heal_flash: float = 0.0
var fury_flash: float = 0.0
var cutscene_skip_hint: bool = false
var victory_stats: Dictionary = {}
var menu_t: float = 0.0
var _hp_ghost: float = 100.0
var _hp_ghost_delay: float = 0.0
var _zones: Array = []
var _hover: String = ""
var _sel: int = 0
var _mouse_in: bool = false
var _f_title: Font
var _f_head: Font
var _f_head_light: Font
var _f_serif: Font
var _f_serif_bold: Font
var _f_sans: Font
var _f_bold: Font
var _f_tamil: Font
var _f_italic: Font
var _sb_cache: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	focus_mode = Control.FOCUS_NONE
	_load_fonts()


func _load_fonts() -> void:
	var t: Font = load("res://assets/fonts/CinzelDecorative-Bold.ttf")
	_f_title = t
	_f_head = _var_font("res://assets/fonts/Cinzel.ttf", 0.55, 1.0)
	_f_head_light = _var_font("res://assets/fonts/Cinzel.ttf", 0.18, 1.5)
	_f_serif = _var_font("res://assets/fonts/CormorantGaramond.ttf", 0.28, 0.0)
	_f_serif_bold = _var_font("res://assets/fonts/CormorantGaramond.ttf", 0.55, 0.0)
	_f_italic = _var_font("res://assets/fonts/CormorantGaramond.ttf", 0.25, 0.0, Vector3(1.0, 0.0, 0.08))
	_f_sans = load("res://assets/fonts/Barlow.ttf")
	_f_bold = load("res://assets/fonts/Barlow-SemiBold.ttf")
	_f_tamil = _var_font("res://assets/fonts/NotoSerifTamil.ttf", 0.3, 0.5)


func _var_font(path: String, embolden: float = 0.0, spacing: float = 0.0, skew: Vector3 = Vector3.ZERO) -> Font:
	var f: Font = load(path)
	var fv := FontVariation.new()
	fv.base_font = f
	fv.variation_embolden = embolden
	if spacing != 0.0:
		fv.spacing_glyph = int(spacing)
	if skew != Vector3.ZERO:
		fv.variation_transform = Transform2D(Vector2(1.0, skew.z), Vector2(0.0, 1.0), Vector2.ZERO)
	return fv


func _process(delta: float) -> void:
	menu_t += delta
	subtitle_t = maxf(0.0, subtitle_t - delta)
	hint_t = maxf(0.0, hint_t - delta)
	banner_t = maxf(0.0, banner_t - delta)
	title_card_t = maxf(0.0, title_card_t - delta)
	power_card_t = maxf(0.0, power_card_t - delta)
	damage_flash = maxf(0.0, damage_flash - delta * 2.4)
	heal_flash = maxf(0.0, heal_flash - delta * 1.8)
	fury_flash = maxf(0.0, fury_flash - delta * 1.5)
	boss_hit_t = maxf(0.0, boss_hit_t - delta * 4.0)
	letterbox = move_toward(letterbox, letterbox_target, delta * 2.8)
	if fade != fade_target:
		var step: float = fade_speed * delta
		fade = move_toward(fade, fade_target, step)
	if game != null and is_instance_valid(game.hero):
		var hp_frac: float = clampf(game.hero.hp / game.hero.max_hp, 0.0, 1.0)
		if _hp_ghost < hp_frac:
			_hp_ghost = hp_frac
		elif _hp_ghost > hp_frac:
			_hp_ghost_delay += delta
			if _hp_ghost_delay > 0.45:
				_hp_ghost = move_toward(_hp_ghost, hp_frac, delta * 0.55)
		else:
			_hp_ghost_delay = 0.0
	if boss_active:
		boss_ghost = move_toward(boss_ghost, clampf(boss_hp / maxf(1.0, boss_max), 0.0, 1.0), delta * 0.35)
	queue_redraw()


# ============================================================ public API

func set_menu(new_mode: String, extra: Dictionary = {}) -> void:
	mode = new_mode
	_hover = ""
	_sel = 0
	_mouse_in = false
	for k in extra:
		set(k, extra[k])
	show_gameplay = new_mode in ["pause", "dead"]
	if new_mode == "none":
		_sel = 0
		_hover = ""


func show_subtitle(text: String, speaker: String = "", dur: float = 4.2) -> void:
	subtitle = text
	subtitle_speaker = speaker
	subtitle_t = dur
	subtitle_dur = dur


func show_hint(text: String, dur: float = 2.4) -> void:
	hint = text
	hint_t = dur


func show_banner(text: String, sub: String = "", dur: float = 2.6, color: Color = GOLD) -> void:
	banner = text
	banner_sub = sub
	banner_t = dur
	banner_dur = dur
	banner_color = color


func show_title_card(ch: int, dur: float = 5.6) -> void:
	title_card_chapter = ch
	title_card_t = dur
	title_card_dur = dur


func show_power_card(el: String, dur: float = 6.0) -> void:
	power_card_el = el
	power_card_t = dur
	power_card_dur = dur


func show_boss(name_text: String, hp: float, max_hp: float, phase: int = 1) -> void:
	boss_name = name_text
	boss_hp = hp
	boss_max = max_hp
	boss_phase = phase
	boss_active = true
	boss_ghost = 1.0
	boss_hit_t = 0.0


func update_boss(hp: float, max_hp: float, phase: int) -> void:
	if hp < boss_hp:
		boss_hit_t = 1.0
	boss_hp = hp
	boss_max = max_hp
	boss_phase = phase


func hide_boss() -> void:
	boss_active = false


func set_letterbox(amount: float) -> void:
	letterbox_target = amount


func set_fade(alpha: float, speed: float = 1.0) -> void:
	fade_target = alpha
	fade_speed = speed


func snap_letterbox(amount: float) -> void:
	letterbox = amount
	letterbox_target = amount


# ============================================================ input

func _gui_input(event: InputEvent) -> void:
	if mode == "none":
		return
	if event is InputEventMouseMotion:
		_mouse_in = true
		_update_hover(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_mouse_in = true
		_update_hover(event.position)
		var z: Dictionary = _zone_at(event.position)
		if not z.is_empty():
			_activate(String(z["id"]))


func _update_hover(mouse_pos: Vector2) -> void:
	var z: Dictionary = _zone_at(mouse_pos)
	if not z.is_empty():
		_hover = String(z["id"])
		var btns: Array = _layout_buttons()
		for i in btns.size():
			if String(btns[i]["id"]) == _hover:
				_sel = i
				break


func _zone_at(pos: Vector2) -> Dictionary:
	for z in _zones:
		var r: Rect2 = z["rect"]
		if r.has_point(pos) and not bool(z.get("disabled", false)):
			return z
	return {}


func _unhandled_input(event: InputEvent) -> void:
	if mode == "none":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = event.keycode
		if kc in [KEY_UP, KEY_W]:
			_move_sel(-1)
			get_viewport().set_input_as_handled()
		elif kc in [KEY_DOWN, KEY_S]:
			_move_sel(1)
			get_viewport().set_input_as_handled()
		elif kc in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			var btns: Array = _layout_buttons()
			if _sel >= 0 and _sel < btns.size():
				_activate(String(btns[_sel]["id"]))
			get_viewport().set_input_as_handled()
		elif kc == KEY_ESCAPE:
			if mode in ["chapters", "controls"]:
				_activate("back")
			elif mode == "pause":
				_activate("resume")
			get_viewport().set_input_as_handled()


func _move_sel(dir: int) -> void:
	var btns: Array = _layout_buttons()
	if btns.is_empty():
		return
	var i: int = _sel
	for n in btns.size():
		i = (i + dir + btns.size()) % btns.size()
		if not bool(btns[i].get("disabled", false)):
			break
	_sel = i
	_mouse_in = false
	_hover = ""


func _activate(id: String) -> void:
	if id == "":
		return
	var btns: Array = _layout_buttons()
	for b in btns:
		if String(b["id"]) == id and bool(b.get("disabled", false)):
			return
	action.emit(id)


# ============================================================ drawing helpers

func _box(r: Rect2, fill: Color, border: Color = Color.TRANSPARENT, bw: float = 1.0, radius: int = 4) -> void:
	var key: String = "%s|%s|%s|%s|%d" % [fill, border, bw, str(r.size), radius]
	var sb: StyleBoxFlat = _sb_cache.get(key)
	if sb == null:
		sb = StyleBoxFlat.new()
		sb.bg_color = fill
		sb.border_color = border
		sb.set_border_width_all(int(round(bw)))
		sb.set_corner_radius_all(radius)
		_sb_cache[key] = sb
	draw_style_box(sb, r)


func _tw(font: Font, text: String, size: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


func _text(font: Font, x: float, y: float, text: String, size: int, color: Color, shadow: bool = true) -> float:
	var w: float = _tw(font, text, size)
	if shadow:
		draw_string(font, Vector2(x + 2.0, y + 2.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.6 * color.a))
	draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	return w


func _ctext(font: Font, cx: float, y: float, text: String, size: int, color: Color, shadow: bool = true) -> void:
	var w: float = _tw(font, text, size)
	_text(font, cx - w * 0.5, y, text, size, color, shadow)


func _rtext(font: Font, rx: float, y: float, text: String, size: int, color: Color, shadow: bool = true) -> void:
	var w: float = _tw(font, text, size)
	_text(font, rx - w, y, text, size, color, shadow)


func _wrapped(font: Font, x: float, y: float, text: String, size: int, color: Color, width: float, align: int = HORIZONTAL_ALIGNMENT_LEFT, max_lines: int = 4, shadow: bool = true) -> void:
	if shadow:
		draw_multiline_string(font, Vector2(x + 2.0, y + 2.0), text, align, width, size, max_lines, Color(0, 0, 0, 0.58 * color.a))
	draw_multiline_string(font, Vector2(x, y), text, align, width, size, max_lines, color)


func _diamond(c: Vector2, r: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), color)


func _ornament(cx: float, y: float, width: float, color: Color) -> void:
	draw_line(Vector2(cx - width * 0.5, y), Vector2(cx - 16.0, y), Color(color.r, color.g, color.b, color.a * 0.7), 1.0, true)
	draw_line(Vector2(cx + 16.0, y), Vector2(cx + width * 0.5, y), Color(color.r, color.g, color.b, color.a * 0.7), 1.0, true)
	_diamond(Vector2(cx, y), 4.5, color)
	_diamond(Vector2(cx - 11.0, y), 2.2, Color(color.r, color.g, color.b, color.a * 0.7))
	_diamond(Vector2(cx + 11.0, y), 2.2, Color(color.r, color.g, color.b, color.a * 0.7))


func _grad_rect(r: Rect2, top: Color, bottom: Color) -> void:
	# two-stop vertical gradient built from a few strips for silky UI backdrops
	var steps: int = 18
	var h: float = r.size.y / float(steps)
	for i in steps:
		var t: float = float(i) / float(steps - 1)
		draw_rect(Rect2(r.position.x, r.position.y + i * h, r.size.x, h + 1.0), top.lerp(bottom, t))


func _keycap(x: float, y: float, label: String, size: int = 14, accent: Color = GOLD) -> float:
	var font: Font = _f_bold
	var w: float = maxf(30.0, _tw(font, label, size) + 20.0)
	var r := Rect2(x, y - size - 5.0, w, size + 11.0)
	_box(r, Color(0.09, 0.08, 0.11, 0.92), Color(accent.r, accent.g, accent.b, 0.6), 1.0, 4)
	_ctext(font, x + w * 0.5, y, label, size, PARCH)
	return w


func _draw_glyph(el: String, c: Vector2, r: float, color: Color) -> void:
	match el:
		"earth":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r, r * 0.72), c + Vector2(-r * 0.3, -r * 0.55), c + Vector2(r * 0.05, r * 0.05), c + Vector2(r * 0.42, -r * 0.78), c + Vector2(r, r * 0.72)]), color)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.3, -r * 0.55), c + Vector2(-r * 0.12, r * 0.04), c + Vector2(-r * 0.46, r * 0.04)]), Color(1, 1, 1, 0.36))
			draw_line(c + Vector2(-r * 0.85, r * 0.8), c + Vector2(r * 0.85, r * 0.8), Color(color.r, color.g, color.b, 0.75), 2.0, true)
		"air":
			draw_arc(c + Vector2(0, -r * 0.38), r * 0.48, PI * 0.95, PI * 2.25, 22, color, 3.0, true)
			draw_arc(c + Vector2(0, r * 0.12), r * 0.62, PI * 0.55, PI * 1.8, 26, color, 3.0, true)
			draw_arc(c + Vector2(0, r * 0.6), r * 0.38, PI * 1.05, PI * 2.2, 18, Color(color.r, color.g, color.b, 0.75), 2.4, true)
			draw_line(c + Vector2(-r * 0.9, r * 0.35), c + Vector2(r * 0.9, r * 0.35), Color(color.r, color.g, color.b, 0.45), 1.5, true)
		"fire":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.42, -r * 0.24), c + Vector2(r * 0.66, r * 0.32), c + Vector2(r * 0.34, r * 0.84), c + Vector2(0, r * 0.98), c + Vector2(-r * 0.34, r * 0.84), c + Vector2(-r * 0.66, r * 0.32), c + Vector2(-r * 0.3, -r * 0.2), c + Vector2(-r * 0.12, r * 0.08), c + Vector2(0, -r)]), color)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.05), c + Vector2(r * 0.26, r * 0.38), c + Vector2(r * 0.18, r * 0.74), c + Vector2(0, r * 0.88), c + Vector2(-r * 0.2, r * 0.72), c + Vector2(-r * 0.26, r * 0.4)]), Color(1, 0.9, 0.6, 0.62))
			draw_circle(c + Vector2(0, r * 0.5), r * 0.14, Color(1, 1, 0.85, 0.85))
		"water":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.34, -r * 0.2), c + Vector2(r * 0.64, r * 0.34), c + Vector2(r * 0.5, r * 0.74), c + Vector2(0, r * 0.96), c + Vector2(-r * 0.5, r * 0.74), c + Vector2(-r * 0.64, r * 0.34), c + Vector2(-r * 0.34, -r * 0.2)]), color)
			draw_arc(c + Vector2(-r * 0.06, r * 0.42), r * 0.3, 0.2, 1.9, 16, Color(1, 1, 1, 0.55), 2.4, true)
			draw_circle(c + Vector2(r * 0.26, r * 0.52), r * 0.09, Color(1, 1, 1, 0.38))
		_:
			draw_arc(c, r * 0.5, 0, TAU, 20, Color(color.r, color.g, color.b, 0.4), 2.0, true)


# ============================================================ main draw

func _draw() -> void:
	var gameplay_state: bool = game != null and game.state != game.State.MENU and game.state != game.State.VICTORY
	var show_hud: bool = (show_gameplay or gameplay_state) and game != null
	if show_hud and game.hero != null:
		# GoW-style: keep health/rage visible during gameplay/cutscenes until game over
		if cutscene_mode or (not show_gameplay and gameplay_state):
			var hp_frac: float = clampf(game.hero.hp / game.hero.max_hp, 0.0, 1.0)
			var fury_frac: float = clampf(game.hero.fury / game.hero.max_fury, 0.0, 1.0)
			_draw_player_frame(game.hero, hp_frac, fury_frac)
			_draw_banner_and_alerts()
		else:
			_draw_gameplay()
	if mode != "none":
		_draw_menu_layer()
	# screen-space overlays
	if title_card_t > 0.0:
		_draw_title_card()
	if power_card_t > 0.0:
		_draw_power_card()
	if cutscene_skip_hint:
		_text(_f_bold, 1600.0 - 330.0, 900.0 - 26.0, "ENTER / SPACE  —  SKIP", 15, Color(0.92, 0.88, 0.8, 0.66))
	# letterbox (cinematic bars)
	if letterbox > 0.002:
		var bh: float = 92.0 * letterbox
		draw_rect(Rect2(0, 0, 1600, bh), Color.BLACK)
		draw_rect(Rect2(0, 900 - bh, 1600, bh), Color.BLACK)
	# fade to black
	if fade > 0.003:
		draw_rect(Rect2(0, 0, 1600, 900), Color(0.008, 0.007, 0.012, clampf(fade, 0.0, 1.0)))


# ---------------------------------------------------------------- gameplay HUD



func _draw_threat_indicators() -> void:
	if game == null or game.hero == null or game.cam == null:
		return
	var cam: Camera3D = game.cam
	var center := Vector2(800, 450)
	# projectiles = red threat
	for p in game.projectiles:
		if p == null or not is_instance_valid(p):
			continue
		var wp: Vector3 = p.global_position
		var sp: Vector2
		var behind := cam.is_position_behind(wp)
		if behind:
			# approximate direction
			var rel: Vector3 = wp - game.hero.global_position
			sp = center + Vector2(rel.x, rel.z) * 40.0
		else:
			sp = cam.unproject_position(wp)
		var dir := (sp - center)
		if dir.length() < 0.001:
			dir = Vector2(0,-1)
		if behind or sp.x < 0 or sp.x > 1600 or sp.y < 0 or sp.y > 900:
			dir = dir.normalized()
			var edge := center + dir * 320.0
			draw_circle(edge, 9.0, Color(1.0,0.25,0.2,0.78))
			draw_arc(edge, 13.0, -0.5, 0.5, 8, Color(1.0,0.7,0.2,0.9), 2.0)
	# attacking enemies = yellow/red
	for e in game.enemies:
		if e == null or not is_instance_valid(e) or not e.is_alive_enemy():
			continue
		var st := String(e.state) if "state" in e else ""
		var dangerous := st in ["windup", "cast", "charge", "slam", "attack", "shoot"]
		if not dangerous:
			continue
		var wp2: Vector3 = e.global_position + Vector3(0,1.5,0)
		if cam.is_position_behind(wp2):
			var rel2: Vector3 = wp2 - game.hero.global_position
			var d2 := Vector2(rel2.x, rel2.z).normalized()
			var edge2 := center + d2 * 300.0
			var col2 := Color(1.0,0.2,0.2,0.85) if st in ["slam","charge","attack"] else Color(1.0,0.8,0.2,0.85)
			draw_arc(edge2, 15.0, 0, TAU, 18, col2, 2.5)
			continue
		var sp2: Vector2 = cam.unproject_position(wp2)
		if sp2.x >= 0 and sp2.x <= 1600 and sp2.y >= 0 and sp2.y <= 900:
			continue
		var dir3 := (sp2 - center)
		if dir3.length() < 0.001:
			dir3 = Vector2(0,-1)
		dir3 = dir3.normalized()
		var edge3 := center + dir3 * 300.0
		var col3 := Color(1.0,0.2,0.2,0.85) if st in ["slam","charge","attack"] else Color(1.0,0.8,0.2,0.85)
		draw_arc(edge3, 15.0, 0, TAU, 18, col3, 2.5)
func _draw_enemy_bars() -> void:
	if game == null or game.cam == null:
		return
	var cam: Camera3D = game.cam
	for e in game.enemies:
		if e == null or not is_instance_valid(e):
			continue
		if not e.is_alive_enemy():
			continue
		var wp: Vector3 = e.global_position + Vector3(0, 2.2, 0)
		if cam.is_position_behind(wp):
			continue
		var sp: Vector2 = cam.unproject_position(wp)
		if sp.x < -80 or sp.x > 1680 or sp.y < -80 or sp.y > 980:
			continue
		var w: float = 84.0
		var h: float = 8.0
		var r := Rect2(sp.x - w * 0.5, sp.y, w, h)
		var frac: float = clampf(float(e.hp) / maxf(1.0, float(e.max_hp)), 0.0, 1.0)
		draw_rect(r.grow(1.5), Color(0,0,0,0.75))
		draw_rect(r, Color(0.2,0.05,0.05,0.9))
		if frac > 0:
			draw_rect(Rect2(r.position.x, r.position.y, w * frac, h), Color(0.9, 0.2, 0.16))
			draw_rect(Rect2(r.position.x, r.position.y, w * frac, 2), Color(1.0,0.7,0.5,0.5))
		draw_rect(r.grow(1.0), Color(0.9,0.8,0.6,0.35), false, 1.0)
func _draw_gameplay() -> void:
	if game == null or not is_instance_valid(game.hero):
		return
	var hero = game.hero
	_draw_enemy_bars()
	var hp_frac: float = clampf(hero.hp / hero.max_hp, 0.0, 1.0)
	var fury_frac: float = clampf(hero.fury / hero.max_fury, 0.0, 1.0)

	# damage / heal / low-health screen feedback
	if damage_flash > 0.01:
		var a: float = damage_flash
		draw_rect(Rect2(0, 0, 1600, 900), Color(0.65, 0.04, 0.02, 0.16 * a))
		draw_rect(Rect2(0, 0, 1600, 26), Color(0.7, 0.05, 0.03, 0.4 * a))
		draw_rect(Rect2(0, 874, 1600, 26), Color(0.7, 0.05, 0.03, 0.4 * a))
		draw_rect(Rect2(0, 0, 26, 900), Color(0.7, 0.05, 0.03, 0.3 * a))
		draw_rect(Rect2(1574, 0, 26, 900), Color(0.7, 0.05, 0.03, 0.3 * a))
	if hp_frac < 0.3 and not hero.dead and game.state == game.State.PLAY:
		var pulse: float = 0.5 + 0.5 * sin(menu_t * 5.0)
		var la: float = (0.3 - hp_frac) * 0.9 + 0.08 * pulse
		draw_rect(Rect2(0, 0, 18, 900), Color(0.65, 0.03, 0.02, la))
		draw_rect(Rect2(1582, 0, 18, 900), Color(0.65, 0.03, 0.02, la))
		draw_rect(Rect2(0, 0, 1600, 16), Color(0.65, 0.03, 0.02, la))
	if heal_flash > 0.01:
		var ha: float = heal_flash
		draw_rect(Rect2(0, 0, 1600, 900), Color(0.3, 0.9, 0.6, 0.08 * ha))
		draw_rect(Rect2(0, 0, 16, 900), Color(0.35, 0.95, 0.65, 0.3 * ha))
		draw_rect(Rect2(1584, 0, 16, 900), Color(0.35, 0.95, 0.65, 0.3 * ha))
	if hero.fury_active:
		var fa: float = 0.1 + 0.06 * sin(menu_t * 9.0)
		draw_rect(Rect2(0, 0, 1600, 14), Color(1.0, 0.4, 0.12, fa))
		draw_rect(Rect2(0, 886, 1600, 14), Color(1.0, 0.4, 0.12, fa))

	_draw_player_frame(hero, hp_frac, fury_frac)
	_draw_objective()
	_draw_element_wheel(hero)
	_draw_tutorial()
	if boss_active:
		_draw_boss_bar()
	_draw_banner_and_alerts()


func _draw_player_frame(hero, hp_frac: float, fury_frac: float) -> void:
	var x: float = 56.0
	var y: float = 806.0
	var w: float = 392.0
	# name and subtitle
	_text(_f_head, x, y - 30.0, "TAMILAN", 24, GOLD)
	_text(_f_serif, x + 126.0, y - 30.0, "of Kumarikandam", 18, Color(0.86, 0.82, 0.74, 0.82))
	# dark backing plate
	_box(Rect2(x - 16, y - 24, w + 150, 96), Color(0.02, 0.015, 0.03, 0.72), Color(0.85, 0.7, 0.42, 0.28), 1.0, 6)
	# GoW-style health bar
	var bar := Rect2(x, y, w, 24.0)
	draw_rect(bar.grow(5.0), Color(0.01, 0.008, 0.015, 0.95))
	draw_rect(bar, Color(0.12, 0.08, 0.08, 0.96))
	var ghost_w: float = w * clampf(_hp_ghost, 0.0, 1.0)
	if ghost_w > 0.0:
		draw_rect(Rect2(x, y, ghost_w, 24.0), Color(1.0, 0.86, 0.72, 0.45))
	var low: bool = hp_frac < 0.3
	var col_top: Color = Color(0.62, 0.95, 0.45) if not low else Color(1.0, 0.55, 0.28)
	var col_bot: Color = Color(0.16, 0.52, 0.14) if not low else Color(0.72, 0.16, 0.10)
	var hw: float = w * hp_frac
	if hw > 0.0:
		_grad_rect(Rect2(x, y, hw, 24.0), col_top, col_bot)
		draw_rect(Rect2(x, y, hw, 3.0), Color(1.0, 1.0, 0.9, 0.35))
		draw_rect(Rect2(x, y + 20.0, hw, 4.0), Color(0.0, 0.0, 0.0, 0.28))
		if heal_flash > 0.01:
			draw_rect(Rect2(x, y, hw, 24.0), Color(0.65, 1.0, 0.82, 0.2 * heal_flash))
		if low:
			draw_rect(Rect2(x, y, hw, 24.0), Color(1.0, 0.2, 0.1, 0.10 + 0.08 * sin(menu_t * 8.0)))
	for i in range(1, 10):
		var sx: float = x + w * float(i) / 10.0
		draw_line(Vector2(sx, y + 2), Vector2(sx, y + 22), Color(0.0, 0.0, 0.0, 0.35), 1.0)
	draw_rect(bar.grow(2.0), Color(0.86, 0.72, 0.46, 0.85), false, 2.0)
	_diamond(Vector2(x - 14.0, y + 12.0), 11.0, GOLD)
	_diamond(Vector2(x - 14.0, y + 12.0), 5.0, Color(0.12, 0.08, 0.06))
	_text(_f_bold, x + 6.0, y + 18.0, "HEALTH", 11, Color(0.95, 0.92, 0.82, 0.55))
	_rtext(_f_bold, x + w - 4.0, y + 52.0, "%d / %d" % [int(ceil(hero.hp)), int(hero.max_hp)], 17, Color(0.95, 0.88, 0.78, 0.92))
	# fury bar
	var fy: float = y + 34.0
	var fw: float = w - 74.0
	var fbar := Rect2(x, fy, fw, 11.0)
	draw_rect(fbar.grow(2.5), Color(0.01, 0.008, 0.015, 0.9))
	draw_rect(fbar, Color(0.1, 0.075, 0.075, 0.95))
	if hero.fury_active:
		var f_time: float = clampf(hero.fury_time / hero.FURY_DURATION, 0.0, 1.0)
		var pulse: float = 0.75 + 0.25 * sin(menu_t * 12.0)
		draw_rect(Rect2(x, fy, fw * f_time, 11.0), Color(1.0, 0.48, 0.14).lerp(Color(1.0, 0.85, 0.4), 0.35 * pulse))
		draw_rect(Rect2(x, fy, fw * f_time, 2.0), Color(1, 0.95, 0.8, 0.7))
		_text(_f_bold, x + fw + 10.0, fy + 11.0, "FURY %.1fs" % hero.fury_time, 14, Color(1.0, 0.65, 0.32))
	else:
		var full: bool = fury_frac >= 0.999
		var fcol: Color = Color(0.96, 0.6, 0.22) if not full else Color(1.0, 0.72, 0.3).lerp(Color(1, 0.95, 0.7), 0.5 + 0.5 * sin(menu_t * 7.0))
		if fury_frac > 0.0:
			draw_rect(Rect2(x, fy, fw * fury_frac, 11.0), fcol)
			draw_rect(Rect2(x, fy, fw * fury_frac, 2.2), Color(1, 0.92, 0.75, 0.65))
		draw_rect(fbar.grow(2.0), Color(0.8, 0.55, 0.3, 0.5), false, 1.0)
		if full:
			_text(_f_bold, x + fw + 10.0, fy + 11.0, "RAGE READY  [R]", 14, Color(1.0, 0.82, 0.48).lerp(Color(1, 1, 0.9), 0.5 + 0.5 * sin(menu_t * 7.0)))
		else:
			_text(_f_bold, x + fw + 10.0, fy + 11.0, "FURY", 13, Color(0.72, 0.62, 0.5, 0.8))
	# status pips (element + fury active)
	if hero.current_element != "":
		var ecol: Color = DATA.ELEMENT_COLORS.get(hero.current_element, GOLD)
		draw_line(Vector2(x, y - 4.0), Vector2(x + 44.0, y - 4.0), ecol, 2.0)


func _draw_objective() -> void:
	if objective == "":
		return
	var x: float = 56.0
	var y: float = 54.0
	# backing
	var tw: float = minf(620.0, _tw(_f_serif_bold, objective, 24) + 34.0)
	_box(Rect2(x - 14, y - 26, tw + 20, 62), Color(0.025, 0.02, 0.035, 0.5), Color(0.85, 0.7, 0.42, 0.16), 1.0, 4)
	_diamond(Vector2(x + 4.0, y - 9.0), 5.0, GOLD)
	_text(_f_bold, x + 20.0, y - 4.0, "OBJECTIVE", 12, Color(0.92, 0.78, 0.5, 0.85))
	_text(_f_serif_bold, x + 20.0, y + 23.0, objective, 24, PARCH)
	var ch: Dictionary = DATA.chapter_info(chapter)
	_rtext(_f_head_light, 1600.0 - 46.0, 48.0, "CHAPTER %s" % ch["roman"], 15, Color(0.9, 0.82, 0.68, 0.72))
	if game != null and game.has_method("get_level_label"):
		_rtext(_f_bold, 1600.0 - 46.0, 70.0, game.get_level_label(), 14, Color(1.0, 0.86, 0.55, 0.92))
	_rtext(_f_head, 1600.0 - 46.0, 74.0, String(ch["name"]), 22, Color(0.95, 0.86, 0.7, 0.9))


func _draw_element_wheel(hero) -> void:
	var cx: float = 1440.0
	var cy: float = 812.0
	var unlocked: Array = hero.unlocked
	var cur: String = hero.current_element
	# backing plate
	_box(Rect2(cx - 190, cy - 74, 400, 152), Color(0.025, 0.02, 0.035, 0.56), Color(0.85, 0.7, 0.42, 0.2), 1.0, 8)
	if cur != "":
		var cinfo: Dictionary = DATA.ELEMENTS[cur]
		var ccol: Color = cinfo["color"]
		_rtext(_f_head, cx + 192.0, cy - 32.0, String(cinfo["name"]), 22, ccol.lerp(Color.WHITE, 0.25))
		_rtext(_f_serif, cx + 192.0, cy - 10.0, String(cinfo["title"]), 18, Color(0.92, 0.88, 0.8, 0.85))
		if hero.power_cd > 0.0:
			_rtext(_f_bold, cx + 192.0, cy + 14.0, "RECHARGING  %.1fs" % hero.power_cd, 14, Color(0.95, 0.75, 0.5, 0.9))
		else:
			_rtext(_f_bold, cx + 192.0, cy + 14.0, "Q  —  %s" % String(cinfo["name"]), 14, Color(0.95, 0.85, 0.62, 0.92))
	else:
		_rtext(_f_head_light, cx + 192.0, cy - 16.0, "NO ELEMENT AWAKENED", 18, Color(0.75, 0.7, 0.62, 0.75))
		_rtext(_f_serif, cx + 192.0, cy + 8.0, "The earth sleeps...", 17, Color(0.75, 0.7, 0.62, 0.6))
	# four slots
	for i in 4:
		var el: String = DATA.ELEMENT_ORDER[i]
		var info: Dictionary = DATA.ELEMENTS[el]
		var col: Color = info["color"]
		var px: float = cx - 148.0 + i * 78.0
		var py: float = cy + 26.0
		var is_cur: bool = el == cur
		var is_open: bool = unlocked.has(el)
		var r: float = 31.0 if is_cur else 25.0
		if is_cur:
			var pulse: float = 0.7 + 0.3 * sin(menu_t * 4.0)
			draw_arc(Vector2(px, py), r + 9.0, 0, TAU, 36, Color(col.r, col.g, col.b, 0.35 * pulse), 2.0, true)
			draw_circle(Vector2(px, py), r + 4.0, Color(col.r, col.g, col.b, 0.18))
		draw_circle(Vector2(px, py), r, Color(0.045, 0.04, 0.06, 0.95))
		draw_arc(Vector2(px, py), r, 0, TAU, 36, Color(col.r, col.g, col.b, 0.95 if is_cur else (0.6 if is_open else 0.25)), 2.5 if is_cur else 1.5, true)
		if is_open:
			_draw_glyph(el, Vector2(px, py), 15.0 if is_cur else 12.0, col if is_cur else Color(col.r, col.g, col.b, 0.72))
			if is_cur and hero.power_cd > 0.0:
				var frac: float = clampf(hero.power_cd / hero.POWER_COOLDOWN, 0.0, 1.0)
				draw_arc(Vector2(px, py), r + 4.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - frac), 32, Color(1, 1, 1, 0.7), 3.0, true)
		else:
			# sealed slot: a little lock glyph
			draw_rect(Rect2(px - 6.0, py - 2.0, 12.0, 10.0), Color(0.55, 0.5, 0.48, 0.5))
			draw_arc(Vector2(px, py - 3.0), 5.0, PI, TAU, 10, Color(0.55, 0.5, 0.48, 0.5), 2.0, true)
		# key number
		_ctext(_f_bold, px, py + r + 19.0, str(i + 1), 13, Color(0.92, 0.84, 0.68, 0.9 if is_open else 0.35))


func _draw_tutorial() -> void:
	if tutorial_text == "":
		return
	var y: float = 278.0
	var lines: PackedStringArray = tutorial_text.split("\n")
	var w: float = 0.0
	for ln in lines:
		w = maxf(w, _tw(_f_serif, ln, 19))
	w += 30.0
	var x: float = 1600.0 - 46.0 - w
	_box(Rect2(x, y - 26.0, w, lines.size() * 25.0 + 20.0), Color(0.025, 0.02, 0.035, 0.42), Color(0.85, 0.7, 0.42, 0.14), 1.0, 4)
	for i in lines.size():
		_text(_f_serif, x + 15.0, y + i * 25.0, lines[i], 19, Color(0.9, 0.86, 0.78, 0.8), false)


func _draw_boss_bar() -> void:
	var cx: float = 800.0
	var y: float = 44.0
	var w: float = 760.0
	var x: float = cx - w * 0.5
	# name
	_ctext(_f_head, cx, y, boss_name if boss_name != "" else "YAIL — THE SUPREME SORCERER", 23, Color(0.96, 0.88, 0.74))
	var phase_names: Array = ["", "THE SUPREME SORCERER", "THE FROZEN TYRANT", "AVATAR OF THE ABYSS"]
	_ctext(_f_bold, cx, y + 22.0, "PHASE %s  ·  %s" % [["", "I", "II", "III"][clamp(boss_phase, 0, 3)], phase_names[clamp(boss_phase, 0, 3)]], 12, Color(0.85, 0.72, 0.56, 0.82))
	# backing & bar
	var bar := Rect2(x, y + 34.0, w, 17.0)
	_box(Rect2(x - 12, y + 26.0, w + 24, 33.0), Color(0.025, 0.02, 0.035, 0.82), Color(0.85, 0.7, 0.42, 0.35), 1.0, 3)
	draw_rect(bar, Color(0.09, 0.06, 0.1, 0.95))
	var frac: float = clampf(boss_hp / maxf(1.0, boss_max), 0.0, 1.0)
	var gw: float = w * clampf(boss_ghost, 0.0, 1.0)
	if gw > 0.0:
		draw_rect(Rect2(x, y + 34.0, gw, 17.0), Color(1.0, 0.85, 0.72, 0.55))
	var col_a: Color = Color(0.45, 0.15, 0.62) if boss_phase == 1 else (Color(0.16, 0.46, 0.82) if boss_phase == 2 else Color(0.78, 0.16, 0.1))
	var col_b: Color = Color(1.0, 0.36, 0.55) if boss_phase == 1 else (Color(0.6, 0.9, 1.0) if boss_phase == 2 else Color(1.0, 0.62, 0.24))
	var fw: float = w * frac
	if fw > 0.0:
		var steps: int = 12
		for i in steps:
			var t: float = float(i) / float(steps - 1)
			draw_rect(Rect2(x + fw * float(i) / steps, y + 34.0, fw / steps + 1.0, 17.0), col_a.lerp(col_b, t * 0.55 + 0.1))
		draw_rect(Rect2(x, y + 34.0, fw, 2.5), Color(1, 0.95, 0.9, 0.55))
		if boss_hit_t > 0.01:
			draw_rect(Rect2(x, y + 34.0, fw, 17.0), Color(1, 0.95, 0.9, 0.5 * boss_hit_t))
	# threshold notches at 66% and 33%
	for m in [0.333, 0.667]:
		var nx: float = x + w * float(m)
		draw_line(Vector2(nx, y + 30.0), Vector2(nx, y + 56.0), Color(1.0, 0.88, 0.65, 0.8), 2.0)
		_diamond(Vector2(nx, y + 60.0), 3.5, Color(1.0, 0.85, 0.55, 0.85))
	draw_rect(bar, Color(0.85, 0.72, 0.5, 0.55), false, 1.0)
	_diamond(Vector2(x - 13.0, y + 42.5), 8.0, GOLD)
	_diamond(Vector2(x + w + 13.0, y + 42.5), 8.0, GOLD)


func _draw_banner_and_alerts() -> void:
	if banner_t > 0.0:
		var p: float = clampf(banner_t / maxf(0.01, banner_dur), 0.0, 1.0)
		var a: float = clampf(minf((1.0 - p) * 6.0, p * 5.0), 0.0, 1.0)
		var y: float = 186.0
		_ctext(_f_head, 802.0, y + 2.0, banner, 44, Color(0, 0, 0, 0.55 * a))
		_ctext(_f_head, 800.0, y, banner, 44, Color(banner_color.r, banner_color.g, banner_color.b, a))
		if banner_sub != "":
			_ctext(_f_serif_bold, 800.0, y + 34.0, banner_sub, 23, Color(0.95, 0.9, 0.82, a * 0.9))
		_ornament(800.0, y + 54.0, 280.0, Color(banner_color.r, banner_color.g, banner_color.b, a * 0.8))
	if hint_t > 0.0:
		var ha: float = clampf(hint_t * 3.0, 0.0, 1.0)
		var w: float = _tw(_f_serif_bold, hint, 24) + 56.0
		_box(Rect2(800.0 - w * 0.5, 734.0, w, 44.0), Color(0.025, 0.02, 0.035, 0.74 * ha), Color(0.85, 0.7, 0.42, 0.32 * ha), 1.0, 4)
		_ctext(_f_serif_bold, 800.0, 763.0, hint, 24, Color(0.96, 0.9, 0.8, ha))
	if subtitle_t > 0.0 and subtitle != "":
		var sa: float = clampf(minf(subtitle_t * 3.0, (subtitle_dur - subtitle_t) * 6.0 + 0.2), 0.0, 1.0)
		var sy: float = 668.0
		# soft dark band behind subtitles
		_grad_rect(Rect2(300, sy - 62, 1000, 122), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.48 * sa))
		if subtitle_speaker != "":
			_ctext(_f_head, 800.0, sy - 24.0, subtitle_speaker, 19, Color(0.93, 0.78, 0.5, sa))
		_wrapped(_f_serif_bold, 400.0, sy + 8.0, subtitle, 29, Color(0.97, 0.94, 0.88, sa), 800.0, HORIZONTAL_ALIGNMENT_CENTER, 3)
	# subtle controls strip at the bottom during gameplay
	if game.state == game.State.PLAY and not boss_active:
		var s: String = "WASD Move   ·   LMB Combo   ·   RMB Heavy   ·   SHIFT Dodge   ·   SPACE Jump   ·   Q Power   ·   R Fury   ·   F Execute   ·   ESC Pause"
		_ctext(_f_sans, 800.0, 892.0, s, 14, Color(0.9, 0.86, 0.8, 0.42), true)


# ============================================================ menus

func _layout_buttons() -> Array:
	var out: Array = []
	match mode:
		"main":
			var labels: Array = [["new_game", "NEW GAME"], ["continue", "CONTINUE JOURNEY"], ["chapters", "CHAPTER SELECT"], ["controls", "CONTROLS & POWERS"], ["quit", "QUIT"]]
			for i in labels.size():
				out.append({"id": labels[i][0], "label": labels[i][1], "rect": Rect2(150, 548 + i * 62, 392, 52), "disabled": (i == 1 and highest_unlocked <= 1)})
		"chapters":
			for i in 4:
				out.append({"id": "chapter_%d" % (i + 1), "label": "Chapter %d" % (i + 1), "rect": Rect2(196 + (i % 2) * 612, 236 + (i / 2) * 252, 580, 222), "disabled": i + 1 > highest_unlocked})
			out.append({"id": "back", "label": "BACK", "rect": Rect2(150, 806, 200, 48), "disabled": false})
		"controls":
			out.append({"id": "back", "label": "BACK", "rect": Rect2(150, 806, 200, 48), "disabled": false})
		"pause":
			var pl: Array = [["resume", "RESUME"], ["restart_checkpoint", "RESTART CHECKPOINT"], ["restart_chapter", "RESTART CHAPTER"], ["to_menu", "ABANDON TO MAIN MENU"]]
			for i in pl.size():
				out.append({"id": pl[i][0], "label": pl[i][1], "rect": Rect2(632, 356 + i * 62, 336, 52), "disabled": false})
		"dead":
			var dl: Array = [["retry", "RISE AGAIN"], ["restart_chapter", "RESTART CHAPTER"], ["to_menu", "MAIN MENU"]]
			for i in dl.size():
				out.append({"id": dl[i][0], "label": dl[i][1], "rect": Rect2(632, 470 + i * 62, 336, 52), "disabled": false})
		"victory":
			var vl: Array = [["to_menu", "MAIN MENU"], ["quit", "QUIT"]]
			for i in vl.size():
				out.append({"id": vl[i][0], "label": vl[i][1], "rect": Rect2(640 + i * 180, 798, 160, 48), "disabled": false})
	return out


func _sync_zones() -> Array:
	var btns: Array = _layout_buttons()
	_zones = []
	for i in btns.size():
		var b: Dictionary = btns[i]
		var z: Dictionary = b.duplicate()
		z["index"] = i
		_zones.append(z)
	return btns


func _draw_menu_layer() -> void:
	match mode:
		"main":
			_draw_main_menu()
		"chapters":
			_draw_chapters_menu()
		"controls":
			_draw_controls_menu()
		"pause":
			_draw_pause_menu()
		"dead":
			_draw_dead_menu()
		"victory":
			_draw_victory_menu()


func _btn_plate(r: Rect2, index: int, font_size: int = 25) -> void:
	var active: bool = index == _sel and not _hover.is_empty() or index == _sel
	var is_hover: bool = not _hover.is_empty() and String(_zones[index]["id"]) == _hover if index < _zones.size() else false
	if is_hover:
		active = true
	var bg := Color(0.05, 0.04, 0.07, 0.82)
	var border := Color(0.85, 0.7, 0.42, 0.32)
	var txt := Color(0.9, 0.86, 0.78, 0.9)
	if active:
		bg = Color(0.16, 0.11, 0.08, 0.92)
		border = Color(0.98, 0.8, 0.45, 0.95)
		txt = Color(1.0, 0.93, 0.8)
	_box(r, bg, border, 1.5, 4)
	if active:
		_diamond(Vector2(r.position.x - 16.0, r.position.y + r.size.y * 0.5), 6.0, GOLD)
	_ctext(_f_head, r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5 + font_size * 0.34, String(_zones[index]["label"]), font_size, txt)


func _draw_main_menu() -> void:
	var btns: Array = _sync_zones()
	# left cinematic vignette gradient
	_grad_rect(Rect2(0, 0, 760, 900), Color(0.012, 0.01, 0.02, 0.92), Color(0.012, 0.01, 0.02, 0.0))
	_grad_rect(Rect2(0, 0, 1600, 130), Color(0.012, 0.01, 0.02, 0.75), Color(0.012, 0.01, 0.02, 0.0))
	_grad_rect(Rect2(0, 720, 1600, 180), Color(0.012, 0.01, 0.02, 0.0), Color(0.012, 0.01, 0.02, 0.85))

	# title block
	var tx: float = 146.0
	_text(_f_bold, tx, 138.0, "A CINEMATIC ACTION SAGA", 15, Color(0.92, 0.76, 0.48, 0.85))
	draw_line(Vector2(tx + 232.0, 133.0), Vector2(tx + 420.0, 133.0), Color(0.92, 0.76, 0.48, 0.5), 1.0, true)
	_text(_f_head_light, tx, 200.0, "THE RISE OF", 44, Color(0.94, 0.88, 0.76))
	# big title with glow
	var title_txt: String = "TAMILAN"
	var t_size: int = 112
	draw_string(_f_title, Vector2(tx + 5.0, 305.0 + 5.0), title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, t_size, Color(0.45, 0.16, 0.06, 0.55))
	draw_string(_f_title, Vector2(tx + 2.0, 305.0 + 2.0), title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, t_size, Color(1.0, 0.72, 0.35, 0.35))
	draw_string(_f_title, Vector2(tx, 305.0), title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, t_size, Color(0.98, 0.9, 0.76))
	var tw: float = _tw(_f_title, title_txt, t_size)
	_grad_rect(Rect2(tx - 6, 338, tw + 40, 26), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0))
	# decorative rule
	draw_line(Vector2(tx, 352.0), Vector2(tx + tw, 352.0), Color(0.9, 0.74, 0.45, 0.75), 2.0, true)
	draw_line(Vector2(tx + 14.0, 359.0), Vector2(tx + tw - 14.0, 359.0), Color(0.9, 0.74, 0.45, 0.35), 1.0, true)
	_diamond(Vector2(tx + tw * 0.5, 355.0), 7.0, Color(0.96, 0.82, 0.5))
	# Tamil title
	_text(_f_tamil, tx + 4.0, 424.0, "தமிழனின் எழுச்சி", 46, Color(0.96, 0.82, 0.56))
	# flavor line
	_wrapped(_f_italic, tx + 4.0, 474.0, "\"From the burning shores of Kumarikandam to the frozen throne of Yail — the South remembers.\"", 23, Color(0.88, 0.84, 0.76, 0.9), 560.0, HORIZONTAL_ALIGNMENT_LEFT, 3)

	# buttons
	for i in btns.size():
		var b: Dictionary = btns[i]
		var r: Rect2 = b["rect"]
		var dis: bool = bool(b["disabled"])
		if dis:
			_box(r, Color(0.04, 0.035, 0.05, 0.55), Color(0.5, 0.45, 0.4, 0.22), 1.0, 4)
			_ctext(_f_head, r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5 + 8.0, String(b["label"]), 25, Color(0.55, 0.52, 0.5, 0.55))
			_ctext(_f_bold, r.position.x + r.size.x * 0.5, r.position.y + r.size.y - 6.0, "CLEAR CHAPTER I TO UNLOCK", 10, Color(0.55, 0.5, 0.45, 0.5))
		else:
			_btn_plate(r, i)

	# continuing journey indicator
	if highest_unlocked > 1:
		var ch: Dictionary = DATA.chapter_info(highest_unlocked)
		_text(_f_serif, 152.0, 862.0, "Journey reached:  Chapter %s — %s" % [ch["roman"], ch["name"]], 19, Color(0.88, 0.8, 0.66, 0.75))
	else:
		_text(_f_serif, 152.0, 862.0, "Four chapters  ·  Four elements  ·  One Supreme Sorcerer", 19, Color(0.88, 0.8, 0.66, 0.65))

	# right side emblem
	var ex: float = 1272.0
	var ey: float = 470.0
	var ring_p: float = 0.75 + 0.25 * sin(menu_t * 1.2)
	draw_arc(Vector2(ex, ey), 170.0, 0, TAU, 80, Color(0.95, 0.8, 0.5, 0.22), 1.5, true)
	draw_arc(Vector2(ex, ey), 160.0, menu_t * 0.2, menu_t * 0.2 + PI * 1.35, 70, Color(0.95, 0.8, 0.5, 0.5), 2.5, true)
	draw_arc(Vector2(ex, ey), 132.0, -menu_t * 0.3, -menu_t * 0.3 + PI * 1.1, 60, Color(0.95, 0.8, 0.5, 0.3), 1.5, true)
	for i in 4:
		var a: float = -PI * 0.5 + i * PI * 0.5
		var ep: Vector2 = Vector2(ex, ey) + Vector2(cos(a), sin(a)) * 170.0
		_draw_glyph(DATA.ELEMENT_ORDER[i], ep, 17.0, Color(DATA.ELEMENT_COLORS[DATA.ELEMENT_ORDER[i]], 0.92))
		_diamond(ep, 24.0, Color(0.03, 0.025, 0.04, 0.7))
		_draw_glyph(DATA.ELEMENT_ORDER[i], ep, 13.0, Color(DATA.ELEMENT_COLORS[DATA.ELEMENT_ORDER[i]], 0.95))
	# central trident glyph
	draw_line(Vector2(ex, ey - 78.0), Vector2(ex, ey + 88.0), Color(0.96, 0.82, 0.52, 0.9), 6.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(ex, ey - 112.0), Vector2(ex + 18.0, ey - 66.0), Vector2(ex, ey - 78.0), Vector2(ex - 18.0, ey - 66.0)]), Color(0.96, 0.82, 0.52, 0.95))
	for sx in [-1.0, 1.0]:
		draw_arc(Vector2(ex, ey - 48.0), 50.0, (PI * 0.5 - 0.85) if sx > 0 else (PI * 0.5 + 0.1), (PI * 0.5 + 0.1) if sx > 0 else (PI * 1.5 - 0.1), 24, Color(0.96, 0.82, 0.52, 0.92), 5.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(ex + sx * 33.0, ey - 88.0), Vector2(ex + sx * 48.0, ey - 106.0), Vector2(ex + sx * 42.0, ey - 78.0)]), Color(0.96, 0.82, 0.52, 0.95))
	draw_circle(Vector2(ex, ey - 34.0), 9.0, Color(0.85, 0.4, 0.75, 0.9))
	draw_arc(Vector2(ex, ey - 34.0), 18.0 * ring_p, 0, TAU, 24, Color(0.9, 0.5, 0.85, 0.35), 2.0, true)
	_ctext(_f_head, ex, ey + 220.0, "YAIL AWAITS IN HIMAVAT", 16, Color(0.9, 0.8, 0.66, 0.72))
	_ctext(_f_serif, ex, ey + 246.0, "Earth  ·  Air  ·  Fire  ·  Water", 20, Color(0.85, 0.8, 0.72, 0.6))


func _draw_chapters_menu() -> void:
	var btns: Array = _sync_zones()
	draw_rect(Rect2(0, 0, 1600, 900), Color(0.012, 0.01, 0.02, 0.86))
	_ctext(_f_head, 800.0, 104.0, "CHAPTER SELECT", 42, Color(0.96, 0.88, 0.72))
	_ornament(800.0, 124.0, 420.0, Color(0.9, 0.76, 0.48, 0.85))
	_ctext(_f_serif, 800.0, 164.0, "Walk the road north — from the southern sea to the roof of the world", 22, Color(0.85, 0.8, 0.72, 0.8))
	# connecting road line between cards
	for i in 4:
		var b: Dictionary = btns[i]
		var r: Rect2 = b["rect"]
		var n: int = i + 1
		var ch: Dictionary = DATA.chapter_info(n)
		var locked: bool = bool(b["disabled"])
		var el: String = String(ch["element"])
		var ecol: Color = DATA.ELEMENT_COLORS[el]
		var active: bool = (i == _sel and _hover.is_empty()) or (not _hover.is_empty() and _hover == String(b["id"]))
		var bg := Color(0.055, 0.045, 0.075, 0.92)
		var bd := Color(0.8, 0.68, 0.45, 0.28)
		if active:
			bg = Color(0.1, 0.075, 0.09, 0.96)
			bd = Color(ecol.r, ecol.g, ecol.b, 0.9)
		_box(r, bg, bd, 2.5 if active else 1.5, 8)
		# element color strip at left
		draw_rect(Rect2(r.position.x, r.position.y + 14, 5, r.size.y - 28), Color(ecol.r, ecol.g, ecol.b, 0.9 if not locked else 0.25))
		var x: float = r.position.x + 30.0
		var y: float = r.position.y + 40.0
		if locked:
			_text(_f_head, x, y, "CHAPTER %s" % ch["roman"], 17, Color(0.6, 0.56, 0.52, 0.6))
			_text(_f_head, x, y + 46.0, "SEALED", 34, Color(0.62, 0.58, 0.55, 0.62))
			_wrapped(_f_serif, x, y + 84.0, "Complete the previous chapter to open this road.", 20, Color(0.7, 0.66, 0.6, 0.55), 480.0, HORIZONTAL_ALIGNMENT_LEFT, 2)
			# lock emblem
			var lc := Vector2(r.position.x + r.size.x - 76.0, r.position.y + 78.0)
			draw_arc(lc + Vector2(0, -10), 20.0, PI, TAU, 20, Color(0.55, 0.5, 0.48, 0.5), 5.0, true)
			_box(Rect2(lc.x - 28.0, lc.y - 8.0, 56.0, 42.0), Color(0.2, 0.18, 0.2, 0.7), Color(0.55, 0.5, 0.48, 0.5), 2.0, 4)
			_ctext(_f_head, 800.0, 872.0, "", 16, GOLD)
		else:
			_text(_f_head, x, y, "CHAPTER %s" % ch["roman"], 17, Color(0.92, 0.78, 0.52, 0.9))
			_text(_f_head, x, y + 44.0, String(ch["name"]), 38, Color(0.97, 0.9, 0.78))
			_text(_f_tamil, x, y + 84.0, String(ch["tamil"]), 25, Color(0.93, 0.8, 0.58, 0.92))
			_wrapped(_f_serif, x, y + 122.0, String(ch["subtitle"]), 22, Color(0.88, 0.83, 0.75, 0.88), 430.0, HORIZONTAL_ALIGNMENT_LEFT, 2)
			# element badge right
			var bc := Vector2(r.position.x + r.size.x - 78.0, r.position.y + 82.0)
			draw_circle(bc, 42.0, Color(0.035, 0.03, 0.05, 0.95))
			draw_arc(bc, 42.0, 0, TAU, 40, Color(ecol.r, ecol.g, ecol.b, 0.85), 2.5, true)
			_draw_glyph(el, bc, 22.0, ecol)
			var en: String = DATA.ELEMENTS[el]["name"]
			_ctext(_f_bold, bc.x, bc.y + 64.0, en.to_upper(), 13, Color(ecol.r, ecol.g, ecol.b, 0.95))
			if n == highest_unlocked and highest_unlocked > 1:
				_text(_f_bold, x, r.position.y + r.size.y - 18.0, "◆  LATEST JOURNEY", 12, Color(0.95, 0.82, 0.5, 0.85))
			elif n == highest_unlocked:
				_text(_f_bold, x, r.position.y + r.size.y - 18.0, "◆  BEGIN HERE", 12, Color(0.95, 0.82, 0.5, 0.85))
	# back button
	var bb: Array = []
	for i in range(4, btns.size()):
		bb.append(btns[i])
	for j in bb.size():
		_btn_plate(bb[j]["rect"], 4 + j, 22)
	_ctext(_f_serif, 800.0, 862.0, "Arrow keys / WASD to choose   ·   ENTER to begin   ·   ESC to return", 19, Color(0.82, 0.76, 0.66, 0.7))


func _draw_controls_menu() -> void:
	var btns: Array = _sync_zones()
	draw_rect(Rect2(0, 0, 1600, 900), Color(0.012, 0.01, 0.02, 0.88))
	_ctext(_f_head, 800.0, 94.0, "CONTROLS & POWERS", 42, Color(0.96, 0.88, 0.72))
	_ornament(800.0, 114.0, 420.0, Color(0.9, 0.76, 0.48, 0.85))
	# left panel: controls
	_box(Rect2(130, 150, 650, 620), Color(0.05, 0.04, 0.065, 0.82), Color(0.8, 0.68, 0.45, 0.3), 1.0, 6)
	_text(_f_head, 162, 196, "THE WARRIOR'S HAND", 24, GOLD)
	var rows: Array = [
		["W", "A", "S", "D", "Move / Strafe"],
		["MOUSE", "Look around — orbit camera"],
		["LMB", "Light combo — three swift slashes"],
		["RMB", "Heavy slam — slow, crushing, staggers"],
		["SHIFT", "Dodge roll — brief invulnerability"],
		["SPACE", "Jump — clears shockwaves and sweeps"],
		["Q", "Cast your awakened elemental power"],
		["1 – 4", "Switch between unlocked elements"],
		["R", "Fury — unleash rage when the meter is full"],
		["F", "Finisher — execute a broken or kneeling foe"],
		["ESC", "Pause"],
	]
	var ry: float = 246.0
	for row in rows:
		var kx: float = 164.0
		for ki in range(row.size() - 1):
			kx += _keycap(kx, ry, String(row[ki]), 15) + 6.0
		_text(_f_serif_bold, 350.0, ry, String(row[row.size() - 1]), 22, Color(0.92, 0.88, 0.8, 0.92), false)
		ry += 44.0
	# right panel: elements
	_box(Rect2(820, 150, 650, 620), Color(0.05, 0.04, 0.065, 0.82), Color(0.8, 0.68, 0.45, 0.3), 1.0, 6)
	_text(_f_head, 852, 196, "THE FOUR AWAKENINGS", 24, GOLD)
	var ey: float = 244.0
	for el in DATA.ELEMENT_ORDER:
		var info: Dictionary = DATA.ELEMENTS[el]
		var col: Color = info["color"]
		draw_circle(Vector2(886, ey - 4), 30.0, Color(0.03, 0.027, 0.045, 0.95))
		draw_arc(Vector2(886, ey - 4), 30.0, 0, TAU, 32, Color(col.r, col.g, col.b, 0.9), 2.5, true)
		_draw_glyph(el, Vector2(886, ey - 4), 16.0, col)
		_text(_f_head, 934, ey - 2, String(info["name"]).to_upper(), 21, col.lerp(Color.WHITE, 0.3))
		_text(_f_serif, 934, ey + 24, String(info["desc"]), 19, Color(0.9, 0.86, 0.8, 0.88), false)
		_text(_f_bold, 934, ey + 46, "UNLOCKED IN CHAPTER %s" % ["I", "II", "III", "IV"][DATA.ELEMENT_ORDER.find(el)], 11, Color(0.85, 0.74, 0.56, 0.7))
		ey += 126.0
	# tips line
	_ctext(_f_serif, 800.0, 856.0, "Dodge through attacks, strike during recoveries, and shatter the elemental barriers that seal each road.", 21, Color(0.86, 0.8, 0.7, 0.75))
	for j in btns.size():
		_btn_plate(btns[j]["rect"], j, 22)


func _draw_pause_menu() -> void:
	var btns: Array = _sync_zones()
	draw_rect(Rect2(0, 0, 1600, 900), Color(0.012, 0.01, 0.02, 0.72))
	_box(Rect2(548, 200, 504, 520), Color(0.04, 0.032, 0.055, 0.94), Color(0.85, 0.7, 0.42, 0.42), 1.5, 10)
	_ctext(_f_head, 800.0, 280.0, "PAUSED", 44, Color(0.96, 0.88, 0.72))
	_ornament(800.0, 304.0, 320.0, Color(0.9, 0.76, 0.48, 0.85))
	var ch: Dictionary = DATA.chapter_info(chapter)
	_ctext(_f_serif, 800.0, 340.0, "Chapter %s — %s" % [ch["roman"], ch["name"]], 22, Color(0.86, 0.8, 0.7, 0.85))
	for i in btns.size():
		_btn_plate(btns[i]["rect"], i, 22 if i > 0 else 25)


func _draw_dead_menu() -> void:
	var btns: Array = _sync_zones()
	_grad_rect(Rect2(0, 0, 1600, 900), Color(0.08, 0.01, 0.01, 0.55), Color(0.02, 0.005, 0.01, 0.88))
	_ctext(_f_title, 800.0, 260.0, "THE NORTH REMEMBERS", 58, Color(0.88, 0.38, 0.3))
	_ornament(800.0, 292.0, 460.0, Color(0.86, 0.34, 0.28, 0.8))
	_ctext(_f_serif_bold, 800.0, 350.0, "Tamilan has fallen — but the fire of Kumarikandam does not die.", 27, Color(0.92, 0.86, 0.78, 0.92))
	_ctext(_f_serif, 800.0, 390.0, "Rise again from the last checkpoint.", 22, Color(0.82, 0.76, 0.68, 0.8))
	for i in btns.size():
		_btn_plate(btns[i]["rect"], i, 24)


func _draw_victory_menu() -> void:
	var btns: Array = _sync_zones()
	_grad_rect(Rect2(0, 0, 1600, 900), Color(0.02, 0.03, 0.06, 0.35), Color(0.01, 0.012, 0.025, 0.9))
	_ctext(_f_head_light, 800.0, 160.0, "THE SUPREME SORCERER IS NO MORE", 28, Color(0.9, 0.8, 0.6, 0.9))
	_ctext(_f_title, 800.0, 252.0, "THE RISE OF TAMILAN", 64, Color(0.98, 0.9, 0.74))
	_ornament(800.0, 286.0, 520.0, Color(0.9, 0.76, 0.48, 0.9))
	_ctext(_f_serif_bold, 800.0, 346.0, "\"The mountains bow. The southern sea sings your name.\"", 29, Color(0.94, 0.9, 0.82, 0.95))
	# stats plaque
	_box(Rect2(520, 420, 560, 300), Color(0.04, 0.035, 0.055, 0.82), Color(0.85, 0.7, 0.42, 0.35), 1.5, 8)
	_text(_f_head, 562, 470, "THE SAGA RECORDED", 22, GOLD)
	var st: Array = [
		["Foes slain", str(int(victory_stats.get("kills", 0)))],
		["Deaths endured", str(int(victory_stats.get("deaths", 0)))],
		["Finishers performed", str(int(victory_stats.get("finishers", 0)))],
		["Elements awakened", "Earth · Air · Fire · Water"],
		["Time in the north", "%d:%02d" % [int(victory_stats.get("time", 0.0)) / 60, int(victory_stats.get("time", 0.0)) % 60]],
	]
	var sy: float = 512.0
	for row in st:
		_text(_f_serif, 562, sy, row[0], 22, Color(0.86, 0.82, 0.76, 0.85), false)
		_rtext(_f_serif_bold, 1038, sy, row[1], 22, Color(0.97, 0.88, 0.7))
		draw_line(Vector2(562, sy + 10), Vector2(1038, sy + 10), Color(0.8, 0.7, 0.5, 0.15), 1.0)
		sy += 42.0
	for i in btns.size():
		_btn_plate(btns[i]["rect"], i, 21)
	_ctext(_f_serif, 800.0, 872.0, "Thank you for playing", 19, Color(0.8, 0.76, 0.68, 0.6))


# ============================================================ title & power cards

func _draw_title_card() -> void:
	var p: float = 1.0 - clampf(title_card_t / maxf(0.01, title_card_dur), 0.0, 1.0)
	var a: float = smoothstep(0.0, 0.12, p) * (1.0 - smoothstep(0.82, 1.0, p))
	if a <= 0.004:
		return
	var ch: Dictionary = DATA.chapter_info(title_card_chapter)
	var el: String = String(ch["element"])
	var ecol: Color = DATA.ELEMENT_COLORS[el]
	var band := Rect2(0, 322, 1600, 236)
	_grad_rect(Rect2(0, 300, 1600, 30), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.62 * a))
	draw_rect(band, Color(0.01, 0.008, 0.015, 0.62 * a))
	_grad_rect(Rect2(0, 558, 1600, 30), Color(0, 0, 0, 0.62 * a), Color(0, 0, 0, 0.0))
	draw_line(Vector2(420, 326), Vector2(1180, 326), Color(0.9, 0.76, 0.48, 0.5 * a), 1.0, true)
	draw_line(Vector2(420, 554), Vector2(1180, 554), Color(0.9, 0.76, 0.48, 0.5 * a), 1.0, true)
	var slide: float = (1.0 - smoothstep(0.0, 0.2, p)) * 24.0
	_ctext(_f_head, 800.0 + slide, 372.0, "CHAPTER %s" % ch["roman"], 23, Color(0.93, 0.78, 0.5, a))
	_ctext(_f_title, 800.0, 446.0, String(ch["name"]), 58, Color(0.98, 0.92, 0.8, a))
	_ctext(_f_tamil, 800.0, 494.0, String(ch["tamil"]), 31, Color(ecol.r, ecol.g, ecol.b, a * 0.95))
	_ctext(_f_italic, 800.0, 532.0, String(ch["subtitle"]), 23, Color(0.9, 0.86, 0.78, a * 0.9))
	_ornament(800.0, 572.0, 300.0, Color(ecol.r, ecol.g, ecol.b, a * 0.85))


func _draw_power_card() -> void:
	if power_card_el == "":
		return
	var p: float = 1.0 - clampf(power_card_t / maxf(0.01, power_card_dur), 0.0, 1.0)
	var a: float = smoothstep(0.0, 0.1, p) * (1.0 - smoothstep(0.84, 1.0, p))
	if a <= 0.004:
		return
	var info: Dictionary = DATA.ELEMENTS[power_card_el]
	var col: Color = info["color"]
	var cx: float = 800.0
	var cy: float = 432.0
	_grad_rect(Rect2(0, 286, 1600, 66), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.55 * a))
	draw_rect(Rect2(0, 352, 1600, 176), Color(0.012, 0.01, 0.02, 0.68 * a))
	_grad_rect(Rect2(0, 528, 1600, 66), Color(0, 0, 0, 0.55 * a), Color(0, 0, 0, 0.0))
	# rays behind emblem
	for i in 12:
		var ang: float = TAU * float(i) / 12.0 + menu_t * 0.25
		var p1: Vector2 = Vector2(cx, cy) + Vector2(cos(ang), sin(ang)) * 72.0
		var p2: Vector2 = Vector2(cx, cy) + Vector2(cos(ang), sin(ang)) * (112.0 + 18.0 * sin(menu_t * 3.0 + i))
		draw_line(p1, p2, Color(col.r, col.g, col.b, 0.32 * a), 2.0, true)
	var pulse: float = 1.0 + 0.06 * sin(menu_t * 4.0)
	draw_circle(Vector2(cx, cy), 56.0 * pulse, Color(0.03, 0.026, 0.045, 0.95 * a))
	draw_arc(Vector2(cx, cy), 56.0 * pulse, 0, TAU, 48, Color(col.r, col.g, col.b, 0.95 * a), 3.0, true)
	draw_arc(Vector2(cx, cy), 66.0 * pulse, menu_t * 0.7, menu_t * 0.7 + PI * 1.2, 40, Color(col.r, col.g, col.b, 0.5 * a), 1.5, true)
	_draw_glyph(power_card_el, Vector2(cx, cy), 30.0, Color(col.r, col.g, col.b, a))
	# left text block
	var lx: float = 300.0
	_text(_f_bold, lx, 386.0, "ELEMENTAL POWER AWAKENED", 15, Color(0.93, 0.78, 0.5, a * 0.9))
	_text(_f_head, lx, 424.0, String(info["name"]).to_upper(), 36, Color(col.r, col.g, col.b, a).lerp(Color(1, 1, 1, a), 0.25))
	_text(_f_serif, lx, 448.0, String(info["title"]), 21, Color(0.9, 0.86, 0.8, a * 0.9))
	_wrapped(_f_serif_bold, lx, 486.0, String(info["desc"]), 23, Color(0.96, 0.92, 0.86, a), 520.0, HORIZONTAL_ALIGNMENT_LEFT, 3)
	# right text block
	_rtext(_f_bold, 1300.0, 404.0, "PRESS  Q  TO CAST", 16, Color(0.94, 0.86, 0.68, a * 0.92))
	var lines: PackedStringArray = String(info["lore"]).split("\n")
	for i in lines.size():
		_rtext(_f_italic, 1300.0, 442.0 + i * 27.0, lines[i], 21, Color(0.88, 0.84, 0.76, a * 0.85))
	_ornament(cx, 552.0, 360.0, Color(col.r, col.g, col.b, a * 0.8))

