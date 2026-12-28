extends Node
## The Rise of Tamilan â€” root controller.
## Owns the state machine, cutscenes, camera, combat bridge for hero / enemies / Yail / HUD.

const DATA = preload("res://scripts/world_data.gd")
const FX = preload("res://scripts/fx.gd")
const BUILDER = preload("res://scripts/world_builder.gd")
const HERO = preload("res://scripts/hero.gd")
const ENEMY = preload("res://scripts/enemy.gd")
const YAIL = preload("res://scripts/yail.gd")
const ORB = preload("res://scripts/projectile.gd")
const HUD = preload("res://scripts/hud.gd")

enum State { MENU, INTRO, PLAY, CUTSCENE, PAUSED, DEAD, VICTORY }

const SAVE_PATH := "user://tamilan_save.cfg"
const AUDIO_DIR := "res://assets/audio/"
const GOLD := Color(0.92, 0.76, 0.46)
const WHITE_GOLD := Color(1.0, 0.9, 0.72)

# --- camera tuning
const CAM_DIST := 5.9
const CAM_BOSS_DIST := 7.9
const CAM_LOOK_HEIGHT := 1.95
const FOV_PLAY := 62.0
const FOV_BOSS := 66.0

# --- encounter tables (two waves per chapter)
const ENCOUNTERS := {
	1: [
		[
			{"kind": "rakshasa", "x": -2.6, "z": 33.5},
			{"kind": "rakshasa", "x": 2.8, "z": 32.0},
			{"kind": "sorcerer", "x": 0.5, "z": 27.5}
		],
		[
			{"kind": "rakshasa", "x": -3.4, "z": 30.0},
			{"kind": "rakshasa", "x": 3.2, "z": 29.5},
			{"kind": "sorcerer", "x": -0.5, "z": 26.0}
		]
	],
	2: [
		[
			{"kind": "rakshasa", "x": -3.0, "z": 33.0},
			{"kind": "rakshasa", "x": 2.2, "z": 35.0},
			{"kind": "sorcerer", "x": 3.4, "z": 27.5}
		],
		[
			{"kind": "rakshasa", "x": -3.6, "z": 30.0, "elite": true},
			{"kind": "sorcerer", "x": 3.8, "z": 27.5},
			{"kind": "brute", "x": 0.0, "z": 27.0}
		]
	],
	3: [
		[
			{"kind": "rakshasa", "x": -3.2, "z": 33.0},
			{"kind": "rakshasa", "x": 3.2, "z": 33.0},
			{"kind": "sorcerer", "x": -2.2, "z": 27.0},
			{"kind": "sorcerer", "x": 2.2, "z": 27.0}
		],
		[
			{"kind": "brute", "x": 0.0, "z": 28.5},
			{"kind": "rakshasa", "x": -4.4, "z": 31.0, "elite": true},
			{"kind": "rakshasa", "x": 4.4, "z": 31.0, "elite": true}
		]
	],
	4: [
		[
			{"kind": "rakshasa", "x": -3.4, "z": 33.0},
			{"kind": "rakshasa", "x": 3.4, "z": 33.0},
			{"kind": "sorcerer", "x": -2.2, "z": 27.0, "elite": true}
		],
		[
			{"kind": "sorcerer", "x": -4.0, "z": 27.0},
			{"kind": "sorcerer", "x": 4.0, "z": 27.0},
			{"kind": "rakshasa", "x": 0.0, "z": 32.0, "elite": true}
		]
	]
}

const CHAPTER_OPENING := {
	1: ["NARRATOR", "Kumarikandam â€” the southern shore. Ash still falls where home once stood."],
	2: ["NARRATOR", "Vindhya Heights. The wind here remembers every prayer â€” and every curse."],
	3: ["NARRATOR", "Agni Gorge. Only what is forged in fire can climb higher."],
	4: ["NARRATOR", "Himavat â€” the roof of the world. Beyond the frozen gate waits Yail, the Supreme Sorcerer."]
}

const POWER_LINES := {
	"earth": ["THE EARTH", "You are ashes and dust no longer. Rise â€” and let the stone answer your fury."],
	"air": ["THE WIND", "Breathe, son of the south. Every gale in these heights now answers your voice."],
	"fire": ["THE FLAME", "What Yail burned is not gone. Take this fire â€” and teach it to hunger."],
	"water": ["THE TIDE", "Even the frozen north bows to the tide. Let it mend you, and let it judge your enemies."]
}

const PHASE_TITLES := ["", "THE SUPREME SORCERER", "THE FROZEN TYRANT", "AVATAR OF THE ABYSS"]

# ============================================================ state

var state: int = State.MENU
var chapter: int = 1

# --- scene nodes
var world_holder: Node3D = null
var world_root: Node3D = null
var actors_root: Node3D = null
var fx_root: Node3D = null
var cam: Camera3D = null
var hud = null

# --- actors
var hero = null
var yail = null
var enemies: Array = []
var projectiles: Array = []
var barrier = null
var barrier_broken: bool = false
var theme_data: Dictionary = {}

# --- chapter flow
var checkpoint: int = 0
var saved_hp: float = 100.0
var saved_fury: float = 25.0
var encounter_started: bool = false
var encounter_cleared: bool = false
var encounter_wave: int = 0
var encounter_total_waves: int = 1
var wave_spawn_delay: float = -1.0
var level_current: int = 1
var wave_pending: bool = false
var power_unlocked: bool = false
var barrier_hint_cd: float = 0.0
var boss_triggered: bool = false
var boss_fight: bool = false
var boss_defeated: bool = false
var boss_executed: bool = false
var ending_pending: bool = false
var ending_delay: float = 0.0
var hint_cd: float = 0.0
var hit_cd: float = 0.0
var current_objective: String = ""

# --- stats / progress
var highest_unlocked: int = 1
var stat_kills: int = 0
var stat_deaths: int = 0
var stat_finishers: int = 0
var stat_time: float = 0.0

# --- camera
var shake: float = 0.0
var cam_time: float = 0.0
var menu_cam_t: float = 0.0
var menu_hero_pos: Vector3 = Vector3(-0.6, 0.0, 55.6)

# --- cutscene engine
var cut_kind: String = ""
var cut_t: float = 0.0
var cut_dur: float = 0.0
var cut_cues: Array = []
var cut_shots: Array = []
var cut_skippable: bool = true
var cut_skip_after: float = 0.8
var cut_finish: Callable = Callable()
var cutscene_walk_target: Vector3 = Vector3.ZERO

# --- audio
var _streams: Dictionary = {}
var _music_a: AudioStreamPlayer = null
var _music_b: AudioStreamPlayer = null
var _music_cur: AudioStreamPlayer = null
var _music_old: AudioStreamPlayer = null
var _music_name: String = ""
var _music_vol_target: float = -10.0
var _sfx_players: Array = []
var _sfx_next: int = 0

# --- config
var cfg := ConfigFile.new()


# ============================================================ boot

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	_load_progress()
	_build_audio()

	cam = Camera3D.new()
	cam.name = "MainCamera"
	cam.near = 0.08
	cam.far = 640.0
	cam.fov = FOV_PLAY
	cam.current = true
	add_child(cam)

	var ui_layer := CanvasLayer.new()
	ui_layer.name = "UILayer"
	ui_layer.layer = 10
	add_child(ui_layer)

	hud = HUD.new()
	hud.name = "HUD"
	hud.game = self
	hud.highest_unlocked = highest_unlocked
	ui_layer.add_child(hud)
	hud.action.connect(_on_hud_action)

	_enter_menu(true)


func _load_progress() -> void:
	var err: int = cfg.load(SAVE_PATH)
	if err == OK:
		highest_unlocked = clampi(int(cfg.get_value("progress", "highest_unlocked", 1)), 1, 4)
	else:
		highest_unlocked = 1


func _save_progress() -> void:
	cfg.set_value("progress", "highest_unlocked", highest_unlocked)
	cfg.save(SAVE_PATH)


# ============================================================ audio

var _voice_player: AudioStreamPlayer = null

func _build_audio() -> void:
	_music_a = AudioStreamPlayer.new()
	_music_a.name = "MusicA"
	_music_a.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music_a)
	_music_a.finished.connect(_on_music_finished.bind(_music_a))
	_music_b = AudioStreamPlayer.new()
	_music_b.name = "MusicB"
	_music_b.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music_b)
	_music_b.finished.connect(_on_music_finished.bind(_music_b))
	for i in 16:
		var pnode := AudioStreamPlayer.new()
		pnode.name = "Sfx%d" % i
		pnode.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(pnode)
		_sfx_players.append(pnode)
	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "Voice"
	_voice_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_voice_player)


func _get_stream(sound: String) -> AudioStream:
	if _streams.has(sound):
		return _streams[sound]
	var path: String = AUDIO_DIR + sound + ".wav"
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path)
	_streams[sound] = s
	return s


func _play_music(track: String, volume_db: float = -10.0) -> void:
	_music_vol_target = volume_db
	if track == _music_name and _music_cur != null and _music_cur.playing:
		return
	_music_name = track
	var s: AudioStream = _get_stream(track)
	var old_cur: AudioStreamPlayer = _music_cur
	if old_cur != null and old_cur.playing:
		_music_old = old_cur
	var new_player: AudioStreamPlayer = _music_b if old_cur == _music_a else _music_a
	if _music_old == new_player:
		_music_old = null
	if new_player.playing:
		new_player.stop()
	_music_cur = new_player
	if s == null:
		_music_cur = null
		return
	_music_cur.stream = s
	_music_cur.volume_db = -42.0
	_music_cur.play()


func _set_music_level(volume_db: float) -> void:
	_music_vol_target = volume_db


func _on_music_finished(player: AudioStreamPlayer) -> void:
	if player == _music_cur and _music_name != "" and player.stream != null:
		player.play()


func _update_audio(delta: float) -> void:
	if _music_cur != null and _music_cur.playing:
		_music_cur.volume_db = move_toward(_music_cur.volume_db, _music_vol_target, delta * 30.0)
	if _music_old != null:
		if _music_old.playing and _music_old != _music_cur:
			_music_old.volume_db = move_toward(_music_old.volume_db, -60.0, delta * 36.0)
			if _music_old.volume_db <= -58.0:
				_music_old.stop()
				_music_old = null
		elif _music_old != _music_cur:
			_music_old = null


