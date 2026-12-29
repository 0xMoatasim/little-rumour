class_name GameManager
extends Node

# Central game-state & input orchestrator ensuring zero-jank transitions,
# reliable ESC / P / H / Alt input routing, clean Tween/VFX hygiene, and
# ScoreManager / SaveManager integration.

enum GameState {
	TITLE = 0,
	HERO_INTRO = 1,
	PLAYING = 2,
	PAUSED = 3,
	VICTORY = 4,
}

var current_state: int = GameState.TITLE

@export var pigeon: PlayerPigeon = null
@export var camera_rig: HeroCameraRig = null
@export var city_director: CityPopulationDirector = null
@export var objective_hud: ObjectiveHUD = null
@export var victory_overlay: VictoryOverlay = null
@export var hero_intro: HeroIntroCinematic = null
@export var video_intro: IntroVideoPlayer = null
@export var title_overlay: TitleOverlay = null
@export var pause_menu: PauseMenu = null
@export var scoring_guide: ScoringGuideOverlay = null
@export var destinations_overlay: DestinationsOverlay = null
@export var demo_director: OnboardingDemoDirector = null

var _watching_intro_from_title: bool = false
var _alt_peeking: bool = false
var _title_orbit_t: float = 0.0
var _title_diorama_timer: float = 3.0
var _title_stage: TitleStageDirector = null
var _guide_return_state: int = GameState.TITLE
var _guide_return_pause_visible: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_resolve_scene_refs()
	_connect_signals_once()
	_run_shader_warmup()
	_apply_window_preferences()
	enter_title_screen()


func _apply_window_preferences() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_min_size(Vector2i(960, 540))
	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	var fs: bool = false
	if save_mgr != null and save_mgr.has_method("get_setting"):
		fs = bool(save_mgr.call("get_setting", "fullscreen", false))
	var target_mode: int = DisplayServer.WINDOW_MODE_FULLSCREEN if fs else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != target_mode:
		DisplayServer.window_set_mode(target_mode)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		var im_f: Node = get_node_or_null("/root/InputManager")
		if im_f != null and im_f.has_method("clear_all_held_inputs"):
			im_f.call("clear_all_held_inputs")
		var hm: Node = get_node_or_null("/root/HapticsManager")
		if hm != null and hm.has_method("stop_all_vibration"):
			hm.call("stop_all_vibration")
		if current_state == GameState.PLAYING:
			pause_game()


func is_mouse_free_mode() -> bool:
	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	if save_mgr != null and save_mgr.has_method("get_setting"):
		return String(save_mgr.call("get_setting", "mouse_look_mode", "free")) != "locked"
	return true


func should_capture_mouse() -> bool:
	if current_state != GameState.PLAYING:
		return false
	if _alt_peeking or _is_any_modal_open():
		return false
	if demo_director != null and demo_director.is_active:
		return false
	if objective_hud != null and objective_hud.is_mini_demo_visible():
		return false
	if is_mouse_free_mode():
		return false
	return true


func sync_mouse_mode() -> void:
	var want_capture: bool = should_capture_mouse()
	if camera_rig != null:
		camera_rig.mouse_capture_blocked = not want_capture
	var target_mode: Input.MouseMode = Input.MOUSE_MODE_CAPTURED if want_capture else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != target_mode:
		Input.mouse_mode = target_mode


func _process(delta: float) -> void:
	sync_mouse_mode()
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("set_music_context"):
		var panic_p: int = city_director.get_panic_percent() if city_director != null else 0
		var pursuing: bool = city_director.is_any_officer_pursuing() if city_director != null and city_director.has_method("is_any_officer_pursuing") else false
		am.call("set_music_context", get_state_name(), panic_p, pursuing, _is_any_modal_open())


func get_state_name() -> String:
	match current_state:
		GameState.TITLE:
			return "TITLE"
		GameState.HERO_INTRO:
			return "HERO_INTRO"
		GameState.PLAYING:
			return "PLAYING"
		GameState.PAUSED:
			return "PAUSED"
		GameState.VICTORY:
			return "VICTORY"
	return "UNKNOWN"


