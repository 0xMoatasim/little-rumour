class_name IntroSequenceDirector
extends Node

@export var pigeon: PlayerPigeon = null
@export var camera_rig: HeroCameraRig = null
@export var sfx: ProceduralSfx = null
@export var letter_pickup: RumourLetterPickup = null
@export var starter_npcs: StarterNpcPair = null
@export var guide_cues: GuidePathCues = null
@export var ribbon_balcony_to_fountain: WindRibbonCue = null
@export var ribbon_fountain_to_npcs: WindRibbonCue = null
@export var prompt_ui: ContextualPromptUI = null
@export var objective_hud: ObjectiveHUD = null
@export var city_director: CityPopulationDirector = null
@export var victory_overlay: VictoryOverlay = null

enum Phase {
	INTRO_CINEMATIC = 0,
	INTRO_HANDOFF = 1,
	LEDGE_WALK = 2,
	TAKE_FLIGHT = 3,
	GRAB_LETTER = 4,
	DROP_LETTER = 5,
	PLAYFUL_SWOOP = 6,
	FREE_ROAM = 7,
}

var current_phase: int = Phase.FREE_ROAM
var tutorial_enabled: bool = false
var _spawn_pos: Vector3 = Vector3(0.0, 3.22, 10.6)
var _intro_time: float = 0.0
var _beat1_emoted: bool = false
var _beat2_shown: bool = false
var _beat3_bubbled: bool = false
var _title_hidden: bool = false

var _idle_timer: float = 0.0
var _spare_letter_timer: float = 0.0
var _needs_spare_letter: bool = false
var _last_in_drop_zone: bool = false

var _has_reached_ledge: bool = false
var _has_taken_off: bool = false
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
		if guide_cues == null:
			guide_cues = parent.get_node_or_null("GuidePathCues") as GuidePathCues
		if ribbon_balcony_to_fountain == null:
			ribbon_balcony_to_fountain = parent.get_node_or_null("WindRibbonBalcony") as WindRibbonCue
		if ribbon_fountain_to_npcs == null:
			ribbon_fountain_to_npcs = parent.get_node_or_null("WindRibbonNpcs") as WindRibbonCue
		if prompt_ui == null:
			prompt_ui = parent.get_node_or_null("ContextualPromptUI") as ContextualPromptUI
		if objective_hud == null:
			objective_hud = parent.get_node_or_null("ObjectiveHUD") as ObjectiveHUD
		if city_director == null:
			city_director = parent.get_node_or_null("CityPopulationDirector") as CityPopulationDirector
		if victory_overlay == null:
			victory_overlay = parent.get_node_or_null("VictoryOverlay") as VictoryOverlay

	if pigeon == null or camera_rig == null:
		return

	_spawn_pos = pigeon.global_position
	if prompt_ui != null:
		prompt_ui.setup(pigeon, camera_rig.get_active_camera())
		prompt_ui.set_edge_target(false)

	camera_rig.cold_open_finished.connect(_on_handoff_finished)
	pigeon.player_took_off.connect(_on_player_took_off)
	pigeon.player_swoop_teased.connect(_on_player_swoop_teased)
	pigeon.rumour_letter_dropped.connect(_on_rumour_letter_dropped)

	if objective_hud != null:
		objective_hud.skip_tutorial_requested.connect(skip_tutorial_to_level1)

	if letter_pickup != null:
		letter_pickup.picked_up.connect(_on_letter_picked_up)
	if starter_npcs != null:
		starter_npcs.rumour_received.connect(_on_starter_rumour_received)


func _input(event: InputEvent) -> void:
	if not tutorial_enabled:
		return
	if event is InputEventKey:
		var key_ev: InputEventKey = event
		if not key_ev.pressed or key_ev.echo:
			return
		if current_phase < Phase.FREE_ROAM:
			if key_ev.keycode == KEY_TAB or key_ev.keycode == KEY_X:
				get_viewport().set_input_as_handled()
				skip_tutorial_to_level1()
				return
		if current_phase == Phase.INTRO_CINEMATIC:
			if key_ev.keycode == KEY_SPACE or key_ev.keycode == KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				_skip_intro_to_handoff()
		elif key_ev.keycode == KEY_R and current_phase >= Phase.LEDGE_WALK and current_phase < Phase.FREE_ROAM:
			get_viewport().set_input_as_handled()
			replay_intro()


