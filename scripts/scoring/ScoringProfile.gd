class_name ScoringProfile
extends Resource

# Calibrated base scoring & timing profile for LITTLE RUMOUR.

@export var direct_drop_pts: int = 50
@export var perfect_drop_bonus_pts: int = 50
@export var swoop_whisper_pts: int = 25
@export var rumor_hop_pts: int = 130
@export var set_piece_pts: int = 500
@export var environmental_gag_pts: int = 75
@export var finale_pts: int = 500

@export var par_time_sec: float = 150.0
@export var time_bonus_per_sec: int = 5
@export var crown_thresholds: PackedInt32Array = PackedInt32Array([1500, 2500, 4000])

@export var perfect_window_sec: float = 0.20
@export var good_window_sec: float = 0.40
