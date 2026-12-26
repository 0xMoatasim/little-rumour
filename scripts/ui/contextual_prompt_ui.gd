class_name ContextualPromptUI
extends CanvasLayer

@onready var _prompt_panel: PanelContainer = $PromptPill
@onready var _key_label: Label = $PromptPill/HBox/KeyBadge/KeyLabel
@onready var _verb_label: Label = $PromptPill/HBox/VerbLabel
@onready var _edge_pip: Control = $EdgeTargetPip
@onready var _edge_arrow: Polygon2D = $EdgeTargetPip/Arrow

# MasteryTracker permanently hides each prompt once the player executes that verb
var mastery: Dictionary = {
	"fly": false,
	"hover": false,
	"drop": false,
	"tease": false,
}

var _pigeon: PlayerPigeon = null
var _camera: Camera3D = null
var _active_prompt_id: String = ""
var _edge_target_pos: Vector3 = Vector3.ZERO
var _edge_target_enabled: bool = false
var _prompt_world_pos: Vector3 = Vector3.ZERO
var _vp_size: Vector2 = Vector2(1280.0, 720.0)


func _ready() -> void:
	_prompt_panel.visible = false
	_edge_pip.visible = false


func setup(pigeon: PlayerPigeon, camera: Camera3D) -> void:
	_pigeon = pigeon
	_camera = camera


func mark_mastered(action_key: String) -> void:
	if mastery.has(action_key):
		mastery[action_key] = true
		if _active_prompt_id == action_key:
			hide_prompt()


func is_mastered(action_key: String) -> bool:
	return bool(mastery.get(action_key, false))


func show_prompt(prompt_id: String, key_text: String, verb_text: String) -> void:
	if is_mastered(prompt_id):
		hide_prompt()
		return
	if _active_prompt_id != prompt_id:
		_active_prompt_id = prompt_id
		_key_label.text = key_text
		_verb_label.text = verb_text
		_prompt_panel.visible = true
		_prompt_panel.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_property(_prompt_panel, "modulate:a", 1.0, 0.18)


func hide_prompt() -> void:
	_active_prompt_id = ""
	_prompt_panel.visible = false


func set_edge_target(enabled: bool, world_pos: Vector3 = Vector3.ZERO) -> void:
	_edge_target_enabled = enabled
	_edge_target_pos = world_pos
	if not enabled:
		_edge_pip.visible = false


func _process(_delta: float) -> void:
	if _pigeon == null or _camera == null:
		return

	_vp_size = get_viewport().get_visible_rect().size

	if _prompt_panel.visible:
		_prompt_world_pos = _pigeon.global_position
		_prompt_world_pos.y += 1.08
		if _camera.is_position_behind(_prompt_world_pos):
			_prompt_panel.position = Vector2(_vp_size.x * 0.5 - _prompt_panel.size.x * 0.5, _vp_size.y * 0.62)
		else:
			var sp: Vector2 = _camera.unproject_position(_prompt_world_pos)
			var px: float = clampf(sp.x - _prompt_panel.size.x * 0.5, 24.0, _vp_size.x - _prompt_panel.size.x - 24.0)
			var py: float = clampf(sp.y - _prompt_panel.size.y - 12.0, 24.0, _vp_size.y - _prompt_panel.size.y - 24.0)
			_prompt_panel.position = Vector2(px, py)

	if _edge_target_enabled:
		var is_behind: bool = _camera.is_position_behind(_edge_target_pos)
		var screen_pt: Vector2 = _camera.unproject_position(_edge_target_pos)
		if is_behind:
			screen_pt = _vp_size - screen_pt

		var in_view: bool = (
			not is_behind
			and screen_pt.x >= 56.0
			and screen_pt.x <= _vp_size.x - 56.0
			and screen_pt.y >= 56.0
			and screen_pt.y <= _vp_size.y - 56.0
		)
		if in_view:
			_edge_pip.visible = false
		else:
			_edge_pip.visible = true
			var center: Vector2 = _vp_size * 0.5
			var dir: Vector2 = (screen_pt - center)
			if dir.length_squared() < 0.001:
				dir = Vector2.UP
			else:
				dir = dir.normalized()
			var max_x: float = center.x - 42.0
			var max_y: float = center.y - 42.0
			var tx: float = max_x / maxf(absf(dir.x), 0.001)
			var ty: float = max_y / maxf(absf(dir.y), 0.001)
			var edge_pos: Vector2 = center + dir * minf(tx, ty)
			_edge_pip.position = edge_pos
			_edge_arrow.rotation = dir.angle()
