class_name LevelEntry
extends Resource

@export var id: String
@export var order: int
@export var display_name: String
@export var scene_path: String = ""
@export var scene: PackedScene
@export var level_data: LevelData
@export var scoring_profile: ScoringProfile
@export var scoring_modifier: ScoringModifier
@export var coming_soon: bool = false
@export var unlocked_by_default: bool = false
@export var unlock_requires: String = ""
@export var estimated_minutes: Vector2 = Vector2(2.0, 3.5)