func _input(event: InputEvent) -> void:
	if event.is_action("cursor_peek"):
		if current_state == GameState.PLAYING and not _is_any_modal_open():
			_alt_peeking = event.is_pressed()
			sync_mouse_mode()
		return

	if event.is_action_pressed("toggle_fullscreen"):
		get_viewport().set_input_as_handled()
		_toggle_fullscreen()
		return

	if event.is_action_pressed("mute_music"):
		get_viewport().set_input_as_handled()
		var am_m: Node = get_node_or_null("/root/AudioManager")
		if am_m != null and am_m.has_method("toggle_music_mute"):
			am_m.call("toggle_music_mute")
		return

	if event.is_action_pressed("debug_overlay"):
		var env: Node = get_parent().get_node_or_null("Environment") if get_parent() != null else null
		var pf: CityPathfinding = env.get_node_or_null("CityPathfinding") as CityPathfinding if env != null else null
		if pf != null:
			pf.set_debug_enabled(not pf.debug_enabled)
		return

	if event.is_action_pressed("ui_pause"):
		get_viewport().set_input_as_handled()
		_handle_escape()
	elif event.is_action_pressed("toggle_points"):
		if scoring_guide != null and scoring_guide.visible:
			get_viewport().set_input_as_handled()
			close_scoring_guide()
		elif current_state == GameState.PLAYING and not _is_any_modal_open():
			get_viewport().set_input_as_handled()
			open_scoring_guide("points", false)
	elif event.is_action_pressed("toggle_guide"):
		if scoring_guide != null and scoring_guide.visible:
			get_viewport().set_input_as_handled()
			close_scoring_guide()
		elif current_state == GameState.PLAYING and not _is_any_modal_open():
			get_viewport().set_input_as_handled()
			open_scoring_guide("controls", true)


func _toggle_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var is_fs: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	if save_mgr != null and save_mgr.has_method("set_setting"):
		save_mgr.call("set_setting", "fullscreen", not is_fs)


func _is_any_modal_open() -> bool:
	var p_vis: bool = pause_menu != null and pause_menu.visible
	var g_vis: bool = scoring_guide != null and scoring_guide.visible
	var d_vis: bool = destinations_overlay != null and destinations_overlay.visible
	return p_vis or g_vis or d_vis


func _handle_escape() -> void:
	if destinations_overlay != null and destinations_overlay.visible:
		close_destinations()
		return
	if scoring_guide != null and scoring_guide.visible:
		close_scoring_guide()
		return
	if pause_menu != null and pause_menu.visible:
		if pause_menu.has_method("is_showing_settings") and bool(pause_menu.call("is_showing_settings")):
			pause_menu.close_settings_to_pause()
		elif pause_menu.settings_only_mode:
			pause_menu.hide_pause()
			sync_mouse_mode()
		else:
			resume_game()
		return
	match current_state:
		GameState.PLAYING, GameState.HERO_INTRO:
			pause_game()
		_:
			pass


func _resolve_scene_refs() -> void:
	var p: Node = get_parent()
	if p == null:
		return
	if pigeon == null:
		pigeon = p.get_node_or_null("PlayerPigeon") as PlayerPigeon
	if camera_rig == null:
		camera_rig = p.get_node_or_null("HeroCameraRig") as HeroCameraRig
	if city_director == null:
		city_director = p.get_node_or_null("CityPopulationDirector") as CityPopulationDirector
	if objective_hud == null:
		objective_hud = p.get_node_or_null("ObjectiveHUD") as ObjectiveHUD
	if victory_overlay == null:
		victory_overlay = p.get_node_or_null("VictoryOverlay") as VictoryOverlay
	if hero_intro == null:
		hero_intro = p.get_node_or_null("HeroIntroCinematic") as HeroIntroCinematic
	if video_intro == null:
		video_intro = p.get_node_or_null("IntroVideoPlayer") as IntroVideoPlayer
	if title_overlay == null:
		title_overlay = p.get_node_or_null("TitleOverlay") as TitleOverlay
	if pause_menu == null:
		pause_menu = p.get_node_or_null("PauseMenu") as PauseMenu
	if scoring_guide == null:
		scoring_guide = p.get_node_or_null("ScoringGuideOverlay") as ScoringGuideOverlay
	if destinations_overlay == null:
		destinations_overlay = p.get_node_or_null("DestinationsOverlay") as DestinationsOverlay
	if demo_director == null:
		demo_director = p.get_node_or_null("OnboardingDemoOverlay") as OnboardingDemoDirector


