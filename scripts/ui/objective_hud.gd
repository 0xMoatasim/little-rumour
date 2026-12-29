class_name ObjectiveHUD
extends CanvasLayer

signal continue_to_level1_requested()
signal skip_tutorial_requested()
signal skip_all_basics_requested()
signal mini_demo_visibility_changed(is_vis: bool)
signal guide_requested()
signal points_requested()
signal pause_requested()

const CHEVRON_TEX: Texture2D = preload("res://assets/icons/icon_chevron.svg")

@onready var _gameplay_root: Control = $GameplayHUDRoot
@onready var _beacon_layer: Control = $GameplayHUDRoot/WorldBeaconLayer
@onready var _floating_score_layer: Control = $GameplayHUDRoot/FloatingScoreLayer
@onready var _intro_title: VBoxContainer = $IntroTitleCard
@onready var _skip_btn: Button = $SkipTutorialButton
@onready var _utility_row: HBoxContainer = $GameplayHUDRoot/UtilityRow
@onready var _guide_btn: Button = $GameplayHUDRoot/UtilityRow/GuideBtn
@onready var _points_btn: Button = $GameplayHUDRoot/UtilityRow/PointsBtn
@onready var _pause_btn: Button = $GameplayHUDRoot/UtilityRow/PauseBtn
@onready var _mini_demo: ControlsMiniDemo = $GameplayHUDRoot/ControlsMiniDemo

@onready var _top_bar: PanelContainer = $GameplayHUDRoot/TopCinemaBar
@onready var _header_text: RichTextLabel = $GameplayHUDRoot/TopCinemaBar/HBox/HeaderText
@onready var _buzz_badge: PanelContainer = $GameplayHUDRoot/TopCinemaBar/HBox/BuzzBadge
@onready var _buzz_label: Label = $GameplayHUDRoot/TopCinemaBar/HBox/BuzzBadge/BuzzLabel
@onready var _badges_box: HBoxContainer = $GameplayHUDRoot/TopCinemaBar/HBox/Badges
@onready var _badges: Array[Label] = [
	$GameplayHUDRoot/TopCinemaBar/HBox/Badges/Badge0,
	$GameplayHUDRoot/TopCinemaBar/HBox/Badges/Badge1,
	$GameplayHUDRoot/TopCinemaBar/HBox/Badges/Badge2,
	$GameplayHUDRoot/TopCinemaBar/HBox/Badges/Badge3,
]

@onready var _mission_card: PanelContainer = $GameplayHUDRoot/MissionCard
@onready var _goal_spread: Label = $GameplayHUDRoot/MissionCard/VBox/GoalSpread
@onready var _goal_setpieces: Label = $GameplayHUDRoot/MissionCard/VBox/GoalSetPieces
@onready var _goal_mayor: Label = $GameplayHUDRoot/MissionCard/VBox/GoalMayor

@onready var _letter_pouch: PanelContainer = $GameplayHUDRoot/LetterPouch
@onready var _env_cards: Array[PanelContainer] = [
	$GameplayHUDRoot/LetterPouch/VBox/Row/Env0,
	$GameplayHUDRoot/LetterPouch/VBox/Row/Env1,
	$GameplayHUDRoot/LetterPouch/VBox/Row/Env2,
]
@onready var _env_icons: Array[TextureRect] = [
	$GameplayHUDRoot/LetterPouch/VBox/Row/Env0/Icon,
	$GameplayHUDRoot/LetterPouch/VBox/Row/Env1/Icon,
	$GameplayHUDRoot/LetterPouch/VBox/Row/Env2/Icon,
]
@onready var _pouch_status: Label = $GameplayHUDRoot/LetterPouch/VBox/Status

@onready var _context_chip: PanelContainer = $GameplayHUDRoot/ContextChip
@onready var _context_key: Label = $GameplayHUDRoot/ContextChip/HBox/KeyBadge/KeyText
@onready var _context_action: Label = $GameplayHUDRoot/ContextChip/HBox/ActionText

@onready var _combo_badge: PanelContainer = $GameplayHUDRoot/ComboBadge
@onready var _combo_label: Label = $GameplayHUDRoot/ComboBadge/ComboLabel

@onready var _active_prompt: PanelContainer = $ActiveStepPrompt
@onready var _wasd_cluster: Control = $ActiveStepPrompt/HBox/WasdCluster
@onready var _wasd_w_cap: PanelContainer = $ActiveStepPrompt/HBox/WasdCluster/WCap
@onready var _single_keycap: PanelContainer = $ActiveStepPrompt/HBox/SingleKeycap
@onready var _single_keycap_lbl: Label = $ActiveStepPrompt/HBox/SingleKeycap/KeyText
@onready var _second_keycap: PanelContainer = $ActiveStepPrompt/HBox/SecondKeycap
@onready var _second_keycap_lbl: Label = $ActiveStepPrompt/HBox/SecondKeycap/KeyText
@onready var _prompt_or_lbl: Label = $ActiveStepPrompt/HBox/OrLabel
@onready var _prompt_main_lbl: Label = $ActiveStepPrompt/HBox/TextCol/MainText
@onready var _prompt_sub_lbl: Label = $ActiveStepPrompt/HBox/TextCol/SubText

@onready var _bottom_strip: PanelContainer = $GameplayHUDRoot/BottomActionStrip
@onready var _bottom_text: RichTextLabel = $GameplayHUDRoot/BottomActionStrip/CenterText
@onready var _district_banner: PanelContainer = $GameplayHUDRoot/DistrictBanner
@onready var _district_label: Label = $GameplayHUDRoot/DistrictBanner/DistrictLabel

var _completed: Array[bool] = [false, false, false, false]
var _badge_labels: PackedStringArray = ["1. Fly", "2. Grab", "3. Drop", "4. Swoop"]
var _active_badge_index: int = 0
var _pulse_phase: float = 0.0
var _idle_boost: float = 0.0
var _free_roam_unlocked: bool = false
var _combo_timer: float = 0.0
var _last_context_msg: String = ""

