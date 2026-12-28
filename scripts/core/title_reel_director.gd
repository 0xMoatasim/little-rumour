class_name TitleReelDirector
extends Node

# Deterministic 6-skit x 10.0s Mischief Reel state machine for TitleStage.tscn.
# Pure _process(delta) timer + killable Tweens only (zero async await coroutines).

signal skit_changed(skit_idx: int, skit_data: Dictionary, instant: bool)
signal skit_progress(skit_idx: int, elapsed: float, duration: float)

const SKIT_INTERVAL: float = 10.0
const SKIT_COUNT: int = 6

const SKITS: Array[Dictionary] = [
	{
		"id": "morning_scoop",
		"title": "The Morning Scoop",
		"tagline": "A quiet town, until you showed up.",
		"mood": "Golden Morning",
		"quadrant": 0,
		"planet_yaw_deg": -12.0,
		"wardrobe": {"head": "press_fedora", "eyes": "", "neck": "default"},
		"sky_zenith": "#205694",
		"sky_mid": "#4E9AE0",
		"sky_horizon": "#FFD699",
		"sky_lower": "#3378BA",
		"sun_energy": 0.84,
		"sun_color": "#FFEAC4",
		"fill_energy": 0.38,
		"rim_energy": 3.2,
		"night_alpha": 0.0,
		"cam_roll_deg": 0.0,
		"cam_zoom": 0.0,
	},
	{
		"id": "no_flight_plan",
		"title": "No Flight Plan",
		"tagline": "No flight plan. Full confidence.",
		"mood": "Crisp Blue Sky",
		"quadrant": 1,
		"planet_yaw_deg": -102.0,
		"wardrobe": {"head": "aviator_goggles", "eyes": "", "neck": "default"},
		"sky_zenith": "#194B8C",
		"sky_mid": "#3888D6",
		"sky_horizon": "#EBF5FF",
		"sky_lower": "#2B70B8",
		"sun_energy": 0.85,
		"sun_color": "#FFF7E6",
		"fill_energy": 0.40,
		"rim_energy": 2.8,
		"night_alpha": 0.0,
		"cam_roll_deg": 0.0,
		"cam_zoom": 0.08,
	},
	{
		"id": "cheese_incident",
		"title": "The Cheese Incident",
		"tagline": "The Yeti has an alibi.",
		"mood": "Alpenglow Sunset",
		"quadrant": 2,
		"planet_yaw_deg": -192.0,
		"wardrobe": {"head": "alpine_beanie", "eyes": "", "neck": "default"},
		"sky_zenith": "#38326E",
		"sky_mid": "#B86082",
		"sky_horizon": "#FFAE73",
		"sky_lower": "#4C437A",
		"sun_energy": 0.82,
		"sun_color": "#FFBA8C",
		"fill_energy": 0.36,
		"rim_energy": 3.8,
		"night_alpha": 0.16,
		"cam_roll_deg": 0.0,
		"cam_zoom": 0.0,
	},
	{
		"id": "shiny_object",
		"title": "Shiny Object",
		"tagline": "Shiny pearl. Suspicious bird.",
		"mood": "Moonlit Twilight",
		"quadrant": 3,
		"planet_yaw_deg": -282.0,
		"wardrobe": {"head": "pearl_tiara", "eyes": "", "neck": "default"},
		"sky_zenith": "#142347",
		"sky_mid": "#294A78",
		"sky_horizon": "#C97A63",
		"sky_lower": "#1C365C",
		"sun_energy": 0.64,
		"sun_color": "#C2DCFF",
		"fill_energy": 0.40,
		"rim_energy": 3.6,
		"night_alpha": 1.0,
		"cam_roll_deg": 0.0,
		"cam_zoom": 0.12,
	},
	{
		"id": "front_page_menace",
		"title": "Front-Page Menace",
		"tagline": "Wanted for mild inconvenience.",
		"mood": "Dramatic Amber Dusk",
		"quadrant": 0,
		"planet_yaw_deg": -20.0,
		"wardrobe": {"head": "", "eyes": "spy_shades", "neck": "default"},
		"sky_zenith": "#1E2E52",
		"sky_mid": "#9E5E4E",
		"sky_horizon": "#FFAD52",
		"sky_lower": "#2B3A63",
		"sun_energy": 0.84,
		"sun_color": "#FFBD75",
		"fill_energy": 0.34,
		"rim_energy": 4.2,
		"night_alpha": 0.32,
		"cam_roll_deg": 5.0,
		"cam_zoom": 0.95,
	},
	{
		"id": "courier_parade",
		"title": "The Courier Parade",
		"tagline": "One pigeon. Zero manners.",
		"mood": "Starlight Evening",
		"quadrant": 1,
		"planet_yaw_deg": -110.0,
		"wardrobe": {"head": "", "eyes": "", "neck": "default"},
		"sky_zenith": "#14264A",
		"sky_mid": "#2B538C",
		"sky_horizon": "#E5AE96",
		"sky_lower": "#1A335C",
		"sun_energy": 0.72,
		"sun_color": "#DCE8FF",
		"fill_energy": 0.38,
		"rim_energy": 3.8,
		"night_alpha": 0.90,
		"cam_roll_deg": 0.0,
		"cam_zoom": 0.0,
	},
]

var _current_idx: int = 0
var _elapsed: float = 0.0
var _paused: bool = false


func _ready() -> void:
	skit_changed.emit(_current_idx, get_current_skit(), true)
	skit_progress.emit(_current_idx, _elapsed, SKIT_INTERVAL)


func _process(delta: float) -> void:
	if _paused:
		return
	advance_time(minf(delta, 0.05))


func advance_time(dt: float) -> void:
	if dt <= 0.0:
		return
	_elapsed += dt
	while _elapsed >= SKIT_INTERVAL:
		_elapsed -= SKIT_INTERVAL
		_current_idx = (_current_idx + 1) % SKIT_COUNT
		skit_changed.emit(_current_idx, get_current_skit(), false)
	skit_progress.emit(_current_idx, _elapsed, SKIT_INTERVAL)


func jump_to_skit(idx: int, instant: bool = false) -> void:
	var target: int = posmod(idx, SKIT_COUNT)
	_current_idx = target
	_elapsed = 0.0
	skit_changed.emit(_current_idx, get_current_skit(), instant)
	skit_progress.emit(_current_idx, _elapsed, SKIT_INTERVAL)


func set_reel_paused(p: bool) -> void:
	_paused = p


func get_skit_interval() -> float:
	return SKIT_INTERVAL


func get_skit_count() -> int:
	return SKIT_COUNT


func get_skits() -> Array[Dictionary]:
	return SKITS.duplicate()


func get_current_skit_index() -> int:
	return _current_idx


func get_current_skit() -> Dictionary:
	return (SKITS[_current_idx] as Dictionary).duplicate()


func get_skit_elapsed() -> float:
	return _elapsed


func cleanup() -> void:
	_paused = true


func _exit_tree() -> void:
	cleanup()
