class_name HeroIntroCinematic
extends Node

# Dramatic & comedic ~17.2s 5-beat real-time Hero Intro Cinematic:
# Beat 1 (0.0-3.2s): Spy-thriller Clock Tower & Town Hall fakeout
# Beat 2 (3.2-6.8s): Heroic pigeon reveal -> sudden silence -> head-tilt + blink + "*coo.*"
# Beat 3 (6.8-10.2s): Slow-mo snatch of "MAYOR = ALIEN" envelope
# Beat 4 (10.2-14.0s): Fast montage (Bench Reader "..HE SAID WHAT?!" -> Mayor Hat Hop)
# Beat 5 (14.0-17.2s): Soaring hero flyby, "LITTLE RUMOUR" slam & zero-cut handoff

signal intro_completed(was_skipped: bool)

@export var pigeon: PlayerPigeon = null
@export var camera_rig: HeroCameraRig = null
@export var city_director: CityPopulationDirector = null
@export var objective_hud: ObjectiveHUD = null

@onready var _speed_rect: ColorRect = $Overlay/SpeedLinesRect
@onready var _top_bar: ColorRect = $Overlay/TopLetterbox
@onready var _bot_bar: ColorRect = $Overlay/BottomLetterbox
@onready var _caption_panel: PanelContainer = $Overlay/CaptionPanel
@onready var _cap_main: Label = $Overlay/CaptionPanel/V/Main
@onready var _cap_sub: Label = $Overlay/CaptionPanel/V/Sub
@onready var _coo_bubble: PanelContainer = $Overlay/CooBubble
@onready var _title_slam: VBoxContainer = $Overlay/TitleSlam
@onready var _skip_btn: Button = $Overlay/SkipButton
@onready var _preview_env: Node3D = $TempProps3D/PreviewEnvelope

var is_playing: bool = false
var _elapsed: float = 0.0
var _real_slowmo_elapsed: float = 0.0
var _in_slowmo: bool = false

var _speed_mat: ShaderMaterial = null
var _ui_tweens: Array[Tween] = []
var _active_beat: int = -1

var _did_b2_cut: bool = false
var _did_b2_blink1: bool = false
var _did_b2_blink2: bool = false
var _did_b2_coo: bool = false
var _did_b3_snatch: bool = false
var _did_b4a_impact: bool = false
var _did_b4b_boing: bool = false
var _did_b5_title: bool = false
var _did_b5_bars_out: bool = false

var _bench_reader: BusyCitizen = null
var _mayor: MayorNPC = null
var _balcony_spawn: Vector3 = Vector3(0.0, 3.22, 10.6)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var parent: Node = get_parent()
	if parent != null:
		if pigeon == null:
			pigeon = parent.get_node_or_null("PlayerPigeon") as PlayerPigeon
		if camera_rig == null:
			camera_rig = parent.get_node_or_null("HeroCameraRig") as HeroCameraRig
		if city_director == null:
			city_director = parent.get_node_or_null("CityPopulationDirector") as CityPopulationDirector
		if objective_hud == null:
			objective_hud = parent.get_node_or_null("ObjectiveHUD") as ObjectiveHUD

	if _speed_rect != null:
		_speed_mat = _speed_rect.material as ShaderMaterial
	if _skip_btn != null:
		_skip_btn.pressed.connect(func() -> void: skip_intro())

	_hide_all_overlays()


