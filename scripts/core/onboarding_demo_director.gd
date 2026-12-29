class_name OnboardingDemoDirector
extends CanvasLayer

# Complete 6-Step Guided Flight Briefing (01 -> 06 including 03 Dive [SHIFT])
# plus 100% Opaque Animated Skip Transition Curtain (alpha = 1.0 Dark Navy).
# ZERO scoring or points math is ever shown inside onboarding!

signal demo_completed()
signal demo_skipped()

enum Step {
	NONE = -1,
	BRIEFING_CARD = 0,
	STEP_01_MOVE = 1,
	STEP_02_FLY = 2,
	STEP_03_DIVE = 3,
	STEP_04_SWOOP = 4,
	STEP_05_DROP = 5,
	STEP_06_CHIRP = 6,
	COMPLETE_SWEEP = 7,
}

@export var pigeon: PlayerPigeon = null
@export var camera_rig: HeroCameraRig = null

@onready var _opaque_backdrop: ColorRect = $OpaqueStartBackdrop
@onready var _start_btn: Button = $OpaqueStartBackdrop/Center/BriefingCard/VBox/ActionRow/StartDemoBtn
@onready var _skip_start_btn: Button = $OpaqueStartBackdrop/Center/BriefingCard/VBox/ActionRow/SkipStartBtn
@onready var _local_stats_lbl: Label = $OpaqueStartBackdrop/Center/BriefingCard/VBox/LocalStatsLabel
@onready var _stepper_bar: PanelContainer = $StepperBar
@onready var _cue_lbl: Label = $StepperBar/VBox/CueRow/CueLabel
@onready var _skip_live_btn: Button = $SkipLiveBtn
@onready var _skip_curtain: ColorRect = $SkipCurtain
@onready var _scarf_streak: ColorRect = $SkipCurtain/ScarfStreak
@onready var _stamp_badge: PanelContainer = $SkipCurtain/Center/StampBadge

@onready var _step_tiles: Array[PanelContainer] = [
	$StepperBar/VBox/StepsRow/Step0,
	$StepperBar/VBox/StepsRow/Step1,
	$StepperBar/VBox/StepsRow/Step2,
	$StepperBar/VBox/StepsRow/Step3,
	$StepperBar/VBox/StepsRow/Step4,
	$StepperBar/VBox/StepsRow/Step5,
]
@onready var _step_checks: Array[TextureRect] = [
	$StepperBar/VBox/StepsRow/Step0/HBox/Check,
	$StepperBar/VBox/StepsRow/Step1/HBox/Check,
	$StepperBar/VBox/StepsRow/Step2/HBox/Check,
	$StepperBar/VBox/StepsRow/Step3/HBox/Check,
	$StepperBar/VBox/StepsRow/Step4/HBox/Check,
	$StepperBar/VBox/StepsRow/Step5/HBox/Check,
]
@onready var _step_labels: Array[Label] = [
	$StepperBar/VBox/StepsRow/Step0/HBox/Label,
	$StepperBar/VBox/StepsRow/Step1/HBox/Label,
	$StepperBar/VBox/StepsRow/Step2/HBox/Label,
	$StepperBar/VBox/StepsRow/Step3/HBox/Label,
	$StepperBar/VBox/StepsRow/Step4/HBox/Label,
	$StepperBar/VBox/StepsRow/Step5/HBox/Label,
]

var current_step: int = Step.NONE
var is_active: bool = false
var completed_steps: Array[bool] = [false, false, false, false, false, false]

var _start_pos: Vector3 = Vector3.ZERO
var _dive_held_acc: float = 0.0
var _advance_hold_timer: float = -1.0
var _pending_next_step: int = Step.NONE
var _curtain_tween: Tween = null
var _playing_curtain: bool = false

var _style_pending: StyleBoxFlat = null
var _style_active: StyleBoxFlat = null
var _style_done: StyleBoxFlat = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_tile_styles()
	_start_btn.pressed.connect(begin_step_01)
	_skip_start_btn.pressed.connect(skip_demo)
	_skip_live_btn.pressed.connect(skip_demo)
	var im: Node = get_node_or_null("/root/InputManager")
	if im != null and im.has_signal("input_device_changed"):
		im.connect("input_device_changed", func(_g: bool) -> void:
			_refresh_skip_labels()
			if is_active and current_step >= Step.STEP_01_MOVE and current_step <= Step.COMPLETE_SWEEP:
				_enter_step(current_step)
		)

	if get_parent() != null:
		if pigeon == null:
			pigeon = get_parent().get_node_or_null("PlayerPigeon") as PlayerPigeon
		if camera_rig == null:
			camera_rig = get_parent().get_node_or_null("HeroCameraRig") as HeroCameraRig


