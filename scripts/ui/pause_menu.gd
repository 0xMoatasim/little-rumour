class_name PauseMenu
extends CanvasLayer

# Two-view bounded Pause & Settings menu synced cleanly to SaveManager:
# - View A (PauseCard): compact vertical card fitting cleanly inside 1280x720 & 960x540
# - View B (SettingsCard): fixed header/footer + ScrollContainer holding all 15 controls

signal resume_requested()
signal points_rules_requested()
signal destinations_requested()
signal restart_requested()
signal replay_intro_requested()
signal main_menu_requested()
signal quit_requested()
signal unstuck_requested()
signal cosmetic_changed(cosmetic_id: String)
signal settings_changed()

@onready var _pause_card: PanelContainer = $Center/PauseCard
@onready var _settings_card: PanelContainer = $Center/SettingsCard

@onready var _btn_resume: Button = $Center/PauseCard/Margin/VBox/ResumeBtn
@onready var _btn_restart: Button = $Center/PauseCard/Margin/VBox/RestartBtn
@onready var _btn_intro: Button = $Center/PauseCard/Margin/VBox/ReplayIntroBtn
@onready var _btn_points: Button = $Center/PauseCard/Margin/VBox/PointsBtn
@onready var _btn_settings: Button = $Center/PauseCard/Margin/VBox/SettingsBtn
@onready var _btn_menu: Button = $Center/PauseCard/Margin/VBox/MainMenuBtn
@onready var _btn_quit: Button = $Center/PauseCard/Margin/VBox/QuitBtn

@onready var _scroll: ScrollContainer = $Center/SettingsCard/Margin/VBox/Scroll
@onready var _master_slider: HSlider = $Center/SettingsCard/Margin/VBox/Scroll/ScrollMargin/Items/MasterRow/Slider
@onready var _music_slider: HSlider = $Center/SettingsCard/Margin/VBox/Scroll/ScrollMargin/Items/MusicRow/Slider
@onready var _music_track_opt: OptionButton = $Center/SettingsCard/Margin/VBox/Scroll/ScrollMargin/Items/MusicTrackRow/Option
@onready var _sfx_slider: HSlider = $Center/SettingsCard/Margin/VBox/Scroll/ScrollMargin/Items/SfxRow/Slider
@onready var _sens_slider: HSlider = $Center/SettingsCard/Margin/VBox/Scroll/ScrollMargin/Items/SensRow/Slider
@onready var _mouse_mode_opt: OptionButton = $Center/SettingsCard/Margin/VBox/Scroll/ScrollMargin/Items/MouseModeRow/Option
@onready var _ctrl_sens_slider: HSlider = $Center/SettingsCard/Margin/VBox/Scroll/ScrollMargin/Items/CtrlSensRow/Slider
@onready var _vib_check: CheckButton = $Center/SettingsCard/Margin/VBox/Scroll/ScrollMargin/Items/VibrationToggle
@onready var _vib_strength_slider: HSlider = $Center/SettingsCard/Margin/VBox/Scroll/ScrollMargin/Items/VibStrengthRow/Slider
@onready var _shake_check: CheckButton = $Center/SettingsCard/Margin/VBox/Scroll/ScrollMargin/Items/ShakeToggle
@onready var _auto_follow_check: CheckButton = $Center/SettingsCard/Margin/VBox/Scroll/ScrollMargin/Items/AutoFollowToggle
@onready var _invert_y_check: CheckButton = $Center/SettingsCard/Margin/VBox/Scroll/ScrollMargin/Items/InvertYToggle
@onready var _fullscreen_check: CheckButton = $Center/SettingsCard/Margin/VBox/Scroll/ScrollMargin/Items/FullscreenToggle
@onready var _mute_music_check: CheckButton = $Center/SettingsCard/Margin/VBox/Scroll/ScrollMargin/Items/MuteMusicToggle
@onready var _legend_check: CheckButton = $Center/SettingsCard/Margin/VBox/Scroll/ScrollMargin/Items/LegendToggle
@onready var _alien_mask_check: CheckButton = $Center/SettingsCard/Margin/VBox/Scroll/ScrollMargin/Items/AlienMaskToggle
@onready var _btn_back: Button = $Center/SettingsCard/Margin/VBox/BackBtn