var _style_env_full: StyleBoxFlat = null
var _style_env_empty: StyleBoxFlat = null
var _beacon_nodes: Array[PanelContainer] = []
var _beacon_labels: Array[Label] = []
var _edge_chevron_nodes: Array[Control] = []
var _edge_chevron_icons: Array[TextureRect] = []
var _edge_chevron_labels: Array[Label] = []
var _score_pop_pool: Array[Label] = []
var _score_pop_idx: int = 0
var _mini_demo_dismissed: bool = false
var _compass_bar: CompassBar = null
var _caption_panel: PanelContainer = null
var _caption_lbl: Label = null
var _caption_timer: float = 0.0
var _speedrun_lbl: Label = null
var _casebook_open: bool = false
var _casebook_btn: Button = null
var _casebook_stats_lbl: Label = null
var _wardrobe_btn: Button = null
var _wardrobe_drawer: PanelContainer = null
var _wardrobe_drawer_open: bool = false
var _wardrobe_drawer_btns: Dictionary = {}
var _wardrobe_auto_btn: CheckButton = null
var _wardrobe_tap_times: Array[float] = []
var _last_score_val: int = 0
var _last_chain_mult: float = 1.0
var _last_buzz_text: String = "Whispers: 0 | Buzz: 0%"
var _banner_queue: Array[Dictionary] = []
var _banner_active: bool = false
var _bottom_hint_timer: float = 0.0
var _bottom_hint_fading: bool = false

const FOOTER_COMPACT_BBCODE: String = "[center][b][color=#f5c542][WASD][/color][/b] Move   •   [b][color=#f5c542][SPACE][/color][/b] Fly   •   [b][color=#f5c542][SHIFT][/color][/b] Dive   •   [b][color=#f5c542][Q][/color][/b] Hover   •   [b][color=#f5c542][CLICK / E][/color][/b] Drop   •   [b][color=#f5c542][F / R-CLICK][/color][/b] Swoop   •   [b][color=#f5c542][C][/color][/b] Chirp   •   [b][color=#f5c542][ESC][/color][/b] Menu[/center]"
const FOOTER_GAMEPAD_BBCODE: String = "[center][b][color=#f5c542](L-STICK)[/color][/b] Move   •   [b][color=#f5c542](A)[/color][/b] Fly   •   [b][color=#f5c542](LT)[/color][/b] Dive   •   [b][color=#f5c542](LB)[/color][/b] Hover   •   [b][color=#f5c542](RT/X)[/color][/b] Drop   •   [b][color=#f5c542](B)[/color][/b] Swoop   •   [b][color=#f5c542](Y)[/color][/b] Chirp   •   [b][color=#f5c542](START)[/color][/b] Menu[/center]"


func _ready() -> void:
	_intro_title.visible = false
	_skip_btn.visible = false
	_top_bar.visible = false
	_active_prompt.visible = false
	_bottom_strip.visible = false
	_mission_card.visible = false
	_letter_pouch.visible = false
	_context_chip.visible = false
	_combo_badge.visible = false
	if _district_banner != null:
		_district_banner.visible = false
	if _wardrobe_drawer != null:
		_wardrobe_drawer.visible = false
	_wardrobe_drawer_open = false

	_skip_btn.pressed.connect(func() -> void: skip_tutorial_requested.emit())
	StorybookUIFX.attach_button_fx(_skip_btn, 1.03)
	if _guide_btn != null:
		_guide_btn.pressed.connect(func() -> void: guide_requested.emit())
		StorybookUIFX.attach_button_fx(_guide_btn, 1.03)
	if _points_btn != null:
		_points_btn.pressed.connect(func() -> void: points_requested.emit())
		StorybookUIFX.attach_button_fx(_points_btn, 1.03)
	if _pause_btn != null:
		_pause_btn.pressed.connect(func() -> void: pause_requested.emit())
		StorybookUIFX.attach_button_fx(_pause_btn, 1.03)
	if _bottom_strip != null:
		_bottom_strip.add_theme_stylebox_override("panel", StorybookUIFX.make_pill_panel(14, 0.55))
	if _mini_demo != null:
		_mini_demo.all_controls_tried.connect(_tuck_mini_demo)
		_mini_demo.close_requested.connect(_on_mini_demo_skipped)

	_header_text.bbcode_enabled = true
	_bottom_text.bbcode_enabled = true
	_bottom_text.text = FOOTER_COMPACT_BBCODE
	var im_h: Node = get_node_or_null("/root/InputManager")
	if im_h != null and im_h.has_signal("input_device_changed"):
		im_h.connect("input_device_changed", func(is_gp: bool) -> void:
			_bottom_text.text = FOOTER_GAMEPAD_BBCODE if is_gp else FOOTER_COMPACT_BBCODE
		)

	_build_pouch_styles()
	_build_beacon_and_chevron_pools()
	_build_score_pop_pool()
	_build_compass_and_accessibility_hud()
	_build_casebook_controls()
	_build_wardrobe_hud_controls()
	var am_cap: Node = get_node_or_null("/root/AudioManager")
	if am_cap != null and am_cap.has_signal("voice_caption_triggered"):
		am_cap.connect("voice_caption_triggered", func(txt: String) -> void:
			var sm_c: Node = get_node_or_null("/root/SaveManager")
			if sm_c != null and bool(sm_c.call("get_setting", "sound_captions_enabled", true)):
				show_sound_caption(txt)
		)
	reset_ui_for_intro()


func _build_pouch_styles() -> void:
	_style_env_full = StyleBoxFlat.new()
	_style_env_full.bg_color = Color.html("#F5C542")
	_style_env_full.border_color = Color.html("#B5801D")
	_style_env_full.border_width_bottom = 2
	_style_env_full.set_corner_radius_all(8)
	_style_env_full.content_margin_left = 8.0
	_style_env_full.content_margin_right = 8.0
	_style_env_full.content_margin_top = 4.0
	_style_env_full.content_margin_bottom = 4.0

	_style_env_empty = StyleBoxFlat.new()
	_style_env_empty.bg_color = Color(0.18, 0.24, 0.34, 0.85)
	_style_env_empty.border_color = Color(0.32, 0.40, 0.52, 0.75)
	_style_env_empty.set_border_width_all(1)
	_style_env_empty.set_corner_radius_all(8)
	_style_env_empty.content_margin_left = 8.0
	_style_env_empty.content_margin_right = 8.0
	_style_env_empty.content_margin_top = 4.0
	_style_env_empty.content_margin_bottom = 4.0