func play_sfx(sound: String, db: float = 0.0) -> void:
	var stream: AudioStream = _get_stream(sound)
	if stream == null:
		return
	var chosen: AudioStreamPlayer = null
	for i in _sfx_players.size():
		var idx: int = (_sfx_next + i) % _sfx_players.size()
		var pnode: AudioStreamPlayer = _sfx_players[idx]
		if not pnode.playing:
			chosen = pnode
			_sfx_next = (idx + 1) % _sfx_players.size()
			break
	if chosen == null:
		chosen = _sfx_players[_sfx_next]
		_sfx_next = (_sfx_next + 1) % _sfx_players.size()
	chosen.stream = stream
	chosen.volume_db = clampf(db - 3.0, -46.0, 6.0)
	chosen.pitch_scale = randf_range(0.965, 1.04)
	chosen.play()


func play_voice(name: String, db: float = 0.0) -> void:
	var key := "voice_%s" % name
	if not _streams.has(key):
		var path := "res://assets/audio/voice/%s.wav" % name
		_streams[key] = load(path) if ResourceLoader.exists(path) else null
	var stream: AudioStream = _streams[key]
	if stream == null or _voice_player == null:
		return
	if _voice_player.playing:
		if name.begins_with("ha") and _voice_player.get_playback_position() < 0.18:
			return
	_voice_player.stream = stream
	_voice_player.volume_db = clampf(db, -20.0, 6.0)
	_voice_player.pitch_scale = randf_range(0.96, 1.03)
	_voice_player.play()


# ============================================================ helpers

func _set_mouse_captured(captured: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _element_of(ch: int) -> String:
	return String(DATA.CHAPTERS[clampi(ch, 1, 4) - 1]["element"])


func _el_name(el: String) -> String:
	return String(DATA.ELEMENTS[el]["name"])


func _is_arena_locked() -> bool:
	return chapter == 4 and boss_triggered


func _is_cinematic_state() -> bool:
	return state == State.INTRO or state == State.CUTSCENE


func _frame_color() -> Color:
	return Color(0.92, 0.76, 0.46)


func _reset_chapter_flags() -> void:
	encounter_started = false
	encounter_cleared = false
	encounter_wave = 0
	encounter_total_waves = 1
	wave_spawn_delay = -1.0
	wave_pending = false
	power_unlocked = false
	barrier_broken = false
	barrier_hint_cd = 0.0
	boss_triggered = false
	boss_fight = false
	boss_defeated = false
	boss_executed = false
	ending_pending = false
	ending_delay = 0.0
	hint_cd = 0.0
	hit_cd = 0.0
	current_objective = ""
	checkpoint = 0
	yail = null
	barrier = null
	_clear_cut()


func _clear_cut() -> void:
	cut_kind = ""
	cut_t = 0.0
	cut_dur = 0.0
	cut_cues.clear()
	cut_shots.clear()
	cut_finish = Callable()
	cut_skippable = false
	cutscene_walk_target = Vector3.ZERO


# ============================================================ world lifecycle

func _clear_world() -> void:
	enemies.clear()
	projectiles.clear()
	chests.clear()
	yail = null
	hero = null
	barrier = null
	world_root = null
	actors_root = null
	fx_root = null
	if world_holder != null and is_instance_valid(world_holder):
		if world_holder.get_parent() != null:
			world_holder.get_parent().remove_child(world_holder)
		world_holder.queue_free()
	world_holder = null


var chests: Array = []

func _build_world_visual(ch: int, mode: String) -> void:
	world_holder = Node3D.new()
	world_holder.name = "WorldHolder"
	world_holder.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world_holder)
	var built: Dictionary = BUILDER.build(ch, mode)
	world_root = built["root"]
	theme_data = built["theme"]
	world_holder.add_child(world_root)
	fx_root = Node3D.new()
	fx_root.name = "FX"
	world_holder.add_child(fx_root)
	actors_root = Node3D.new()
	actors_root.name = "Actors"
	world_holder.add_child(actors_root)
	_spawn_health_chests(ch, mode)


func _spawn_hero(pos: Vector3, yaw: float, elements: Array, pose: String = "") -> Variant:
	var h = HERO.new()
	h.name = "Tamilan"
	h.game = self
	h.position = Vector3(pos.x, 0.0, pos.z)
	h.rotation.y = yaw
	h.cam_yaw = 0.0
	h.cam_pitch = 0.17
	actors_root.add_child(h)
	hero = h
	for el in elements:
		if not h.unlocked.has(el):
			h.unlocked.append(el)
	if elements.size() > 0:
		h.current_element = String(elements[elements.size() - 1])
	else:
		h.current_element = ""
	h._update_ws_visuals()
	if pose != "":
		h.set_cutscene(pose)
	return h


func _checkpoint_pos(step: int) -> Vector3:
	match step:
		1:
			return Vector3(0.8, 0.0, 21.6)
		2:
			return Vector3(0.0, 0.0, 7.4)
		3:
			return Vector3(0.0, 0.0, -24.6)
		_:
			return Vector3(0.0, 0.0, DATA.START_Z)


func _set_checkpoint(step: int, heal: float = 0.0) -> void:
	if step <= checkpoint:
		return
	checkpoint = step
	if heal > 0.0:
		heal_hero(heal, false)
	if hero != null and is_instance_valid(hero):
		saved_hp = clampf(maxf(hero.hp, 72.0), 1.0, hero.max_hp)
		saved_fury = clampf(maxf(hero.fury, 30.0), 0.0, hero.max_fury)


# ============================================================ menu

func _enter_menu(first: bool = false) -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	state = State.MENU
	chapter = 1
	_reset_chapter_flags()
	_clear_world()
	_build_world_visual(1, "menu")
	_spawn_hero(menu_hero_pos, -0.70, ["earth"], "kneel")
	if hero != null:
		hero.control_enabled = false
	menu_cam_t = 0.0
	shake = 0.0
	hud.show_gameplay = false
	hud.cutscene_mode = false
	hud.cutscene_skip_hint = false
	hud.objective = ""
	hud.tutorial_text = ""
	hud.title_card_t = 0.0
	hud.power_card_t = 0.0
	hud.hide_boss()
	hud.snap_letterbox(0.0)
	hud.set_letterbox(0.0)
	hud.highest_unlocked = highest_unlocked
	hud.set_menu("main")
	hud.fade = 1.0
	hud.fade_target = 1.0
	hud.set_fade(0.0, 0.6 if not first else 0.8)
	_set_mouse_captured(false)
	_play_music("menu", -9.0)
	# place the camera immediately
	_update_menu_camera()


func _update_menu_camera() -> void:
	if hero == null or not is_instance_valid(hero):
		return
	var p: Vector3 = hero.global_position
	var t: float = menu_cam_t
	var cam_pos: Vector3 = p + Vector3(1.15 + 0.75 * sin(t * 0.07), 2.05 + 0.22 * sin(t * 0.11), 5.55 + 0.35 * sin(t * 0.05))
	var look: Vector3 = p + Vector3(-1.65 + 0.25 * sin(t * 0.06), 1.62, -0.5)
	_apply_camera(cam_pos, look, 47.0 + 1.5 * sin(t * 0.08))


# ============================================================ chapter start

func start_chapter(ch: int, cp_step: int = 0, use_saved_stats: bool = false, show_title: bool = true) -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	chapter = clampi(ch, 1, 4)
	var prev_saved_hp: float = saved_hp
	var prev_saved_fury: float = saved_fury
	_reset_chapter_flags()
	ending_pending = false
	boss_fight = false
	boss_triggered = false
	boss_defeated = false
	boss_executed = false
	encounter_started = false
	encounter_cleared = false
	wave_spawn_delay = -1.0
	_clear_world()
	_build_world_visual(chapter, "play")

	var el: String = _element_of(chapter)
	var els: Array = []
	for i in range(chapter - 1):
		els.append(String(DATA.CHAPTERS[i]["element"]))
	cp_step = clampi(cp_step, 0, 3)
	power_unlocked = cp_step >= 2
	if power_unlocked:
		els.append(el)

	var pos: Vector3 = _checkpoint_pos(cp_step)
	var h = _spawn_hero(pos, 0.0, els)
	h.control_enabled = true
	checkpoint = cp_step
	encounter_started = cp_step >= 1
	encounter_cleared = cp_step >= 1
	barrier_broken = cp_step >= 3
	if use_saved_stats:
		h.restore_stats(prev_saved_hp, prev_saved_fury)
		saved_hp = prev_saved_hp
		saved_fury = prev_saved_fury
	else:
		h.restore_stats(100.0, 25.0)
		saved_hp = 100.0
		saved_fury = 25.0

	if not barrier_broken and chapter < 4:
		_spawn_barrier()
	elif not barrier_broken and chapter == 4:
		_spawn_barrier()

	# reset presentation
	shake = 0.0
	hud.show_gameplay = true
	hud.cutscene_mode = false
	hud.cutscene_skip_hint = false
	hud.set_menu("none")
	hud.hide_boss()
	hud.title_card_t = 0.0
	hud.power_card_t = 0.0
	hud.subtitle_t = 0.0
	hud.snap_letterbox(0.0)
	hud.set_letterbox(0.0)
	hud.fade = 1.0
	hud.fade_target = 1.0
	hud.set_fade(0.0, 0.85)
	_set_mouse_captured(true)

	state = State.PLAY
	_refresh_objective()
	_update_tutorial()
	_play_music(String(DATA.CHAPTERS[chapter - 1]["music"]), -11.0)
	_update_play_camera(0.0, true)
	# Fresh start: spawn enemies right away so the area is not empty
	if cp_step == 0 and not encounter_started and chapter >= 1:
		_start_encounter()
	if show_title:
		hud.show_title_card(chapter, 5.8)
		var open_line: Array = CHAPTER_OPENING[chapter]
		hud.show_subtitle(String(open_line[1]), String(open_line[0]), 5.4)
		if cp_step == 0:
			_show_start_hint()
	if cp_step >= 1 and chapter == 4 and cp_step == 3:
		hud.show_hint("The citadel gate stands open. Yail waits within.", 3.0)
	elif cp_step >= 1:
		hud.show_hint("Checkpoint restored â€” continue north.", 2.4)