var _loading_ui: bool = false
var settings_only_mode: bool = false
var _track_ids: Array[String] = []
var _btn_wardrobe: Button = null
var _btn_unstuck: Button = null
var _wardrobe_card: PanelContainer = null
var _wardrobe_status: Label = null
var _wardrobe_buttons: Dictionary = {}
var _btn_auto_adapt: CheckButton = null
var _btn_clear_wardrobe: Button = null
var _first_wardrobe_btn: Button = null
var _captions_check: CheckButton = null
var _speedrun_check: CheckButton = null
var _ui_scale_opt: OptionButton = null
var _reduce_motion_check: CheckButton = null
var _btn_test_audio: Button = null
var _btn_reset_defaults: Button = null
var _save_warn_lbl: Label = null
var _save_code_input: LineEdit = null
var _save_status_lbl: Label = null
var _btn_copy_code: Button = null
var _btn_import_code: Button = null
var _btn_export_json: Button = null
var _btn_load_json: Button = null
var _save_file_dialog: FileDialog = null
var _load_file_dialog: FileDialog = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	_btn_resume.pressed.connect(func() -> void: resume_requested.emit())
	_btn_restart.pressed.connect(func() -> void: restart_requested.emit())
	_btn_intro.pressed.connect(func() -> void: replay_intro_requested.emit())
	_btn_points.pressed.connect(func() -> void: points_rules_requested.emit())
	_btn_settings.pressed.connect(open_settings_view)
	_btn_menu.pressed.connect(func() -> void: main_menu_requested.emit())
	if OS.has_feature("web"):
		_btn_quit.visible = false
	_btn_quit.pressed.connect(func() -> void: quit_requested.emit())
	_btn_back.pressed.connect(close_settings_to_pause)

	_master_slider.value_changed.connect(func(v: float) -> void: _save_setting("master_volume", v))
	_music_slider.value_changed.connect(func(v: float) -> void: _save_setting("music_volume", v))
	_music_track_opt.item_selected.connect(_on_music_track_selected)
	_sfx_slider.value_changed.connect(func(v: float) -> void: _save_setting("sfx_volume", v))
	_sens_slider.value_changed.connect(func(v: float) -> void: _save_setting("mouse_sensitivity", v))
	_mouse_mode_opt.clear()
	_mouse_mode_opt.add_item("Free Cursor (Easy)", 0)
	_mouse_mode_opt.add_item("Locked Mouselook", 1)
	_mouse_mode_opt.item_selected.connect(_on_mouse_mode_selected)
	_ctrl_sens_slider.value_changed.connect(func(v: float) -> void: _save_setting("controller_sensitivity", v))
	_vib_check.toggled.connect(func(b: bool) -> void: _save_setting("vibration_enabled", b))
	_vib_strength_slider.value_changed.connect(func(v: float) -> void: _save_setting("vibration_strength", v))
	_shake_check.toggled.connect(func(b: bool) -> void: _save_setting("screen_shake_enabled", b))
	_auto_follow_check.toggled.connect(func(b: bool) -> void: _save_setting("auto_follow_cam", b))
	_invert_y_check.toggled.connect(func(b: bool) -> void: _save_setting("invert_y", b))
	_fullscreen_check.toggled.connect(func(b: bool) -> void: _save_setting("fullscreen", b))
	_mute_music_check.toggled.connect(func(b: bool) -> void: _save_setting("music_muted", b))
	_legend_check.toggled.connect(func(b: bool) -> void: _save_setting("show_controls_legend", b))
	_alien_mask_check.toggled.connect(func(b: bool) -> void: _save_setting("alien_mask_reveal", b))
	_build_wardrobe_and_accessibility_controls()
	StorybookUIFX.style_gold_button(_btn_resume, 12)
	StorybookUIFX.attach_button_fx(_btn_resume, 1.03)
	for b_nav: Button in [_btn_restart, _btn_intro, _btn_points, _btn_wardrobe, _btn_settings, _btn_unstuck, _btn_menu, _btn_back]:
		if b_nav != null:
			StorybookUIFX.style_navy_button(b_nav, false, 12)
			StorybookUIFX.attach_button_fx(b_nav, 1.03)
	if _btn_quit != null:
		StorybookUIFX.style_navy_button(_btn_quit, true, 12)
		StorybookUIFX.attach_button_fx(_btn_quit, 1.03)