func _build_tile_styles() -> void:
	_style_pending = StyleBoxFlat.new()
	_style_pending.bg_color = Color(0.145, 0.212, 0.314, 1.0)
	_style_pending.border_color = Color(0.45, 0.54, 0.68, 0.45)
	_style_pending.set_border_width_all(1)
	_style_pending.set_corner_radius_all(8)
	_style_pending.content_margin_left = 8.0
	_style_pending.content_margin_right = 8.0
	_style_pending.content_margin_top = 6.0
	_style_pending.content_margin_bottom = 6.0

	_style_active = StyleBoxFlat.new()
	_style_active.bg_color = Color.html("#F5C542")
	_style_active.border_color = Color.html("#B45309")
	_style_active.border_width_bottom = 3
	_style_active.set_corner_radius_all(8)
	_style_active.content_margin_left = 8.0
	_style_active.content_margin_right = 8.0
	_style_active.content_margin_top = 6.0
	_style_active.content_margin_bottom = 6.0

	_style_done = StyleBoxFlat.new()
	_style_done.bg_color = Color.html("#4ADE80")
	_style_done.border_color = Color.html("#15803D")
	_style_done.border_width_bottom = 3
	_style_done.set_corner_radius_all(8)
	_style_done.content_margin_left = 8.0
	_style_done.content_margin_right = 8.0
	_style_done.content_margin_top = 6.0
	_style_done.content_margin_bottom = 6.0


func open_briefing() -> void:
	is_active = true
	current_step = Step.BRIEFING_CARD
	_advance_hold_timer = -1.0
	_dive_held_acc = 0.0
	for i: int in range(6):
		completed_steps[i] = false
	visible = true
	_opaque_backdrop.visible = true
	_stepper_bar.visible = false
	_skip_live_btn.visible = false
	_skip_curtain.visible = false
	_refresh_local_stats_label()
	if pigeon != null:
		pigeon.controls_locked = true
	_refresh_skip_labels()
	var gm_b: Node = get_parent().get_node_or_null("GameManager") if get_parent() != null else null
	if gm_b != null and gm_b.has_method("sync_mouse_mode"):
		gm_b.call("sync_mouse_mode")
	var card_btns: Array[Control] = [_start_btn, _skip_start_btn]
	var im_b: Node = get_node_or_null("/root/InputManager")
	if im_b != null and im_b.has_method("wire_focus_chain"):
		im_b.call("wire_focus_chain", card_btns, true, true)
	if _start_btn != null:
		_start_btn.grab_focus()


func _refresh_skip_labels() -> void:
	if _skip_start_btn != null and _skip_start_btn.has_method("set_hero_label"):
		_skip_start_btn.call("set_hero_label", "Skip All")
	if _skip_live_btn != null and _skip_live_btn.has_method("set_hero_label"):
		_skip_live_btn.call("set_hero_label", "Skip Demo")


func _refresh_local_stats_label() -> void:
	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	var comp: int = 0
	var skip: int = 0
	if save_mgr != null and save_mgr.has_method("get_career_stats"):
		var st: Dictionary = save_mgr.call("get_career_stats") as Dictionary
		comp = int(st.get("demo_completed_count", 0))
		skip = int(st.get("demo_skipped_count", 0))
	_local_stats_lbl.text = "Completed on this PC: %d  •  Skipped on this PC: %d" % [comp, skip]


func begin_step_01() -> void:
	is_active = true
	for i: int in range(6):
		completed_steps[i] = false
	visible = true
	_opaque_backdrop.visible = false
	_skip_curtain.visible = false
	_stepper_bar.visible = true
	_skip_live_btn.visible = true
	if pigeon != null:
		pigeon.reset_for_gameplay(Vector3(0.0, 3.24, 10.6), 3)
		pigeon.controls_locked = false
		_start_pos = pigeon.global_position
		_connect_pigeon_signals()
	if camera_rig != null:
		camera_rig.refresh_settings()
		camera_rig.start_smooth_handoff(0.25)
	var gm_s: Node = get_parent().get_node_or_null("GameManager") if get_parent() != null else null
	if gm_s != null and gm_s.has_method("sync_mouse_mode"):
		gm_s.call("sync_mouse_mode")
	_enter_step(Step.STEP_01_MOVE)


