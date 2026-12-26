class_name OnboardingDirector
extends Node

@export var pigeon: PlayerPigeon = null
@export var camera_rig: HeroCameraRig = null
@export var sfx: ProceduralSfx = null
@export var letter_pickup: RumourLetterPickup = null
@export var starter_npcs: StarterNpcPair = null
@export var ribbon_balcony_to_fountain: WindRibbonCue = null
@export var ribbon_fountain_to_npcs: WindRibbonCue = null
@export var prompt_ui: ContextualPromptUI = null
@export var objective_hud: ObjectiveHUD = null

enum GuideStep {
	COLD_OPEN = -1,
	MOVE_LOOK = 0,
	TAKE_FLIGHT = 1,
	HOVER_AIM = 2,
	GRAB_LETTER = 3,
	DROP_RUMOUR = 4,
	PLAYFUL_SWOOP = 5,
	TRAINING_DONE = 6,
}

var current_step: int = GuideStep.COLD_OPEN
var _balcony_edge_z: float = 9.4
var _spawn_pos: Vector3 = Vector3.ZERO
var _hover_hold_timer: float = 0.0
var _spare_letter_timer: float = 0.0
var _needs_spare_letter: bool = false

var _has_moved: bool = false
var _has_taken_off: bool = false
var _has_hovered: bool = false
var _has_grabbed_letter: bool = false
var _has_dropped_rumour: bool = false
var _has_swooped: bool = false


func _ready() -> void:
	var parent: Node = get_parent()
	if parent != null:
		if pigeon == null:
			pigeon = parent.get_node_or_null("PlayerPigeon") as PlayerPigeon
		if camera_rig == null:
			camera_rig = parent.get_node_or_null("HeroCameraRig") as HeroCameraRig
		if sfx == null:
			sfx = parent.get_node_or_null("ProceduralSfx") as ProceduralSfx
		if letter_pickup == null:
			letter_pickup = parent.get_node_or_null("RumourLetterPickup") as RumourLetterPickup
		if starter_npcs == null:
			starter_npcs = parent.get_node_or_null("StarterNpcPair") as StarterNpcPair
		if ribbon_balcony_to_fountain == null:
			ribbon_balcony_to_fountain = parent.get_node_or_null("WindRibbonBalcony") as WindRibbonCue
		if ribbon_fountain_to_npcs == null:
			ribbon_fountain_to_npcs = parent.get_node_or_null("WindRibbonNpcs") as WindRibbonCue
		if prompt_ui == null:
			prompt_ui = parent.get_node_or_null("ContextualPromptUI") as ContextualPromptUI
		if objective_hud == null:
			objective_hud = parent.get_node_or_null("ObjectiveHUD") as ObjectiveHUD

	if pigeon == null or camera_rig == null:
		return

	_spawn_pos = pigeon.global_position
	if prompt_ui != null:
		prompt_ui.setup(pigeon, camera_rig.get_active_camera())
		prompt_ui.set_edge_target(false)

	camera_rig.cold_open_finished.connect(_on_cold_open_finished)
	pigeon.player_took_off.connect(_on_player_took_off)
	pigeon.player_entered_hover.connect(_on_player_entered_hover)
	pigeon.player_swoop_teased.connect(_on_player_swoop_teased)
	pigeon.rumour_letter_dropped.connect(_on_rumour_letter_dropped)

	if letter_pickup != null:
		letter_pickup.picked_up.connect(_on_letter_picked_up)
	if starter_npcs != null:
		starter_npcs.rumour_received.connect(_on_starter_rumour_received)

	pigeon.controls_locked = true
	camera_rig.start_cold_open_settle(2.0)


func _physics_process(delta: float) -> void:
	if pigeon == null or prompt_ui == null:
		return

	if _needs_spare_letter:
		_spare_letter_timer -= delta
		if _spare_letter_timer <= 0.0:
			_needs_spare_letter = false
			if _has_grabbed_letter and not _has_dropped_rumour and not pigeon.has_letter:
				pigeon.set_has_letter(true)

	# Track hover hold gently so Step 3 completes cleanly
	if current_step == GuideStep.HOVER_AIM and Input.is_action_pressed("perch_hover") and pigeon.current_state != PlayerPigeon.State.GROUND_WALK:
		_hover_hold_timer += delta
		if _hover_hold_timer >= 0.25 and not _has_hovered:
			_has_hovered = true
			prompt_ui.mark_mastered("hover")
			_advance_to_appropriate_step()

	match current_step:
		GuideStep.MOVE_LOOK:
			if letter_pickup != null:
				prompt_ui.set_edge_target(true, letter_pickup.global_position)
			var dx: float = pigeon.global_position.x - _spawn_pos.x
			var dz: float = pigeon.global_position.z - _spawn_pos.z
			if (dx * dx + dz * dz) >= 2.2:
				_has_moved = true
				_advance_to_appropriate_step()

		GuideStep.TAKE_FLIGHT:
			if letter_pickup != null:
				prompt_ui.set_edge_target(true, letter_pickup.global_position)
			var near_balcony_edge: bool = (
				pigeon.current_state == PlayerPigeon.State.GROUND_WALK
				and pigeon.global_position.z <= _balcony_edge_z + 1.4
			)
			if near_balcony_edge and not prompt_ui.is_mastered("fly"):
				prompt_ui.show_prompt("fly", "SPACE", "Fly")
			else:
				prompt_ui.hide_prompt()

		GuideStep.HOVER_AIM:
			if letter_pickup != null:
				prompt_ui.set_edge_target(true, letter_pickup.global_position)
			if pigeon.current_state == PlayerPigeon.State.FLYING and not prompt_ui.is_mastered("hover"):
				prompt_ui.show_prompt("hover", "Q", "Hover")
			else:
				prompt_ui.hide_prompt()

		GuideStep.GRAB_LETTER:
			if letter_pickup != null:
				prompt_ui.set_edge_target(true, letter_pickup.global_position)
			prompt_ui.hide_prompt()

		GuideStep.DROP_RUMOUR:
			if starter_npcs == null:
				return
			prompt_ui.set_edge_target(true, starter_npcs.global_position + Vector3(0.0, 1.5, 0.0))
			var check_pos: Vector3 = pigeon.reticle_world_pos if pigeon.has_ground_below else pigeon.global_position
			var over_pair: bool = starter_npcs.is_pos_in_drop_zone(check_pos)
			if over_pair and pigeon.has_letter and not prompt_ui.is_mastered("drop"):
				prompt_ui.show_prompt("drop", "E / LMB", "Drop Rumour")
			else:
				prompt_ui.hide_prompt()

		GuideStep.PLAYFUL_SWOOP:
			prompt_ui.set_edge_target(false)
			if starter_npcs != null and not prompt_ui.is_mastered("tease"):
				if pigeon.global_position.distance_to(starter_npcs.global_position) < 6.5:
					prompt_ui.show_prompt("tease", "F / RMB", "Swoop")
				else:
					prompt_ui.hide_prompt()
			else:
				prompt_ui.hide_prompt()

		GuideStep.TRAINING_DONE:
			prompt_ui.set_edge_target(false)
			prompt_ui.hide_prompt()


