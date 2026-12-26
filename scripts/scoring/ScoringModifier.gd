class_name ScoringModifier
extends Resource

# Per-level modifier overriding multiplier, par time, windows, thresholds, and hints without code changes.

@export var score_multiplier: float = 1.0
@export var par_time_override: float = -1.0
@export var perfect_window_override: float = -1.0
@export var good_window_override: float = -1.0
@export var crown_thresholds_override: PackedInt32Array = PackedInt32Array()
@export var hint: String = ""