func _connect_signals_once() -> void:
	if hero_intro != null and not hero_intro.intro_completed.is_connected(_on_hero_intro_completed):
		hero_intro.intro_completed.connect(_on_hero_intro_completed)
	if video_intro != null and not video_intro.video_completed.is_connected(_on_video_intro_completed):
		video_intro.video_completed.connect(_on_video_intro_completed)
	if city_director != null and not city_director.victory_triggered.is_connected(_on_victory_triggered):
		city_director.victory_triggered.connect(_on_victory_triggered)
	if victory_overlay != null:
		if not victory_overlay.main_menu_requested.is_connected(enter_title_screen):
			victory_overlay.main_menu_requested.connect(enter_title_screen)
		if not victory_overlay.keep_flying_requested.is_connected(_on_keep_flying):
			victory_overlay.keep_flying_requested.connect(_on_keep_flying)
		if not victory_overlay.replay_requested.is_connected(restart_city):
			victory_overlay.replay_requested.connect(restart_city)
		if victory_overlay.has_signal("destinations_requested") and not victory_overlay.destinations_requested.is_connected(open_destinations):
			victory_overlay.destinations_requested.connect(open_destinations)
	if title_overlay != null:
		if not title_overlay.play_requested.is_connected(_on_title_play_pressed):
			title_overlay.play_requested.connect(_on_title_play_pressed)
		if title_overlay.has_signal("play_hovered") and not title_overlay.play_hovered.is_connected(_on_title_play_hovered):
			title_overlay.play_hovered.connect(_on_title_play_hovered)
		if title_overlay.has_signal("destinations_hovered") and not title_overlay.destinations_hovered.is_connected(_on_title_destinations_hovered):
			title_overlay.destinations_hovered.connect(_on_title_destinations_hovered)
		if title_overlay.has_signal("secret_gag_triggered") and not title_overlay.secret_gag_triggered.is_connected(_on_title_secret_gag):
			title_overlay.secret_gag_triggered.connect(_on_title_secret_gag)
		if title_overlay.has_signal("twilight_toggled") and not title_overlay.twilight_toggled.is_connected(toggle_twilight_mode):
			title_overlay.twilight_toggled.connect(toggle_twilight_mode)
		if not title_overlay.points_rules_requested.is_connected(_on_title_points_pressed):
			title_overlay.points_rules_requested.connect(_on_title_points_pressed)
		if not title_overlay.destinations_requested.is_connected(open_destinations):
			title_overlay.destinations_requested.connect(open_destinations)
		if title_overlay.has_signal("wardrobe_requested") and not title_overlay.wardrobe_requested.is_connected(_on_title_wardrobe_pressed):
			title_overlay.wardrobe_requested.connect(_on_title_wardrobe_pressed)
		if not title_overlay.settings_requested.is_connected(_on_title_settings_pressed):
			title_overlay.settings_requested.connect(_on_title_settings_pressed)
		if not title_overlay.quit_requested.is_connected(_on_title_quit_pressed):
			title_overlay.quit_requested.connect(_on_title_quit_pressed)
	if pause_menu != null:
		if not pause_menu.resume_requested.is_connected(resume_game):
			pause_menu.resume_requested.connect(resume_game)
		if not pause_menu.points_rules_requested.is_connected(_on_pause_points_pressed):
			pause_menu.points_rules_requested.connect(_on_pause_points_pressed)
		if not pause_menu.destinations_requested.is_connected(open_destinations):
			pause_menu.destinations_requested.connect(open_destinations)
		if not pause_menu.restart_requested.is_connected(restart_city):
			pause_menu.restart_requested.connect(restart_city)
		if not pause_menu.replay_intro_requested.is_connected(_on_replay_intro_from_pause):
			pause_menu.replay_intro_requested.connect(_on_replay_intro_from_pause)
		if not pause_menu.main_menu_requested.is_connected(enter_title_screen):
			pause_menu.main_menu_requested.connect(enter_title_screen)
		if pause_menu.has_signal("quit_requested") and not pause_menu.quit_requested.is_connected(_on_title_quit_pressed):
			pause_menu.quit_requested.connect(_on_title_quit_pressed)
		if pause_menu.has_signal("unstuck_requested") and not pause_menu.unstuck_requested.is_connected(unstuck_pigeon):
			pause_menu.unstuck_requested.connect(unstuck_pigeon)
		if pause_menu.has_signal("cosmetic_changed") and not pause_menu.cosmetic_changed.is_connected(_on_cosmetic_changed):
			pause_menu.cosmetic_changed.connect(_on_cosmetic_changed)
		if not pause_menu.settings_changed.is_connected(_on_settings_changed):
			pause_menu.settings_changed.connect(_on_settings_changed)
	if objective_hud != null:
		if not objective_hud.guide_requested.is_connected(_on_hud_guide_pressed):
			objective_hud.guide_requested.connect(_on_hud_guide_pressed)
		if not objective_hud.points_requested.is_connected(_on_hud_points_pressed):
			objective_hud.points_requested.connect(_on_hud_points_pressed)
		if not objective_hud.pause_requested.is_connected(pause_game):
			objective_hud.pause_requested.connect(pause_game)
		if objective_hud.has_signal("skip_all_basics_requested") and not objective_hud.skip_all_basics_requested.is_connected(_on_skip_all_basics):
			objective_hud.skip_all_basics_requested.connect(_on_skip_all_basics)
		if objective_hud.has_signal("mini_demo_visibility_changed") and not objective_hud.mini_demo_visibility_changed.is_connected(func(_v: bool) -> void: sync_mouse_mode()):
			objective_hud.mini_demo_visibility_changed.connect(func(_v: bool) -> void: sync_mouse_mode())
	if scoring_guide != null:
		if not scoring_guide.closed.is_connected(close_scoring_guide):
			scoring_guide.closed.connect(close_scoring_guide)
		if scoring_guide.has_signal("replay_basics_requested") and not scoring_guide.replay_basics_requested.is_connected(_on_replay_basics_requested):
			scoring_guide.replay_basics_requested.connect(_on_replay_basics_requested)
	if destinations_overlay != null:
		if not destinations_overlay.closed.is_connected(close_destinations):
			destinations_overlay.closed.connect(close_destinations)
		if not destinations_overlay.play_world_requested.is_connected(_on_destination_play_requested):
			destinations_overlay.play_world_requested.connect(_on_destination_play_requested)
	if demo_director != null:
		if not demo_director.demo_completed.is_connected(_on_demo_finished):
			demo_director.demo_completed.connect(_on_demo_finished)
		if not demo_director.demo_skipped.is_connected(_on_demo_finished):
			demo_director.demo_skipped.connect(_on_demo_finished)