func _build_beacon_and_chevron_pools() -> void:
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.094, 0.141, 0.212, 0.90)
	panel_sb.border_color = Color(0.96, 0.65, 0.18, 0.92)
	panel_sb.set_border_width_all(2)
	panel_sb.set_corner_radius_all(10)
	panel_sb.content_margin_left = 9.0
	panel_sb.content_margin_right = 9.0
	panel_sb.content_margin_top = 3.0
	panel_sb.content_margin_bottom = 3.0

	for _i: int in range(5):
		var p := PanelContainer.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", panel_sb.duplicate())
		p.visible = false
		var lbl := Label.new()
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.32, 1.0))
		lbl.text = "TARGET"
		p.add_child(lbl)
		_beacon_layer.add_child(p)
		_beacon_nodes.append(p)
		_beacon_labels.append(lbl)

	# Sleek off-screen edge wayfinder chevrons (max 3 active)
	for _j: int in range(3):
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.visible = false
		var chev := TextureRect.new()
		chev.texture = CHEVRON_TEX
		chev.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		chev.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		chev.size = Vector2(22, 22)
		chev.pivot_offset = Vector2(11, 11)
		holder.add_child(chev)

		var tag := Label.new()
		tag.position = Vector2(26, 2)
		tag.add_theme_font_size_override("font_size", 14)
		tag.add_theme_color_override("font_color", Color.html("#FAF3E3"))
		tag.add_theme_color_override("font_outline_color", Color.html("#182436"))
		tag.add_theme_constant_override("outline_size", 4)
		holder.add_child(tag)

		_beacon_layer.add_child(holder)
		_edge_chevron_nodes.append(holder)
		_edge_chevron_icons.append(chev)
		_edge_chevron_labels.append(tag)


func _build_compass_and_accessibility_hud() -> void:
	if _gameplay_root == null:
		return
	# 1) Modern Rounded Top-Edge Compass Pill (cleanly left of UtilityRow so Casebook [B] never overlaps!)
	_compass_bar = CompassBar.new()
	_compass_bar.name = "TopCompassBar"
	_compass_bar.anchor_left = 0.5
	_compass_bar.anchor_right = 0.5
	_compass_bar.anchor_top = 0.0
	_compass_bar.anchor_bottom = 0.0
	_compass_bar.offset_left = -310.0
	_compass_bar.offset_right = -20.0
	_compass_bar.offset_top = 48.0
	_compass_bar.offset_bottom = 80.0
	_compass_bar.visible = false
	_gameplay_root.add_child(_compass_bar)

	# 2) Comic Sound Captions pill (Settings toggle, default ON)
	_caption_panel = PanelContainer.new()
	_caption_panel.name = "SoundCaptionPill"
	_caption_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_panel.anchor_left = 0.5
	_caption_panel.anchor_right = 0.5
	_caption_panel.anchor_top = 1.0
	_caption_panel.anchor_bottom = 1.0
	_caption_panel.offset_left = -96.0
	_caption_panel.offset_right = 96.0
	_caption_panel.offset_top = -104.0
	_caption_panel.offset_bottom = -74.0
	var cap_sb := StyleBoxFlat.new()
	cap_sb.bg_color = Color(0.08, 0.12, 0.19, 0.90)
	cap_sb.border_color = Color(0.96, 0.77, 0.26, 0.92)
	cap_sb.set_border_width_all(2)
	cap_sb.set_corner_radius_all(10)
	cap_sb.content_margin_left = 12.0
	cap_sb.content_margin_right = 12.0
	cap_sb.content_margin_top = 4.0
	cap_sb.content_margin_bottom = 4.0
	_caption_panel.add_theme_stylebox_override("panel", cap_sb)
	_caption_lbl = Label.new()
	_caption_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_lbl.add_theme_font_size_override("font_size", 15)
	_caption_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.36, 1.0))
	_caption_panel.add_child(_caption_lbl)
	_caption_panel.visible = false
	_gameplay_root.add_child(_caption_panel)

	# 3) Optional Speedrun Timer (Settings toggle, default OFF)
	_speedrun_lbl = Label.new()
	_speedrun_lbl.name = "SpeedrunTimerLabel"
	_speedrun_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speedrun_lbl.anchor_left = 0.5
	_speedrun_lbl.anchor_right = 0.5
	_speedrun_lbl.anchor_top = 0.0
	_speedrun_lbl.anchor_bottom = 0.0
	_speedrun_lbl.offset_left = -160.0
	_speedrun_lbl.offset_right = 160.0
	_speedrun_lbl.offset_top = 72.0
	_speedrun_lbl.offset_bottom = 90.0
	_speedrun_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speedrun_lbl.add_theme_font_size_override("font_size", 12)
	_speedrun_lbl.add_theme_color_override("font_color", Color(0.98, 0.95, 0.82, 0.92))
	_speedrun_lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.12, 0.19, 1.0))
	_speedrun_lbl.add_theme_constant_override("outline_size", 3)
	_speedrun_lbl.visible = false
	_gameplay_root.add_child(_speedrun_lbl)


func update_compass(cam_yaw_rad: float, markers: Array[Dictionary]) -> void:
	if _compass_bar == null:
		return
	var show_c: bool = _free_roam_unlocked and _gameplay_root != null and _gameplay_root.visible
	_compass_bar.visible = show_c
	if show_c:
		_compass_bar.update_compass(cam_yaw_rad, markers)


func update_speedrun_timer(elapsed_sec: float) -> void:
	if _speedrun_lbl == null:
		return
	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	var opt_on: bool = false
	if save_mgr != null and save_mgr.has_method("get_setting"):
		opt_on = bool(save_mgr.call("get_setting", "speedrun_timer_enabled", false))
	_speedrun_lbl.visible = opt_on and _free_roam_unlocked and _gameplay_root != null and _gameplay_root.visible
	if _speedrun_lbl.visible:
		var mins: int = int(elapsed_sec) / 60
		var secs: float = fmod(elapsed_sec, 60.0)
		_speedrun_lbl.text = "%d:%04.1f" % [mins, secs]


func show_sound_caption(caption_txt: String) -> void:
	if _caption_panel == null or _caption_lbl == null:
		return
	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	var opt_on: bool = false
	if save_mgr != null and save_mgr.has_method("get_setting"):
		opt_on = bool(save_mgr.call("get_setting", "sound_captions_enabled", true))
	if not opt_on or not _free_roam_unlocked:
		return
	_caption_lbl.text = caption_txt
	_caption_panel.visible = true
	_caption_panel.modulate.a = 1.0
	_caption_timer = 1.15