func _build_wardrobe_and_accessibility_controls() -> void:
	var pause_vbox: VBoxContainer = _pause_card.get_node_or_null("Margin/VBox") as VBoxContainer
	if pause_vbox != null:
		var navy_sb: StyleBox = _btn_settings.get_theme_stylebox("normal")
		_btn_wardrobe = Button.new()
		_btn_wardrobe.name = "WardrobeBtn"
		_btn_wardrobe.text = "Wardrobe"
		_btn_wardrobe.add_theme_font_size_override("font_size", 14)
		_btn_wardrobe.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0, 1.0))
		if navy_sb != null:
			_btn_wardrobe.add_theme_stylebox_override("normal", navy_sb)
			_btn_wardrobe.add_theme_stylebox_override("hover", navy_sb)
		_btn_wardrobe.pressed.connect(open_wardrobe_view)
		pause_vbox.add_child(_btn_wardrobe)
		pause_vbox.move_child(_btn_wardrobe, _btn_settings.get_index())

		_btn_unstuck = Button.new()
		_btn_unstuck.name = "UnstuckBtn"
		_btn_unstuck.text = "Unstuck / Reset Over Fountain"
		_btn_unstuck.add_theme_font_size_override("font_size", 13)
		_btn_unstuck.add_theme_color_override("font_color", Color(0.96, 0.85, 0.45, 1.0))
		if navy_sb != null:
			_btn_unstuck.add_theme_stylebox_override("normal", navy_sb)
			_btn_unstuck.add_theme_stylebox_override("hover", navy_sb)
		_btn_unstuck.pressed.connect(func() -> void: unstuck_requested.emit())
		pause_vbox.add_child(_btn_unstuck)
		pause_vbox.move_child(_btn_unstuck, _btn_menu.get_index())

	# Append Sound Captions & Speedrun Timer inside Settings ScrollContainer
	var items_box: VBoxContainer = _settings_card.get_node_or_null("Margin/VBox/Scroll/ScrollMargin/Items") as VBoxContainer
	if items_box != null:
		_captions_check = CheckButton.new()
		_captions_check.name = "SoundCaptionsToggle"
		_captions_check.text = "Sound Captions (Comic SFX)"
		_captions_check.add_theme_color_override("font_color", Color(0.96, 0.77, 0.26, 1.0))
		_captions_check.toggled.connect(func(b: bool) -> void: _save_setting("sound_captions_enabled", b))
		items_box.add_child(_captions_check)

		_speedrun_check = CheckButton.new()
		_speedrun_check.name = "SpeedrunTimerToggle"
		_speedrun_check.text = "Speedrun Timer"
		_speedrun_check.add_theme_color_override("font_color", Color(0.96, 0.77, 0.26, 1.0))
		_speedrun_check.toggled.connect(func(b: bool) -> void: _save_setting("speedrun_timer_enabled", b))
		items_box.add_child(_speedrun_check)

		_reduce_motion_check = CheckButton.new()
		_reduce_motion_check.name = "ReduceMotionToggle"
		_reduce_motion_check.text = "Reduce Motion"
		_reduce_motion_check.add_theme_color_override("font_color", Color(0.96, 0.77, 0.26, 1.0))
		_reduce_motion_check.toggled.connect(func(b: bool) -> void:
			_save_setting("reduce_motion", b)
			if b:
				_save_setting("screen_shake_enabled", false)
				_shake_check.button_pressed = false
		)
		items_box.add_child(_reduce_motion_check)

		var scale_row := HBoxContainer.new()
		scale_row.name = "UiScaleRow"
		var scale_lbl := Label.new()
		scale_lbl.text = "UI / Text Scale"
		scale_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scale_lbl.add_theme_color_override("font_color", Color(0.96, 0.77, 0.26, 1.0))
		scale_row.add_child(scale_lbl)
		_ui_scale_opt = OptionButton.new()
		_ui_scale_opt.add_item("100%", 0)
		_ui_scale_opt.add_item("115%", 1)
		_ui_scale_opt.add_item("130%", 2)
		_ui_scale_opt.item_selected.connect(_on_ui_scale_selected)
		scale_row.add_child(_ui_scale_opt)
		items_box.add_child(scale_row)

		var btn_row := HBoxContainer.new()
		btn_row.name = "SettingsActionsRow"
		btn_row.add_theme_constant_override("separation", 10)
		_btn_test_audio = Button.new()
		_btn_test_audio.name = "TestAudioBtn"
		_btn_test_audio.text = "Test Audio"
		_btn_test_audio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_btn_test_audio.pressed.connect(func() -> void:
			var am: Node = get_node_or_null("/root/AudioManager")
			if am != null and am.has_method("play_test_audio"):
				am.call("play_test_audio")
		)
		btn_row.add_child(_btn_test_audio)

		_btn_reset_defaults = Button.new()
		_btn_reset_defaults.name = "ResetDefaultsBtn"
		_btn_reset_defaults.text = "Reset to Defaults"
		_btn_reset_defaults.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_btn_reset_defaults.pressed.connect(_reset_settings_to_defaults)
		btn_row.add_child(_btn_reset_defaults)
		items_box.add_child(btn_row)

		_build_save_portability_controls(items_box)

	# Bounded Wardrobe Sub-Card
	var center: CenterContainer = $Center as CenterContainer
	if center != null:
		_wardrobe_card = PanelContainer.new()
		_wardrobe_card.name = "WardrobeCard"
		_wardrobe_card.visible = false
		_wardrobe_card.custom_minimum_size = Vector2(400, 0)
		var card_sb: StyleBox = _pause_card.get_theme_stylebox("panel")
		if card_sb != null:
			_wardrobe_card.add_theme_stylebox_override("panel", card_sb)
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 24)
		m.add_theme_constant_override("margin_right", 24)
		m.add_theme_constant_override("margin_top", 18)
		m.add_theme_constant_override("margin_bottom", 18)
		_wardrobe_card.add_child(m)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 8)
		m.add_child(vb)

		var hdr := Label.new()
		hdr.text = "WARDROBE"
		hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hdr.add_theme_font_size_override("font_size", 22)
		hdr.add_theme_color_override("font_color", Color(0.96, 0.77, 0.26, 1.0))
		vb.add_child(hdr)

		_wardrobe_status = Label.new()
		_wardrobe_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_wardrobe_status.add_theme_font_size_override("font_size", 12)
		_wardrobe_status.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94, 0.90))
		vb.add_child(_wardrobe_status)

		_btn_auto_adapt = CheckButton.new()
		_btn_auto_adapt.text = "Auto-Adapt to World"
		_btn_auto_adapt.toggled.connect(_on_auto_adapt_toggled)
		vb.add_child(_btn_auto_adapt)

		var w_scroll := ScrollContainer.new()
		w_scroll.custom_minimum_size = Vector2(360, 250)
		w_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		vb.add_child(w_scroll)

		var list_vb := VBoxContainer.new()
		list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list_vb.add_theme_constant_override("separation", 6)
		w_scroll.add_child(list_vb)

		_wardrobe_buttons.clear()
		_first_wardrobe_btn = null
		for item in WardrobeManager.get_all_items():
			var item_id: String = String(item.get("id", ""))
			var b := Button.new()
			b.text = String(item.get("label", item_id))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed.connect(func() -> void: _equip_cosmetic(item_id))
			list_vb.add_child(b)
			_wardrobe_buttons[item_id] = b
			if _first_wardrobe_btn == null:
				_first_wardrobe_btn = b

		_btn_clear_wardrobe = Button.new()
		_btn_clear_wardrobe.text = "Remove All (Plain Pigeon)"
		_btn_clear_wardrobe.pressed.connect(_on_clear_wardrobe_pressed)
		vb.add_child(_btn_clear_wardrobe)

		var back_btn := Button.new()
		back_btn.text = "Back [Esc]"
		back_btn.pressed.connect(close_settings_to_pause)
		vb.add_child(back_btn)
		center.add_child(_wardrobe_card)


