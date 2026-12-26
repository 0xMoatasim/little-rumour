class_name TitleOverlay
extends CanvasLayer

# Streamlined Main Menu overlay (>70% frame open for the 3D Bureau of Unverified Facts):
# - Primary left stack: Continue/Play, Worlds, Settings, Quit (desktop only)
# - Compact bottom-left utility strip: New Game (with 2-button confirm), Ledger, Music [◂ ▸], Mood
# - Preserves all signals, callbacks, controller focus chains, '?' pin, and device badge

signal play_requested()
signal new_game_requested()
signal play_hovered()
signal destinations_hovered()
signal points_rules_requested()
signal destinations_requested()
signal settings_requested()
signal quit_requested()
signal secret_gag_triggered()
signal twilight_toggled()

const CURIOSITY_HOOKS: PackedStringArray = [
	"One pigeon. Zero manners.",
	"A quiet town, until you showed up.",
	"Deliver mail. Ruin plans.",
]

@onready var _tagline_lbl: Label = $TopEmblem/Tagline
@onready var _btn_play: Button = $ActionDock/PlayBtn
@onready var _btn_destinations: Button = $ActionDock/DestinationsBtn
@onready var _btn_settings: Button = $ActionDock/SettingsBtn
@onready var _btn_quit: Button = $ActionDock/QuitBtn

@onready var _utility_strip: HBoxContainer = $BottomUtilityStrip
@onready var _btn_points: Button = $BottomUtilityStrip/PointsBtn
@onready var _btn_music_prev: Button = $BottomUtilityStrip/MusicRow/PrevMusicBtn
@onready var _btn_music: Button = $BottomUtilityStrip/MusicRow/MusicBtn
@onready var _btn_music_next: Button = $BottomUtilityStrip/MusicRow/NextMusicBtn

@onready var _secret_wax_btn: Button = $SecretWaxBtn
@onready var _secret_toast: PanelContainer = $SecretGagToast
@onready var _device_badge_lbl: Label = $DeviceBadge/Lbl

var _hook_timer: float = 0.0
var _hook_idx: int = 0
var _bob_phase: float = 0.0
var _toast_timer: float = 0.0
var _btn_new_game: Button = null
var _btn_twilight: Button = null
var _confirm_modal: PanelContainer = null
var _confirm_yes_btn: Button = null
var _confirm_no_btn: Button = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_btn_play.pressed.connect(func() -> void: play_requested.emit())
	_btn_play.mouse_entered.connect(func() -> void: play_hovered.emit())
	_btn_destinations.pressed.connect(func() -> void: destinations_requested.emit())
	_btn_destinations.mouse_entered.connect(func() -> void: destinations_hovered.emit())
	_btn_points.pressed.connect(func() -> void: points_rules_requested.emit())
	_btn_music_prev.pressed.connect(func() -> void: _cycle_music(-1))
	_btn_music.pressed.connect(func() -> void: _cycle_music(1))
	_btn_music_next.pressed.connect(func() -> void: _cycle_music(1))
	_btn_settings.pressed.connect(func() -> void: settings_requested.emit())
	_btn_quit.pressed.connect(func() -> void: quit_requested.emit())
	_secret_wax_btn.pressed.connect(_on_secret_wax_clicked)

	if OS.has_feature("web") and _btn_quit != null:
		_btn_quit.visible = false

	# Enforce dark navy contrast on PlayBtn across normal / hover / focus / pressed
	var navy_ink := Color.html("#182436")
	_btn_play.add_theme_color_override("font_color", navy_ink)
	_btn_play.add_theme_color_override("font_hover_color", navy_ink)
	_btn_play.add_theme_color_override("font_focus_color", navy_ink)
	_btn_play.add_theme_color_override("font_pressed_color", navy_ink)

	var im: Node = get_node_or_null("/root/InputManager")
	if im != null and im.has_signal("input_device_changed"):
		im.connect("input_device_changed", func(_g: bool) -> void: _refresh_device_badge())

	_build_new_game_button()
	_build_twilight_toggle_button()
	_build_start_fresh_confirm()
	_build_handcrafted_envelope_accent()
	_wire_controller_focus()


func _make_pill_style() -> StyleBox:
	return _btn_points.get_theme_stylebox("normal")


func _apply_pill_theme(btn: Button) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", 12)
	btn.add_theme_color_override("font_color", Color.html("#FAF3E3"))
	btn.add_theme_color_override("font_hover_color", Color.html("#F5C542"))
	btn.add_theme_color_override("font_focus_color", Color.html("#F5C542"))
	var sb: StyleBox = _make_pill_style()
	if sb != null:
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("focus", sb)