func _run_shader_warmup() -> void:
	if pigeon != null:
		var burst: GPUParticles3D = pigeon.get_node_or_null("TakeoffBurstParticles") as GPUParticles3D
		if burst != null:
			burst.emitting = true
			burst.emitting = false


func _get_title_decor() -> PlazaDecor:
	if city_director != null and city_director.town_decor != null:
		return city_director.town_decor
	if get_parent() != null:
		return get_parent().get_node_or_null("Environment/TownDecor") as PlazaDecor
	return null


func _get_title_perch_pos() -> Vector3:
	var td: PlazaDecor = _get_title_decor()
	if td != null and td.has_method("get_title_perch_pos"):
		return td.get_title_perch_pos()
	return Vector3(-28.7, 2.24, 29.1)


func _set_level1_nodes_visible(vis: bool) -> void:
	var p: Node = get_parent()
	if p == null:
		return
	var env_node: Node3D = p.get_node_or_null("Environment") as Node3D
	if env_node != null:
		env_node.visible = vis
	if pigeon != null:
		pigeon.visible = vis
	if city_director != null:
		city_director.visible = vis
		if city_director.has_method("set_pickups_visible"):
			city_director.set_pickups_visible(vis)
	var we: Node = null
	for ch: Node in p.get_children():
		if ch is WorldEnvironment:
			we = ch
			break
	if not vis and camera_rig != null:
		var cr_cam: Camera3D = camera_rig.find_child("Camera3D", true, false) as Camera3D
		if cr_cam != null:
			cr_cam.current = false
	elif vis and camera_rig != null:
		var cr_cam2: Camera3D = camera_rig.find_child("Camera3D", true, false) as Camera3D
		if cr_cam2 != null:
			cr_cam2.current = true


func _mount_title_stage() -> void:
	if _title_stage != null and is_instance_valid(_title_stage):
		return
	var packed: PackedScene = load("res://scenes/menu/TitleStage.tscn") as PackedScene
	if packed == null:
		return
	_title_stage = packed.instantiate() as TitleStageDirector
	if _title_stage == null:
		return
	_title_stage.name = "TitleStage"
	if get_parent() != null:
		if get_parent().is_node_ready():
			get_parent().add_child(_title_stage)
		else:
			get_parent().add_child.call_deferred(_title_stage)
	else:
		add_child(_title_stage)
	if title_overlay != null and _title_stage.has_method("bind_title_overlay"):
		_title_stage.call_deferred("bind_title_overlay", title_overlay)


func _unmount_title_stage() -> void:
	if _title_stage != null and is_instance_valid(_title_stage):
		if _title_stage.has_method("_exit_stage"):
			_title_stage.call("_exit_stage")
		var par: Node = _title_stage.get_parent()
		if par != null:
			par.remove_child(_title_stage)
		_title_stage.queue_free()
	_title_stage = null