func open_wardrobe_view() -> void:
	_refresh_wardrobe_ui()
	_pause_card.visible = false
	_settings_card.visible = false
	if _wardrobe_card != null:
		_wardrobe_card.visible = true
		StorybookUIFX.fade_modal_in(_wardrobe_card)
	if _first_wardrobe_btn != null:
		_first_wardrobe_btn.grab_focus()


func _refresh_wardrobe_ui() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	var slots: Dictionary = WardrobeManager.get_equipped_slots(sm)
	var auto_adapt: bool = sm != null and sm.has_method("is_auto_adapt_world") and bool(sm.call("is_auto_adapt_world"))
	var crumbs: int = 0
	if sm != null and sm.has_method("get_golden_breadcrumbs"):
		crumbs = int(sm.call("get_golden_breadcrumbs"))
	if _btn_auto_adapt != null:
		_btn_auto_adapt.set_pressed_no_signal(auto_adapt)
	for item in WardrobeManager.get_all_items():
		var item_id: String = String(item.get("id", ""))
		var b: Button = _wardrobe_buttons.get(item_id, null)
		if b == null:
			continue
		b.disabled = false
		var slot: String = String(item.get("slot", "neck"))
		var is_eq: bool = String(slots.get(slot, "")) == item_id
		b.text = "%s (%s)%s" % [String(item.get("label", item_id)), slot.capitalize(), "  [EQUIPPED]" if is_eq else ""]
	if _wardrobe_status != null:
		var mode_txt: String = "Auto-Adapt ON" if auto_adapt else "Mix & Match"
		_wardrobe_status.text = "10 / 10 Unlocked • %s • Breadcrumbs: %d / 5" % [mode_txt, crumbs]