func _build_new_game_button() -> void:
	if _utility_strip == null:
		return
	_btn_new_game = Button.new()
	_btn_new_game.name = "NewGameBtn"
	_btn_new_game.text = "New Game"
	_btn_new_game.visible = false
	_apply_pill_theme(_btn_new_game)
	_btn_new_game.pressed.connect(_open_confirm_modal)
	_utility_strip.add_child(_btn_new_game)
	_utility_strip.move_child(_btn_new_game, 0)


func _build_twilight_toggle_button() -> void:
	if _utility_strip == null:
		return
	_btn_twilight = Button.new()
	_btn_twilight.name = "TwilightToggleBtn"
	_apply_pill_theme(_btn_twilight)
	_btn_twilight.pressed.connect(func() -> void:
		var am: Node = get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_ui_tick"):
			am.call("play_ui_tick")
		twilight_toggled.emit()
		_refresh_twilight_button()
	)
	_utility_strip.add_child(_btn_twilight)
	_refresh_twilight_button()


func _refresh_twilight_button() -> void:
	if _btn_twilight == null:
		return
	var sm: Node = get_node_or_null("/root/SaveManager")
	var tw: bool = true
	if sm != null and sm.has_method("get_setting"):
		tw = bool(sm.call("get_setting", "twilight_mode", true))
	_btn_twilight.text = "Mood: Twilight Desk" if tw else "Mood: Dawn Desk"


func _build_start_fresh_confirm() -> void:
	_confirm_modal = PanelContainer.new()
	_confirm_modal.name = "StartFreshConfirm"
	_confirm_modal.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.094, 0.141, 0.212, 0.97)
	sb.border_color = Color.html("#F5C542")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 14.0
	sb.content_margin_bottom = 14.0
	_confirm_modal.add_theme_stylebox_override("panel", sb)
	_confirm_modal.anchor_left = 0.0
	_confirm_modal.anchor_top = 1.0
	_confirm_modal.anchor_bottom = 1.0
	_confirm_modal.offset_left = 36.0
	_confirm_modal.offset_top = -170.0
	_confirm_modal.offset_right = 340.0
	_confirm_modal.offset_bottom = -68.0

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	var title := Label.new()
	title.text = "Start Fresh?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color.html("#F5C542"))
	vb.add_child(title)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 10)

	_confirm_yes_btn = Button.new()
	_confirm_yes_btn.text = "Reset & Play"
	_confirm_yes_btn.focus_mode = Control.FOCUS_ALL
	var gold_sb: StyleBox = _btn_play.get_theme_stylebox("normal")
	if gold_sb != null:
		_confirm_yes_btn.add_theme_stylebox_override("normal", gold_sb)
		_confirm_yes_btn.add_theme_stylebox_override("hover", gold_sb)
	_confirm_yes_btn.add_theme_color_override("font_color", Color.html("#182436"))
	_confirm_yes_btn.add_theme_color_override("font_hover_color", Color.html("#182436"))
	_confirm_yes_btn.add_theme_color_override("font_focus_color", Color.html("#182436"))
	_confirm_yes_btn.pressed.connect(func() -> void:
		_confirm_modal.visible = false
		var sm: Node = get_node_or_null("/root/SaveManager")
		if sm != null and sm.has_method("reset_save_to_defaults"):
			sm.call("reset_save_to_defaults")
		new_game_requested.emit()
		play_requested.emit()
	)
	hb.add_child(_confirm_yes_btn)

	_confirm_no_btn = Button.new()
	_confirm_no_btn.text = "Cancel"
	_apply_pill_theme(_confirm_no_btn)
	_confirm_no_btn.pressed.connect(func() -> void:
		_confirm_modal.visible = false
		if _btn_new_game != null:
			_btn_new_game.grab_focus()
	)
	hb.add_child(_confirm_no_btn)
	vb.add_child(hb)
	_confirm_modal.add_child(vb)
	add_child(_confirm_modal)


func _build_handcrafted_envelope_accent() -> void:
	var row: HBoxContainer = get_node_or_null("TopEmblem/TitleRow") as HBoxContainer
	if row == null or row.get_node_or_null("EnvelopeEmblem") != null:
		return
	var env := PanelContainer.new()
	env.name = "EnvelopeEmblem"
	env.custom_minimum_size = Vector2(36, 24)
	env.rotation = -0.16
	env.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var esb := StyleBoxFlat.new()
	esb.bg_color = Color.html("#FAF3E4")
	esb.border_color = Color.html("#182436")
	esb.set_border_width_all(2)
	esb.set_corner_radius_all(4)
	esb.shadow_color = Color(0.094, 0.141, 0.212, 0.65)
	esb.shadow_size = 3
	esb.shadow_offset = Vector2(2, 3)
	env.add_theme_stylebox_override("panel", esb)
	var seal := Label.new()
	seal.text = "●"
	seal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_theme_font_size_override("font_size", 11)
	seal.add_theme_color_override("font_color", Color.html("#C9343B"))
	env.add_child(seal)
	row.add_child(env)