func _build_score_pop_pool() -> void:
	if _floating_score_layer == null:
		return
	for _i: int in range(8):
		var lbl := Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.visible = false
		lbl.add_theme_font_size_override("font_size", 18)
		lbl.add_theme_color_override("font_color", Color.html("#F5C542"))
		lbl.add_theme_color_override("font_outline_color", Color.html("#182436"))
		lbl.add_theme_constant_override("outline_size", 5)
		_floating_score_layer.add_child(lbl)
		_score_pop_pool.append(lbl)


func spawn_floating_score(world_pos: Vector3, cam: Camera3D, txt: String, col: Color = Color.html("#F5C542")) -> void:
	if cam == null or _score_pop_pool.is_empty():
		return
	if cam.is_position_behind(world_pos):
		return
	var sp: Vector2 = cam.unproject_position(world_pos)
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if sp.x < 16.0 or sp.x > vp.x - 120.0 or sp.y < 52.0 or sp.y > vp.y - 64.0:
		return
	var lbl: Label = _score_pop_pool[_score_pop_idx]
	_score_pop_idx = (_score_pop_idx + 1) % _score_pop_pool.size()
	lbl.text = txt
	lbl.add_theme_color_override("font_color", col)
	lbl.position = sp - Vector2(40.0, 16.0)
	lbl.modulate.a = 1.0
	lbl.scale = Vector2(0.75, 0.75)
	lbl.visible = true
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 44.0, 0.90).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector2(1.12, 1.12), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(lbl, "modulate:a", 0.0, 0.32)
	tw.tween_callback(func() -> void: lbl.visible = false)


func _process(delta: float) -> void:
	_pulse_phase += delta * (4.2 + _idle_boost * 2.5)
	_idle_boost = maxf(0.0, _idle_boost - delta * 0.45)

	if _skip_btn.visible:
		_skip_btn.pivot_offset = _skip_btn.size * 0.5
		var s_pulse: float = 1.0 + sin(_pulse_phase * 1.15) * 0.03
		_skip_btn.scale = Vector2(s_pulse, s_pulse)

	if _combo_badge.visible and _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_combo_badge.visible = false

	if _caption_panel != null and _caption_panel.visible and _caption_timer > 0.0:
		_caption_timer -= delta
		if _caption_timer <= 0.25:
			_caption_panel.modulate.a = clampf(_caption_timer / 0.25, 0.0, 1.0)
		if _caption_timer <= 0.0:
			_caption_panel.visible = false

	# Auto-fade non-essential control hint strip smoothly after a few seconds of flying
	if _free_roam_unlocked and _bottom_strip != null and _bottom_strip.visible:
		_bottom_hint_timer += delta
		if _bottom_hint_timer >= 7.0:
			if not _bottom_hint_fading:
				_bottom_hint_fading = true
			_bottom_strip.modulate.a = maxf(0.0, _bottom_strip.modulate.a - delta * 1.1)
			if _bottom_strip.modulate.a <= 0.01:
				_bottom_strip.visible = false
				_bottom_strip.modulate.a = 1.0
				_bottom_hint_fading = false
				_bottom_hint_timer = 0.0
	elif _bottom_strip != null and not _bottom_strip.visible:
		_bottom_hint_timer = 0.0
		_bottom_hint_fading = false

	if _active_prompt.visible:
		var bounce: float = absf(sin(_pulse_phase)) * (3.0 + _idle_boost * 4.0)
		var sc: float = 1.0 + sin(_pulse_phase * 2.0) * (0.04 + _idle_boost * 0.05)
		if _wasd_cluster.visible and _wasd_w_cap != null:
			_wasd_w_cap.pivot_offset = _wasd_w_cap.size * 0.5
			_wasd_w_cap.scale = Vector2(sc, sc)
			_wasd_w_cap.position.y = -bounce * 0.7
		if _single_keycap.visible:
			_single_keycap.pivot_offset = _single_keycap.size * 0.5
			_single_keycap.scale = Vector2(sc, sc)
		if _second_keycap.visible:
			_second_keycap.pivot_offset = _second_keycap.size * 0.5
			_second_keycap.scale = Vector2(sc, sc)


func reset_ui_for_intro() -> void:
	_free_roam_unlocked = false
	_active_badge_index = 0
	for i: int in range(_completed.size()):
		_completed[i] = false
		_refresh_badge(i)
	if _gameplay_root != null:
		_gameplay_root.visible = false
	_top_bar.visible = false
	_badges_box.visible = true
	_active_prompt.visible = false
	_bottom_strip.visible = false
	_bottom_text.text = FOOTER_COMPACT_BBCODE
	_intro_title.visible = false
	_skip_btn.visible = false
	_mission_card.visible = false
	_letter_pouch.visible = false
	_context_chip.visible = false
	_combo_badge.visible = false
	if _compass_bar != null:
		_compass_bar.visible = false
	if _caption_panel != null:
		_caption_panel.visible = false
	if _speedrun_lbl != null:
		_speedrun_lbl.visible = false
	if _utility_row != null:
		_utility_row.visible = false
	if _mini_demo != null:
		_mini_demo.visible = false
		_mini_demo.reset_learned()
	_mini_demo_dismissed = false
	for sp: Label in _score_pop_pool:
		sp.visible = false
	for b: PanelContainer in _beacon_nodes:
		b.visible = false
	for c: Control in _edge_chevron_nodes:
		c.visible = false
	if _buzz_badge != null:
		_buzz_badge.visible = false
	if _district_banner != null:
		_district_banner.visible = false
	if _wardrobe_drawer != null:
		_wardrobe_drawer.visible = false
	_wardrobe_drawer_open = false


func is_mini_demo_visible() -> bool:
	return _mini_demo != null and _mini_demo.visible


func _on_mini_demo_skipped() -> void:
	_tuck_mini_demo()
	skip_all_basics_requested.emit()