func _sync_live_pigeon_wardrobe() -> void:
	var tree := get_tree()
	if tree == null:
		return
	for p in tree.get_nodes_in_group("player"):
		if p != null and p.has_method("sync_cosmetic_from_save"):
			p.call("sync_cosmetic_from_save")


func _equip_cosmetic(cosmetic_id: String) -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	WardrobeManager.toggle_item(sm, cosmetic_id)
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_ui_fabric_pop"):
		am.call("play_ui_fabric_pop")
	_refresh_wardrobe_ui()
	_sync_live_pigeon_wardrobe()
	cosmetic_changed.emit(cosmetic_id)
	settings_changed.emit()


func _on_auto_adapt_toggled(toggled: bool) -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("set_auto_adapt_world"):
		sm.call("set_auto_adapt_world", toggled)
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_ui_fabric_pop"):
		am.call("play_ui_fabric_pop")
	_refresh_wardrobe_ui()
	_sync_live_pigeon_wardrobe()
	settings_changed.emit()


func _on_clear_wardrobe_pressed() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	WardrobeManager.clear_all(sm)
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_ui_fabric_pop"):
		am.call("play_ui_fabric_pop")
	_refresh_wardrobe_ui()
	_sync_live_pigeon_wardrobe()
	cosmetic_changed.emit("")
	settings_changed.emit()


func show_pause(settings_only: bool = false) -> void:
	settings_only_mode = settings_only
	_load_settings_into_ui()
	visible = true
	if settings_only:
		open_settings_view()
	else:
		_pause_card.visible = true
		_settings_card.visible = false
		if _wardrobe_card != null:
			_wardrobe_card.visible = false
		_wire_pause_focus()
		_btn_resume.grab_focus()
		StorybookUIFX.fade_modal_in(_pause_card, get_node_or_null("Dim") as ColorRect)


func show_wardrobe_only() -> void:
	settings_only_mode = true
	visible = true
	open_wardrobe_view()


func open_settings_view() -> void:
	_load_settings_into_ui()
	_pause_card.visible = false
	_settings_card.visible = true
	if _scroll != null:
		_scroll.scroll_vertical = 0
	_wire_settings_focus()
	_master_slider.grab_focus()
	StorybookUIFX.fade_modal_in(_settings_card)


func close_settings_to_pause() -> void:
	if settings_only_mode:
		hide_pause()
		return
	_settings_card.visible = false
	if _wardrobe_card != null:
		_wardrobe_card.visible = false
	_pause_card.visible = true
	_wire_pause_focus()
	_btn_settings.grab_focus()


func is_showing_settings() -> bool:
	return visible and (_settings_card.visible or (_wardrobe_card != null and _wardrobe_card.visible))


func hide_pause() -> void:
	settings_only_mode = false
	_pause_card.visible = false
	_settings_card.visible = false
	if _wardrobe_card != null:
		_wardrobe_card.visible = false
	visible = false