func start_intro() -> void:
	_kill_ui_tweens()
	Engine.time_scale = 1.0
	is_playing = true
	_elapsed = 0.0
	_in_slowmo = false
	_real_slowmo_elapsed = 0.0
	_active_beat = -1

	_did_b2_cut = false
	_did_b2_blink1 = false
	_did_b2_blink2 = false
	_did_b2_coo = false
	_did_b3_snatch = false
	_did_b4a_impact = false
	_did_b4b_boing = false
	_did_b5_title = false
	_did_b5_bars_out = false

	if objective_hud != null:
		objective_hud.reset_ui_for_intro()
	if city_director != null:
		city_director.reset_for_intro()
		_bench_reader = city_director.get_primary_bench_reader()
		_mayor = city_director.get_mayor()

	if pigeon != null:
		pigeon.reset_for_intro(_balcony_spawn)
		pigeon.set_letters(0)
		pigeon.set_cinematic_hero_pose(_balcony_spawn, 0.0, false, 0.0, 1.0, 0.0, 0.0, 0.0, false)

	var gm_i: Node = get_parent().get_node_or_null("GameManager") if get_parent() != null else null
	if gm_i != null and gm_i.has_method("sync_mouse_mode"):
		gm_i.call("sync_mouse_mode")

	_top_bar.visible = true
	_bot_bar.visible = true
	_top_bar.offset_bottom = 0.0
	_bot_bar.offset_top = 0.0
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(_top_bar, "offset_bottom", 76.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_bot_bar, "offset_top", -76.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_ui_tweens.append(tw)

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_skip_btn.visible = true
	_skip_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	if _skip_btn.has_method("set_hero_label"):
		_skip_btn.call("set_hero_label", "Skip All")
	_skip_btn.focus_mode = Control.FOCUS_ALL
	_skip_btn.grab_focus()
	_coo_bubble.visible = false
	_title_slam.visible = false
	_preview_env.visible = false
	_set_speedlines(0.0)


func skip_intro() -> void:
	if not is_playing:
		return
	_finish_intro(true)


func stop_immediate() -> void:
	is_playing = false
	_in_slowmo = false
	Engine.time_scale = 1.0
	_kill_ui_tweens()
	_hide_all_overlays()


func _input(event: InputEvent) -> void:
	if not is_playing or get_tree().paused:
		return
	if event.is_action_pressed("ui_skip_intro"):
		get_viewport().set_input_as_handled()
		skip_intro()
	elif event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_Y:
		get_viewport().set_input_as_handled()
		skip_intro()


func _process(raw_delta: float) -> void:
	if not is_playing:
		return
	var delta: float = minf(raw_delta, 0.05)

	# Keep slow-motion beat snappy in real time so Beat 3 never stalls
	if _in_slowmo:
		var real_dt: float = delta / maxf(0.1, Engine.time_scale)
		_real_slowmo_elapsed += real_dt
		if _real_slowmo_elapsed >= 0.42:
			_in_slowmo = false
			Engine.time_scale = 1.0

	_elapsed += delta

	if _elapsed < 3.2:
		_process_beat1()
	elif _elapsed < 6.8:
		_process_beat2()
	elif _elapsed < 10.2:
		_process_beat3()
	elif _elapsed < 14.0:
		_process_beat4()
	elif _elapsed < 17.2:
		_process_beat5()
	else:
		_finish_intro(false)


func _process_beat1() -> void:
	if _active_beat != 1:
		_active_beat = 1
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_intro_timpani"):
			am.call("play_intro_timpani")
		_show_caption("SUBJECT: SUNLIT SQUARE.", "Calm. Orderly. Unprepared for winged journalism.")

	var t: float = clampf(_elapsed / 3.2, 0.0, 1.0)
	if camera_rig != null:
		var anchor: Vector3 = Vector3(6.5, 8.0, -39.5).lerp(Vector3(3.2, 11.2, -41.5), t)
		camera_rig.set_cinematic_pose(anchor, lerpf(-0.42, -0.18, t), deg_to_rad(lerpf(12.0, 6.0, t)), lerpf(11.5, 9.2, t), lerpf(48.0, 42.0, t), t < 0.02)


func _process_beat2() -> void:
	if _active_beat != 2:
		_active_beat = 2
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_intro_brass_swell"):
			am.call("play_intro_brass_swell")
		_set_speedlines(0.42)
		_show_caption("OBSERVATION SUBJECT #01.", "Crowned. Alert. Mildly opportunistic.")

	var local_t: float = clampf((_elapsed - 3.2) / 3.6, 0.0, 1.0)

	if _elapsed < 5.6:
		# Dramatic heroic squint + cape/scarf whip
		if pigeon != null:
			pigeon.set_cinematic_hero_pose(_balcony_spawn, 0.0, false, 0.0, 2.8, 0.0, sin(_elapsed * 2.0) * 0.10, 1.0, false)
		if camera_rig != null:
			var yaw2: float = lerpf(PI + 0.58, PI - 0.16, minf(1.0, local_t * 1.4))
			camera_rig.set_cinematic_pose(_balcony_spawn + Vector3(0.0, 0.48, 0.0), yaw2, deg_to_rad(8.0), 1.68, 48.0, local_t < 0.03)
	else:
		# 5.6s Comedy Undercut: music hard-cut + goofy head-tilt + double blink + "*coo.*"
		if not _did_b2_cut:
			_did_b2_cut = true
			var am := get_node_or_null("/root/AudioManager")
			if am != null and am.has_method("cut_for_comedy_beat"):
				am.call("cut_for_comedy_beat")
			_set_speedlines(0.0)
			_caption_panel.visible = false
		if not _did_b2_blink1 and _elapsed >= 5.72:
			_did_b2_blink1 = true
			if pigeon != null:
				pigeon.trigger_cinematic_blink()
		if not _did_b2_blink2 and _elapsed >= 5.95:
			_did_b2_blink2 = true
			if pigeon != null:
				pigeon.trigger_cinematic_blink()
		if not _did_b2_coo and _elapsed >= 6.08:
			_did_b2_coo = true
			var am := get_node_or_null("/root/AudioManager")
			if am != null and am.has_method("play_intro_coo"):
				am.call("play_intro_coo")
			_coo_bubble.visible = true
			_coo_bubble.pivot_offset = _coo_bubble.size * 0.5
			_coo_bubble.scale = Vector2(0.3, 0.3)
			var ctw: Tween = create_tween()
			ctw.tween_property(_coo_bubble, "scale", Vector2(1.16, 1.16), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			ctw.tween_property(_coo_bubble, "scale", Vector2.ONE, 0.10)
			_ui_tweens.append(ctw)

		if pigeon != null:
			pigeon.set_cinematic_hero_pose(_balcony_spawn, 0.0, false, 0.0, 0.4, 0.42, 0.25, -0.5, false)
		if camera_rig != null:
			camera_rig.set_cinematic_pose(_balcony_spawn + Vector3(0.0, 0.50, 0.0), PI - 0.12, deg_to_rad(-2.0), 1.52, 44.0, false)


func _process_beat3() -> void:
	if _active_beat != 3:
		_active_beat = 3
		_coo_bubble.visible = false
		_preview_env.visible = true
		_preview_env.global_position = Vector3(2.2, 4.15, 5.2)
		_show_caption("CLASSIFIED DISPATCH.", "Strictly confidential. Entirely fabricated.")
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_intro_whoosh"):
			am.call("play_intro_whoosh")

	var t: float = clampf((_elapsed - 6.8) / 3.4, 0.0, 1.0)
	var swoop_pos: Vector3 = _balcony_spawn.lerp(Vector3(0.0, 4.25, 2.8), minf(1.0, t * 1.45))
	if t > 0.65:
		var bank_t: float = (t - 0.65) / 0.35
		swoop_pos = Vector3(0.0, 4.25, 2.8).lerp(Vector3(-2.4, 4.55, -2.5), bank_t)

	if not _did_b3_snatch and t >= 0.40:
		_did_b3_snatch = true
		_in_slowmo = true
		_real_slowmo_elapsed = 0.0
		Engine.time_scale = 0.45
		_preview_env.visible = false
		_set_speedlines(0.36)
		if pigeon != null:
			pigeon.set_letters(1)
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_intro_coo"):
			am.call("play_intro_coo")

	if _preview_env.visible:
		_preview_env.global_position = Vector3(2.2, 4.15, 5.2).lerp(Vector3(0.0, 4.20, 4.2), minf(1.0, t * 2.3))
		_preview_env.rotation.y += 0.04
		_preview_env.rotation.z = sin(_elapsed * 6.0) * 0.16

	if pigeon != null:
		var flap: float = sin(_elapsed * 16.0) * 0.76
		pigeon.set_cinematic_hero_pose(swoop_pos, 0.28 if t > 0.65 else 0.0, true, flap, 2.5, 0.0, 0.0, 0.5, true)
	if camera_rig != null:
		camera_rig.set_cinematic_pose(swoop_pos + Vector3(0.0, 0.35, 0.0), lerpf(0.42, -0.35, t), deg_to_rad(-10.0), 2.85, 56.0, t < 0.03)


func _process_beat4() -> void:
	if _active_beat != 4:
		_active_beat = 4
		_in_slowmo = false
		Engine.time_scale = 1.0
		_preview_env.visible = false
		_set_speedlines(0.0)
		_show_caption("CIVIC RESPONSE: INSTANT.", "Zero feathers ruffled. Maximum administrative panic.")

	if _elapsed < 12.1:
		# Cut 4a: Bench Reader shocked "..HE SAID WHAT?!"
		var reader_pos: Vector3 = _bench_reader.global_position if _bench_reader != null else Vector3(21.1, 0.0, 4.0)
		var reader_yaw: float = _bench_reader.rotation.y if _bench_reader != null else -PI * 0.5
		if not _did_b4a_impact and _elapsed >= 10.65:
			_did_b4a_impact = true
			var am := get_node_or_null("/root/AudioManager")
			if am != null and am.has_method("play_intro_bloop"):
				am.call("play_intro_bloop")
			if _bench_reader != null:
				_bench_reader._play_shock_hop()
				if _bench_reader._sweatdrop != null:
					_bench_reader._sweatdrop.visible = true
				if _bench_reader._bubble != null:
					_bench_reader._bubble.pop_line("Wait—did a pigeon write this?!", 1.5)
		if camera_rig != null:
			camera_rig.set_cinematic_pose(reader_pos + Vector3(0.0, 1.25, 0.0), reader_yaw + PI + 0.32, deg_to_rad(-8.0), 3.1, 50.0, _elapsed < 10.26)
	else:
		# Cut 4b: Town Hall Mayor Hat Boing!
		var mayor_pos: Vector3 = _mayor.global_position if _mayor != null else Vector3(0.0, 0.24, -34.2)
		if not _did_b4b_boing and _elapsed >= 12.55:
			_did_b4b_boing = true
			var am := get_node_or_null("/root/AudioManager")
			if am != null and am.has_method("play_intro_boing"):
				am.call("play_intro_boing")
			if _mayor != null:
				_mayor._play_shock_hop()
				if _mayor._hat_pivot != null:
					var htw: Tween = create_tween()
					htw.tween_property(_mayor._hat_pivot, "position:y", _mayor._hat_base_pos.y + 0.58, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
					htw.tween_property(_mayor._hat_pivot, "position:y", _mayor._hat_base_pos.y, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
					_ui_tweens.append(htw)
				if _mayor._bubble != null:
					_mayor._bubble.pop_line("I deny everything formally!", 1.6)
		if camera_rig != null:
			camera_rig.set_cinematic_pose(mayor_pos + Vector3(0.0, 1.50, 0.0), 0.24, deg_to_rad(-9.0), 3.25, 50.0, _elapsed < 12.16)


func _process_beat5() -> void:
	if _active_beat != 5:
		_active_beat = 5
		_caption_panel.visible = false
		_set_speedlines(0.45)
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_intro_fanfare"):
			am.call("play_intro_fanfare")
		if pigeon != null:
			pigeon.set_letters(3)

	var t: float = clampf((_elapsed - 14.0) / 3.2, 0.0, 1.0)
	if not _did_b5_title and _elapsed >= 14.22:
		_did_b5_title = true
		_title_slam.visible = true
		_title_slam.pivot_offset = _title_slam.size * 0.5
		_title_slam.scale = Vector2(1.42, 1.42)
		var ttw: Tween = create_tween()
		ttw.tween_property(_title_slam, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_ui_tweens.append(ttw)

	if not _did_b5_bars_out and _elapsed >= 16.2:
		_did_b5_bars_out = true
		_set_speedlines(0.0)
		var btw: Tween = create_tween()
		btw.set_parallel(true)
		btw.tween_property(_top_bar, "offset_bottom", 0.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		btw.tween_property(_bot_bar, "offset_top", 0.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		btw.tween_property(_title_slam, "modulate:a", 0.0, 0.50)
		_ui_tweens.append(btw)

	var fly_pos: Vector3 = Vector3(2.8, 9.2, -16.0).lerp(Vector3(0.0, 4.3, 6.2), t * t * (3.0 - 2.0 * t))
	if pigeon != null:
		pigeon.set_cinematic_hero_pose(fly_pos, lerpf(0.45, 0.0, t), true, sin(_elapsed * 14.0) * 0.65, 2.2, 0.0, 0.0, 0.0, true)
	if camera_rig != null:
		camera_rig.set_cinematic_pose(fly_pos + Vector3(0.0, 0.85, 0.0), lerpf(0.55, 0.0, t), deg_to_rad(lerpf(-10.0, -16.0, t)), lerpf(4.0, 4.2, t), lerpf(62.0, 69.0, t), t < 0.02)


func _show_caption(main_txt: String, sub_txt: String) -> void:
	_cap_main.text = main_txt
	_cap_sub.text = sub_txt
	_caption_panel.visible = true
	_caption_panel.pivot_offset = _caption_panel.size * 0.5
	_caption_panel.scale = Vector2(0.84, 0.84)
	var tw: Tween = create_tween()
	tw.tween_property(_caption_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_ui_tweens.append(tw)


func _set_speedlines(val: float) -> void:
	if _speed_mat != null:
		_speed_mat.set_shader_parameter("intensity", clampf(val, 0.0, 1.0))


func _kill_ui_tweens() -> void:
	for tw: Tween in _ui_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_ui_tweens.clear()


func _hide_all_overlays() -> void:
	_set_speedlines(0.0)
	if _top_bar != null:
		_top_bar.visible = false
	if _bot_bar != null:
		_bot_bar.visible = false
	if _caption_panel != null:
		_caption_panel.visible = false
	if _coo_bubble != null:
		_coo_bubble.visible = false
	if _title_slam != null:
		_title_slam.visible = false
		_title_slam.modulate.a = 1.0
	if _skip_btn != null:
		_skip_btn.visible = false
	if _preview_env != null:
		_preview_env.visible = false


func _finish_intro(was_skipped: bool) -> void:
	is_playing = false
	_in_slowmo = false
	Engine.time_scale = 1.0
	get_tree().paused = false
	_kill_ui_tweens()
	_hide_all_overlays()

	if was_skipped:
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("stop_all_cinematic_audio"):
			am.call("stop_all_cinematic_audio")

	# Strict zero-side-effect cleanup of previewed actors & transient bubbles
	if _bench_reader != null and is_instance_valid(_bench_reader):
		_bench_reader.reset_citizen_for_run()
	if _mayor != null and is_instance_valid(_mayor):
		_mayor.reset_citizen_for_run()
	if city_director != null:
		city_director.reset_for_intro()
	ComicBubble3D.clear_all_bubbles()

	var save_mgr := get_node_or_null("/root/SaveManager")
	if save_mgr != null and save_mgr.has_method("set_setting"):
		save_mgr.call("set_setting", "intro_seen", true)

	intro_completed.emit(was_skipped)