func _show_start_hint() -> void:
	match chapter:
		1:
			hud.show_hint("Follow the ash road north", 3.4)
		2:
			hud.show_hint("Climb through the whispering pass", 3.4)
		3:
			hud.show_hint("Cross the burning gorge", 3.4)
		_:
			hud.show_hint("Ascend to the frozen citadel", 3.4)


func _spawn_barrier() -> void:
	if barrier_broken or barrier != null:
		return
	var el: String = _element_of(chapter)
	var col: Color = DATA.ELEMENTS[el]["color"]
	var b = FX.barrier(actors_root, Vector3(0.0, 0.0, DATA.BARRIER_Z), col, DATA.WALK_HALF_W * 2.0 + 3.2, 8.6, 1.85)
	b.name = "ElementalBarrier"
	barrier = b


# ============================================================ main loop

func _process(delta: float) -> void:
	cam_time += delta
	_update_audio(delta)
	if shake > 0.0:
		shake = maxf(0.0, shake - delta * (1.5 + shake * 2.0))
	if fov_punch > 0.0:
		fov_punch = maxf(0.0, fov_punch - delta * 10.0)
	match state:
		State.MENU:
			menu_cam_t += delta
			_update_menu_camera()
		State.INTRO, State.CUTSCENE:
			_update_cutscene(delta)
		State.PLAY:
			_update_play_logic(delta)
			_update_play_camera(delta, false)
		State.VICTORY:
			_update_victory_camera(delta)
		_:
			pass


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = event.keycode
		if state == State.PLAY and (kc == KEY_ESCAPE or kc == KEY_P):
			_pause_game()
			get_viewport().set_input_as_handled()
		elif _is_cinematic_state() and kc in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]:
			if cut_skippable and cut_t >= cut_skip_after:
				play_sfx("ui_back", -8.0)
				_end_cutscene(true)
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and _is_cinematic_state():
		# clicking during a skippable cinematic after the grace period also skips it
		if cut_skippable and cut_t >= cut_skip_after and event.button_index == MOUSE_BUTTON_LEFT:
			play_sfx("ui_back", -8.0)
			_end_cutscene(true)
			get_viewport().set_input_as_handled()


# ============================================================ camera

func _apply_camera(pos: Vector3, look: Vector3, fov: float) -> void:
	if cam == null:
		return
	var off := Vector3.ZERO
	if shake > 0.001:
		var s: float = shake * 0.17
		off = Vector3(sin(cam_time * 57.0) * s, sin(cam_time * 63.0 + 1.7) * s, sin(cam_time * 49.0 + 3.1) * s)
	cam.global_position = pos + off
	if (look - pos).length_squared() > 0.0001:
		cam.look_at(look + off * 0.45, Vector3.UP)
	cam.fov = fov + fov_punch


func _update_play_camera(delta: float, _snap: bool) -> void:
	if hero == null or not is_instance_valid(hero):
		return
	var yaw: float = hero.cam_yaw
	var pitch: float = hero.cam_pitch
	var focus: Vector3 = hero.global_position + Vector3(0.0, CAM_LOOK_HEIGHT, 0.0)
	var in_boss: bool = chapter == 4 and boss_triggered and not boss_executed and yail != null and is_instance_valid(yail)
	var dist: float = CAM_BOSS_DIST if in_boss else CAM_DIST
	var back := Vector3(sin(yaw), 0.0, cos(yaw))
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var horiz: float = dist * cos(pitch)
	var vy: float = dist * sin(pitch) + 0.55
	if in_boss:
		vy += 0.75
		horiz += 0.4
	var desired: Vector3 = focus + back * horiz + Vector3(0.0, vy, 0.0)
	desired.y = maxf(desired.y, 0.7)
	var finisher_zoom: bool = hero.action == "finisher" or hero.action == "power"
	var desired_adj := desired
	if finisher_zoom:
		desired_adj = focus + back * (horiz - 0.9) + Vector3(0.0, vy - 0.25, 0.0)
	var look: Vector3 = focus + fwd * (2.6 if in_boss else 1.0) + Vector3(0.0, 0.15, 0.0)
	_apply_camera(desired_adj, look, (FOV_BOSS if in_boss else FOV_PLAY) - (5.0 if finisher_zoom else 0.0))


func _update_victory_camera(delta: float) -> void:
	if hero == null or not is_instance_valid(hero):
		return
	var p: Vector3 = hero.global_position
	var a: float = cam_time * 0.045
	var cam_pos: Vector3 = Vector3(p.x + sin(a) * 11.0, 4.6 + 0.6 * sin(cam_time * 0.1), p.z + cos(a) * 11.0)
	cam_pos.z = clampf(cam_pos.z, -63.0, -26.0)
	var look: Vector3 = Vector3(p.x, 2.4, p.z - 14.0)
	_apply_camera(cam_pos, look, 54.0)

# ============================================================ play logic

func _update_play_logic(delta: float) -> void:
	if hero == null or not is_instance_valid(hero):
		return
	stat_time += delta
	hit_cd = maxf(0.0, hit_cd - delta)
	hint_cd = maxf(0.0, hint_cd - delta)
	barrier_hint_cd = maxf(0.0, barrier_hint_cd - delta)
	wave_spawn_delay = maxf(-1.0, wave_spawn_delay - delta)

	# cleanup dead/invalid enemies and projectiles
	_cleanup_actors()
	_update_chests()
	_update_level()

	if ending_pending:
		ending_delay -= delta
		if ending_delay <= 0.0:
			ending_pending = false
			_start_ending_cutscene()
		_update_tutorial()
		_refresh_objective()
		return

	# boss arena flow (chapter 4)
	if chapter == 4:
		_update_encounter_flow(delta)
		_update_barrier_flow()
		_try_trigger_shrine()
		_update_boss_flow(delta)
	else:
		_update_encounter_flow(delta)
		_update_barrier_flow()
		_try_trigger_shrine()

	_update_tutorial()
	_refresh_objective()


func _cleanup_actors() -> void:
	var alive_enemies: Array = []
	for e in enemies:
		if e != null and is_instance_valid(e):
			alive_enemies.append(e)
	enemies = alive_enemies
	var alive_proj: Array = []
	for p in projectiles:
		if p != null and is_instance_valid(p):
			alive_proj.append(p)
	projectiles = alive_proj


func _update_encounter_flow(delta: float) -> void:
	if not encounter_started and hero.global_position.z <= DATA.ENCOUNTER_TRIGGER_Z:
		_start_encounter()
	if encounter_started and not encounter_cleared:
		var living: int = _living_enemy_count()
		if living <= 0:
			if encounter_wave < encounter_total_waves - 1:
				if not wave_pending:
					wave_pending = true
					wave_spawn_delay = 1.2
				elif wave_spawn_delay <= 0.0:
					wave_pending = false
					encounter_wave += 1
					_spawn_encounter_wave(encounter_wave)
					hud.show_hint("Another war-band rises!", 2.0)
					play_sfx("roar", -8.0)
			else:
				encounter_cleared = true
				_set_checkpoint(1, 18.0)
				play_sfx("chapter_complete", -4.0)
				hud.show_banner("THE PATH IS CLEAR", "Press on northward", 2.8, _frame_color())
				hud.show_hint("Walk north to the shrine.", 3.2)


func _start_encounter() -> void:
	encounter_started = true
	encounter_cleared = false
	encounter_wave = 0
	var waves: Array = ENCOUNTERS[chapter]
	encounter_total_waves = waves.size()
	_spawn_encounter_wave(0)
	play_sfx("enemy_windup", -6.0)
	hud.show_banner("ENEMIES AHEAD", "Defend yourself", 2.0, Color(1.0, 0.62, 0.38))
	_play_music("battle", -9.0)


func _spawn_encounter_wave(wave_idx: int) -> void:
	var waves: Array = ENCOUNTERS[chapter]
	if wave_idx < 0 or wave_idx >= waves.size():
		return
	var wave: Array = waves[wave_idx]
	for i in wave.size():
		var d: Dictionary = wave[i]
		var kind: String = String(d["kind"])
		var pos := Vector3(float(d.get("x", 0.0)), 0.0, float(d.get("z", 30.0)))
		var elite: bool = bool(d.get("elite", false))
		spawn_enemy(kind, pos, elite, false)


func _living_enemy_count() -> int:
	var n: int = 0
	for e in enemies:
		if e != null and is_instance_valid(e) and e.is_alive_enemy():
			n += 1
	return n


func _update_barrier_flow() -> void:
	if barrier_broken:
		# chapter transition when hero walks far north
		if hero.global_position.z <= DATA.EXIT_Z and state == State.PLAY:
			_complete_chapter()
		return
	# if hero tries to cross barrier without breaking it
	if hero != null and hero.global_position.z < DATA.BARRIER_Z - 1.5:
		hero.position.z = DATA.BARRIER_Z - 1.5
		if barrier_hint_cd <= 0.0:
			barrier_hint_cd = 3.0
			var el: String = _element_of(chapter)
			if power_unlocked:
				hud.show_hint("Cast %s [Q] at the stone seal to break it." % _el_name(el), 2.8)
			else:
				hud.show_hint("A stone seal bars the way. Seek the shrine ahead.", 2.8)


func _update_boss_flow(delta: float) -> void:
	if not boss_triggered and hero.global_position.z <= DATA.BOSS_TRIGGER_Z:
		_trigger_boss_arena()
	if boss_triggered and not boss_fight and yail != null and is_instance_valid(yail):
		# begin fight when intro cutscene has finished and yail is active-ready state handled there
		pass
	if boss_defeated and boss_executed:
		pass