func _unhandled_input(_event: InputEvent) -> void:
	pass


func start_intro_sequence() -> void:
	tutorial_enabled = true
	current_phase = Phase.INTRO_CINEMATIC
	_intro_time = 0.0
	_beat1_emoted = false
	_beat2_shown = false
	_beat3_bubbled = false
	_title_hidden = false
	_idle_timer = 0.0
	_needs_spare_letter = false
	_last_in_drop_zone = false

	_has_reached_ledge = false
	_has_taken_off = false
	_has_grabbed_letter = false
	_has_dropped_rumour = false
	_has_swooped = false

	if pigeon != null:
		pigeon.reset_for_intro(_spawn_pos)
	if letter_pickup != null:
		letter_pickup.reset_pickup()
		letter_pickup.set_intro_badge_visible(false)
		letter_pickup.set_guide_arrow_visible(false)
	if starter_npcs != null:
		starter_npcs.reset_pair()
		starter_npcs.set_intro_badge_visible(false)
		starter_npcs.set_guide_arrow_visible(false)
	if guide_cues != null:
		guide_cues.hide_all()
	if city_director != null:
		city_director.reset_for_intro()
	if ribbon_balcony_to_fountain != null:
		ribbon_balcony_to_fountain.visible = false
	if ribbon_fountain_to_npcs != null:
		ribbon_fountain_to_npcs.visible = false
	if prompt_ui != null:
		prompt_ui.hide_prompt()
		prompt_ui.set_edge_target(false)
		for k: String in prompt_ui.mastery.keys():
			prompt_ui.mastery[k] = false
	if objective_hud != null:
		objective_hud.reset_ui_for_intro()
		objective_hud.set_intro_ui(true, true)

	if camera_rig != null and pigeon != null:
		camera_rig.mouse_capture_blocked = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var hero_anchor: Vector3 = _spawn_pos + Vector3(0.0, 0.44, 0.0)
		camera_rig.set_cinematic_pose(hero_anchor, PI + 0.42, deg_to_rad(-8.0), 1.9, 52.0, true)


func replay_intro() -> void:
	start_intro_sequence()


func skip_tutorial_to_level1() -> void:
	tutorial_enabled = false
	if current_phase == Phase.FREE_ROAM:
		return
	current_phase = Phase.FREE_ROAM
	_idle_timer = 0.0
	_needs_spare_letter = false
	_has_reached_ledge = true
	_has_taken_off = true
	_has_grabbed_letter = true
	_has_dropped_rumour = true
	_has_swooped = true

	if letter_pickup != null:
		letter_pickup.set_intro_badge_visible(false)
		letter_pickup.set_guide_arrow_visible(false)
	if starter_npcs != null:
		starter_npcs.set_intro_badge_visible(false)
		starter_npcs.set_guide_arrow_visible(false)
		if not starter_npcs.has_received_rumour:
			starter_npcs.reset_pair()
	if guide_cues != null:
		guide_cues.hide_all()
	if prompt_ui != null:
		prompt_ui.hide_prompt()
		prompt_ui.set_edge_target(false)
	if pigeon != null:
		pigeon.reset_for_gameplay(Vector3(0.0, 3.24, 10.6), 3)
	if camera_rig != null:
		camera_rig.mouse_capture_blocked = true
		camera_rig.start_smooth_handoff(0.25)
	var gm_intro: Node = get_parent().get_node_or_null("GameManager") if get_parent() != null else null
	if gm_intro != null and gm_intro.has_method("sync_mouse_mode"):
		gm_intro.call("sync_mouse_mode")
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if objective_hud != null:
		objective_hud.skip_all_intro_fade()
		objective_hud.unlock_free_roam()
	if city_director != null:
		city_director.activate_city_gameplay(true)