func reset_run_state() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	_alt_peeking = false
	var hm: Node = get_node_or_null("/root/HapticsManager")
	if hm != null and hm.has_method("stop_all_vibration"):
		hm.call("stop_all_vibration")
	Input.stop_joy_vibration(0)
	if pigeon != null and pigeon.has_method("clear_all_hazard_statuses"):
		pigeon.call("clear_all_hazard_statuses")
	if pigeon != null and pigeon.has_method("clear_input_and_velocity"):
		pigeon.call("clear_input_and_velocity")
	var im_r: Node = get_node_or_null("/root/InputManager")
	if im_r != null and im_r.has_method("clear_all_held_inputs"):
		im_r.call("clear_all_held_inputs")
	_unmount_title_stage()
	_set_level1_nodes_visible(true)
	var td: PlazaDecor = _get_title_decor()
	if td != null and td.has_method("set_title_diorama_active"):
		td.set_title_diorama_active(false)
	if scoring_guide != null:
		scoring_guide.hide_guide(false)
	if destinations_overlay != null:
		destinations_overlay.hide_overlay(false)
	if demo_director != null:
		demo_director.close_immediate()
	if pause_menu != null:
		pause_menu.hide_pause()
	if victory_overlay != null:
		victory_overlay.hide_overlay()
	if hero_intro != null and hero_intro.is_playing:
		hero_intro.stop_immediate()
	var sm: Node = get_node_or_null("/root/ScoreManager")
	if sm != null and sm.has_method("reset_run"):
		sm.call("reset_run")
	if city_director != null:
		city_director.reset_for_intro()
	var ge: Node = get_node_or_null("/root/GameEvents")
	if ge != null:
		ge.emit_signal("run_reset_started")


func enter_title_screen() -> void:
	LoadingOverlay.hide_status(get_tree())
	reset_run_state()
	if DisplayServer.get_name() != "headless":
		Input.stop_joy_vibration(0)
	current_state = GameState.TITLE
	_title_orbit_t = 0.0
	if objective_hud != null:
		objective_hud.hide_all_gameplay_hud()
		objective_hud.reset_ui_for_intro()
	_set_level1_nodes_visible(false)
	_mount_title_stage()
	sync_mouse_mode()
	if title_overlay != null:
		title_overlay.show_title()


func start_hero_intro(return_to_title_after: bool = false) -> void:
	reset_run_state()
	_watching_intro_from_title = return_to_title_after
	current_state = GameState.HERO_INTRO
	if title_overlay != null:
		title_overlay.hide_title()

	if video_intro != null and video_intro.play_if_present():
		return
	if hero_intro != null:
		hero_intro.start_intro()
	else:
		start_level1_gameplay()


func start_level1_gameplay() -> void:
	reset_run_state()
	var im_s: Node = get_node_or_null("/root/InputManager")
	if im_s != null and im_s.has_method("clear_all_held_inputs"):
		im_s.call("clear_all_held_inputs")
	current_state = GameState.PLAYING
	if title_overlay != null:
		title_overlay.hide_title()
	if pigeon != null:
		pigeon.reset_for_gameplay(Vector3(0.0, 3.24, 10.6), 3)
	if camera_rig != null:
		camera_rig.refresh_settings()
		camera_rig.start_smooth_handoff(0.25)
	if objective_hud != null:
		objective_hud.skip_all_intro_fade()
		objective_hud.unlock_free_roam()
		objective_hud.show_mini_demo(true)
	if city_director != null:
		var save_mgr_t := get_node_or_null("/root/SaveManager")
		var tw_on: bool = false
		if save_mgr_t != null and save_mgr_t.has_method("get_setting"):
			tw_on = bool(save_mgr_t.call("get_setting", "twilight_mode", false))
		if city_director.has_method("apply_twilight_mode"):
			city_director.call("apply_twilight_mode", tw_on)
		city_director.activate_city_gameplay(true)
	_apply_controls_legend_visibility()
	sync_mouse_mode()


func restart_city() -> void:
	start_level1_gameplay()


func pause_game() -> void:
	if current_state != GameState.PLAYING and current_state != GameState.HERO_INTRO:
		return
	var im_p: Node = get_node_or_null("/root/InputManager")
	if im_p != null and im_p.has_method("clear_all_held_inputs"):
		im_p.call("clear_all_held_inputs")
	var hm: Node = get_node_or_null("/root/HapticsManager")
	if hm != null and hm.has_method("stop_all_vibration"):
		hm.call("stop_all_vibration")
	Input.stop_joy_vibration(0)
	if pigeon != null and pigeon.has_method("clear_all_hazard_statuses"):
		pigeon.call("clear_all_hazard_statuses")
	if pigeon != null and pigeon.has_method("clear_input_and_velocity"):
		pigeon.call("clear_input_and_velocity")
	_guide_return_state = current_state
	current_state = GameState.PAUSED
	get_tree().paused = true
	sync_mouse_mode()
	if pause_menu != null:
		pause_menu.show_pause(false)


