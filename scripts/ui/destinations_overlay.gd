class_name DestinationsOverlay
extends CanvasLayer

# Destinations Roadmap modal fed dynamically from WorldRegistry + SaveManager.
# Coming Soon cards are strictly non-interactive (disabled + MOUSE_FILTER_IGNORE).

signal play_world_requested(world_id: String)
signal closed()

const LOCK_ICON: Texture2D = preload("res://assets/icons/icon_lock.svg")
const STAR_ICON: Texture2D = preload("res://assets/icons/icon_star.svg")

@onready var _card: PanelContainer = $Center/Card
@onready var _grid: GridContainer = $Center/Card/Margin/VBox/Scroll/Grid
@onready var _close_btn: Button = $Center/Card/Margin/VBox/Footer/CloseBtn

var _style_active: StyleBoxFlat = null
var _style_locked: StyleBoxFlat = null
var _style_play_btn: StyleBoxFlat = null
var _style_play_btn_hover: StyleBoxFlat = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_styles()
	StorybookUIFX.style_gold_button(_close_btn, 12)
	StorybookUIFX.attach_button_fx(_close_btn, 1.03)
	_close_btn.pressed.connect(func() -> void: hide_overlay(true))


func _build_styles() -> void:
	_style_active = StorybookUIFX.make_parchment_card(14)

	_style_locked = StyleBoxFlat.new()
	_style_locked.bg_color = Color(0.118, 0.141, 0.231, 0.88)
	_style_locked.border_color = Color(0.45, 0.54, 0.68, 0.35)
	_style_locked.set_border_width_all(1)
	_style_locked.set_corner_radius_all(14)
	_style_locked.content_margin_left = 14.0
	_style_locked.content_margin_right = 14.0
	_style_locked.content_margin_top = 12.0
	_style_locked.content_margin_bottom = 12.0

	_style_play_btn = StorybookUIFX.make_gold_button(false, false, 12)
	_style_play_btn_hover = StorybookUIFX.make_gold_button(true, false, 12)
	_style_play_btn_hover.border_width_bottom = 3


func show_overlay() -> void:
	_rebuild_cards()
	visible = true
	var f_list: Array[Control] = []
	for ch: Node in _grid.get_children():
		var pb: Button = ch.find_child("PlayBtn_*", true, false) as Button
		if pb != null:
			f_list.append(pb)
	f_list.append(_close_btn)
	var im: Node = get_node_or_null("/root/InputManager")
	if im != null and im.has_method("wire_focus_chain"):
		im.call("wire_focus_chain", f_list, false, true)
	_close_btn.grab_focus()
	var dim_rect: ColorRect = get_node_or_null("Dim") as ColorRect
	StorybookUIFX.fade_modal_in(_card, dim_rect)


func hide_overlay(emit_sig: bool = false) -> void:
	visible = false
	if emit_sig:
		closed.emit()