func _set_step(next_step: int) -> void:
	if current_step == next_step:
		return
	current_step = next_step
	if objective_hud != null:
		if next_step >= GuideStep.MOVE_LOOK and next_step <= GuideStep.PLAYFUL_SWOOP:
			objective_hud.show_guide_step(next_step)
		elif next_step == GuideStep.TRAINING_DONE:
			objective_hud.show_training_complete()


func _advance_to_appropriate_step() -> void:
	if not _has_moved and not _has_taken_off:
		_set_step(GuideStep.MOVE_LOOK)
	elif not _has_taken_off:
		_set_step(GuideStep.TAKE_FLIGHT)
	elif not _has_hovered and not _has_grabbed_letter:
		_set_step(GuideStep.HOVER_AIM)
	elif not _has_grabbed_letter:
		_set_step(GuideStep.GRAB_LETTER)
	elif not _has_dropped_rumour:
		_set_step(GuideStep.DROP_RUMOUR)
	elif not _has_swooped:
		_set_step(GuideStep.PLAYFUL_SWOOP)
	else:
		_set_step(GuideStep.TRAINING_DONE)


func _on_cold_open_finished() -> void:
	if pigeon != null:
		pigeon.controls_locked = false
		_spawn_pos = pigeon.global_position
	if objective_hud != null:
		objective_hud.slide_in()
	_advance_to_appropriate_step()


func _on_player_took_off() -> void:
	_has_moved = true
	_has_taken_off = true
	if sfx != null:
		sfx.play_chirp()
	if prompt_ui != null:
		prompt_ui.mark_mastered("fly")
	if objective_hud != null:
		objective_hud.complete_task(0)
	_advance_to_appropriate_step()


func _on_player_entered_hover() -> void:
	_has_hovered = true
	if prompt_ui != null:
		prompt_ui.mark_mastered("hover")
	_advance_to_appropriate_step()


func _on_letter_picked_up(_pigeon_ref: PlayerPigeon) -> void:
	_has_moved = true
	_has_taken_off = true
	_has_hovered = true
	_has_grabbed_letter = true
	if sfx != null:
		sfx.play_pickup()
		sfx.play_check_ding()
	if ribbon_balcony_to_fountain != null:
		ribbon_balcony_to_fountain.fade_out(0.5)
	if objective_hud != null:
		objective_hud.complete_task(0)
		objective_hud.complete_task(1)
	_advance_to_appropriate_step()


func _on_rumour_letter_dropped(drop_pos: Vector3, _has_ground: bool) -> void:
	if starter_npcs != null and starter_npcs.receive_rumour_drop(drop_pos):
		return
	if _has_grabbed_letter and not _has_dropped_rumour:
		_needs_spare_letter = true
		_spare_letter_timer = 0.65


func _on_starter_rumour_received() -> void:
	_has_dropped_rumour = true
	if sfx != null:
		sfx.play_rumour_drop()
		sfx.play_check_ding()
	if prompt_ui != null:
		prompt_ui.mark_mastered("drop")
		prompt_ui.set_edge_target(false)
	if ribbon_fountain_to_npcs != null:
		ribbon_fountain_to_npcs.fade_out(0.55)
	if objective_hud != null:
		objective_hud.complete_task(2)
	_advance_to_appropriate_step()


func _on_player_swoop_teased() -> void:
	if sfx != null:
		sfx.play_chirp()
	if starter_npcs != null and pigeon != null:
		if pigeon.global_position.distance_to(starter_npcs.global_position) < 6.5:
			starter_npcs.trigger_tease_react()
	_has_swooped = true
	if prompt_ui != null:
		prompt_ui.mark_mastered("tease")
	if objective_hud != null:
		objective_hud.complete_task(3)
	if current_step == GuideStep.PLAYFUL_SWOOP or (objective_hud != null and objective_hud.are_all_tasks_complete()):
		if sfx != null:
			sfx.play_check_ding()
		_set_step(GuideStep.TRAINING_DONE)
