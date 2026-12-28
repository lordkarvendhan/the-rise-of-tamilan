extends RefCounted
## Shared layout, element and visual-theme data for the northward journey.

# --- layout (game.gd, heroes and enemies all reference these) ---
const START_Z := 58.0
const BACK_Z := 63.0
const ENCOUNTER_TRIGGER_Z := 40.0
const ENCOUNTER_Z_MIN := 22.5
const ENCOUNTER_Z_MAX := 45.5
const UNLOCK_Z := 9.0
const BARRIER_Z := -20.0
const EXIT_Z := -55.0
const FRONT_Z := -60.5
const BOSS_TRIGGER_Z := -29.0
const BOSS_ARENA_Z_MIN := -64.0
const BOSS_ARENA_Z_MAX := -25.0
const BOSS_ARENA_HALF_W := 16.5
const BOSS_CENTER := Vector3(0.0, 0.0, -44.0)
const BOSS_SPAWN := Vector3(0.0, 0.0, -55.0)
const BOSS_EXIT_Z := -66.0
const WALK_HALF_W := 8.4

const ELEMENT_ORDER := ["earth", "air", "fire", "water"]

const ELEMENTS := {
	"earth": {
		"key": "1", "name": "PRITHVI", "title": "Earthshaker", "tamil": "பிருத்வி",
		"color": Color(0.93, 0.66, 0.28), "color2": Color(0.55, 0.32, 0.14),
		"desc": "Shatter the ground in a wide ring. Breaks stone seals and staggers foes.",
		"lore": "The stone remembers.\nIt answers the blood of Kumarikandam.",
		"verb": "The earth remembers your name."
	},
	"air": {
		"key": "2", "name": "VAYU", "title": "Tempest", "tamil": "வாயு",
		"color": Color(0.56, 0.9, 1.0), "color2": Color(0.3, 0.55, 0.75),
		"desc": "A howling shockwave that scatters enemies and dispels dark sorcery.",
		"lore": "The wind carries every prayer.\nIt scatters the sorcery of Yail.",
		"verb": "The wind carries your fury north."
	},
	"fire": {
		"key": "3", "name": "AGNI", "title": "Inferno", "tamil": "அக்னி",
		"color": Color(1.0, 0.42, 0.16), "color2": Color(0.75, 0.16, 0.05),
		"desc": "Erupt in cleansing flame. Burns everything caught in the blaze.",
		"lore": "The fire of your home still burns.\nLet it feast on the Supreme Sorcerer.",
		"verb": "The fire of Kumarikandam still burns."
	},
	"water": {
		"key": "4", "name": "VARUNA", "title": "Tidal Judgment", "tamil": "வருண",
		"color": Color(0.36, 0.78, 1.0), "color2": Color(0.15, 0.4, 0.7),
		"desc": "A freezing tide that shatters foes and mends your wounds.",
		"lore": "The tide gives and the tide takes.\nIt freezes his brood and mends your wounds.",
		"verb": "Even the frozen north bows to the tide."
	}
}

const ELEMENT_COLORS := {
	"earth": Color(0.93, 0.66, 0.28),
	"air": Color(0.56, 0.9, 1.0),
	"fire": Color(1.0, 0.42, 0.16),
	"water": Color(0.36, 0.78, 1.0)
}

const HERO_NAME := "TAMILAN"
const HERO_NAME_TA := "தமிழன்"

const CHAPTERS := [
	{
		"id": 1, "roman": "I", "name": "KUMARIKANDAM", "tamil": "குமரிக்கண்டம்",
		"subtitle": "Ashes of the South", "element": "earth",
		"epigraph": "Where the sea remembers what the north burned.",
		"start_objective": "Follow the ash road north",
		"music": "kumarikandam"
	},
	{
		"id": 2, "roman": "II", "name": "VINDHYA HEIGHTS", "tamil": "விந்திய மேடு",
		"subtitle": "The Whispering Pass", "element": "air",
		"epigraph": "The wind carries every prayer — and every curse.",
		"start_objective": "Cross the whispering pass",
		"music": "vindhya"
	},
	{
		"id": 3, "roman": "III", "name": "AGNI GORGE", "tamil": "அக்னி பள்ளத்தாக்கு",
		"subtitle": "The Burning Pass", "element": "fire",
		"epigraph": "Only what is forged in fire can climb higher.",
		"start_objective": "Walk through the burning gorge",
		"music": "agni"
	},
	{
		"id": 4, "roman": "IV", "name": "HIMAVAT", "tamil": "இமவான் கோட்டை",
		"subtitle": "Yail's Citadel", "element": "water",
		"epigraph": "At the roof of the world waits the Supreme Sorcerer.",
		"start_objective": "Ascend to the frozen citadel",
		"music": "himavat"
	}
]

