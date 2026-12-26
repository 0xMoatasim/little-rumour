class_name GameSettings
extends Node

const LAYER_WORLD: int = 1
const LAYER_CAMERA_BLOCKING: int = 2
const LAYER_PLAYER: int = 4
const LAYER_NPC_OBSTACLES: int = 64
const REQUIRED_ACTIONS: PackedStringArray = [
	"move_forward",
	"move_back",
	"move_left",
	"move_right",
	"fly_ascend",
	"dive_boost",
	"hover_brake",
	"action_drop",
	"swoop_whisper",
	"taunt_chirp",
	"mute_music",
	"ui_pause",
	"ui_skip_intro",
	"toggle_guide",
	"toggle_points",
	"cursor_peek",
	"toggle_fullscreen",
]


func _ready() -> void:
	for action_name: String in REQUIRED_ACTIONS:
		assert(InputMap.has_action(action_name), "Missing InputMap action: " + action_name)