func _trigger_boss_arena() -> void:
	boss_triggered = true
	_set_checkpoint(3, 24.0)
	# spawn yail if needed
	if yail == null or not is_instance_valid(yail):
		_spawn_yail()
	if yail != null:
		yail.position = DATA.BOSS_SPAWN
		yail.wake_up()
	_start_boss_intro_cutscene()


func _spawn_yail() -> void:
	var b = YAIL.new()
	b.name = "Yail"
	b.game = self
	b.position = DATA.BOSS_SPAWN
	actors_root.add_child(b)
	yail = b


func _complete_chapter() -> void:
	if chapter >= 4:
		return
	var next: int = chapter + 1
	highest_unlocked = maxi(highest_unlocked, next)
	_save_progress()
	play_sfx("chapter_complete", -3.0)
	hud.show_banner("CHAPTER COMPLETE", "The northward path continues", 2.8, _frame_color())
	# small transition then next chapter
	start_chapter(next, 0, false, true)


# ============================================================ objectives / tutorial

func _refresh_objective() -> void:
	var obj: String = ""
	if state != State.PLAY:
		current_objective = ""
		hud.objective = ""
		return
	if chapter == 4:
		if not encounter_started:
			obj = "Follow the frozen road to the citadel"
		elif encounter_started and not encounter_cleared:
			obj = "Defeat Yail's sentinels (%d left)" % _living_enemy_count()
		elif not power_unlocked:
			obj = "Claim the water shrine"
		elif not barrier_broken:
			obj = "Break the ice seal with Varuna [Q]"
		elif not boss_triggered:
			obj = "Enter Yail's arena"
		elif boss_triggered and not boss_defeated:
			obj = "Defeat Yail, the Yali Guardian"
		elif boss_defeated and not boss_executed:
			obj = "Press [F] to finish Yail"
		else:
			obj = "The north is free"
	else:
		if not encounter_started:
			obj = String(DATA.CHAPTERS[chapter - 1]["start_objective"])
		elif encounter_started and not encounter_cleared:
			var left: int = _living_enemy_count()
			if wave_pending:
				obj = "Hold your ground..."
			else:
				obj = "Defeat the war-band (%d left)" % left
		elif not power_unlocked:
			obj = "Step into the shrine and claim your power"
		elif not barrier_broken:
			obj = "Break the seal with %s [Q]" % _el_name(_element_of(chapter))
		else:
			obj = "Travel north to the next realm"
	current_objective = obj
	hud.objective = obj


func _update_tutorial() -> void:
	var t: String = ""
	if state != State.PLAY or hero == null or not is_instance_valid(hero):
		hud.tutorial_text = ""
		return
	if chapter == 1 and not encounter_started:
		t = "TUTORIAL: Move WASD | Mouse look | LMB slash combo (Ha! Ha!) | RMB heavy slam | Shift dodge | Space jump | Travel NORTH"
	elif encounter_started and not encounter_cleared:
		if hero.hp < 45.0:
			t = "TUTORIAL: Low HP! Dodge [Shift], cast [Q] when unlocked, build Fury then press [R] for Rage."
		elif stat_kills == 0:
			t = "TUTORIAL: Chain LMB for 3 slashes. RMB = heavy stagger. Shift = dodge through attacks."
		else:
			t = "TUTORIAL: Weakened enemies glow â€” press [F] near them for a finisher. Then keep moving NORTH."
	elif encounter_cleared and not power_unlocked:
		var el: String = _element_of(chapter)
		t = "Approach the glowing shrine to awaken %s." % _el_name(el)
	elif power_unlocked and not barrier_broken:
		var el: String = _element_of(chapter)
		t = "Press [Q] to cast %s. Break the seal, then continue north." % _el_name(el)
	elif barrier_broken and chapter < 4:
		t = "The road north is open. Keep moving."
	elif chapter == 4 and boss_triggered and boss_fight and not boss_defeated:
		if hero.hp < 45.0:
			t = "Use Varuna [Q] to heal and freeze. Dodge the meteors. Strike between his casts."
		else:
			t = "Fire burns Yail. Air clears his orbs. Earth staggers. Water heals you."
	elif boss_defeated and not boss_executed:
		t = "Yail is broken. Press [F] for the finishing blow."
	hud.tutorial_text = t


func _spawn_health_chests(ch: int, mode: String) -> void:
	chests.clear()
	if mode != "play":
		return
	var CHEST = load("res://scripts/health_chest.gd")
	var spots: Array = []
	# visible chests
	spots.append({"pos": Vector3(5.5, 0.0, 24.0), "amt": 30.0, "hidden": false})
	spots.append({"pos": Vector3(-4.5, 0.0, -2.0), "amt": 35.0, "hidden": false})
	# hidden chests (off the main path / behind rocks)
	spots.append({"pos": Vector3(-11.5, 0.0, 18.0), "amt": 40.0, "hidden": true})
	spots.append({"pos": Vector3(11.0, 0.0, -12.0), "amt": 45.0, "hidden": true})
	if ch == 4:
		spots.append({"pos": Vector3(-10.0, 0.0, -35.0), "amt": 45.0, "hidden": true})
	for i in spots.size():
		var d: Dictionary = spots[i]
		var c = Node3D.new()
		c.set_script(CHEST)
		c.name = "HealthChest%d" % i
		actors_root.add_child(c)
		c.position = d["pos"]
		c.setup(self, float(d["amt"]), bool(d["hidden"]))
		chests.append(c)

func _update_chests() -> void:
	if hero == null or not is_instance_valid(hero):
		return
	var alive: Array = []
	for c in chests:
		if c != null and is_instance_valid(c):
			alive.append(c)
			if c.has_method("try_pickup"):
				c.try_pickup(hero.global_position)
	chests = alive

# ============================================================ combat bridge

func clamp_player_position(pos: Vector3) -> Vector3:
	var out := pos
	var half_w: float = DATA.WALK_HALF_W
	var min_z: float = DATA.FRONT_Z
	var max_z: float = DATA.BACK_Z
	if chapter == 4 and boss_triggered:
		half_w = DATA.BOSS_ARENA_HALF_W
		min_z = DATA.BOSS_ARENA_Z_MIN
		max_z = DATA.BOSS_ARENA_Z_MAX
	else:
		# block leaving south
		max_z = DATA.BACK_Z
		# block north before barrier broken
		if not barrier_broken:
			min_z = maxf(DATA.FRONT_Z, DATA.BARRIER_Z - 1.5)
		else:
			min_z = DATA.FRONT_Z
		# in boss chapter but before trigger, don't let player enter deep arena too early
		if chapter == 4 and not boss_triggered:
			min_z = maxf(min_z, DATA.BOSS_TRIGGER_Z - 0.5)
	out.x = clampf(out.x, -half_w, half_w)
	out.z = clampf(out.z, min_z, max_z)
	out.y = maxf(out.y, 0.0)
	return out


func clamp_enemy_position(pos: Vector3, _enemy = null) -> Vector3:
	var out := pos
	var half_w: float = DATA.WALK_HALF_W
	var min_z: float = DATA.BOSS_ARENA_Z_MIN if chapter == 4 else DATA.ENCOUNTER_Z_MIN - 8.0
	var max_z: float = DATA.ENCOUNTER_Z_MAX + 4.0
	if chapter == 4 and boss_triggered:
		half_w = DATA.BOSS_ARENA_HALF_W
		min_z = DATA.BOSS_ARENA_Z_MIN
		max_z = DATA.BOSS_ARENA_Z_MAX
	out.x = clampf(out.x, -half_w, half_w)
	out.z = clampf(out.z, min_z, max_z)
	out.y = maxf(out.y, 0.0)
	return out


func is_play_active() -> bool:
	return state == State.PLAY


func is_hero_invulnerable() -> bool:
	if hero == null or not is_instance_valid(hero):
		return true
	return hero.is_invulnerable() or state != State.PLAY


func is_point_in_combat_area(pos: Vector3) -> bool:
	var half_w: float = DATA.WALK_HALF_W + 8.0
	var min_z: float = DATA.FRONT_Z - 10.0
	var max_z: float = DATA.BACK_Z + 10.0
	if chapter == 4 and boss_triggered:
		half_w = DATA.BOSS_ARENA_HALF_W + 6.0
		min_z = DATA.BOSS_ARENA_Z_MIN - 8.0
		max_z = DATA.BOSS_ARENA_Z_MAX + 8.0
	return absf(pos.x) <= half_w and pos.z >= min_z and pos.z <= max_z


func get_hero_position() -> Vector3:
	if hero != null and is_instance_valid(hero):
		return hero.global_position
	return Vector3.ZERO


func damage_hero(amount: float, source_pos: Vector3 = Vector3.ZERO, knockback: float = 5.0, _tag: String = "") -> float:
	if hero == null or not is_instance_valid(hero):
		return -1.0
	if state != State.PLAY:
		return -1.0
	if hero.is_invulnerable():
		return -1.0
	# Hero is legendary â€” health drops very slowly (even on heavy hits)
	var mult: float = 0.18
	if _tag == "boss_aoe" or _tag == "boss_slam" or _tag == "boss_sweep":
		mult = 0.10
	elif knockback >= 10.0 or amount >= 20.0:
		mult = 0.12
	var actual: float = amount * mult
	var dealt: float = minf(actual, hero.hp)
	hero.hp = maxf(0.0, hero.hp - actual)
	hero.hit_iframes = 0.16
	hit_cd = 0.12
	hud.damage_flash = 1.0
	add_shake(0.28 + amount * 0.01)
	play_sfx("hero_hurt", -4.0)
	hero.on_hurt(source_pos, knockback, amount)
	if hero.hp <= 0.0:
		hero.hp = 0.0
		_on_hero_died()
	return dealt


func heal_hero(amount: float, silent: bool = false) -> void:
	if hero == null or not is_instance_valid(hero) or hero.dead:
		return
	if amount <= 0.0:
		return
	var before: float = hero.hp
	hero.hp = clampf(hero.hp + amount, 0.0, hero.max_hp)
	var gained: float = hero.hp - before
	if gained > 0.01:
		hud.heal_flash = maxf(hud.heal_flash, 0.75 if silent else 1.0)


var fov_punch: float = 0.0