func resume_game() -> void:
	if current_state != GameState.PAUSED:
		return
	var im_res: Node = get_node_or_null("/root/InputManager")
	if im_res != null and im_res.has_method("clear_all_held_inputs"):
		im_res.call("clear_all_held_inputs")
	if pigeon != null and pigeon.has_method("clear_input_and_velocity"):
		pigeon.call("clear_input_and_velocity")
	if pause_menu != null and pause_menu.settings_only_mode:
		pause_menu.hide_pause()
		current_state = GameState.TITLE
		sync_mouse_mode()
		return
	current_state = _guide_return_state if _guide_return_state in [GameState.PLAYING, GameState.HERO_INTRO] else GameState.PLAYING
	get_tree().paused = false
	if pause_menu != null:
		pause_menu.hide_pause()
	if camera_rig != null:
		camera_rig.refresh_settings()
	_apply_controls_legend_visibility()
	sync_mouse_mode()


func open_scoring_guide(tab_id: String = "points", include_controls: bool = false) -> void:
	if scoring_guide == null:
		return
	_guide_return_state = current_state
	_guide_return_pause_visible = (pause_menu != null and pause_menu.visible)
	if pause_menu != null and _guide_return_pause_visible:
		pause_menu.visible = false
	if current_state == GameState.PLAYING:
		get_tree().paused = true
	scoring_guide.show_guide(tab_id, include_controls)
	sync_mouse_mode()


func close_scoring_guide() -> void:
	if scoring_guide == null:
		return
	scoring_guide.hide_guide(false)
	if _guide_return_pause_visible and pause_menu != null:
		pause_menu.visible = true
		sync_mouse_mode()
		return
	if _guide_return_state == GameState.PLAYING:
		get_tree().paused = false
		if camera_rig != null:
			camera_rig.refresh_settings()
	sync_mouse_mode()


func _on_title_play_hovered() -> void:
	if current_state != GameState.TITLE:
		return
	if _title_stage != null and is_instance_valid(_title_stage):
		_title_stage.trigger_play_hover_react()
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null:
		if am.has_method("play_voice_babble"):
			am.call("play_voice_babble", "pigeon")
		elif am.has_method("play_intro_coo"):
			am.call("play_intro_coo")


func _on_title_destinations_hovered() -> void:
	if current_state != GameState.TITLE:
		return
	if _title_stage != null and is_instance_valid(_title_stage):
		_title_stage.trigger_destinations_glance()


func _on_title_secret_gag() -> void:
	if current_state != GameState.TITLE:
		return
	if _title_stage != null and is_instance_valid(_title_stage):
		_title_stage.trigger_secret_gag()


func _on_title_play_pressed() -> void:
	# Instant first-10-seconds hook: drop straight into live plaza flight!
	# Full cinematic intro remains replayable anytime from Pause Menu -> Replay Intro.
	var save_mgr := get_node_or_null("/root/SaveManager")
	if save_mgr != null and save_mgr.has_method("set_setting"):
		save_mgr.call("set_setting", "intro_seen", true)
	if DisplayServer.get_name() == "headless":
		start_level1_gameplay()
	else:
		_start_level1_from_title_async()


func _start_level1_from_title_async() -> void:
	LoadingOverlay.show_status(get_tree(), "Taking Flight to Sunlit Old Town", "Packing extra-juicy rumors...")
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(self) or not is_inside_tree():
		return
	start_level1_gameplay()
	await get_tree().process_frame
	if is_instance_valid(self) and is_inside_tree():
		LoadingOverlay.hide_status(get_tree())


func toggle_twilight_mode() -> bool:
	var save_mgr := get_node_or_null("/root/SaveManager")
	var next_val: bool = true
	if save_mgr != null and save_mgr.has_method("get_setting"):
		next_val = not bool(save_mgr.call("get_setting", "twilight_mode", false))
	if save_mgr != null and save_mgr.has_method("set_setting"):
		save_mgr.call("set_setting", "twilight_mode", next_val)
	if city_director != null and city_director.has_method("apply_twilight_mode"):
		city_director.call("apply_twilight_mode", next_val)
	if _title_stage != null and is_instance_valid(_title_stage) and _title_stage.has_method("apply_mood_palette"):
		_title_stage.call("apply_mood_palette", next_val)
	return next_val