func _load_settings_into_ui() -> void:
	_loading_ui = true
	var save_mgr := get_node_or_null("/root/SaveManager")
	if save_mgr != null and save_mgr.has_method("get_setting"):
		_master_slider.value = float(save_mgr.call("get_setting", "master_volume", 0.85))
		_music_slider.value = float(save_mgr.call("get_setting", "music_volume", 0.72))
		_sfx_slider.value = float(save_mgr.call("get_setting", "sfx_volume", 0.90))
		_sens_slider.value = float(save_mgr.call("get_setting", "mouse_sensitivity", 1.0))
		var m_mode: String = String(save_mgr.call("get_setting", "mouse_look_mode", "free"))
		_mouse_mode_opt.select(1 if m_mode == "locked" else 0)
		_ctrl_sens_slider.value = float(save_mgr.call("get_setting", "controller_sensitivity", 1.0))
		_vib_check.button_pressed = bool(save_mgr.call("get_setting", "vibration_enabled", true))
		_vib_strength_slider.value = float(save_mgr.call("get_setting", "vibration_strength", 0.85))
		_shake_check.button_pressed = bool(save_mgr.call("get_setting", "screen_shake_enabled", true))
		_auto_follow_check.button_pressed = bool(save_mgr.call("get_setting", "auto_follow_cam", true))
		_invert_y_check.button_pressed = bool(save_mgr.call("get_setting", "invert_y", false))
		_fullscreen_check.button_pressed = bool(save_mgr.call("get_setting", "fullscreen", false))
		_mute_music_check.button_pressed = bool(save_mgr.call("get_setting", "music_muted", false))
		_legend_check.button_pressed = bool(save_mgr.call("get_setting", "show_controls_legend", true))
		_alien_mask_check.button_pressed = bool(save_mgr.call("get_setting", "alien_mask_reveal", true))
		if _captions_check != null:
			_captions_check.button_pressed = bool(save_mgr.call("get_setting", "sound_captions_enabled", true))
		if _speedrun_check != null:
			_speedrun_check.button_pressed = bool(save_mgr.call("get_setting", "speedrun_timer_enabled", false))
		if _reduce_motion_check != null:
			_reduce_motion_check.button_pressed = bool(save_mgr.call("get_setting", "reduce_motion", false))
		if _ui_scale_opt != null:
			var sc: float = float(save_mgr.call("get_setting", "ui_scale", 1.0))
			if sc >= 1.25:
				_ui_scale_opt.select(2)
			elif sc >= 1.10:
				_ui_scale_opt.select(1)
			else:
				_ui_scale_opt.select(0)
			_apply_ui_scale(sc)
	_populate_music_tracks()
	_loading_ui = false


func _wire_pause_focus() -> void:
	var im: Node = get_node_or_null("/root/InputManager")
	if im == null or not im.has_method("wire_focus_chain"):
		return
	var btns: Array[Control] = [_btn_resume, _btn_restart, _btn_intro, _btn_points]
	if _btn_wardrobe != null:
		btns.append(_btn_wardrobe)
	btns.append(_btn_settings)
	if _btn_unstuck != null:
		btns.append(_btn_unstuck)
	btns.append(_btn_menu)
	if _btn_quit.visible:
		btns.append(_btn_quit)
	im.call("wire_focus_chain", btns, false, true)


func _wire_settings_focus() -> void:
	var im: Node = get_node_or_null("/root/InputManager")
	if im == null or not im.has_method("wire_focus_chain"):
		return
	var items: Array[Control] = [
		_master_slider, _music_slider, _music_track_opt, _sfx_slider,
		_sens_slider, _mouse_mode_opt, _ctrl_sens_slider, _vib_check, _vib_strength_slider,
		_shake_check, _auto_follow_check, _invert_y_check, _fullscreen_check,
		_mute_music_check, _legend_check, _alien_mask_check
	]
	if _captions_check != null:
		items.append(_captions_check)
	if _speedrun_check != null:
		items.append(_speedrun_check)
	if _reduce_motion_check != null:
		items.append(_reduce_motion_check)
	if _ui_scale_opt != null:
		items.append(_ui_scale_opt)
	if _btn_test_audio != null:
		items.append(_btn_test_audio)
	if _btn_reset_defaults != null:
		items.append(_btn_reset_defaults)
	if _btn_copy_code != null:
		items.append(_btn_copy_code)
	if _btn_import_code != null:
		items.append(_btn_import_code)
	if _btn_export_json != null:
		items.append(_btn_export_json)
	if _btn_load_json != null and _btn_load_json.visible:
		items.append(_btn_load_json)
	items.append(_btn_back)
	im.call("wire_focus_chain", items, false, true)


func _on_ui_scale_selected(idx: int) -> void:
	if _loading_ui:
		return
	var scale_val: float = 1.0
	if idx == 1:
		scale_val = 1.15
	elif idx == 2:
		scale_val = 1.30
	_save_setting("ui_scale", scale_val)
	_apply_ui_scale(scale_val)


func _apply_ui_scale(scale_val: float) -> void:
	if not is_inside_tree():
		return
	var root_win: Window = get_tree().root
	if root_win != null and DisplayServer.get_name() != "headless":
		root_win.content_scale_factor = clampf(scale_val, 1.0, 1.30)