func _open_confirm_modal() -> void:
	if _confirm_modal != null:
		_confirm_modal.visible = true
		if _confirm_no_btn != null:
			_confirm_no_btn.grab_focus()


func _wire_controller_focus() -> void:
	var vertical: Array[Control] = [_btn_play, _btn_destinations, _btn_settings]
	if _btn_quit != null and not OS.has_feature("web"):
		vertical.append(_btn_quit)
	vertical.append(_btn_points)
	var im: Node = get_node_or_null("/root/InputManager")
	if im != null and im.has_method("wire_focus_chain"):
		im.call("wire_focus_chain", vertical, false, true)

	var strip_btns: Array[Control] = []
	if _btn_new_game != null:
		strip_btns.append(_btn_new_game)
	strip_btns.append_array([_btn_points, _btn_music_prev, _btn_music, _btn_music_next])
	if _btn_twilight != null:
		strip_btns.append(_btn_twilight)
	for i: int in range(strip_btns.size()):
		var b: Control = strip_btns[i]
		b.focus_mode = Control.FOCUS_ALL
		if i > 0:
			b.focus_neighbor_left = b.get_path_to(strip_btns[i - 1])
		if i < strip_btns.size() - 1:
			b.focus_neighbor_right = b.get_path_to(strip_btns[i + 1])

	_secret_wax_btn.focus_mode = Control.FOCUS_ALL
	_btn_play.focus_neighbor_right = _btn_play.get_path_to(_secret_wax_btn)
	_secret_wax_btn.focus_neighbor_left = _secret_wax_btn.get_path_to(_btn_play)


func _process(delta: float) -> void:
	if not visible:
		return
	_bob_phase += delta
	_hook_timer += delta
	if _hook_timer >= 4.5:
		_hook_timer = 0.0
		_hook_idx = (_hook_idx + 1) % CURIOSITY_HOOKS.size()
		if _tagline_lbl != null:
			var tw: Tween = create_tween()
			tw.tween_property(_tagline_lbl, "modulate:a", 0.0, 0.22)
			tw.tween_callback(func() -> void: _tagline_lbl.text = CURIOSITY_HOOKS[_hook_idx])
			tw.tween_property(_tagline_lbl, "modulate:a", 1.0, 0.28)
	if _secret_wax_btn != null:
		_secret_wax_btn.pivot_offset = _secret_wax_btn.size * 0.5
		_secret_wax_btn.rotation = sin(_bob_phase * 2.2) * 0.12
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _secret_toast != null:
			_secret_toast.visible = false


func _on_secret_wax_clicked() -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_stamp_whoosh"):
		am.call("play_stamp_whoosh")
	if _secret_toast != null:
		_secret_toast.visible = true
		_toast_timer = 2.8
	secret_gag_triggered.emit()


func _cycle_music(step: int) -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("cycle_music_track"):
		am.call("cycle_music_track", step)
		if am.has_method("play_ui_tick"):
			am.call("play_ui_tick")
	_refresh_music_button()


func _refresh_music_button() -> void:
	if _btn_music == null:
		return
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("get_current_music_track"):
		var tr: Dictionary = am.call("get_current_music_track") as Dictionary
		_btn_music.text = "Music: %s" % String(tr.get("label", "Café Mischief"))


func _refresh_device_badge() -> void:
	if _device_badge_lbl == null:
		return
	var im: Node = get_node_or_null("/root/InputManager")
	if im != null and im.has_method("get_device_badge_text"):
		_device_badge_lbl.text = String(im.call("get_device_badge_text"))


func _refresh_play_buttons() -> void:
	var has_save: bool = false
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null:
		var rec: Dictionary = sm.call("get_world_record", "world_01_sunlit_town") as Dictionary
		var career: Dictionary = sm.call("get_career_stats") as Dictionary
		has_save = int(rec.get("best_score", 0)) > 0 or int(career.get("combined_points", 0)) > 0 or bool(sm.call("get_setting", "intro_seen", false))
	if _btn_play != null:
		_btn_play.text = "Continue" if has_save else "Play"
	if _btn_new_game != null:
		_btn_new_game.visible = has_save


func show_title() -> void:
	_hook_timer = 0.0
	if _secret_toast != null:
		_secret_toast.visible = false
	if _confirm_modal != null:
		_confirm_modal.visible = false
	_refresh_play_buttons()
	_refresh_music_button()
	_refresh_twilight_button()
	_refresh_device_badge()
	visible = true
	if _btn_play != null:
		_btn_play.grab_focus()


func hide_title() -> void:
	if _secret_toast != null:
		_secret_toast.visible = false
	if _confirm_modal != null:
		_confirm_modal.visible = false
	visible = false