func start_onboarding_demo() -> void:
	reset_run_state()
	current_state = GameState.HERO_INTRO
	if title_overlay != null:
		title_overlay.hide_title()
	if objective_hud != null:
		objective_hud.reset_ui_for_intro()
	if demo_director != null:
		demo_director.open_briefing()
	else:
		start_level1_gameplay()


func _on_demo_finished() -> void:
	start_level1_gameplay()


func open_destinations() -> void:
	if destinations_overlay == null:
		return
	_guide_return_state = current_state
	_guide_return_pause_visible = (pause_menu != null and pause_menu.visible)
	if pause_menu != null and _guide_return_pause_visible:
		pause_menu.visible = false
	if current_state == GameState.PLAYING:
		get_tree().paused = true
	destinations_overlay.show_overlay()
	sync_mouse_mode()


func close_destinations() -> void:
	if destinations_overlay == null:
		return
	destinations_overlay.hide_overlay(false)
	if _guide_return_pause_visible and pause_menu != null:
		pause_menu.visible = true
		sync_mouse_mode()
		return
	if _guide_return_state == GameState.PLAYING:
		get_tree().paused = false
	sync_mouse_mode()


func load_level(world_id: String) -> void:
	_guide_return_pause_visible = false
	Engine.time_scale = 1.0
	get_tree().paused = false
	var hm: Node = get_node_or_null("/root/HapticsManager")
	if hm != null and hm.has_method("stop_all_vibration"):
		hm.call("stop_all_vibration")
	Input.stop_joy_vibration(0)
	if pigeon != null and pigeon.has_method("clear_all_hazard_statuses"):
		pigeon.call("clear_all_hazard_statuses")
	if pigeon != null and pigeon.has_method("clear_input_and_velocity"):
		pigeon.call("clear_input_and_velocity")
	var im_l: Node = get_node_or_null("/root/InputManager")
	if im_l != null and im_l.has_method("clear_all_held_inputs"):
		im_l.call("clear_all_held_inputs")
	if destinations_overlay != null:
		destinations_overlay.hide_overlay(false)
	if pause_menu != null:
		pause_menu.hide_pause()
	if scoring_guide != null:
		scoring_guide.hide_guide(false)
	if victory_overlay != null:
		victory_overlay.hide_overlay()
	_unmount_title_stage()
	var cid: String = WorldRegistry.canonical_level_id(world_id)
	if cid == "sunlit_old_town":
		if DisplayServer.get_name() == "headless":
			start_level1_gameplay()
		else:
			_start_level1_from_title_async()
		return
	var target_path: String = WorldRegistry.get_scene_path(cid)
	var target_title: String = "Destination"
	if target_path.is_empty():
		var entry: LevelEntry = WorldRegistry.get_entry(cid, false)
		if entry != null and not entry.coming_soon:
			target_path = entry.scene_path
			target_title = entry.title
	if target_path.is_empty():
		for w: Dictionary in WorldRegistry.get_all_worlds():
			var wid: String = WorldRegistry.canonical_level_id(String(w.get("id", "")))
			if wid == cid and not bool(w.get("coming_soon", false)):
				target_path = String(w.get("scene_path", ""))
				target_title = String(w.get("title", "Destination"))
				break
	else:
		var entry2: LevelEntry = WorldRegistry.get_entry(cid, false)
		if entry2 != null and not entry2.title.is_empty():
			target_title = entry2.title
	if not target_path.is_empty() and ResourceLoader.exists(target_path):
		if title_overlay != null:
			title_overlay.hide_title()
		var am: Node = get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("set_music_context"):
			am.call("set_music_context", "PLAYING", 0, false, false)
		LoadingOverlay.transition_to_scene(get_tree(), target_path, "Taking Flight to %s" % target_title, "Warming wings & spreading the word...")
		return
	push_warning("GameManager.load_level: unknown or locked level '%s'" % world_id)


func _on_destination_play_requested(world_id: String) -> void:
	load_level(world_id)


func _on_title_points_pressed() -> void:
	open_scoring_guide("points", false)


func _on_title_settings_pressed() -> void:
	if pause_menu != null:
		pause_menu.show_pause(true)
	sync_mouse_mode()


func _on_title_wardrobe_pressed() -> void:
	if pause_menu != null and pause_menu.has_method("show_wardrobe_only"):
		pause_menu.call("show_wardrobe_only")
	sync_mouse_mode()