func _connect_pigeon_signals() -> void:
	if pigeon == null:
		return
	if not pigeon.player_took_off.is_connected(_on_pigeon_took_off):
		pigeon.player_took_off.connect(_on_pigeon_took_off)
	if not pigeon.swoop_tease_triggered.is_connected(_on_pigeon_swoop):
		pigeon.swoop_tease_triggered.connect(_on_pigeon_swoop)
	if not pigeon.action_drop_triggered.is_connected(_on_pigeon_drop):
		pigeon.action_drop_triggered.connect(_on_pigeon_drop)
	if not pigeon.taunt_chirp_triggered.is_connected(_on_pigeon_chirp):
		pigeon.taunt_chirp_triggered.connect(_on_pigeon_chirp)


func _enter_step(step_id: int) -> void:
	current_step = step_id
	_advance_hold_timer = -1.0
	_dive_held_acc = 0.0
	_refresh_stepper_visuals()
	var im: Node = get_node_or_null("/root/InputManager")
	var mv_p: String = String(im.call("prompt", "move")) if im != null else "[W A S D]"
	var fl_p: String = String(im.call("prompt", "fly")) if im != null else "[SPACE]"
	var dv_p: String = String(im.call("prompt", "dive")) if im != null else "[SHIFT]"
	var sw_p: String = String(im.call("prompt", "swoop")) if im != null else "[F / RMB]"
	var dr_p: String = String(im.call("prompt", "drop")) if im != null else "[Click / E]"
	var hv_p: String = String(im.call("prompt", "hover")) if im != null else "[Q]"
	var ch_p: String = String(im.call("prompt", "chirp")) if im != null else "[C]"
	match step_id:
		Step.STEP_01_MOVE:
			if pigeon != null:
				_start_pos = pigeon.global_position
			_cue_lbl.text = "Step 01 — Use %s to stride forward." % mv_p
		Step.STEP_02_FLY:
			_cue_lbl.text = "Step 02 — Hold %s to take flight." % fl_p
		Step.STEP_03_DIVE:
			_cue_lbl.text = "Step 03 — Hold %s mid-air to dive! Pull up to surge forward." % dv_p
		Step.STEP_04_SWOOP:
			_cue_lbl.text = "Step 04 — Press %s to swoop." % sw_p
		Step.STEP_05_DROP:
			_cue_lbl.text = "Step 05 — Press %s to drop a rumour. (Tip: Hold %s to hover aim)" % [dr_p, hv_p]
		Step.STEP_06_CHIRP:
			_cue_lbl.text = "Step 06 — Press %s for a deadpan taunt chirp." % ch_p
		Step.COMPLETE_SWEEP:
			_cue_lbl.text = "Briefing Complete — 6 / 6. Commencing Chaos in Sunlit Old Town."


func _refresh_stepper_visuals() -> void:
	for i: int in range(6):
		var done: bool = completed_steps[i]
		var active: bool = (current_step == i + 1)
		_step_checks[i].visible = done
		_step_tiles[i].add_theme_stylebox_override("panel", _style_done if done else (_style_active if active else _style_pending))
		_step_labels[i].add_theme_color_override("font_color", Color.html("#064E3B") if done else (Color.html("#182436") if active else Color.html("#CBD5E1")))


func _complete_step(idx: int, next_step: int) -> void:
	if idx < 0 or idx >= 6 or completed_steps[idx]:
		return
	completed_steps[idx] = true
	_refresh_stepper_visuals()
	if idx != 1 and idx != 2:
		var am: Node = get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_demo_check"):
			am.call("play_demo_check")
	_advance_hold_timer = 0.60
	_pending_next_step = next_step


func _process(delta: float) -> void:
	if not is_active:
		return
	if _advance_hold_timer > 0.0:
		_advance_hold_timer -= delta
		if _advance_hold_timer <= 0.0:
			_advance_hold_timer = -1.0
			if _pending_next_step == Step.COMPLETE_SWEEP:
				_enter_step(Step.COMPLETE_SWEEP)
				_finish_demo()
			else:
				_enter_step(_pending_next_step)
		return

	if current_step == Step.STEP_01_MOVE and pigeon != null:
		var flat_d: Vector2 = Vector2(pigeon.global_position.x - _start_pos.x, pigeon.global_position.z - _start_pos.z)
		if flat_d.length() >= 1.8:
			_complete_step(0, Step.STEP_02_FLY)
	elif current_step == Step.STEP_02_FLY and pigeon != null:
		if pigeon.current_state != PlayerPigeon.State.GROUND_WALK and pigeon.global_position.y >= 1.5:
			_complete_step(1, Step.STEP_03_DIVE)
	elif current_step == Step.STEP_03_DIVE and pigeon != null:
		if pigeon.is_diving_fast():
			_dive_held_acc += delta
		if _dive_held_acc >= 0.22 or pigeon.is_dive_surging():
			_complete_step(2, Step.STEP_04_SWOOP)