func _rebuild_cards() -> void:
	for ch: Node in _grid.get_children():
		_grid.remove_child(ch)
		ch.queue_free()

	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	for w: Dictionary in WorldRegistry.get_all_worlds():
		var coming_soon: bool = bool(w.get("coming_soon", false))
		var w_id: String = String(w.get("id", ""))
		var rec_check: Dictionary = {"unlocked": not coming_soon, "best_stars": 0, "best_score": 0, "best_time": 0.0}
		if save_mgr != null and save_mgr.has_method("get_world_record"):
			rec_check = save_mgr.call("get_world_record", w_id) as Dictionary
		var is_locked_card: bool = coming_soon
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(368, 128)
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel", _style_locked if is_locked_card else _style_active)
		if is_locked_card:
			panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE if is_locked_card else Control.MOUSE_FILTER_PASS
		panel.add_child(vb)

		var head := HBoxContainer.new()
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(head)

		var title_lbl := Label.new()
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.add_theme_font_size_override("font_size", 17)
		title_lbl.add_theme_color_override("font_color", Color.html("#94A3B8") if is_locked_card else Color.html("#1A2233"))
		title_lbl.text = "%d. %s" % [int(w.get("order", 1)), String(w.get("title", ""))]
		head.add_child(title_lbl)

		if is_locked_card:
			var lock_rect := TextureRect.new()
			lock_rect.texture = LOCK_ICON
			lock_rect.custom_minimum_size = Vector2(18, 18)
			lock_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			lock_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			lock_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			head.add_child(lock_rect)

			var cs_pill := PanelContainer.new()
			cs_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cs_pill.add_theme_stylebox_override("panel", StorybookUIFX.make_stat_pill(Color(0.839, 0.227, 0.227, 0.22), Color(0.839, 0.227, 0.227, 0.65)))
			var badge := Label.new()
			badge.add_theme_font_size_override("font_size", 11)
			badge.add_theme_color_override("font_color", Color.html("#FCA5A5"))
			badge.text = "COMING SOON"
			cs_pill.add_child(badge)
			head.add_child(cs_pill)

			var sub := Label.new()
			sub.add_theme_font_size_override("font_size", 13)
			sub.add_theme_color_override("font_color", Color.html("#94A3B8"))
			sub.text = String(w.get("subtitle", ""))
			sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb.add_child(sub)

			var dossier := Label.new()
			dossier.add_theme_font_size_override("font_size", 13)
			dossier.add_theme_color_override("font_color", Color.html("#CBD5E1"))
			dossier.text = String(w.get("dossier", ""))
			dossier.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb.add_child(dossier)

			var spacer := Control.new()
			spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
			spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vb.add_child(spacer)

			var fake_btn := Button.new()
			fake_btn.name = "ComingSoonBtn_" + w_id
			fake_btn.text = "Route Sealed" if coming_soon else "Locked"
			fake_btn.disabled = true
			fake_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
			fake_btn.focus_mode = Control.FOCUS_NONE
			vb.add_child(fake_btn)
		else:
			var rec: Dictionary = rec_check

			var stars_pill := PanelContainer.new()
			stars_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			stars_pill.add_theme_stylebox_override("panel", StorybookUIFX.make_stat_pill(Color(0.902, 0.722, 0.298, 0.16), Color(0.902, 0.722, 0.298, 0.55)))
			var stars_row := HBoxContainer.new()
			stars_row.add_theme_constant_override("separation", 3)
			stars_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var earned: int = int(rec.get("best_stars", 0))
			for si: int in range(3):
				var st := TextureRect.new()
				st.texture = STAR_ICON
				st.custom_minimum_size = Vector2(16, 16)
				st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				st.modulate = Color.html("#E6B84C") if si < earned else Color(0.102, 0.133, 0.200, 0.28)
				stars_row.add_child(st)
			stars_pill.add_child(stars_row)
			head.add_child(stars_pill)

			var sub_a := Label.new()
			sub_a.add_theme_font_size_override("font_size", 13)
			sub_a.add_theme_color_override("font_color", Color.html("#334155"))
			sub_a.text = String(w.get("dossier", ""))
			sub_a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb.add_child(sub_a)

			var best_sc: int = int(rec.get("best_score", 0))
			var best_t: float = float(rec.get("best_time", 0.0))
			var time_str: String = "--:--" if best_t <= 0.0 else "%d:%02d" % [int(best_t) / 60, int(best_t) % 60]
			var stats_row := HBoxContainer.new()
			stats_row.add_theme_constant_override("separation", 8)
			stats_row.mouse_filter = Control.MOUSE_FILTER_IGNORE

			var sc_pill := PanelContainer.new()
			sc_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sc_pill.add_theme_stylebox_override("panel", StorybookUIFX.make_stat_pill(Color(0.118, 0.141, 0.231, 0.08), Color(0.902, 0.722, 0.298, 0.50)))
			var sc_lbl := Label.new()
			sc_lbl.add_theme_font_size_override("font_size", 12)
			sc_lbl.add_theme_color_override("font_color", Color.html("#1A2233"))
			sc_lbl.text = "High Score: %d" % best_sc
			sc_pill.add_child(sc_lbl)
			stats_row.add_child(sc_pill)

			var tm_pill := PanelContainer.new()
			tm_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tm_pill.add_theme_stylebox_override("panel", StorybookUIFX.make_stat_pill(Color(0.118, 0.141, 0.231, 0.08), Color(0.839, 0.227, 0.227, 0.35)))
			var tm_lbl := Label.new()
			tm_lbl.add_theme_font_size_override("font_size", 12)
			tm_lbl.add_theme_color_override("font_color", Color.html("#1A2233"))
			tm_lbl.text = "Best Time: %s" % time_str
			tm_pill.add_child(tm_lbl)
			stats_row.add_child(tm_pill)
			vb.add_child(stats_row)

			var spacer_a := Control.new()
			spacer_a.size_flags_vertical = Control.SIZE_EXPAND_FILL
			spacer_a.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vb.add_child(spacer_a)

			var play_btn := Button.new()
			play_btn.name = "PlayBtn_" + w_id
			play_btn.text = "Take Flight"
			play_btn.add_theme_font_size_override("font_size", 15)
			StorybookUIFX.style_gold_button(play_btn, 12)
			StorybookUIFX.attach_button_fx(play_btn, 1.03)
			play_btn.pressed.connect(func() -> void:
				var am: Node = get_node_or_null("/root/AudioManager")
				if am != null and am.has_method("play_ui_tick"):
					am.call("play_ui_tick")
				hide_overlay(false)
				play_world_requested.emit(w_id)
			)
			vb.add_child(play_btn)

		_grid.add_child(panel)