func add_shake(strength: float) -> void:
	shake = clampf(maxf(shake, strength), 0.0, 2.8)

func add_fov_punch(amount: float) -> void:
	fov_punch = clampf(maxf(fov_punch, amount), 0.0, 6.0)

func hitstop(duration: float = 0.06, time_scale: float = 0.05) -> void:
	# brief freeze for heavy impacts
	Engine.time_scale = time_scale
	var t := get_tree().create_timer(duration, true, false, true)
	t.timeout.connect(func():
		if Engine.time_scale < 0.99:
			Engine.time_scale = 1.0
	)


func find_attack_target(origin: Vector3, fwd: Vector3, max_dist: float):
	var best = null
	var best_score: float = 999999.0
	var facing := Vector3(fwd.x, 0.0, fwd.z)
	if facing.length_squared() < 0.001:
		facing = Vector3(0, 0, -1)
	facing = facing.normalized()
	# prefer boss when defeated/finishable or active
	if yail != null and is_instance_valid(yail) and yail.alive:
		var d: Vector3 = yail.global_position - origin
		d.y = 0.0
		var dist: float = d.length()
		if dist <= max_dist + 2.5:
			var dot: float = facing.dot(d.normalized()) if dist > 0.01 else 1.0
			if dot > -0.2:
				best = yail
				best_score = dist - dot * 2.0
	for e in enemies:
		if e == null or not is_instance_valid(e) or not e.is_alive_enemy():
			continue
		var d: Vector3 = e.global_position - origin
		d.y = 0.0
		var dist: float = d.length()
		if dist > max_dist:
			continue
		var dir: Vector3 = d / maxf(dist, 0.001)
		var dot: float = facing.dot(dir)
		if dot < 0.15 and dist > 2.2:
			continue
		var score: float = dist - dot * 2.5
		if e.can_finish():
			score -= 4.0
		if score < best_score:
			best_score = score
			best = e
	return best


func try_finisher():
	# boss first if finishable
	if yail != null and is_instance_valid(yail) and yail.can_finish():
		var d: float = Vector2(hero.global_position.x - yail.global_position.x, hero.global_position.z - yail.global_position.z).length()
		if d <= 5.2:
			return yail
	var best = null
	var best_dist: float = 4.0
	for e in enemies:
		if e == null or not is_instance_valid(e) or not e.is_alive_enemy():
			continue
		if not e.can_finish():
			continue
		var d: float = Vector2(hero.global_position.x - e.global_position.x, hero.global_position.z - e.global_position.z).length()
		if d < best_dist:
			best_dist = d
			best = e
	return best


func _collect_destructibles() -> Array:
	var out: Array = []
	if world_holder == null or not is_instance_valid(world_holder):
		return out
	for n in world_holder.get_children():
		_collect_destructibles_rec(n, out)
	if actors_root != null and is_instance_valid(actors_root):
		for n in actors_root.get_children():
			_collect_destructibles_rec(n, out)
	return out

func _collect_destructibles_rec(n: Node, out: Array) -> void:
	if n is StaticBody3D and n.has_method("take_damage") and n.get("alive") == true:
		out.append(n)
	for c in n.get_children():
		_collect_destructibles_rec(c, out)

func player_melee(origin: Vector3, fwd: Vector3, reach: float, min_dot: float, dmg: float, knock: float, is_heavy: bool, stagger: float, element: String) -> int:
	var hits: int = 0
	var forward := Vector3(fwd.x, 0.0, fwd.z)
	if forward.length_squared() < 0.001:
		forward = Vector3(0, 0, -1)
	forward = forward.normalized()
	var opts := {"heavy": is_heavy, "knock": knock, "stagger": stagger, "burn": 0.0, "freeze": 0.0}
	if element == "fire":
		opts["burn"] = 4.5
	elif element == "water":
		opts["freeze"] = 0.8

	var targets: Array = []
	if yail != null and is_instance_valid(yail) and yail.alive:
		targets.append(yail)
	for e in enemies:
		if e != null and is_instance_valid(e) and e.is_alive_enemy():
			targets.append(e)
	for d in _collect_destructibles():
		targets.append(d)
	for t in targets:
		var to_t: Vector3 = t.global_position - origin
		to_t.y = 0.0
		var dist: float = to_t.length()
		var radius: float = 1.0
		if "radius" in t:
			radius = float(t.radius)
		if dist > reach + radius:
			continue
		var dir := to_t / maxf(dist, 0.001)
		var dot: float = forward.dot(dir)
		if dist > 1.6 and dot < min_dot:
			continue
		var dealt: float = 0.0
		if t.has_method("take_damage"):
			dealt = float(t.take_damage(dmg, origin, opts))
		if dealt > 0.0:
			hits += 1
			if t != yail and (not ("is_boss" in t) or not bool(t.is_boss)) and t is not StaticBody3D:
				hero.on_damage_dealt(dealt)
			_spawn_hit_fx(t, element, false)
			add_shake(0.10 if not is_heavy else 0.30)
			add_fov_punch(1.5 if not is_heavy else 3.5)
			if is_heavy:
				hitstop(0.07, 0.05)
			else:
				hitstop(0.035, 0.08)
			play_sfx("slam_light" if not is_heavy else "slam_heavy", -10.0)
			if t == yail:
				_update_boss_hud()
	return hits


func player_aoe(center: Vector3, radius: float, dmg: float, element: String, knock: float, stagger: float, opts: Dictionary = {}) -> int:
	var hits: int = 0
	var burn: float = float(opts.get("burn", 0.0))
	var freeze: float = float(opts.get("freeze", 0.0))
	var ao: Dictionary = {"heavy": true, "knock": knock, "stagger": stagger, "burn": burn, "freeze": freeze, "element": element}
	var targets: Array = []
	if yail != null and is_instance_valid(yail) and yail.alive:
		targets.append(yail)
	for e in enemies:
		if e != null and is_instance_valid(e) and e.is_alive_enemy():
			targets.append(e)
	for t in targets:
		var d: Vector3 = t.global_position - center
		d.y = 0.0
		var dist: float = d.length()
		var tr: float = 1.0
		if "radius" in t:
			tr = float(t.radius)
		if dist > radius + tr:
			continue
		var dealt: float = 0.0
		if t.has_method("take_damage"):
			dealt = float(t.take_damage(dmg, center, ao))
		if dealt > 0.0:
			hits += 1
			hero.on_damage_dealt(dealt)
			_spawn_hit_fx(t, element, true)
			if t == yail:
				_update_boss_hud()
	if hits > 0:
		add_shake(0.2)
	return hits


func _spawn_hit_fx(target, element: String, power: bool) -> void:
	if fx_root == null or target == null or not is_instance_valid(target):
		return
	var col: Color = DATA.ELEMENT_COLORS.get(element, Color(0.95, 0.8, 0.5))
	var pos: Vector3 = target.global_position + Vector3(0, 1.0, 0)
	FX.burst(fx_root, pos, col, {"amount": 14 if power else 8, "speed_min": 1.5, "speed_max": 5.5, "scale_min": 0.05, "scale_max": 0.14, "lifetime": 0.45, "gravity": Vector3(0, -4.0, 0)})
	if power:
		FX.ring(fx_root, Vector3(target.global_position.x, 0.08, target.global_position.z), col, 0.3, 2.2, 0.28, 1.0, 0.1)



func spawn_vel_throw(hero_ref, origin: Vector3, dir: Vector3):
	var VELP = load("res://scripts/vel_projectile.gd")
	var p = Node3D.new()
	p.set_script(VELP)
	p.name = "VelThrow"
	actors_root.add_child(p)
	if p.has_method("setup"):
		p.setup(self, hero_ref, origin, dir)
	return p
# ============================================================ projectiles / enemies / boss

func spawn_enemy(kind: String, pos: Vector3, elite: bool = false, is_add: bool = false):
	var e = ENEMY.new()
	e.game = self
	e.kind = kind
	e.chapter = chapter
	e.elite = elite
	e.is_add = is_add
	e.spawn_pos = pos
	actors_root.add_child(e)
	if not enemies.has(e):
		enemies.append(e)
	return e


func spawn_enemy_orb(source, origin: Vector3, vel: Vector3, dmg: float, color: Color, size: float, lifetime = -1.0, opts: Dictionary = {}):
	var p = ORB.new()
	p.game = self
	var life: float = 6.5
	if typeof(lifetime) == TYPE_FLOAT or typeof(lifetime) == TYPE_INT:
		if float(lifetime) > 0.0:
			life = float(lifetime)
	elif typeof(lifetime) == TYPE_DICTIONARY:
		opts = lifetime
		life = 6.5
	p.setup(self, origin, vel, dmg, color, size, life, source)
	if opts.has("wave_amp"):
		p.wave_amp = float(opts["wave_amp"])
	if opts.has("wave_freq"):
		p.wave_freq = float(opts["wave_freq"])
	if opts.has("pierce"):
		p.pierce = bool(opts["pierce"])
	actors_root.add_child(p)
	projectiles.append(p)
	return p


func remove_projectile(proj) -> void:
	if projectiles.has(proj):
		projectiles.erase(proj)


func clear_enemy_projectiles(center: Vector3, radius: float) -> void:
	var to_clear: Array = []
	for p in projectiles:
		if p == null or not is_instance_valid(p):
			continue
		if p.global_position.distance_to(center) <= radius:
			to_clear.append(p)
	for p in to_clear:
		if p != null and is_instance_valid(p):
			if fx_root != null:
				FX.burst(fx_root, p.global_position, p.color, {"amount": 10, "speed_min": 1.0, "speed_max": 4.0, "scale_min": 0.05, "scale_max": 0.12, "lifetime": 0.35})
			remove_projectile(p)
			p.queue_free()
	if to_clear.size() > 0:
		play_sfx("power_impact", -10.0)


func on_enemy_killed(enemy, executed: bool = false) -> void:
	stat_kills += 1
	if executed:
		stat_finishers += 1
	if hero != null and is_instance_valid(hero):
		hero.gain_fury(8.0 if not executed else 14.0)
	# reward small heal on execution
	if executed and hero != null and is_instance_valid(hero):
		heal_hero(6.0, true)