func _tuck_mini_demo() -> void:
	_mini_demo_dismissed = true
	if _mini_demo == null or not _mini_demo.visible:
		return
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(_mini_demo, "modulate:a", 0.0, 0.24)
	tw.tween_property(_mini_demo, "scale", Vector2(0.85, 0.85), 0.24)
	tw.chain().tween_callback(func() -> void:
		_mini_demo.visible = false
		_mini_demo.modulate.a = 1.0
		_mini_demo.scale = Vector2.ONE
		mini_demo_visibility_changed.emit(false)
	)


func show_mini_demo(show_now: bool) -> void:
	if _mini_demo == null:
		return
	if show_now:
		_mini_demo_dismissed = false
		_mini_demo.reset_learned()
		_mini_demo.modulate.a = 1.0
		_mini_demo.scale = Vector2.ONE
		_mini_demo.visible = true
		mini_demo_visibility_changed.emit(true)
	else:
		_mini_demo.visible = false
		mini_demo_visibility_changed.emit(false)


func _build_casebook_controls() -> void:
	if _utility_row != null:
		_casebook_btn = Button.new()
		_casebook_btn.name = "CasebookBtn"
		_casebook_btn.text = "Casebook [B]"
		_casebook_btn.tooltip_text = "Toggle Casebook dossier, Score, Whispers & Buzz [B]"
		_casebook_btn.add_theme_font_size_override("font_size", 12)
		_casebook_btn.focus_mode = Control.FOCUS_NONE
		_casebook_btn.pressed.connect(toggle_casebook)
		StorybookUIFX.style_navy_button(_casebook_btn, false, 12)
		StorybookUIFX.attach_button_fx(_casebook_btn, 1.03)
		_utility_row.add_child(_casebook_btn)
		_utility_row.move_child(_casebook_btn, 0)
	if _mission_card != null:
		var vbox: VBoxContainer = _mission_card.get_node_or_null("VBox") as VBoxContainer
		if vbox != null:
			_casebook_stats_lbl = Label.new()
			_casebook_stats_lbl.name = "CasebookStats"
			_casebook_stats_lbl.add_theme_font_size_override("font_size", 12)
			_casebook_stats_lbl.add_theme_color_override("font_color", Color.html("#CBD5E1"))
			_casebook_stats_lbl.tooltip_text = "Whispers = active citizen huddles. Buzz = town-wide rumor momentum."
			vbox.add_child(_casebook_stats_lbl)
		_mission_card.visible = false


func toggle_casebook() -> void:
	_casebook_open = not _casebook_open
	if _mission_card != null:
		_mission_card.visible = _casebook_open
	if _casebook_btn != null:
		_casebook_btn.text = "Close [B]" if _casebook_open else "Casebook [B]"
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_ui_paper_flip"):
		am.call("play_ui_paper_flip")


func _unhandled_input(event: InputEvent) -> void:
	if _free_roam_unlocked and event is InputEventKey and event.is_pressed() and not event.is_echo():
		var k: InputEventKey = event as InputEventKey
		if k.keycode == KEY_B:
			toggle_casebook()
			get_viewport().set_input_as_handled()
		elif k.keycode == KEY_V:
			_on_wardrobe_hud_btn_pressed()
			get_viewport().set_input_as_handled()


func _build_wardrobe_hud_controls() -> void:
	if _utility_row != null:
		_wardrobe_btn = Button.new()
		_wardrobe_btn.name = "WardrobeBtn"
		_wardrobe_btn.text = "Wardrobe [V]"
		_wardrobe_btn.tooltip_text = "Open Wardrobe [V] • Triple-tap [V] or 3-click to Shake Off!"
		_wardrobe_btn.add_theme_font_size_override("font_size", 12)
		_wardrobe_btn.mouse_filter = Control.MOUSE_FILTER_STOP
		_wardrobe_btn.focus_mode = Control.FOCUS_NONE
		_wardrobe_btn.pressed.connect(_on_wardrobe_hud_btn_pressed)
		StorybookUIFX.style_navy_button(_wardrobe_btn, false, 12)
		StorybookUIFX.attach_button_fx(_wardrobe_btn, 1.03)
		_utility_row.add_child(_wardrobe_btn)
		_utility_row.move_child(_wardrobe_btn, mini(1, _utility_row.get_child_count() - 1))
	if _gameplay_root == null:
		return
	_wardrobe_drawer = PanelContainer.new()
	_wardrobe_drawer.name = "QuickWardrobeDrawer"
	_wardrobe_drawer.mouse_filter = Control.MOUSE_FILTER_STOP
	_wardrobe_drawer.visible = false
	_wardrobe_drawer.anchor_left = 1.0
	_wardrobe_drawer.anchor_right = 1.0
	_wardrobe_drawer.anchor_top = 0.0
	_wardrobe_drawer.anchor_bottom = 0.0
	_wardrobe_drawer.offset_left = -316.0
	_wardrobe_drawer.offset_right = -16.0
	_wardrobe_drawer.offset_top = 86.0
	_wardrobe_drawer.offset_bottom = 416.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.12, 0.19, 0.94)
	sb.border_color = Color(0.96, 0.77, 0.26, 0.92)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	_wardrobe_drawer.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_wardrobe_drawer.add_child(vb)

	var hdr := Label.new()
	hdr.text = "WARDROBE • 3x [V] SHAKE OFF"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 13)
	hdr.add_theme_color_override("font_color", Color(0.96, 0.77, 0.26, 1.0))
	vb.add_child(hdr)

	_wardrobe_auto_btn = CheckButton.new()
	_wardrobe_auto_btn.text = "Auto-Adapt to World"
	_wardrobe_auto_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_wardrobe_auto_btn.focus_mode = Control.FOCUS_NONE
	_wardrobe_auto_btn.toggled.connect(func(toggled: bool) -> void:
		var sm: Node = get_node_or_null("/root/SaveManager")
		if sm != null and sm.has_method("set_auto_adapt_world"):
			sm.call("set_auto_adapt_world", toggled)
		_sync_wardrobe_on_players()
		_refresh_wardrobe_drawer()
	)
	vb.add_child(_wardrobe_auto_btn)

	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(272, 200)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)

	var list_vb := VBoxContainer.new()
	list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vb.add_theme_constant_override("separation", 4)
	sc.add_child(list_vb)

	_wardrobe_drawer_btns.clear()
	for item in WardrobeManager.get_all_items():
		var item_id: String = String(item.get("id", ""))
		var b := Button.new()
		b.text = String(item.get("label", item_id))
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			var sm: Node = get_node_or_null("/root/SaveManager")
			WardrobeManager.toggle_item(sm, item_id)
			var am_f: Node = get_node_or_null("/root/AudioManager")
			if am_f != null and am_f.has_method("play_ui_fabric_pop"):
				am_f.call("play_ui_fabric_pop")
			_sync_wardrobe_on_players()
			_refresh_wardrobe_drawer()
		)
		list_vb.add_child(b)
		_wardrobe_drawer_btns[item_id] = b

	var clear_btn := Button.new()
	clear_btn.text = "Remove All (Plain Pigeon)"
	clear_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	clear_btn.focus_mode = Control.FOCUS_NONE
	clear_btn.pressed.connect(func() -> void:
		trigger_wardrobe_shake_off()
	)
	vb.add_child(clear_btn)
	_gameplay_root.add_child(_wardrobe_drawer)