func _on_title_quit_pressed() -> void:
	var hm: Node = get_node_or_null("/root/HapticsManager")
	if hm != null and hm.has_method("stop_all_vibration"):
		hm.call("stop_all_vibration")
	Input.stop_joy_vibration(0)
	if pigeon != null and pigeon.has_method("clear_all_hazard_statuses"):
		pigeon.call("clear_all_hazard_statuses")
	get_tree().quit()


func _on_pause_points_pressed() -> void:
	open_scoring_guide("points", false)


func _on_hud_guide_pressed() -> void:
	if current_state == GameState.PLAYING:
		open_scoring_guide("controls", true)


func _on_hud_points_pressed() -> void:
	if current_state == GameState.PLAYING:
		open_scoring_guide("points", false)


func _on_skip_all_basics() -> void:
	if demo_director != null:
		demo_director.play_skip_curtain_wipe(func() -> void:
			if pigeon != null:
				pigeon.controls_locked = false
				pigeon.set_letters(pigeon.max_letters)
			sync_mouse_mode()
		)
	else:
		sync_mouse_mode()


func _on_replay_basics_requested() -> void:
	close_scoring_guide()
	if objective_hud != null and current_state == GameState.PLAYING:
		objective_hud.show_mini_demo(true)


func _on_video_intro_completed() -> void:
	var save_mgr := get_node_or_null("/root/SaveManager")
	if save_mgr != null and save_mgr.has_method("set_setting"):
		save_mgr.call("set_setting", "intro_seen", true)
	if _watching_intro_from_title:
		_watching_intro_from_title = false
		enter_title_screen()
	else:
		start_level1_gameplay()


func _on_hero_intro_completed(was_skipped: bool) -> void:
	if _watching_intro_from_title:
		_watching_intro_from_title = false
		enter_title_screen()
	elif was_skipped and demo_director != null:
		var save_mgr := get_node_or_null("/root/SaveManager")
		if save_mgr != null and save_mgr.has_method("record_demo_choice"):
			save_mgr.call("record_demo_choice", "skipped")
		demo_director.play_skip_curtain_wipe(func() -> void:
			start_level1_gameplay()
		)
	elif demo_director != null:
		demo_director.begin_step_01()
	else:
		start_level1_gameplay()


func _on_replay_intro_from_pause() -> void:
	start_hero_intro(false)


func _on_victory_triggered() -> void:
	current_state = GameState.VICTORY
	sync_mouse_mode()


func _on_keep_flying() -> void:
	current_state = GameState.PLAYING
	sync_mouse_mode()


func unstuck_pigeon() -> void:
	if pigeon != null:
		pigeon.global_position = Vector3(0.0, 4.0, 0.0)
		pigeon.velocity = Vector3.ZERO
		if pigeon.has_method("clear_all_hazard_statuses"):
			pigeon.call("clear_all_hazard_statuses")
		pigeon.set_letters(pigeon.max_letters)
		pigeon.reset_physics_interpolation()
	Input.stop_joy_vibration(0)
	if current_state == GameState.PAUSED:
		resume_game()


func _on_cosmetic_changed(_cosmetic_id: String) -> void:
	if pigeon != null and pigeon.has_method("sync_cosmetic_from_save"):
		pigeon.call("sync_cosmetic_from_save")
	if current_state == GameState.TITLE and _title_stage != null and is_instance_valid(_title_stage) and _title_stage.has_method("preview_saved_wardrobe"):
		_title_stage.call("preview_saved_wardrobe")


func _on_settings_changed() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("apply_volume_settings"):
		am.call("apply_volume_settings")
	if camera_rig != null:
		camera_rig.refresh_settings()
	var hm_s: Node = get_node_or_null("/root/HapticsManager")
	if hm_s != null and hm_s.has_method("refresh_settings"):
		hm_s.call("refresh_settings")
	_apply_window_preferences()
	_apply_controls_legend_visibility()
	sync_mouse_mode()


func _apply_controls_legend_visibility() -> void:
	if objective_hud == null:
		return
	var save_mgr := get_node_or_null("/root/SaveManager")
	var show_strip: bool = true
	if save_mgr != null and save_mgr.has_method("get_setting"):
		show_strip = bool(save_mgr.call("get_setting", "show_controls_legend", true))
	var strip := objective_hud.get_node_or_null("GameplayHUDRoot/BottomActionStrip") as Control
	if strip != null and (current_state == GameState.PLAYING):
		strip.visible = show_strip