func _reset_settings_to_defaults() -> void:
	var save_mgr := get_node_or_null("/root/SaveManager")
	if save_mgr == null:
		return
	var defaults: Dictionary = {
		"master_volume": 0.85,
		"music_volume": 0.72,
		"sfx_volume": 0.90,
		"music_muted": false,
		"music_track": "cafe_mischief",
		"alien_mask_reveal": true,
		"mouse_sensitivity": 1.0,
		"mouse_look_mode": "free",
		"controller_sensitivity": 1.0,
		"vibration_enabled": true,
		"vibration_strength": 0.85,
		"screen_shake_enabled": true,
		"show_controls_legend": true,
		"auto_follow_cam": true,
		"invert_y": false,
		"fullscreen": false,
		"sound_captions_enabled": true,
		"speedrun_timer_enabled": false,
		"ui_scale": 1.0,
		"reduce_motion": false,
	}
	for k: String in defaults.keys():
		save_mgr.call("set_setting", k, defaults[k])
	_load_settings_into_ui()
	settings_changed.emit()


func _save_setting(key: String, val: Variant) -> void:
	if _loading_ui:
		return
	var save_mgr := get_node_or_null("/root/SaveManager")
	if save_mgr != null and save_mgr.has_method("set_setting"):
		save_mgr.call("set_setting", key, val)
	settings_changed.emit()


func _populate_music_tracks() -> void:
	if _music_track_opt == null:
		return
	_music_track_opt.clear()
	_track_ids.clear()
	var am: Node = get_node_or_null("/root/AudioManager")
	if am == null or not am.has_method("get_available_music_tracks"):
		return
	var tracks: Array = am.call("get_available_music_tracks") as Array
	var cur_id: String = String(am.call("get_current_music_track_id")) if am.has_method("get_current_music_track_id") else "cafe_mischief"
	var sel_idx: int = 0
	for i: int in range(tracks.size()):
		var tr: Dictionary = tracks[i] as Dictionary
		var tid: String = String(tr.get("id", "cafe_mischief"))
		var lbl: String = String(tr.get("label", tid))
		_track_ids.append(tid)
		_music_track_opt.add_item(lbl, i)
		if tid == cur_id:
			sel_idx = i
	if _music_track_opt.item_count > 0:
		_music_track_opt.select(sel_idx)


func _on_music_track_selected(idx: int) -> void:
	if _loading_ui or idx < 0 or idx >= _track_ids.size():
		return
	var tid: String = _track_ids[idx]
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("set_music_track"):
		am.call("set_music_track", tid, true)
	settings_changed.emit()


func _on_mouse_mode_selected(idx: int) -> void:
	if _loading_ui:
		return
	_save_setting("mouse_look_mode", "locked" if idx == 1 else "free")


func _build_save_portability_controls(items_box: VBoxContainer) -> void:
	var sep := HSeparator.new()
	items_box.add_child(sep)

	var hdr := Label.new()
	hdr.text = "SAVE DATA & PORTABILITY"
	hdr.add_theme_font_size_override("font_size", 13)
	hdr.add_theme_color_override("font_color", Color(0.96, 0.77, 0.26, 1.0))
	items_box.add_child(hdr)

	_save_warn_lbl = Label.new()
	_save_warn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_save_warn_lbl.add_theme_font_size_override("font_size", 12)
	_save_warn_lbl.add_theme_color_override("font_color", Color(0.98, 0.45, 0.35, 1.0))
	_save_warn_lbl.visible = false
	items_box.add_child(_save_warn_lbl)

	var code_row := HBoxContainer.new()
	code_row.add_theme_constant_override("separation", 6)
	_save_code_input = LineEdit.new()
	_save_code_input.placeholder_text = "Paste LR1... save code"
	_save_code_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_row.add_child(_save_code_input)

	_btn_copy_code = Button.new()
	_btn_copy_code.text = "Copy Code"
	_btn_copy_code.pressed.connect(_on_copy_save_code_pressed)
	code_row.add_child(_btn_copy_code)

	_btn_import_code = Button.new()
	_btn_import_code.text = "Import Code"
	_btn_import_code.pressed.connect(_on_import_save_code_pressed)
	code_row.add_child(_btn_import_code)
	items_box.add_child(code_row)

	var file_row := HBoxContainer.new()
	file_row.add_theme_constant_override("separation", 8)
	_btn_export_json = Button.new()
	_btn_export_json.text = "Download .json"
	_btn_export_json.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_export_json.pressed.connect(_on_export_json_pressed)
	file_row.add_child(_btn_export_json)

	_btn_load_json = Button.new()
	_btn_load_json.text = "Load .json"
	_btn_load_json.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_load_json.visible = not OS.has_feature("web")
	_btn_load_json.pressed.connect(_on_load_json_pressed)
	file_row.add_child(_btn_load_json)
	items_box.add_child(file_row)

	_save_status_lbl = Label.new()
	_save_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_save_status_lbl.add_theme_font_size_override("font_size", 11)
	_save_status_lbl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.96, 0.9))
	_save_status_lbl.visible = false
	items_box.add_child(_save_status_lbl)

	if not OS.has_feature("web"):
		_save_file_dialog = FileDialog.new()
		_save_file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
		_save_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_save_file_dialog.filters = PackedStringArray(["*.json ; TINY RUMOR Save JSON"])
		_save_file_dialog.current_file = "little_rumour_save.json"
		_save_file_dialog.file_selected.connect(_on_desktop_save_file_selected)
		add_child(_save_file_dialog)

		_load_file_dialog = FileDialog.new()
		_load_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_load_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_load_file_dialog.filters = PackedStringArray(["*.json ; TINY RUMOR Save JSON"])
		_load_file_dialog.file_selected.connect(_on_desktop_load_file_selected)
		add_child(_load_file_dialog)

	_refresh_save_portability_warning()