func on_enemy_dot(_enemy, _dmg: float, _color: Color) -> void:
	pass


func on_enemy_damage_feedback(_enemy, _dmg: float, _opts: Dictionary) -> void:
	pass


func _update_boss_hud() -> void:
	if yail != null and is_instance_valid(yail):
		hud.update_boss(yail.hp, yail.max_hp, yail.phase)


func on_boss_phase(_boss, p: int) -> void:
	_update_boss_hud()
	var title: String = PHASE_TITLES[clampi(p, 0, 3)]
	hud.show_banner("PHASE %d" % p, title, 2.2, Color(0.85, 0.72, 1.0))
	play_sfx("boss_phase", -2.0)
	add_shake(0.45)


func on_boss_defeated(_boss) -> void:
	boss_defeated = true
	boss_fight = false
	_update_boss_hud()
	hud.show_banner("YAIL IS DEFEATED", "Press F to receive the sacred Vel", 3.2, GOLD)
	hud.show_hint("Walk close and press [F] â€” Yail will bestow the Vel.", 4.0)
	play_sfx("boss_phase", -4.0)


func on_boss_executed(_boss) -> void:
	# Yail is not killed â€” defeated and gives the sacred Vel
	boss_executed = true
	ending_pending = true
	ending_delay = 1.2
	hud.hide_boss()
	hud.show_banner("YAIL BESTOWS THE VEL", "A new divine weapon awakens", 2.8, GOLD)
	if hero != null and is_instance_valid(hero) and hero.has_method("unlock_weapon"):
		hero.unlock_weapon("vel")


func on_boss_dot(_boss, _dmg: float, _color: Color) -> void:
	_update_boss_hud()


func on_hero_power(el: String, center: Vector3, radius: float) -> void:
	# water heals the hero (spec requirement)
	if el == "water" and hero != null and is_instance_valid(hero) and not hero.dead:
		heal_hero(22.0, false)
		FX.burst(fx_root, hero.global_position + Vector3(0, 1.0, 0), Color(0.55, 1.0, 0.75), {"amount": 18, "speed_min": 0.5, "speed_max": 2.4, "scale_min": 0.05, "scale_max": 0.12, "lifetime": 0.9, "gravity": Vector3(0, 1.2, 0)})
	# barrier break check
	if not barrier_broken and barrier != null and is_instance_valid(barrier):
		var need: String = _element_of(chapter)
		if el == need:
			var d: float = Vector2(center.x - barrier.global_position.x, center.z - barrier.global_position.z).length()
			if d <= radius + 4.0 and hero != null and absf(hero.global_position.z - DATA.BARRIER_Z) < 14.0:
				_break_barrier()
			elif hero != null and absf(hero.global_position.z - DATA.BARRIER_Z) < 16.0:
				# still allow if hero cast near seal area
				_break_barrier()
	# power unlock shrine interaction is handled by proximity in play logic/cutscene trigger


func on_power_denied(msg: String) -> void:
	hud.show_hint(msg, 2.2)
	play_sfx("ui_deny", -7.0)


func on_locked_element_hint(el: String) -> void:
	if DATA.ELEMENTS.has(el):
		hud.show_hint("%s is not yet awakened." % _el_name(el), 1.8)


func on_fury_ready() -> void:
	hud.show_hint("Rage is ready! Press [R]", 2.0)
	play_sfx("fury_ready", -5.0)


func on_fury_started() -> void:
	hud.fury_flash = 1.0
	play_sfx("fury", -4.0)

# ============================================================ barrier / shrine

func _break_barrier() -> void:
	if barrier_broken:
		return
	barrier_broken = true
	_set_checkpoint(3, 10.0)
	if barrier != null and is_instance_valid(barrier):
		var col: Color = DATA.ELEMENTS[_element_of(chapter)]["color"]
		FX.burst(fx_root, barrier.global_position + Vector3(0, 2.5, 0), col, {"amount": 80, "speed_min": 2.0, "speed_max": 12.0, "scale_min": 0.08, "scale_max": 0.28, "lifetime": 1.2, "gravity": Vector3(0, -4.0, 0), "extents": Vector3(4.0, 2.5, 0.6)})
		FX.ring(fx_root, barrier.global_position + Vector3(0, 0.1, 0), col, 0.5, 9.0, 0.7, 1.8, 0.24)
		FX.pillar(fx_root, barrier.global_position, col, 2.0, 9.0, 0.9, 0.0, 0.8)
		if barrier.has_method("dissolve"):
			barrier.dissolve(fx_root, 0.8)
		else:
			barrier.queue_free()
		barrier = null
	play_sfx("barrier_break", -1.0)
	add_shake(0.7)
	hud.show_banner("THE SEAL IS BROKEN", "The north opens", 2.6, DATA.ELEMENTS[_element_of(chapter)]["color"])
	hud.show_hint("Walk north.", 2.8)


func _try_trigger_shrine() -> void:
	if power_unlocked or not encounter_cleared or state != State.PLAY:
		return
	if hero == null or not is_instance_valid(hero):
		return
	if hero.global_position.z <= DATA.UNLOCK_Z and hero.global_position.z >= DATA.UNLOCK_Z - 10.0:
		_start_power_cutscene(_element_of(chapter))


# ============================================================ pause / death / victory

func _pause_game() -> void:
	if state != State.PLAY:
		return
	Engine.time_scale = 1.0
	state = State.PAUSED
	get_tree().paused = true
	_set_mouse_captured(false)
	hud.cutscene_mode = false
	hud.cutscene_skip_hint = false
	hud.show_gameplay = true
	hud.set_menu("pause")
	play_sfx("ui_select", -8.0)


func _resume_game() -> void:
	if state != State.PAUSED:
		return
	get_tree().paused = false
	state = State.PLAY
	hud.set_menu("none")
	_set_mouse_captured(true)
	play_sfx("ui_back", -8.0)


func _on_hero_died() -> void:
	if state == State.DEAD:
		return
	stat_deaths += 1
	state = State.DEAD
	_set_mouse_captured(false)
	play_sfx("enemy_die", -6.0)
	hud.show_gameplay = true
	hud.cutscene_mode = false
	hud.cutscene_skip_hint = false
	hud.hide_boss()
	hud.set_menu("dead")
	_play_music("menu", -12.0)


func _show_victory() -> void:
	get_tree().paused = false
	state = State.VICTORY
	_set_mouse_captured(false)
	hud.show_gameplay = false
	hud.cutscene_mode = false
	hud.cutscene_skip_hint = false
	hud.hide_boss()
	hud.victory_stats = {
		"kills": stat_kills,
		"deaths": stat_deaths,
		"finishers": stat_finishers,
		"time": int(stat_time)
	}
	hud.set_menu("victory")
	_play_music("victory", -8.0)


# ============================================================ HUD actions

func _on_hud_action(id: String) -> void:
	match id:
		"new_game":
			play_sfx("ui_select", -6.0)
			stat_kills = 0
			stat_deaths = 0
			stat_finishers = 0
			stat_time = 0.0
			_start_intro_cutscene()
		"continue":
			play_sfx("ui_select", -6.0)
			stat_kills = 0
			stat_deaths = 0
			stat_finishers = 0
			stat_time = 0.0
			start_chapter(highest_unlocked, 0, false, true)
		"chapters":
			play_sfx("ui_move", -8.0)
			hud.set_menu("chapters")
		"controls":
			play_sfx("ui_move", -8.0)
			hud.return_mode = "main"
			hud.set_menu("controls")
		"quit":
			get_tree().quit()
		"back":
			play_sfx("ui_back", -8.0)
			hud.set_menu("main")
		"chapter_1", "chapter_2", "chapter_3", "chapter_4":
			var ch_num: int = int(String(id).split("_")[1])
			if ch_num <= highest_unlocked:
				play_sfx("ui_select", -6.0)
				stat_kills = 0
				stat_deaths = 0
				stat_finishers = 0
				stat_time = 0.0
				start_chapter(ch_num, 0, false, true)
			else:
				play_sfx("ui_deny", -8.0)
		"resume":
			_resume_game()
		"restart_checkpoint":
			get_tree().paused = false
			play_sfx("ui_select", -6.0)
			var cp: int = checkpoint
			start_chapter(chapter, cp, true, false)
			hud.show_hint("Returned to checkpoint.", 2.0)
		"restart_chapter":
			get_tree().paused = false
			play_sfx("ui_select", -6.0)
			start_chapter(chapter, 0, false, true)
		"to_menu":
			get_tree().paused = false
			play_sfx("ui_back", -8.0)
			_enter_menu(false)
		"retry":
			get_tree().paused = false
			play_sfx("ui_select", -6.0)
			start_chapter(chapter, checkpoint, true, false)
			hud.show_hint("Rise again, Tamilan.", 2.2)
		_:
			pass

# ============================================================ cutscene engine

func _start_cut(kind: String, skippable: bool, finish: Callable) -> void:
	cut_kind = kind
	cut_t = 0.0
	cut_dur = 0.0
	cut_cues = []
	cut_shots = []
	cut_skippable = skippable
	cut_skip_after = 0.8
	cut_finish = finish
	cutscene_walk_target = Vector3.ZERO
	hud.cutscene_mode = true
	hud.show_gameplay = false
	hud.set_letterbox(1.0)
	hud.cutscene_skip_hint = skippable


func _cue(t: float, fn: Callable) -> void:
	cut_cues.append({"t": t, "fn": fn, "done": false})
	cut_dur = maxf(cut_dur, t)


func _shot(t: float, pos: Vector3, look: Vector3, fov: float = 52.0) -> void:
	cut_shots.append({"t": t, "pos": pos, "look": look, "fov": fov})
	cut_dur = maxf(cut_dur, t)


func _end_cutscene(skipped: bool = false) -> void:
	var fn: Callable = cut_finish
	var kind: String = cut_kind
	_clear_cut()
	hud.cutscene_mode = false
	hud.cutscene_skip_hint = false
	hud.subtitle_t = 0.0
	hud.set_letterbox(0.0)
	hud.show_gameplay = (state != State.MENU and kind != "intro" and kind != "ending")
	if fn.is_valid():
		fn.call()
	elif state == State.INTRO:
		_finish_intro()
	elif state == State.CUTSCENE:
		_finish_generic_cutscene()