const THEMES := {
	1: {
		"sky_top": Color(0.11, 0.15, 0.34), "sky_horizon": Color(1.0, 0.49, 0.26),
		"ground_horizon": Color(0.95, 0.5, 0.3), "ground_bottom": Color(0.10, 0.07, 0.11),
		"sky_energy": 1.05,
		"sun_color": Color(1.0, 0.64, 0.38), "sun_energy": 2.35, "sun_rot": Vector3(-12.0, -128.0, 0.0),
		"ambient": Color(0.62, 0.44, 0.52), "ambient_energy": 0.56, "exposure": 1.02,
		"fog_color": Color(0.86, 0.47, 0.36), "fog_density": 0.0042, "fog_sky_affect": 0.28,
		"vol_fog": true, "vol_density": 0.011, "vol_albedo": Color(1.0, 0.72, 0.55), "vol_emission": Color(0.10, 0.04, 0.022),
		"glow": 0.95, "sat": 1.06, "contrast": 1.05,
		"g_a": Color(0.30, 0.23, 0.18), "g_b": Color(0.51, 0.38, 0.27), "g_c": Color(0.20, 0.16, 0.13),
		"g_path": Color(0.58, 0.46, 0.33), "g_snow": Color(0.85, 0.9, 1.0), "snow": 0.0, "crack_glow": 0.0,
		"crack_color": Color(1.0, 0.35, 0.05), "g_rough": 0.9, "g_spec": 0.22, "path_width": 4.8, "path_sway": 1.5,
		"rock_a": Color(0.25, 0.21, 0.24), "rock_b": Color(0.40, 0.31, 0.30), "rock_c": Color(0.58, 0.44, 0.38),
		"peak_a": Color(0.20, 0.16, 0.25), "peak_b": Color(0.38, 0.30, 0.36), "peak_c": Color(0.80, 0.80, 0.9),
		"snow_line": 0.60, "peak_snow": 0.48
	},
	2: {
		"sky_top": Color(0.10, 0.28, 0.52), "sky_horizon": Color(0.92, 0.82, 0.66),
		"ground_horizon": Color(0.80, 0.78, 0.68), "ground_bottom": Color(0.08, 0.13, 0.16),
		"sky_energy": 1.08,
		"sun_color": Color(1.0, 0.86, 0.68), "sun_energy": 2.05, "sun_rot": Vector3(-30.0, 52.0, 0.0),
		"ambient": Color(0.50, 0.62, 0.72), "ambient_energy": 0.62, "exposure": 1.0,
		"fog_color": Color(0.62, 0.76, 0.86), "fog_density": 0.0052, "fog_sky_affect": 0.36,
		"vol_fog": true, "vol_density": 0.016, "vol_albedo": Color(0.78, 0.88, 1.0), "vol_emission": Color(0.05, 0.075, 0.1),
		"glow": 0.85, "sat": 1.05, "contrast": 1.04,
		"g_a": Color(0.17, 0.25, 0.19), "g_b": Color(0.32, 0.38, 0.27), "g_c": Color(0.27, 0.27, 0.25),
		"g_path": Color(0.46, 0.41, 0.33), "g_snow": Color(0.85, 0.9, 0.95), "snow": 0.04, "crack_glow": 0.0,
		"crack_color": Color(0.6, 0.8, 1.0), "g_rough": 0.92, "g_spec": 0.2, "path_width": 4.5, "path_sway": 1.6,
		"rock_a": Color(0.18, 0.23, 0.24), "rock_b": Color(0.32, 0.36, 0.35), "rock_c": Color(0.42, 0.46, 0.42),
		"peak_a": Color(0.18, 0.25, 0.30), "peak_b": Color(0.34, 0.42, 0.46), "peak_c": Color(0.86, 0.9, 0.95),
		"snow_line": 0.56, "peak_snow": 0.55
	},
	3: {
		"sky_top": Color(0.07, 0.025, 0.035), "sky_horizon": Color(0.86, 0.24, 0.07),
		"ground_horizon": Color(0.66, 0.18, 0.05), "ground_bottom": Color(0.05, 0.025, 0.025),
		"sky_energy": 1.0,
		"sun_color": Color(1.0, 0.40, 0.20), "sun_energy": 1.8, "sun_rot": Vector3(-22.0, -146.0, 0.0),
		"ambient": Color(0.55, 0.26, 0.21), "ambient_energy": 0.55, "exposure": 1.04,
		"fog_color": Color(0.42, 0.17, 0.12), "fog_density": 0.0075, "fog_sky_affect": 0.3,
		"vol_fog": true, "vol_density": 0.022, "vol_albedo": Color(1.0, 0.5, 0.32), "vol_emission": Color(0.22, 0.045, 0.012),
		"glow": 1.18, "sat": 1.1, "contrast": 1.07,
		"g_a": Color(0.075, 0.065, 0.07), "g_b": Color(0.16, 0.13, 0.12), "g_c": Color(0.23, 0.10, 0.07),
		"g_path": Color(0.23, 0.20, 0.19), "g_snow": Color(0.9, 0.8, 0.75), "snow": 0.0, "crack_glow": 2.8,
		"crack_color": Color(1.0, 0.27, 0.045), "g_rough": 0.86, "g_spec": 0.28, "path_width": 4.4, "path_sway": 1.5,
		"rock_a": Color(0.07, 0.065, 0.075), "rock_b": Color(0.16, 0.14, 0.15), "rock_c": Color(0.27, 0.18, 0.16),
		"peak_a": Color(0.07, 0.055, 0.065), "peak_b": Color(0.19, 0.11, 0.10), "peak_c": Color(0.55, 0.2, 0.12),
		"snow_line": 1.4, "peak_snow": 0.0
	},
	4: {
		"sky_top": Color(0.018, 0.028, 0.10), "sky_horizon": Color(0.27, 0.22, 0.46),
		"ground_horizon": Color(0.22, 0.21, 0.40), "ground_bottom": Color(0.025, 0.035, 0.08),
		"sky_energy": 1.12,
		"sun_color": Color(0.66, 0.78, 1.0), "sun_energy": 1.65, "sun_rot": Vector3(-36.0, 38.0, 0.0),
		"ambient": Color(0.36, 0.44, 0.70), "ambient_energy": 0.58, "exposure": 1.08,
		"fog_color": Color(0.22, 0.27, 0.50), "fog_density": 0.0058, "fog_sky_affect": 0.32,
		"vol_fog": true, "vol_density": 0.018, "vol_albedo": Color(0.55, 0.66, 1.0), "vol_emission": Color(0.025, 0.04, 0.1),
		"glow": 1.08, "sat": 1.08, "contrast": 1.06,
		"g_a": Color(0.68, 0.76, 0.9), "g_b": Color(0.86, 0.9, 0.98), "g_c": Color(0.22, 0.27, 0.40),
		"g_path": Color(0.62, 0.72, 0.86), "g_snow": Color(0.9, 0.94, 1.0), "snow": 0.86, "crack_glow": 0.0,
		"crack_color": Color(0.5, 0.7, 1.0), "g_rough": 0.76, "g_spec": 0.4, "path_width": 4.5, "path_sway": 1.5,
		"rock_a": Color(0.12, 0.15, 0.24), "rock_b": Color(0.25, 0.31, 0.44), "rock_c": Color(0.68, 0.76, 0.9),
		"peak_a": Color(0.09, 0.11, 0.2), "peak_b": Color(0.24, 0.30, 0.46), "peak_c": Color(0.86, 0.92, 1.0),
		"snow_line": 0.36, "peak_snow": 0.72
	}
}

static func chapter_info(id: int) -> Dictionary:
	for c in CHAPTERS:
		if int(c["id"]) == id:
			return c
	return CHAPTERS[0]

static func chapter_for_element(element: String) -> int:
	for c in CHAPTERS:
		if c["element"] == element:
			return int(c["id"])
	return 1