func _refresh_save_portability_warning() -> void:
	if _save_warn_lbl == null:
		return
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_storage_warning"):
		var warn: String = String(sm.call("get_storage_warning"))
		_save_warn_lbl.text = warn
		_save_warn_lbl.visible = not warn.is_empty()


func _set_save_status(msg: String, is_err: bool = false) -> void:
	if _save_status_lbl == null:
		return
	_save_status_lbl.text = msg
	_save_status_lbl.add_theme_color_override("font_color", Color(0.98, 0.45, 0.35, 1.0) if is_err else Color(0.45, 0.92, 0.58, 1.0))
	_save_status_lbl.visible = true


func _on_copy_save_code_pressed() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm == null or not sm.has_method("export_save_code"):
		return
	var code: String = String(sm.call("export_save_code"))
	if _save_code_input != null:
		_save_code_input.text = code
	if DisplayServer.get_name() != "headless":
		DisplayServer.clipboard_set(code)
	_set_save_status("Save code copied to clipboard.")


func _on_import_save_code_pressed() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm == null or not sm.has_method("import_save_code"):
		return
	var code: String = _save_code_input.text if _save_code_input != null else ""
	if code.strip_edges().is_empty() and DisplayServer.get_name() != "headless":
		code = DisplayServer.clipboard_get()
	var res: Dictionary = sm.call("import_save_code", code) as Dictionary
	if bool(res.get("ok", false)):
		_load_settings_into_ui()
		settings_changed.emit()
		_set_save_status("Save code imported successfully.")
	else:
		_set_save_status(String(res.get("error", "Invalid save code")), true)


func _on_export_json_pressed() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm == null or not sm.has_method("export_save_json"):
		return
	var raw_json: String = String(sm.call("export_save_json"))
	if OS.has_feature("web"):
		WebStorage.download_json_web(raw_json, "little_rumour_save.json")
		_set_save_status("Downloaded little_rumour_save.json.")
	elif _save_file_dialog != null:
		_save_file_dialog.popup_centered_ratio(0.65)


func _on_load_json_pressed() -> void:
	if _load_file_dialog != null:
		_load_file_dialog.popup_centered_ratio(0.65)


func _on_desktop_save_file_selected(path: String) -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm == null or not sm.has_method("export_save_json"):
		return
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		_set_save_status("Failed to write file.", true)
		return
	f.store_string(String(sm.call("export_save_json")))
	f.flush()
	f.close()
	_set_save_status("Exported save JSON to %s" % path.get_file())


func _on_desktop_load_file_selected(path: String) -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm == null or not sm.has_method("import_save_json"):
		return
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		_set_save_status("Failed to open file.", true)
		return
	var raw: String = f.get_as_text()
	f.close()
	var res: Dictionary = sm.call("import_save_json", raw) as Dictionary
	if bool(res.get("ok", false)):
		_load_settings_into_ui()
		settings_changed.emit()
		_set_save_status("Loaded save JSON from %s" % path.get_file())
	else:
		_set_save_status(String(res.get("error", "Invalid save JSON")), true)