func _finish_generic_cutscene() -> void:
	if hero != null and is_instance_valid(hero):
		hero.control_enabled = true
		hero.cancel_for_cutscene()
	state = State.PLAY
	hud.show_gameplay = true
	hud.set_letterbox(0.0)
	_set_mouse_captured(true)


func _update_cutscene(delta: float) -> void:
	cut_t += delta
	# fire cues
	for cue in cut_cues:
		if not bool(cue.get("done", false)) and cut_t >= float(cue["t"]):
			cue["done"] = true
			var fn: Callable = cue["fn"]
			if fn.is_valid():
				fn.call()
	# camera
	_apply_cutscene_camera()
	# hide skip hint near the end
	if cut_skippable and cut_dur > 0.0 and cut_t > cut_dur - 0.5:
		hud.cutscene_skip_hint = false
	# auto-finish
	if cut_dur > 0.0 and cut_t >= cut_dur + 0.05:
		_end_cutscene(false)


func _apply_cutscene_camera() -> void:
	if cut_shots.is_empty():
		return
	# find surrounding shots
	var a: Dictionary = cut_shots[0]
	var b: Dictionary = cut_shots[cut_shots.size() - 1]
	for i in cut_shots.size():
		var s: Dictionary = cut_shots[i]
		if float(s["t"]) <= cut_t:
			a = s
		if float(s["t"]) >= cut_t:
			b = s
			break
	var ta: float = float(a["t"])
	var tb: float = float(b["t"])
	var alpha: float = 0.0
	if tb > ta:
		alpha = clampf((cut_t - ta) / (tb - ta), 0.0, 1.0)
	alpha = smoothstep(0.0, 1.0, alpha)
	var pos: Vector3 = (a["pos"] as Vector3).lerp(b["pos"] as Vector3, alpha)
	var look: Vector3 = (a["look"] as Vector3).lerp(b["look"] as Vector3, alpha)
	var fov: float = lerpf(float(a.get("fov", 52.0)), float(b.get("fov", 52.0)), alpha)
	_apply_camera(pos, look, fov)


# ============================================================ intro cinematic

func _start_intro_cutscene() -> void:
	get_tree().paused = false
	state = State.INTRO
	chapter = 1
	_reset_chapter_flags()
	_clear_world()
	_build_world_visual(1, "play")
	# hero starts in Kumarikandam at the memorial shore, facing north
	var h = _spawn_hero(Vector3(-0.8, 0.0, 54.0), 0.0, [], "kneel")
	h.control_enabled = false
	saved_hp = 100.0
	saved_fury = 25.0
	hud.highest_unlocked = highest_unlocked
	hud.set_menu("none")
	hud.show_gameplay = false
	hud.hide_boss()
	hud.title_card_t = 0.0
	hud.power_card_t = 0.0
	hud.set_fade(0.0, 0.0)
	hud.fade = 1.0
	hud.fade_target = 0.0
	hud.fade_speed = 0.45
	_set_mouse_captured(false)
	_play_music("kumarikandam", -10.0)

	_start_cut("intro", true, Callable(self, "_finish_intro"))
	# Shots: coastal Kumarikandam, memorial, hero, then walk north
	_shot(0.0,  Vector3(8.0, 3.6, 64.0),  Vector3(-0.5, 1.1, 50.0), 48.0)
	_shot(4.5,  Vector3(4.0, 2.2, 60.0),  Vector3(-0.8, 1.2, 53.5), 46.0)
	_shot(8.5,  Vector3(-2.8, 1.6, 56.5), Vector3(-0.8, 1.0, 54.0), 44.0)
	_shot(12.0, Vector3(1.8, 1.1, 51.5),  Vector3(-0.6, 1.2, 54.0), 42.0)
	_shot(15.0, Vector3(-1.5, 2.6, 58.0), Vector3(0.0, 1.0, 48.0), 50.0)
	_shot(19.0, Vector3(0.0, 2.2, 50.0),  Vector3(0.0, 1.3, 40.0), 52.0)
	_shot(24.0, Vector3(2.2, 1.9, 40.0),  Vector3(0.0, 1.4, 30.0), 54.0)
	_shot(30.0, Vector3(-2.0, 3.2, 28.0), Vector3(0.0, 1.4, 16.0), 56.0)
	_shot(34.0, Vector3(0.0, 3.6, 20.0),  Vector3(0.0, 1.6, 6.0), 58.0)

	_cue(0.2, func():
		hud.set_fade(0.0, 0.35)
		hud.show_subtitle("à®Žà®©à¯ à®µà¯€à®Ÿà¯ à®…à®´à®¿à®¨à¯à®¤à®¤à¯... à®•à¯à®®à®°à®¿à®•à¯à®•à®£à¯à®Ÿà®®à¯ à®Žà®°à®¿à®•à®¿à®±à®¤à¯.", "à®¤à®®à®¿à®´à®©à¯ / TAMILAN", 4.6)
		play_voice("home_destroyed", 1.0)
	)
	_cue(4.8, func():
		if hero != null and is_instance_valid(hero):
			hero.set_cutscene("kneel")
		hud.show_subtitle("...burned by kings from the north. My family, my people, my home â€” taken.", "TAMILAN", 4.8)
	)
	_cue(9.0, func():
		hud.show_subtitle("The earth remembers their names. So do I.", "TAMILAN", 3.4)
	)
	_cue(12.5, func():
		if hero != null and is_instance_valid(hero):
			hero.set_cutscene("look_sky")
		play_sfx("roar", -10.0)
		play_voice("go_north", 1.0)
		hud.show_subtitle("à®¨à®¾à®©à¯ à®µà®Ÿà®•à¯à®•à¯ à®¨à¯‹à®•à¯à®•à®¿ à®¨à®Ÿà®ªà¯à®ªà¯‡à®©à¯. à®¯à®¾à®¯à®¿à®²à¯ˆ à®…à®´à®¿à®ªà¯à®ªà¯‡à®©à¯.", "à®¤à®®à®¿à®´à®©à¯ / TAMILAN", 4.6)
	)
	_cue(16.5, func():
		if hero != null and is_instance_valid(hero):
			hero.set_cutscene("walk_north")
		hud.show_subtitle("à®’à®µà¯à®µà¯Šà®°à¯ à®…à®Ÿà®¿à®¯à¯à®®à¯ à®•à¯à®®à®°à®¿à®•à¯à®•à®£à¯à®Ÿà®¤à¯à®¤à®¿à®©à¯ à®•à¯‹à®ªà®®à¯ à®šà¯à®®à®•à¯à®•à¯à®®à¯.", "à®¤à®®à®¿à®´à®©à¯ / TAMILAN", 3.8)
	)
	_cue(20.5, func():
		hud.show_title_card(1, 4.8)
	)
	_cue(25.0, func():
		hud.show_hint("Travel north. Avenge the south.", 3.0)
	)
	_cue(31.5, func():
		hud.set_fade(1.0, 0.7)
	)
	cut_dur = 33.5


func _finish_intro() -> void:
	# start chapter 1 proper at the beginning (Kumarikandam), player in control
	stat_kills = 0
	stat_deaths = 0
	stat_finishers = 0
	stat_time = 0.0
	start_chapter(1, 0, false, true)
	# place hero a bit north after intro walk feeling, still in Kumarikandam start area
	if hero != null and is_instance_valid(hero):
		hero.place(Vector3(0.0, 0.0, DATA.START_Z - 2.0), 0.0)
	hud.show_subtitle("The road north begins here.", "NARRATOR", 3.2)
	hud.show_hint("Follow the ash road north.", 3.5)

# ============================================================ power / boss / ending cutscenes

func _start_power_cutscene(el: String) -> void:
	if state != State.PLAY or power_unlocked:
		return
	state = State.CUTSCENE
	_set_mouse_captured(false)
	if hero != null and is_instance_valid(hero):
		hero.control_enabled = false
		hero.cancel_for_cutscene()
		hero.velocity = Vector3.ZERO
		var p := Vector3(0.0, 0.0, DATA.UNLOCK_Z - 1.5)
		hero.place(p, 0.0)
		hero.set_cutscene("kneel", el)
	_set_music_level(-18.0)
	play_sfx("unlock", -4.0)
	_start_cut("power_" + el, true, Callable(self, "_finish_power_cutscene").bind(el))

	var hp: Vector3 = hero.global_position if hero != null else Vector3(0, 0, DATA.UNLOCK_Z - 1.5)
	var look := hp + Vector3(0, 1.2, 0)
	_shot(0.0, hp + Vector3(2.8, 1.6, 3.4), look, 48.0)
	_shot(2.5, hp + Vector3(-2.4, 2.2, 2.8), look + Vector3(0, 0.4, 0), 44.0)
	_shot(4.5, hp + Vector3(0.2, 1.4, 4.2), look + Vector3(0, 0.2, 0), 46.0)
	_shot(6.8, hp + Vector3(1.8, 2.0, 3.2), look, 50.0)

	_cue(0.1, func():
		hud.show_subtitle("The shrine answers your blood.", "NARRATOR", 2.8)
	)
	_cue(1.2, func():
		if hero != null and is_instance_valid(hero):
			hero.set_cutscene("power", el)
			play_sfx("power_unlock", -2.0)
		play_voice("power_awakens", 1.0)
		var col: Color = DATA.ELEMENTS[el]["color"]
		FX.pillar(fx_root, hp + Vector3(0, 0.05, 0), col, 1.6, 8.0, 1.4, 0.0, 0.9)
		FX.ring(fx_root, hp + Vector3(0, 0.08, 0), col, 0.4, 6.0, 0.8, 1.8, 0.2)
		FX.burst(fx_root, hp + Vector3(0, 1.0, 0), col, {"amount": 50, "speed_min": 1.5, "speed_max": 6.0, "scale_min": 0.06, "scale_max": 0.18, "lifetime": 1.2})
		add_shake(0.25)
	)
	_cue(2.6, func():
		if hero != null and is_instance_valid(hero):
			hero.set_cutscene("roar", el)
		var line: Array = POWER_LINES[el]
		hud.show_banner(String(line[0]), String(line[1]), 3.4, DATA.ELEMENTS[el]["color"])
		hud.show_power_card(el, 5.8)
	)
	_cue(4.8, func():
		if hero != null and is_instance_valid(hero):
			hero.unlock_element(el)
			hero.set_cutscene("look_sky", el)
		play_sfx("element_switch", -4.0)
	)
	_cue(6.5, func():
		hud.set_fade(0.0, 0.8)
	)
	cut_dur = 7.2


