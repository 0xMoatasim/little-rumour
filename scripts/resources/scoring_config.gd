class_name ScoringConfig
extends Resource

# Tunable single source of truth for all points, chains, panic %, stars, and pigeon titles.

@export_group("Action Points")
@export var direct_drop_pts: int = 100
@export var perfect_drop_bonus_pts: int = 150
@export var confirmed_huddle_base_pts: int = 60
@export var swoop_whisper_pts: int = 80
@export var flyer_reader_pts: int = 120
@export var newsstand_setpiece_pts: int = 200
@export var clock_bell_pts: int = 300
@export var officer_hijack_pts: int = 350
@export var officer_cone_hit_pts: int = 75
@export var officer_escape_pts: int = 150
@export var tourist_viral_pts: int = 180
@export var wedding_photobomb_pts: int = 200
@export var mayor_exposed_pts: int = 500
@export var car_bonk_pts: int = 600
@export var shush_panic_penalty: int = 2

@export_group("Chains & Panic Formula")
@export var chain_window_sec: float = 5.5
@export var panic_citizen_weight: float = 70.0
@export var panic_setpiece_weight: float = 6.0
@export var panic_mayor_bonus: float = 12.0

@export_group("Crown Star Thresholds")
@export var star2_score_req: int = 2500
@export var star2_setpieces_req: int = 2
@export var star3_score_req: int = 4500
@export var star3_setpieces_req: int = 2
@export var star3_fast_time_sec: float = 210.0