func _on_wardrobe_hud_btn_pressed() -> void:
	var now: float = Time.get_ticks_msec() * 0.001
	var kept: Array[float] = []
	for t: float in _wardrobe_tap_times:
		if now - t <= 0.9:
			kept.append(t)
	kept.append(now)
	_wardrobe_tap_times = kept
	if _wardrobe_tap_times.size() >= 3:
		_wardrobe_tap_times.clear()
		trigger_wardrobe_shake_off()
		return
	_wardrobe_drawer_open = not _wardrobe_drawer_open
	if _wardrobe_drawer != null:
		_wardrobe_drawer.visible = _wardrobe_drawer_open
		if _wardrobe_drawer_open:
			_refresh_wardrobe_drawer()


func _refresh_wardrobe_drawer() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	var slots: Dictionary = WardrobeManager.get_equipped_slots(sm)
	var auto_adapt: bool = sm != null and sm.has_method("is_auto_adapt_world") and bool(sm.call("is_auto_adapt_world"))
	if _wardrobe_auto_btn != null:
		_wardrobe_auto_btn.set_pressed_no_signal(auto_adapt)
	for item in WardrobeManager.get_all_items():
		var item_id: String = String(item.get("id", ""))
		var b: Button = _wardrobe_drawer_btns.get(item_id, null)
		if b == null:
			continue
		var slot: String = String(item.get("slot", "neck"))
		var is_eq: bool = String(slots.get(slot, "")) == item_id
		b.text = "%s%s" % [String(item.get("label", item_id)), "  [ON]" if is_eq else ""]


func _sync_wardrobe_on_players() -> void:
	var tree := get_tree()
	if tree == null:
		return
	for p in tree.get_nodes_in_group("player"):
		if p != null and p.has_method("sync_cosmetic_from_save"):
			p.call("sync_cosmetic_from_save")


func trigger_wardrobe_shake_off() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	WardrobeManager.clear_all(sm)
	var am_s: Node = get_node_or_null("/root/AudioManager")
	if am_s != null and am_s.has_method("play_ui_fabric_pop"):
		am_s.call("play_ui_fabric_pop")
	var tree := get_tree()
	if tree != null:
		for p in tree.get_nodes_in_group("player"):
			if p != null:
				if p.has_method("play_feather_shake_off"):
					p.call("play_feather_shake_off")
				elif p.has_method("sync_cosmetic_from_save"):
					p.call("sync_cosmetic_from_save")
	_wardrobe_drawer_open = false
	if _wardrobe_drawer != null:
		_wardrobe_drawer.visible = false
	_refresh_wardrobe_drawer()
	show_style_bonus_banner("PLAIN PIGEON!")


func show_district_banner(district_name: String) -> void:
	enqueue_banner(district_name, Color.html("#F5C542"))


func enqueue_banner(banner_text: String, _accent: Color = Color.html("#F5C542")) -> void:
	if banner_text.strip_edges().is_empty():
		return
	if _banner_queue.size() > 0 and String(_banner_queue[_banner_queue.size() - 1].get("text", "")) == banner_text:
		return
	_banner_queue.append({"text": banner_text})
	if not _banner_active:
		_play_next_banner()