func _finish_power_cutscene(el: String = "") -> void:
	if el == "":
		el = _element_of(chapter)
	power_unlocked = true
	_set_checkpoint(2, 10.0)
	if hero != null and is_instance_valid(hero):
		if not hero.unlocked.has(el):
			hero.unlock_element(el)
		hero.control_enabled = true
		hero.cancel_for_cutscene()
	state = State.PLAY
	hud.show_gameplay = true
	hud.cutscene_mode = false
	hud.cutscene_skip_hint = false
	hud.set_letterbox(0.0)
	_set_mouse_captured(true)
	_set_music_level(-11.0)
	hud.show_hint("Cast %s with [Q]. Break the seal and continue north." % _el_name(el), 3.8)
	_refresh_objective()
	_update_tutorial()


func _start_boss_intro_cutscene() -> void:
	if state != State.PLAY and state != State.CUTSCENE:
		return
	state = State.CUTSCENE
	_set_mouse_captured(false)
	if hero != null and is_instance_valid(hero):
		hero.control_enabled = false
		hero.cancel_for_cutscene()
		hero.place(Vector3(0.0, 0.0, -34.5), 0.0)
		hero.set_cutscene("walk_to", "")
		cutscene_walk_target = Vector3(0.0, 0.0, -38.5)
	if yail == null or not is_instance_valid(yail):
		_spawn_yail()
	if yail != null and is_instance_valid(yail):
		yail.position = DATA.BOSS_SPAWN
		yail.wake_up()
	_start_cut("boss_intro", true, Callable(self, "_finish_boss_intro"))
	_play_music("boss", -8.0)

	var yp: Vector3 = DATA.BOSS_SPAWN
	_shot(0.0, Vector3(0.0, 4.5, -24.0), Vector3(0.0, 2.5, -42.0), 55.0)
	_shot(2.5, Vector3(-5.0, 3.0, -40.0), Vector3(0.0, 4.2, -55.0), 48.0)
	_shot(5.0, Vector3(4.0, 2.2, -46.0), Vector3(0.0, 4.0, -55.0), 42.0)
	_shot(7.0, Vector3(0.0, 2.4, -34.0), Vector3(0.0, 3.4, -52.0), 50.0)
	_shot(9.0, Vector3(-2.5, 1.8, -36.0), Vector3(0.0, 2.2, -48.0), 52.0)

	_cue(0.2, func():
		hud.show_subtitle("The citadel of Himavat. The air itself freezes with his sorcery.", "NARRATOR", 3.4)
	)
	_cue(2.2, func():
		if yail != null and is_instance_valid(yail):
			yail.wake_up()
		play_sfx("boss_roar", -2.0)
		add_shake(0.4)
	)
	_cue(3.2, func():
		hud.show_subtitle("Tamilan... child of ash. You climbed far to die.", "YAIL", 3.2)
	)
	_cue(6.2, func():
		if hero != null and is_instance_valid(hero):
			hero.set_cutscene("roar")
		hud.show_subtitle("I climbed far to end you.", "TAMILAN", 2.4)
		play_sfx("roar", -6.0)
	)
	_cue(8.2, func():
		hud.show_banner("YAIL", "The Yali Guardian", 2.4, Color(0.85, 0.68, 1.0))
	)
	cut_dur = 9.5


func _finish_boss_intro() -> void:
	boss_fight = true
	boss_triggered = true
	state = State.PLAY
	if hero != null and is_instance_valid(hero):
		hero.control_enabled = true
		hero.cancel_for_cutscene()
		hero.place(Vector3(0.0, 0.0, -34.5), 0.0)
	if yail == null or not is_instance_valid(yail):
		_spawn_yail()
	if yail != null and is_instance_valid(yail):
		if yail.state == "dormant" or yail.state == "ready" or yail.state == "awaken":
			yail.begin_fight()
		elif not yail.active:
			yail.begin_fight()
	hud.show_gameplay = true
	hud.cutscene_mode = false
	hud.cutscene_skip_hint = false
	hud.set_letterbox(0.0)
	hud.show_boss("YAIL â€” THE YALI GUARDIAN", yail.hp if yail != null else 1320.0, yail.max_hp if yail != null else 1320.0, yail.phase if yail != null else 1)
	_set_mouse_captured(true)
	_play_music("boss", -7.0)
	hud.show_hint("Defeat Yail. Use every element.", 3.2)


func _start_ending_cutscene() -> void:
	if state == State.VICTORY:
		return
	state = State.CUTSCENE
	_set_mouse_captured(false)
	hud.hide_boss()
	hud.set_menu("none")
	if hero != null and is_instance_valid(hero):
		hero.control_enabled = false
		hero.cancel_for_cutscene()
		hero.place(Vector3(0.0, 0.0, -44.0), PI)
		hero.set_cutscene("look_sky")
	_start_cut("ending", true, Callable(self, "_finish_ending"))
	_play_music("victory", -9.0)

	var hp: Vector3 = hero.global_position if hero != null else Vector3(0, 0, -44.0)
	_shot(0.0, hp + Vector3(-4.0, 2.2, 5.5), hp + Vector3(0, 1.5, 0), 50.0)
	_shot(3.5, hp + Vector3(3.5, 1.7, 3.0), hp + Vector3(0, 1.3, 0), 46.0)
	_shot(7.0, hp + Vector3(0.0, 5.0, 10.0), hp + Vector3(0, 1.5, -8.0), 54.0)
	_shot(11.0, hp + Vector3(-2.0, 2.0, 4.0), hp + Vector3(0, 1.4, 0), 45.0)
	_shot(15.0, hp + Vector3(0.0, 8.0, 16.0), hp + Vector3(0, 1.5, -10.0), 58.0)

	_cue(0.2, func():
		hud.show_subtitle("à®¯à®¾à®³à®¿ à®¯à®¾à®¯à¯ à®¤à¯‹à®±à¯à®•à®Ÿà®¿à®•à¯à®•à®ªà¯à®ªà®Ÿà¯à®Ÿà®¤à¯... à®†à®©à®¾à®²à¯ à®•à¯Šà®²à¯à®²à®ªà¯à®ªà®Ÿà®µà®¿à®²à¯à®²à¯ˆ.", "à®•à®¤à¯ˆà®šà¯Šà®²à¯à®²à®¿ / NARRATOR", 3.8)
	)
	_cue(3.8, func():
		if hero != null and is_instance_valid(hero):
			hero.set_cutscene("bow")
		hud.show_subtitle("à®¯à®¾à®¯à¯, à®‰à®©à¯ à®šà®•à¯à®¤à®¿à®¯à¯ˆ à®¨à®¾à®©à¯ à®®à®¤à®¿à®•à¯à®•à®¿à®±à¯‡à®©à¯. à®µà¯‡à®²à¯ à®Žà®©à®•à¯à®•à¯ à®…à®°à¯à®³à¯.", "à®¤à®®à®¿à®´à®©à¯ / TAMILAN", 3.6)
	)
	_cue(7.5, func():
		if hero != null and is_instance_valid(hero):
			hero.set_cutscene("roar")
			if hero.has_method("unlock_weapon"):
				hero.unlock_weapon("vel")
		play_voice("power_awakens", 2.0)
		hud.show_banner("NEW WEAPON: VEL", "Yail grants the sacred spear", 3.0, Color(1.0,0.85,0.35))
		hud.show_subtitle("à®ªà¯à®©à®¿à®¤ à®µà¯‡à®²à¯ à®ªà¯†à®±à®ªà¯à®ªà®Ÿà¯à®Ÿà®¤à¯! (The sacred Vel is bestowed!)", "à®¤à®®à®¿à®´à®©à¯ / TAMILAN", 3.4)
	)
	_cue(11.5, func():
		hud.show_subtitle("à®¤à¯‹à®²à¯à®µà®¿à®¯à¯à®±à¯à®± à®¯à®¾à®¯à¯ à®µà¯‡à®²à¯ à®…à®³à®¿à®¤à¯à®¤à®¾à®©à¯. à®¤à®®à®¿à®´à®©à®¿à®©à¯ à®Žà®´à¯à®šà¯à®šà®¿ à®¤à¯Šà®Ÿà®°à¯à®•à®¿à®±à®¤à¯.", "à®•à®¤à¯ˆà®šà¯Šà®²à¯à®²à®¿ / NARRATOR", 4.5)
	)
	_cue(14.5, func():
		hud.set_fade(1.0, 0.35)
	)
	cut_dur = 16.5


func _finish_ending() -> void:
	highest_unlocked = maxi(highest_unlocked, 4)
	_save_progress()
	_show_victory()



func _update_level() -> void:
	# 1-10 easy, 11-30 medium, 31 final Yail
	var base := 1
	match self.chapter:
		1: base = 1
		2: base = 8
		3: base = 16
		4: base = 25
		_: base = 1
	var step := 0
	if self.encounter_started:
		step = 1
	if self.encounter_cleared:
		step = 2
	if self.barrier_broken:
		step = 3
	self.level_current = clampi(base + step * 2, 1, 31)
	if self.chapter == 4 and self.boss_triggered:
		self.level_current = 31
	if self.chapter == 4 and self.boss_defeated:
		self.level_current = 31

func get_level_label() -> String:
	if level_current >= 31:
		return "LEVEL 31 / 31  FINAL"
	if level_current <= 10:
		return "LEVEL %d / 31  EASY" % level_current
	return "LEVEL %d / 31  MEDIUM" % level_current