func _skip_intro_to_handoff() -> void:
	if current_phase != Phase.INTRO_CINEMATIC:
		return
	current_phase = Phase.INTRO_HANDOFF
	if letter_pickup != null:
		letter_pickup.set_intro_badge_visible(false)
		letter_pickup.set_guide_arrow_visible(false)
	if starter_npcs != null:
		starter_npcs.set_intro_badge_visible(false)
		starter_npcs.set_guide_arrow_visible(false)
		starter_npcs.reset_pair()
	if objective_hud != null:
		objective_hud.set_intro_ui(false, true)
	if camera_rig != null:
		camera_rig.mouse_capture_blocked = false
		camera_rig.start_smooth_handoff(0.45)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	if not tutorial_enabled or pigeon == null or camera_rig == null:
		return

	if current_phase == Phase.INTRO_CINEMATIC:
		_process_intro_cinematic(delta)
		return

	if current_phase == Phase.INTRO_HANDOFF:
		return

	if _needs_spare_letter:
		_spare_letter_timer -= delta
		if _spare_letter_timer <= 0.0:
			_needs_spare_letter = false
			if _has_grabbed_letter and not _has_dropped_rumour and not pigeon.has_letter:
				pigeon.set_has_letter(true)

	# Smart Idle Reminder (> 4s pause without progress)
	if current_phase >= Phase.LEDGE_WALK and current_phase <= Phase.PLAYFUL_SWOOP:
		if Input.is_anything_pressed():
			_idle_timer = 0.0
		else:
			_idle_timer += delta
		if _idle_timer >= 4.0:
			_idle_timer = 0.0
			if objective_hud != null:
				objective_hud.trigger_idle_pulse()
			if guide_cues != null:
				guide_cues.pulse_idle_shimmer()

	match current_phase:
		Phase.LEDGE_WALK:
			if pigeon.global_position.z <= 9.75:
				_has_reached_ledge = true
				_idle_timer = 0.0
				_advance_guided_phase()

		Phase.TAKE_FLIGHT:
			if pigeon.global_position.z <= 5.5 and pigeon.current_state != PlayerPigeon.State.GROUND_WALK:
				_has_taken_off = true
				_idle_timer = 0.0
				_advance_guided_phase()

		Phase.GRAB_LETTER:
			if letter_pickup != null and prompt_ui != null:
				prompt_ui.set_edge_target(true, letter_pickup.global_position)

		Phase.DROP_LETTER:
			if starter_npcs == null:
				return
			if prompt_ui != null:
				prompt_ui.set_edge_target(true, starter_npcs.global_position + Vector3(0.0, 1.5, 0.0))
			var check_pos: Vector3 = pigeon.reticle_world_pos if pigeon.has_ground_below else pigeon.global_position
			var in_zone: bool = starter_npcs.is_pos_in_drop_zone(check_pos)
			pigeon.set_drop_lock_on(in_zone)
			if in_zone != _last_in_drop_zone:
				_last_in_drop_zone = in_zone
				if objective_hud != null:
					objective_hud.show_step_prompt("drop_letter", in_zone)
			if prompt_ui != null:
				if in_zone and pigeon.has_letter:
					prompt_ui.show_prompt("drop", "CLICK / E", "DROP LETTER!")
				else:
					prompt_ui.hide_prompt()

		Phase.PLAYFUL_SWOOP:
			pigeon.set_drop_lock_on(false)
			if prompt_ui != null:
				prompt_ui.set_edge_target(false)
				if starter_npcs != null and pigeon.global_position.distance_to(starter_npcs.global_position) < 7.0:
					prompt_ui.show_prompt("tease", "R-CLICK / F", "Swoop!")
				else:
					prompt_ui.hide_prompt()


