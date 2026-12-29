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
	_close_btn.pressed.connect(func() -> void: hide_overlay(true))


func _build_styles() -> void:
	_style_active = StyleBoxFlat.new()
	_style_active.bg_color = Color(0.98, 0.953, 0.89, 1.0)
	_style_active.border_color = Color(0.91, 0.72, 0.29, 0.95)
	_style_active.set_border_width_all(2)
	_style_active.border_width_bottom = 4
	_style_active.set_corner_radius_all(12)
	_style_active.content_margin_left = 14.0
	_style_active.content_margin_right = 14.0
	_style_active.content_margin_top = 12.0
	_style_active.content_margin_bottom = 12.0

	_style_locked = StyleBoxFlat.new()
	_style_locked.bg_color = Color(0.145, 0.196, 0.282, 0.88)
	_style_locked.border_color = Color(0.45, 0.54, 0.68, 0.35)
	_style_locked.set_border_width_all(1)
	_style_locked.set_corner_radius_all(12)
	_style_locked.content_margin_left = 14.0
	_style_locked.content_margin_right = 14.0
	_style_locked.content_margin_top = 12.0
	_style_locked.content_margin_bottom = 12.0

	_style_play_btn = StyleBoxFlat.new()
	_style_play_btn.bg_color = Color.html("#E8B84B")
	_style_play_btn.border_color = Color.html("#9A6B12")
	_style_play_btn.border_width_bottom = 3
	_style_play_btn.set_corner_radius_all(10)
	_style_play_btn.content_margin_left = 16.0
	_style_play_btn.content_margin_right = 16.0
	_style_play_btn.content_margin_top = 6.0
	_style_play_btn.content_margin_bottom = 6.0

	_style_play_btn_hover = _style_play_btn.duplicate() as StyleBoxFlat
	_style_play_btn_hover.bg_color = Color.html("#F6CE69")
	_style_play_btn_hover.border_color = Color.html("#182436")
	_style_play_btn_hover.set_border_width_all(2)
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
	_card.pivot_offset = _card.size * 0.5
	_card.scale = Vector2(0.92, 0.92)
	_card.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(_card, "modulate:a", 1.0, 0.16)
	tw.tween_property(_card, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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
		title_lbl.add_theme_color_override("font_color", Color.html("#94A3B8") if is_locked_card else Color.html("#182436"))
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

			var badge := Label.new()
			badge.add_theme_font_size_override("font_size", 12)
			badge.add_theme_color_override("font_color", Color.html("#94A3B8"))
			badge.text = "COMING SOON"
			head.add_child(badge)

			var sub := Label.new()
			sub.add_theme_font_size_override("font_size", 13)
			sub.add_theme_color_override("font_color", Color.html("#64748B"))
			sub.text = String(w.get("subtitle", ""))
			sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb.add_child(sub)

			var dossier := Label.new()
			dossier.add_theme_font_size_override("font_size", 13)
			dossier.add_theme_color_override("font_color", Color.html("#94A3B8"))
			dossier.text = String(w.get("dossier", ""))
			dossier.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb.add_child(dossier)

			var spacer := Control.new()
			spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
			spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vb.add_child(spacer)

			var fake_btn := Button.new()
			fake_btn.name = "ComingSoonBtn_" + w_id
			fake_btn.text = "Route Sealed" if coming_soon else "Clear Level 1 to Unlock"
			fake_btn.disabled = true
			fake_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
			fake_btn.focus_mode = Control.FOCUS_NONE
			vb.add_child(fake_btn)
		else:
			var rec: Dictionary = rec_check

			var stars_row := HBoxContainer.new()
			stars_row.add_theme_constant_override("separation", 3)
			var earned: int = int(rec.get("best_stars", 0))
			for si: int in range(3):
				var st := TextureRect.new()
				st.texture = STAR_ICON
				st.custom_minimum_size = Vector2(18, 18)
				st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				st.modulate = Color.html("#F5C542") if si < earned else Color(0.55, 0.58, 0.65, 0.45)
				stars_row.add_child(st)
			head.add_child(stars_row)

			var sub_a := Label.new()
			sub_a.add_theme_font_size_override("font_size", 13)
			sub_a.add_theme_color_override("font_color", Color.html("#334155"))
			sub_a.text = String(w.get("dossier", ""))
			sub_a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb.add_child(sub_a)

			var best_sc: int = int(rec.get("best_score", 0))
			var best_t: float = float(rec.get("best_time", 0.0))
			var time_str: String = "--:--" if best_t <= 0.0 else "%d:%02d" % [int(best_t) / 60, int(best_t) % 60]
			var stat_lbl := Label.new()
			stat_lbl.add_theme_font_size_override("font_size", 13)
			stat_lbl.add_theme_color_override("font_color", Color.html("#B45309"))
			stat_lbl.text = "High Score: %d   •   Best Time: %s" % [best_sc, time_str]
			vb.add_child(stat_lbl)

			var play_btn := Button.new()
			play_btn.name = "PlayBtn_" + w_id
			play_btn.text = "Take Flight"
			play_btn.add_theme_font_size_override("font_size", 15)
			play_btn.add_theme_color_override("font_color", Color.html("#182436"))
			play_btn.add_theme_color_override("font_hover_color", Color.html("#182436"))
			play_btn.add_theme_color_override("font_focus_color", Color.html("#182436"))
			play_btn.add_theme_color_override("font_pressed_color", Color.html("#182436"))
			play_btn.add_theme_stylebox_override("normal", _style_play_btn)
			play_btn.add_theme_stylebox_override("hover", _style_play_btn_hover)
			play_btn.add_theme_stylebox_override("focus", _style_play_btn_hover)
			play_btn.add_theme_stylebox_override("pressed", _style_play_btn)
			play_btn.pressed.connect(func() -> void:
				var am: Node = get_node_or_null("/root/AudioManager")
				if am != null and am.has_method("play_ui_tick"):
					am.call("play_ui_tick")
				hide_overlay(false)
				play_world_requested.emit(w_id)
			)
			vb.add_child(play_btn)

		_grid.add_child(panel)