func _on_pigeon_took_off() -> void:
	if is_active and current_step == Step.STEP_02_FLY and _advance_hold_timer < 0.0:
		_complete_step(1, Step.STEP_03_DIVE)


func _on_pigeon_swoop() -> void:
	if is_active and current_step == Step.STEP_04_SWOOP and _advance_hold_timer < 0.0:
		_complete_step(3, Step.STEP_05_DROP)


func _on_pigeon_drop(_o: Vector3, _r: Vector3, _g: bool) -> void:
	if is_active and current_step == Step.STEP_05_DROP and _advance_hold_timer < 0.0:
		_complete_step(4, Step.STEP_06_CHIRP)


func _on_pigeon_chirp(_o: Vector3) -> void:
	if is_active and current_step == Step.STEP_06_CHIRP and _advance_hold_timer < 0.0:
		_complete_step(5, Step.COMPLETE_SWEEP)


func _input(event: InputEvent) -> void:
	if not is_active:
		return
	if event.is_action_pressed("ui_skip_intro"):
		get_viewport().set_input_as_handled()
		skip_demo()


func _finish_demo() -> void:
	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	if save_mgr != null:
		if save_mgr.has_method("record_demo_choice"):
			save_mgr.call("record_demo_choice", "completed")
		if save_mgr.has_method("set_setting"):
			save_mgr.call("set_setting", "intro_seen", true)
	is_active = false
	current_step = Step.NONE
	visible = false
	_opaque_backdrop.visible = false
	_stepper_bar.visible = false
	_skip_live_btn.visible = false
	demo_completed.emit()


func skip_demo() -> void:
	if not is_active:
		return
	is_active = false
	current_step = Step.NONE
	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	if save_mgr != null:
		if save_mgr.has_method("record_demo_choice"):
			save_mgr.call("record_demo_choice", "skipped")
		if save_mgr.has_method("set_setting"):
			save_mgr.call("set_setting", "intro_seen", true)
	play_skip_curtain_wipe(func() -> void:
		_opaque_backdrop.visible = false
		_stepper_bar.visible = false
		_skip_live_btn.visible = false
		demo_skipped.emit()
	)


func play_skip_curtain_wipe(on_mid_reset: Callable) -> void:
	if _curtain_tween != null and _curtain_tween.is_valid():
		_curtain_tween.kill()
	_playing_curtain = true
	visible = true
	_opaque_backdrop.visible = false
	_stepper_bar.visible = false
	_skip_live_btn.visible = false
	_skip_curtain.visible = true
	_skip_curtain.color = Color(0.094, 0.141, 0.212, 1.0)
	_skip_curtain.modulate.a = 1.0

	var vp_w: float = get_viewport().get_visible_rect().size.x if get_viewport() != null else 1280.0
	_scarf_streak.offset_left = -420.0
	_scarf_streak.offset_right = -20.0
	_stamp_badge.pivot_offset = _stamp_badge.size * 0.5
	_stamp_badge.scale = Vector2(1.35, 1.35)
	_stamp_badge.modulate.a = 0.0

	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_stamp_whoosh"):
		am.call("play_stamp_whoosh")

	_curtain_tween = create_tween()
	_curtain_tween.set_parallel(true)
	_curtain_tween.tween_property(_scarf_streak, "offset_left", vp_w + 40.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_curtain_tween.tween_property(_scarf_streak, "offset_right", vp_w + 440.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_curtain_tween.tween_property(_stamp_badge, "modulate:a", 1.0, 0.16)
	_curtain_tween.tween_property(_stamp_badge, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_curtain_tween.chain().tween_callback(on_mid_reset)
	_curtain_tween.tween_interval(0.18)
	_curtain_tween.tween_property(_skip_curtain, "modulate:a", 0.0, 0.26)
	_curtain_tween.tween_callback(func() -> void:
		_playing_curtain = false
		_skip_curtain.visible = false
		visible = false
	)


func close_immediate() -> void:
	if _playing_curtain:
		is_active = false
		current_step = Step.NONE
		_opaque_backdrop.visible = false
		_stepper_bar.visible = false
		_skip_live_btn.visible = false
		return
	if _curtain_tween != null and _curtain_tween.is_valid():
		_curtain_tween.kill()
	is_active = false
	current_step = Step.NONE
	visible = false
	_opaque_backdrop.visible = false
	_stepper_bar.visible = false
	_skip_live_btn.visible = false
	_skip_curtain.visible = false