func _process_intro_cinematic(delta: float) -> void:
	_intro_time += delta

	var hero_pos: Vector3 = _spawn_pos + Vector3(0.0, 0.44, 0.0)
	var letter_pos: Vector3 = letter_pickup.global_position + Vector3(0.0, 0.55, 0.0) if letter_pickup != null else Vector3(0.0, 3.7, -1.0)
	var npc_pos: Vector3 = starter_npcs.global_position + Vector3(0.0, 1.35, 0.0) if starter_npcs != null else Vector3(5.5, 1.35, -7.2)

	# Beat 1 (0.0s - 2.5s): Meet the Hero
	if _intro_time < 2.5:
		if not _beat1_emoted and _intro_time >= 0.25:
			_beat1_emoted = true
			pigeon.play_intro_hero_emote()
		var t1: float = clampf(_intro_time / 2.5, 0.0, 1.0)
		var yaw1: float = lerp_angle(PI + 0.42, PI + 0.14, t1)
		camera_rig.set_cinematic_pose(hero_pos, yaw1, deg_to_rad(-8.0), 1.9, 52.0)
		return

	# Beat 2 (2.5s - 5.5s): See the Goal (Fountain Letter)
	if _intro_time < 5.5:
		if not _beat2_shown:
			_beat2_shown = true
			if letter_pickup != null:
				letter_pickup.set_intro_badge_visible(true)
				letter_pickup.set_guide_arrow_visible(true)
		if not _title_hidden and _intro_time >= 4.5:
			_title_hidden = true
			if objective_hud != null:
				objective_hud.set_intro_ui(false, true)

		var raw_t2: float = clampf((_intro_time - 2.5) / 3.0, 0.0, 1.0)
		var glide_t: float = clampf(raw_t2 * 2.2, 0.0, 1.0)
		glide_t = glide_t * glide_t * (3.0 - 2.0 * glide_t)
		var anchor2: Vector3 = hero_pos.lerp(letter_pos, glide_t)
		var yaw2: float = lerpf(-0.55, 0.45, raw_t2)
		var pitch2: float = lerpf(deg_to_rad(-8.0), deg_to_rad(-16.0), glide_t)
		var spring2: float = lerpf(1.9, 3.6, glide_t)
		var fov2: float = lerpf(52.0, 58.0, glide_t)
		camera_rig.set_cinematic_pose(anchor2, yaw2, pitch2, spring2, fov2)
		return

	# Beat 3 (5.5s - 8.0s): See the Payoff (Chatting Townsfolk)
	if _intro_time < 8.0:
		if not _beat3_bubbled:
			_beat3_bubbled = true
			if letter_pickup != null:
				letter_pickup.set_intro_badge_visible(false)
				letter_pickup.set_guide_arrow_visible(false)
			if starter_npcs != null:
				starter_npcs.set_intro_badge_visible(true)
				starter_npcs.set_guide_arrow_visible(true)
				starter_npcs.show_intro_preview_bubble()

		var raw_t3: float = clampf((_intro_time - 5.5) / 2.5, 0.0, 1.0)
		var glide3: float = clampf(raw_t3 * 2.1, 0.0, 1.0)
		glide3 = glide3 * glide3 * (3.0 - 2.0 * glide3)
		var anchor3: Vector3 = letter_pos.lerp(npc_pos, glide3)
		var yaw3: float = lerpf(0.45, -0.35, raw_t3)
		var pitch3: float = lerpf(deg_to_rad(-16.0), deg_to_rad(-22.0), glide3)
		var spring3: float = lerpf(3.6, 5.4, glide3)
		var fov3: float = lerpf(58.0, 62.0, glide3)
		camera_rig.set_cinematic_pose(anchor3, yaw3, pitch3, spring3, fov3)
		return

	# Beat 4 (8.0s - 9.2s): Seamless Handoff back behind pigeon
	current_phase = Phase.INTRO_HANDOFF
	if starter_npcs != null:
		starter_npcs.set_intro_badge_visible(false)
		starter_npcs.set_guide_arrow_visible(false)
		starter_npcs.reset_pair()
	if objective_hud != null:
		objective_hud.set_intro_ui(false, true)
	camera_rig.mouse_capture_blocked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera_rig.start_smooth_handoff(1.2)


func _on_handoff_finished() -> void:
	if current_phase == Phase.FREE_ROAM:
		return
	if pigeon != null:
		pigeon.controls_locked = false
	if objective_hud != null:
		objective_hud.begin_guided_play()
	_advance_guided_phase()


func _advance_guided_phase() -> void:
	_idle_timer = 0.0
	if not _has_reached_ledge and not _has_taken_off:
		_enter_phase(Phase.LEDGE_WALK)
	elif not _has_taken_off:
		_enter_phase(Phase.TAKE_FLIGHT)
	elif not _has_grabbed_letter:
		_enter_phase(Phase.GRAB_LETTER)
	elif not _has_dropped_rumour:
		_enter_phase(Phase.DROP_LETTER)
	elif not _has_swooped:
		_enter_phase(Phase.PLAYFUL_SWOOP)
	else:
		_enter_phase(Phase.FREE_ROAM)