func _play_next_banner() -> void:
	if _district_banner == null or _district_label == null or _banner_queue.is_empty():
		_banner_active = false
		return
	_banner_active = true
	var item: Dictionary = _banner_queue.pop_front()
	_district_label.text = String(item.get("text", ""))
	_district_banner.visible = true
	_district_banner.modulate.a = 0.0
	_district_banner.offset_top = 74.0
	_district_banner.offset_bottom = 108.0
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(_district_banner, "modulate:a", 1.0, 0.22)
	tw.tween_property(_district_banner, "offset_top", 80.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_district_banner, "offset_bottom", 114.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(1.65)
	tw.tween_property(_district_banner, "modulate:a", 0.0, 0.28)
	tw.tween_callback(func() -> void:
		_district_banner.visible = false
		_play_next_banner()
	)


func set_intro_ui(show_title: bool, show_skip: bool) -> void:
	if show_title and not _intro_title.visible:
		_intro_title.visible = true
		_intro_title.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_property(_intro_title, "modulate:a", 1.0, 0.45)
	elif not show_title and _intro_title.visible:
		var tw_out: Tween = create_tween()
		tw_out.tween_property(_intro_title, "modulate:a", 0.0, 0.30)
		tw_out.tween_callback(func() -> void: _intro_title.visible = false)

	_skip_btn.visible = show_skip


func skip_all_intro_fade() -> void:
	_intro_title.visible = false
	_skip_btn.visible = false
	_active_prompt.visible = false


func trigger_idle_pulse() -> void:
	_idle_boost = 1.0


func unlock_free_roam() -> void:
	if _gameplay_root != null:
		_gameplay_root.visible = true
	if _free_roam_unlocked:
		return
	_free_roam_unlocked = true
	for i: int in range(_completed.size()):
		_completed[i] = true
		_refresh_badge(i)

	_intro_title.visible = false
	_skip_btn.visible = false
	_active_prompt.visible = false
	_badges_box.visible = false
	_top_bar.visible = true
	_mission_card.visible = _casebook_open
	_letter_pouch.visible = true
	if _utility_row != null:
		_utility_row.visible = true
	if _mini_demo != null and not _mini_demo_dismissed:
		_mini_demo.visible = true
		_mini_demo.modulate.a = 1.0
	var im_f: Node = get_node_or_null("/root/InputManager")
	_bottom_text.text = FOOTER_GAMEPAD_BBCODE if (im_f != null and bool(im_f.call("is_using_gamepad"))) else FOOTER_COMPACT_BBCODE
	# Keep bottom control strip hidden while ControlsMiniDemo is visible (no overlap!)
	_bottom_strip.visible = false
	continue_to_level1_requested.emit()


func set_gameplay_header(_rumor_seed: String, infected: int, total: int, panic_pct: int, meltdown: bool = false, score_val: int = 0, chain_mult: float = 1.0) -> void:
	if _gameplay_root != null:
		_gameplay_root.visible = true
	_top_bar.visible = true
	_badges_box.visible = false
	if _buzz_badge != null:
		_buzz_badge.visible = false
	if _utility_row != null:
		_utility_row.visible = true
	if _mini_demo != null and _mini_demo.visible:
		_bottom_strip.visible = false
	_last_score_val = score_val
	_last_chain_mult = chain_mult
	_refresh_casebook_stats()

	# 3 primary signals: Objective pill (next verb), Briefed progress, Panic %
	var obj_verb: String = "Drop Rumor on Citizens"
	if meltdown:
		obj_verb = "Intercept Mayor at Fountain"
	elif panic_pct >= 80:
		obj_verb = "Expose Mayor at Town Hall"
	elif infected > 0:
		obj_verb = "Spread Rumors & Trigger Stunts"

	var panic_col: String = "#4ade80" if meltdown else ("#f5c542" if panic_pct >= 50 else "#f87171")
	_header_text.text = (
		"[center][b][color=#f5c542]OBJ:[/color] %s[/b]   •   [b]BRIEFED:[/b] [color=#f5c542]%d / %d[/color]   •   [b]PANIC:[/b] [color=%s]%d%%[/color][/center]"
		% [obj_verb, infected, total, panic_col, panic_pct]
	)


func set_letter_pouch(held: int, max_count: int, show_empty_hint: bool) -> void:
	_letter_pouch.visible = true
	for i: int in range(_env_cards.size()):
		var is_ready: bool = i < held
		_env_cards[i].add_theme_stylebox_override("panel", _style_env_full if is_ready else _style_env_empty)
		_env_icons[i].modulate = Color.WHITE if is_ready else Color(0.55, 0.62, 0.72, 0.45)
	if show_empty_hint:
		var im_p: Node = get_node_or_null("/root/InputManager")
		var sw_k: String = String(im_p.call("prompt", "swoop")) if im_p != null else "[F]"
		var refill_label: String = "Mail Post"
		var scene_n: Node = get_tree().current_scene
		if scene_n != null:
			var sname: String = scene_n.name.to_lower()
			if sname.contains("airport"):
				refill_label = "Air-Mail Post"
			elif sname.contains("alpine"):
				refill_label = "Alpine Postbox"
			elif sname.contains("harbor"):
				refill_label = "Harbor Mail Post"
		_pouch_status.text = "EMPTY - %s or %s" % [sw_k, refill_label]
		_pouch_status.add_theme_color_override("font_color", Color.html("#FB923C"))
	else:
		_pouch_status.text = "LETTERS: %d / %d" % [held, max_count]
		_pouch_status.add_theme_color_override("font_color", Color.html("#F8F4EA"))


func hide_all_gameplay_hud() -> void:
	_last_context_msg = ""
	if _gameplay_root != null:
		_gameplay_root.visible = false
	_intro_title.visible = false
	_skip_btn.visible = false
	_top_bar.visible = false
	if _utility_row != null:
		_utility_row.visible = false
	if _mini_demo != null:
		_mini_demo.visible = false
	for sp: Label in _score_pop_pool:
		sp.visible = false
	if _buzz_badge != null:
		_buzz_badge.visible = false
	_active_prompt.visible = false
	_bottom_strip.visible = false
	_mission_card.visible = false
	_letter_pouch.visible = false
	_context_chip.visible = false
	_combo_badge.visible = false
	if _district_banner != null:
		_district_banner.visible = false
	if _wardrobe_drawer != null:
		_wardrobe_drawer.visible = false
	_wardrobe_drawer_open = false
	for b: PanelContainer in _beacon_nodes:
		b.visible = false
	for c: Control in _edge_chevron_nodes:
		c.visible = false


func set_buzz_gauge(buzz_pct: int, hype_mult: int) -> void:
	if hype_mult >= 3:
		_last_buzz_text = "Drama Max | Buzz %d%%" % buzz_pct
	elif hype_mult == 2:
		_last_buzz_text = "Escalation | Buzz %d%%" % buzz_pct
	else:
		_last_buzz_text = "Whispers | Buzz %d%%" % buzz_pct
	if _buzz_badge != null:
		_buzz_badge.visible = false
	if _buzz_label != null:
		_buzz_label.text = _last_buzz_text
	_refresh_casebook_stats()


func _refresh_casebook_stats() -> void:
	if _casebook_stats_lbl != null:
		var mult_s: String = " (%.1fx)" % _last_chain_mult if _last_chain_mult > 1.0 else ""
		_casebook_stats_lbl.text = "Score: %d%s\n%s" % [_last_score_val, mult_s, _last_buzz_text]


func update_mission_card(show_card: bool, spread_cnt: int, spread_goal: int, set_pieces_cnt: int, mayor_unlocked: bool, mayor_done: bool, chase_time_left: float = -1.0) -> void:
	_mission_card.visible = show_card and _casebook_open
	if not show_card:
		return
	var spread_ok: bool = spread_cnt >= spread_goal
	_goal_spread.text = "%s Brief Citizens (%d / %d)" % ["[OK]" if spread_ok else "[ ]", mini(spread_cnt, spread_goal), spread_goal]
	_goal_spread.add_theme_color_override("font_color", Color.html("#4ADE80") if spread_ok else Color.html("#F8F4EA"))

	var sp_ok: bool = set_pieces_cnt >= 3
	_goal_setpieces.text = "%s Town Stunts (%d / 3)" % ["[OK]" if sp_ok else "[ ]", set_pieces_cnt]
	_goal_setpieces.add_theme_color_override("font_color", Color.html("#4ADE80") if sp_ok else Color.html("#F8F4EA"))

	if chase_time_left >= 0.0:
		_goal_mayor.text = "> FINALE: MAYOR ON THE RUN!"
		_goal_mayor.add_theme_color_override("font_color", Color.html("#F87171"))
	elif mayor_done:
		_goal_mayor.text = "[OK] Expose the Mayor!"
		_goal_mayor.add_theme_color_override("font_color", Color.html("#4ADE80"))
	elif mayor_unlocked:
		_goal_mayor.text = "> EXPOSE MAYOR (Town Hall)"
		_goal_mayor.add_theme_color_override("font_color", Color.html("#FDE047"))
	else:
		_goal_mayor.text = "[ ] Expose Mayor (16 or 10 + 1 Stunt)"
		_goal_mayor.add_theme_color_override("font_color", Color.html("#CBD5E1"))


func set_context_chip(action_key: String, action_text: String) -> void:
	if action_key.is_empty():
		_last_context_msg = ""
		_context_chip.visible = false
		return
	var sig: String = action_key + "|" + action_text
	if sig == _last_context_msg:
		return
	_last_context_msg = sig
	_context_key.text = action_key
	_context_action.text = action_text
	_context_chip.visible = true


func pop_combo_chain(chain_count: int) -> void:
	_combo_label.text = "CHAIN x%d!" % chain_count
	_combo_badge.visible = true
	_combo_timer = 1.65
	_combo_badge.pivot_offset = _combo_badge.size * 0.5
	var tw: Tween = create_tween()
	tw.tween_property(_combo_badge, "scale", Vector2(1.25, 1.25), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_combo_badge, "scale", Vector2.ONE, 0.14)


func show_style_bonus_banner(text_str: String) -> void:
	_combo_label.text = text_str
	_combo_badge.visible = true
	_combo_timer = 2.6
	_combo_badge.pivot_offset = _combo_badge.size * 0.5
	var tw: Tween = create_tween()
	tw.tween_property(_combo_badge, "scale", Vector2(1.32, 1.32), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_combo_badge, "scale", Vector2.ONE, 0.16)


func show_refill_toast(text_str: String = "LETTERS REFILLED (3/3)!") -> void:
	if _last_context_msg.contains("Refill"):
		set_context_chip("", "")
	_combo_label.text = text_str
	_combo_badge.visible = true
	_combo_timer = 1.5
	_combo_badge.pivot_offset = _combo_badge.size * 0.5
	var tw: Tween = create_tween()
	tw.tween_property(_combo_badge, "scale", Vector2(1.24, 1.24), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_combo_badge, "scale", Vector2.ONE, 0.15)


func update_world_beacons(cam: Camera3D, beacons: Array[Dictionary], edge_targets: Array[Dictionary] = []) -> void:
	if cam == null:
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var center: Vector2 = vp * 0.5

	# 1. On-screen world target badges (hide cleanly when off-screen!)
	for i: int in range(_beacon_nodes.size()):
		var node: PanelContainer = _beacon_nodes[i]
		if i >= beacons.size():
			node.visible = false
			continue
		var item: Dictionary = beacons[i]
		var wpos: Vector3 = item["pos"]
		if cam.is_position_behind(wpos):
			node.visible = false
			continue
		var sp: Vector2 = cam.unproject_position(wpos)
		if sp.x < 36.0 or sp.x > vp.x - 36.0 or sp.y < 52.0 or sp.y > vp.y - 68.0:
			node.visible = false
			continue
		var lbl_txt: String = String(item["label"])
		var col: Color = item.get("color", Color.html("#F5C542"))
		node.position = Vector2(clampf(sp.x - node.size.x * 0.5, 20.0, vp.x - node.size.x - 20.0), clampf(sp.y - 26.0, 54.0, vp.y - 78.0))
		_beacon_labels[i].text = lbl_txt
		_beacon_labels[i].add_theme_color_override("font_color", col)
		node.visible = true

	# 2. Off-screen Edge Wayfinder Chevrons (max 3: Mayor / Car / Nearest Refill when 0/3)
	var edge_idx: int = 0
	for et: Dictionary in edge_targets:
		if edge_idx >= _edge_chevron_nodes.size():
			break
		var wpos: Vector3 = et["pos"]
		var behind: bool = cam.is_position_behind(wpos)
		var sp: Vector2 = cam.unproject_position(wpos)
		var off_screen: bool = behind or sp.x < 44.0 or sp.x > vp.x - 44.0 or sp.y < 58.0 or sp.y > vp.y - 72.0
		if not off_screen:
			continue

		var dir: Vector2 = (vp - sp - center).normalized() if behind else (sp - center).normalized()
		if dir.length_squared() < 0.001:
			dir = Vector2.RIGHT
		var rx: float = vp.x * 0.5 - 64.0
		var ry: float = vp.y * 0.5 - 78.0
		var sx: float = INF if absf(dir.x) < 0.001 else rx / absf(dir.x)
		var sy: float = INF if absf(dir.y) < 0.001 else ry / absf(dir.y)
		var edge_pos: Vector2 = center + dir * minf(sx, sy)
		edge_pos.x = clampf(edge_pos.x, 36.0, vp.x - 130.0)
		edge_pos.y = clampf(edge_pos.y, 58.0, vp.y - 82.0)

		var holder: Control = _edge_chevron_nodes[edge_idx]
		var chev: TextureRect = _edge_chevron_icons[edge_idx]
		var tag: Label = _edge_chevron_labels[edge_idx]
		var col: Color = et.get("color", Color.html("#F5C542"))

		holder.position = edge_pos
		chev.rotation = dir.angle() + PI * 0.5
		chev.modulate = col
		tag.text = String(et["label"])
		tag.add_theme_color_override("font_color", col)
		holder.visible = true
		edge_idx += 1

	for k: int in range(edge_idx, _edge_chevron_nodes.size()):
		_edge_chevron_nodes[k].visible = false


func _refresh_badge(index: int) -> void:
	var badge: Label = _badges[index]
	if _completed[index]:
		badge.text = "[OK] " + _badge_labels[index]
		badge.add_theme_color_override("font_color", Color.html("#4ADE80"))
	elif index == _active_badge_index:
		badge.text = "> " + _badge_labels[index]
		badge.add_theme_color_override("font_color", Color.html("#F5C542"))
	else:
		badge.text = _badge_labels[index]
		badge.add_theme_color_override("font_color", Color.html("#CBD5E1"))
