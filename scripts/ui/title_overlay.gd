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
signal wardrobe_requested()
signal settings_requested()
signal quit_requested()
signal secret_gag_triggered()
signal twilight_toggled()
signal reel_dot_selected(skit_idx: int)

const SKIT_TITLES: PackedStringArray = [
	"1. The Morning Scoop",
	"2. No Flight Plan",
	"3. The Cheese Incident",
	"4. Shiny Object",
	"5. Front-Page Menace",
	"6. The Courier Parade",
]


class LogoCrownWidget extends Control:
	var gleam_phase: float = 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(36, 26)
		size = Vector2(36, 26)
		pivot_offset = Vector2(18, 22)
		rotation = deg_to_rad(-12.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var poly := PackedVector2Array([
			Vector2(5, 22),
			Vector2(3, 8),
			Vector2(11, 14),
			Vector2(18, 4),
			Vector2(25, 14),
			Vector2(33, 8),
			Vector2(31, 22),
		])
		# Crisp navy drop shadow
		var sh := PackedVector2Array()
		for p: Vector2 in poly:
			sh.append(p + Vector2(1.5, 2.0))
		draw_colored_polygon(sh, Color(0.094, 0.141, 0.212, 0.72))
		# Rich gold body
		draw_colored_polygon(poly, Color.html("#F7CA44"))
		# Lower crown band
		draw_rect(Rect2(Vector2(5, 18.5), Vector2(26, 3.8)), Color.html("#E2A425"))
		# Subtle animated gleam stripe
		var g_x: float = lerpf(-4.0, 38.0, fmod(gleam_phase * 0.38, 1.0))
		if g_x > 2.0 and g_x < 34.0:
			draw_line(Vector2(g_x, 7.0), Vector2(g_x - 4.0, 21.0), Color(1.0, 0.99, 0.88, 0.78), 3.0)
		# Crisp navy ink outline
		var closed := poly.duplicate()
		closed.append(poly[0])
		draw_polyline(closed, Color.html("#182436"), 2.2, true)
		# Pearl tips & jewel dot
		for tip: Vector2 in [Vector2(3, 7), Vector2(18, 3.5), Vector2(33, 7)]:
			draw_circle(tip, 2.3, Color.html("#FFF8E6"))
			draw_arc(tip, 2.3, 0.0, TAU, 10, Color.html("#182436"), 1.4)
		draw_circle(Vector2(18, 20.0), 1.9, Color.html("#D6383E"))


class LogoEnvelopeWidget extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(54, 38)
		size = Vector2(54, 38)
		size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pivot_offset = Vector2(27, 19)
		rotation = deg_to_rad(-7.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var ink := Color.html("#182436")
		var r := Rect2(Vector2(3, 3), Vector2(48, 32))
		# Drop shadow
		draw_rect(Rect2(Vector2(5, 6), Vector2(48, 32)), Color(0.094, 0.141, 0.212, 0.58))
		# Warm cream envelope body
		draw_rect(r, Color.html("#FAF3E4"))
		# Slightly warmer bottom/top fold shading
		var bot := PackedVector2Array([Vector2(3, 35), Vector2(27, 18), Vector2(51, 35)])
		draw_colored_polygon(bot, Color.html("#EFE2C7"))
		# Lower diagonal crease lines
		draw_line(Vector2(3, 35), Vector2(21, 18), Color(0.24, 0.30, 0.42, 0.65), 1.6, true)
		draw_line(Vector2(51, 35), Vector2(33, 18), Color(0.24, 0.30, 0.42, 0.65), 1.6, true)
		# Top V-flap cream fill + dark ink lines
		var top_flap := PackedVector2Array([Vector2(3, 3), Vector2(51, 3), Vector2(27, 21)])
		draw_colored_polygon(top_flap, Color.html("#FFFDF6"))
		draw_polyline(PackedVector2Array([Vector2(3, 3), Vector2(27, 21), Vector2(51, 3)]), ink, 2.0, true)
		# Crisp envelope perimeter border
		draw_rect(r, ink, false, 2.2)
		# Neat crimson wax seal centered on V-flap tip
		draw_circle(Vector2(27, 20), 6.2, Color.html("#C9343B"))
		draw_arc(Vector2(27, 20), 4.2, 0.0, TAU, 16, Color.html("#941D24"), 1.3)
		draw_arc(Vector2(27, 20), 6.2, 0.0, TAU, 18, ink, 1.4)
		draw_circle(Vector2(25.2, 18.2), 1.4, Color(1.0, 0.72, 0.72, 0.75))


class ReelDotWidget extends Control:
	var skit_index: int = 0
	var is_active: bool = false
	var progress_01: float = 0.0
	var clicked_cb: Callable = Callable()

	func _init(p_idx: int, p_cb: Callable) -> void:
		skit_index = p_idx
		clicked_cb = p_cb
		custom_minimum_size = Vector2(14, 14)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = SKIT_TITLES[p_idx] if p_idx < SKIT_TITLES.size() else ""

	func set_state(p_active: bool, p_prog: float) -> void:
		is_active = p_active
		progress_01 = clampf(p_prog, 0.0, 1.0)
		var target_w: float = 36.0 if is_active else 14.0
		if absf(custom_minimum_size.x - target_w) > 0.5:
			custom_minimum_size.x = target_w
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				if clicked_cb.is_valid():
					clicked_cb.call(skit_index)
				accept_event()

	func _draw() -> void:
		var w: float = size.x
		var h: float = 10.0
		var y0: float = (size.y - h) * 0.5
		var bg := Color(0.094, 0.141, 0.212, 0.90)
		var border := Color.html("#F5C542") if is_active else Color(0.95, 0.77, 0.26, 0.45)
		draw_rect(Rect2(Vector2(0, y0), Vector2(w, h)), bg)
		if is_active:
			var fill_w: float = maxf(4.0, (w - 4.0) * progress_01)
			draw_rect(Rect2(Vector2(2, y0 + 2.0), Vector2(fill_w, h - 4.0)), Color.html("#F5C542"))
		draw_rect(Rect2(Vector2(0, y0), Vector2(w, h)), border, false, 1.5)


@onready var _title_lbl: Label = $TopEmblem/TitleRow/Title
@onready var _tagline_lbl: Label = $TopEmblem/Tagline
@onready var _btn_play: Button = $ActionDock/PlayBtn
@onready var _btn_destinations: Button = $ActionDock/DestinationsBtn
@onready var _btn_wardrobe: Button = $ActionDock/WardrobeBtn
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

var _bob_phase: float = 0.0
var _toast_timer: float = 0.0
var _btn_new_game: Button = null
var _btn_twilight: Button = null
var _confirm_modal: PanelContainer = null
var _confirm_yes_btn: Button = null
var _confirm_no_btn: Button = null
var _crown_widget: LogoCrownWidget = null
var _reel_dots: Array[ReelDotWidget] = []
var _reel_dots_bar: PanelContainer = null
var _reel_tagline_override: String = ""
var _reel_mood_override: String = ""
var _tagline_tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_btn_play.pressed.connect(func() -> void: play_requested.emit())
	_btn_play.mouse_entered.connect(func() -> void: play_hovered.emit())
	_btn_destinations.pressed.connect(func() -> void: destinations_requested.emit())
	_btn_destinations.mouse_entered.connect(func() -> void: destinations_hovered.emit())
	if _btn_wardrobe != null:
		_btn_wardrobe.pressed.connect(func() -> void: wardrobe_requested.emit())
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
	_build_reel_dots_bar()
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
	if not _reel_mood_override.is_empty():
		_btn_twilight.text = "Mood: %s" % _reel_mood_override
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
	if row == null:
		return
	if _title_lbl != null and _title_lbl.get_node_or_null("CrownOverR") == null:
		_crown_widget = LogoCrownWidget.new()
		_crown_widget.name = "CrownOverR"
		var fnt: Font = _title_lbl.get_theme_font("font")
		var fsz: int = _title_lbl.get_theme_font_size("font_size")
		var title_txt: String = _title_lbl.text if not _title_lbl.text.is_empty() else "TINY RUMOR"
		var full_w: float = fnt.get_string_size(title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x if fnt != null else 350.0
		var r_w: float = fnt.get_string_size("R", HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x if fnt != null else 34.0
		_crown_widget.position = Vector2(full_w - r_w * 0.56 - 16.0, -14.0)
		_title_lbl.add_child(_crown_widget)
	if row.get_node_or_null("EnvelopeEmblem") == null:
		var env := LogoEnvelopeWidget.new()
		env.name = "EnvelopeEmblem"
		row.add_child(env)


func _build_reel_dots_bar() -> void:
	if _reel_dots_bar != null:
		return
	_reel_dots_bar = PanelContainer.new()
	_reel_dots_bar.name = "ReelDotsBar"
	_reel_dots_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_reel_dots_bar.anchor_left = 0.625
	_reel_dots_bar.anchor_right = 0.625
	_reel_dots_bar.anchor_top = 1.0
	_reel_dots_bar.anchor_bottom = 1.0
	_reel_dots_bar.offset_left = -104.0
	_reel_dots_bar.offset_right = 104.0
	_reel_dots_bar.offset_top = -78.0
	_reel_dots_bar.offset_bottom = -54.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.10, 0.16, 0.62)
	sb.border_color = Color(0.91, 0.72, 0.29, 0.50)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	_reel_dots_bar.add_theme_stylebox_override("panel", sb)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reel_dots_bar.add_child(hb)

	_reel_dots.clear()
	for i: int in range(SKIT_TITLES.size()):
		var dot := ReelDotWidget.new(i, Callable(self, "_on_reel_dot_clicked"))
		hb.add_child(dot)
		_reel_dots.append(dot)
	add_child(_reel_dots_bar)
	update_reel_progress(0, 0.0)


func _on_reel_dot_clicked(skit_idx: int) -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_ui_tick"):
		am.call("play_ui_tick")
	reel_dot_selected.emit(skit_idx)


func set_reel_tagline(txt: String, instant: bool = false) -> void:
	if txt.is_empty() or _tagline_lbl == null:
		return
	if txt == _reel_tagline_override and not instant:
		return
	_reel_tagline_override = txt
	if _tagline_tween != null and _tagline_tween.is_valid():
		_tagline_tween.kill()
		_tagline_tween = null
	if instant or not visible:
		_tagline_lbl.text = txt
		_tagline_lbl.modulate.a = 1.0
		return
	_tagline_tween = create_tween()
	_tagline_tween.tween_property(_tagline_lbl, "modulate:a", 0.0, 0.18)
	_tagline_tween.tween_callback(func() -> void:
		if is_instance_valid(_tagline_lbl):
			_tagline_lbl.text = txt
	)
	_tagline_tween.tween_property(_tagline_lbl, "modulate:a", 1.0, 0.24)


func set_reel_mood_label(mood_txt: String) -> void:
	_reel_mood_override = mood_txt
	_refresh_twilight_button()


func update_reel_progress(active_idx: int, progress_01: float) -> void:
	for i: int in range(_reel_dots.size()):
		_reel_dots[i].set_state(i == active_idx, progress_01 if i == active_idx else 0.0)


func _open_confirm_modal() -> void:
	if _confirm_modal != null:
		_confirm_modal.visible = true
		if _confirm_no_btn != null:
			_confirm_no_btn.grab_focus()


func _wire_controller_focus() -> void:
	var vertical: Array[Control] = [_btn_play, _btn_destinations]
	if _btn_wardrobe != null:
		vertical.append(_btn_wardrobe)
	vertical.append(_btn_settings)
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
	if _crown_widget != null:
		_crown_widget.gleam_phase = _bob_phase
		_crown_widget.queue_redraw()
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
	if _tagline_tween != null and _tagline_tween.is_valid():
		_tagline_tween.kill()
		_tagline_tween = null
	if _secret_toast != null:
		_secret_toast.visible = false
	if _confirm_modal != null:
		_confirm_modal.visible = false
	visible = false