func _enter_phase(next_phase: int) -> void:
	current_phase = next_phase
	if guide_cues != null:
		guide_cues.hide_all()
	if letter_pickup != null:
		letter_pickup.set_guide_arrow_visible(false)
	if starter_npcs != null:
		starter_npcs.set_guide_arrow_visible(false)

	match next_phase:
		Phase.LEDGE_WALK:
			if guide_cues != null:
				guide_cues.set_ledge_ring_visible(true)
			if objective_hud != null:
				objective_hud.show_step_prompt("ledge_walk")
		Phase.TAKE_FLIGHT:
			if guide_cues != null:
				guide_cues.set_sky_ring_visible(true)
				guide_cues.set_fountain_arc_visible(true)
			if objective_hud != null:
				objective_hud.show_step_prompt("take_flight")
		Phase.GRAB_LETTER:
			if guide_cues != null:
				guide_cues.set_fountain_arc_visible(true)
			if letter_pickup != null:
				letter_pickup.set_guide_arrow_visible(true)
			if objective_hud != null:
				objective_hud.show_step_prompt("grab_letter")
		Phase.DROP_LETTER:
			_last_in_drop_zone = false
			if guide_cues != null:
				guide_cues.set_npcs_arc_visible(true)
			if starter_npcs != null:
				starter_npcs.set_guide_arrow_visible(true)
			if objective_hud != null:
				objective_hud.show_step_prompt("drop_letter", false)
		Phase.PLAYFUL_SWOOP:
			if objective_hud != null:
				objective_hud.show_step_prompt("playful_swoop")
		Phase.FREE_ROAM:
			tutorial_enabled = false
			if prompt_ui != null:
				prompt_ui.hide_prompt()
				prompt_ui.set_edge_target(false)
			if objective_hud != null:
				objective_hud.unlock_free_roam()
			if city_director != null:
				city_director.activate_city_gameplay(true)


func _on_player_took_off() -> void:
	_has_reached_ledge = true
	_has_taken_off = true
	_idle_timer = 0.0
	if sfx != null:
		sfx.play_chirp()
	if objective_hud != null:
		objective_hud.complete_task(0)
	_advance_guided_phase()


func _on_letter_picked_up(_pigeon_ref: PlayerPigeon) -> void:
	_has_reached_ledge = true
	_has_taken_off = true
	_has_grabbed_letter = true
	_idle_timer = 0.0
	if sfx != null:
		sfx.play_pickup()
		sfx.play_check_ding()
	if objective_hud != null:
		objective_hud.complete_task(0)
		objective_hud.complete_task(1)
	_advance_guided_phase()


func _on_rumour_letter_dropped(drop_pos: Vector3, _has_ground: bool) -> void:
	_idle_timer = 0.0
	if starter_npcs != null and pigeon != null and starter_npcs.is_pos_in_drop_zone(drop_pos):
		starter_npcs.launch_homing_letter(pigeon.global_position)
		return
	if _has_grabbed_letter and not _has_dropped_rumour:
		_needs_spare_letter = true
		_spare_letter_timer = 0.45


func _on_starter_rumour_received() -> void:
	_has_dropped_rumour = true
	_idle_timer = 0.0
	if pigeon != null:
		pigeon.set_drop_lock_on(false)
	if sfx != null:
		sfx.play_rumour_drop()
		sfx.play_check_ding()
	if prompt_ui != null:
		prompt_ui.hide_prompt()
		prompt_ui.set_edge_target(false)
	if objective_hud != null:
		objective_hud.complete_task(2)
	_advance_guided_phase()


func _on_player_swoop_teased() -> void:
	_idle_timer = 0.0
	if sfx != null:
		sfx.play_chirp()
	if starter_npcs != null and pigeon != null:
		if pigeon.global_position.distance_to(starter_npcs.global_position) < 7.0:
			starter_npcs.trigger_tease_react()
	_has_swooped = true
	if prompt_ui != null:
		prompt_ui.hide_prompt()
	if objective_hud != null:
		objective_hud.complete_task(3)
		if current_phase == Phase.PLAYFUL_SWOOP:
			if sfx != null:
				sfx.play_check_ding()
	_advance_guided_phase()
