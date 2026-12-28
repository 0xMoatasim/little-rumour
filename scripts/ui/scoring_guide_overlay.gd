class_name ScoringGuideOverlay
extends CanvasLayer

# Dedicated "THE PIGEON LEDGER" — strictly shown on explicit player request.
# 4 clean tabs: Universal Rules | Destination Bonuses | All Worlds (Combined) | Stars & Finale
# Plus optional Controls tab when opened from "? Guide".

signal closed()
signal replay_basics_requested()

@onready var _card: PanelContainer = $Center/LedgerCard
@onready var _tab_controls_btn: Button = $Center/LedgerCard/Margin/VBox/TabsRow/TabControls
@onready var _tab_universal_btn: Button = $Center/LedgerCard/Margin/VBox/TabsRow/TabUniversal
@onready var _tab_destinations_btn: Button = $Center/LedgerCard/Margin/VBox/TabsRow/TabDestinations
@onready var _tab_career_btn: Button = $Center/LedgerCard/Margin/VBox/TabsRow/TabCareer
@onready var _tab_stars_btn: Button = $Center/LedgerCard/Margin/VBox/TabsRow/TabStars

@onready var _page_controls: VBoxContainer = $Center/LedgerCard/Margin/VBox/ContentBox/PageControls
@onready var _controls_demo: ControlsMiniDemo = $Center/LedgerCard/Margin/VBox/ContentBox/PageControls/DemoCenter/ControlsMiniDemo
@onready var _page_universal: ScrollContainer = $Center/LedgerCard/Margin/VBox/ContentBox/PageUniversal
@onready var _universal_grid: GridContainer = $Center/LedgerCard/Margin/VBox/ContentBox/PageUniversal/Grid
@onready var _page_destinations: ScrollContainer = $Center/LedgerCard/Margin/VBox/ContentBox/PageDestinations
@onready var _destinations_list: VBoxContainer = $Center/LedgerCard/Margin/VBox/ContentBox/PageDestinations/List
@onready var _page_career: VBoxContainer = $Center/LedgerCard/Margin/VBox/ContentBox/PageCareer
@onready var _career_rank_lbl: Label = $Center/LedgerCard/Margin/VBox/ContentBox/PageCareer/RankBanner/RankLabel
@onready var _career_grid: GridContainer = $Center/LedgerCard/Margin/VBox/ContentBox/PageCareer/StatsGrid
@onready var _page_stars: VBoxContainer = $Center/LedgerCard/Margin/VBox/ContentBox/PageStars

@onready var _star1_body: Label = $Center/LedgerCard/Margin/VBox/ContentBox/PageStars/StarsGrid/Star1/V/Body
@onready var _star2_body: Label = $Center/LedgerCard/Margin/VBox/ContentBox/PageStars/StarsGrid/Star2/V/Body
@onready var _star3_body: Label = $Center/LedgerCard/Margin/VBox/ContentBox/PageStars/StarsGrid/Star3/V/Body
@onready var _btn_replay_basics: Button = get_node_or_null("Center/LedgerCard/Margin/VBox/ContentBox/PageControls/ReplayRow/ReplayBasicsBtn") as Button
@onready var _btn_close: Button = $Center/LedgerCard/Margin/VBox/FooterRow/GotItBtn

var _style_tab_active: StyleBoxFlat = null
var _style_tab_idle: StyleBoxFlat = null
var _style_cream_card: StyleBoxFlat = null
var _style_muted_card: StyleBoxFlat = null
var _active_tab: String = "universal"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_styles()
	if _controls_demo != null:
		_controls_demo.auto_tuck_on_learn = false
		_controls_demo.set_close_button_visible(false)

	_tab_controls_btn.pressed.connect(func() -> void: _select_tab("controls"))
	_tab_universal_btn.pressed.connect(func() -> void: _select_tab("universal"))
	_tab_destinations_btn.pressed.connect(func() -> void: _select_tab("destinations"))
	_tab_career_btn.pressed.connect(func() -> void: _select_tab("career"))
	_tab_stars_btn.pressed.connect(func() -> void: _select_tab("stars"))
	if _btn_replay_basics != null:
		_btn_replay_basics.pressed.connect(func() -> void: replay_basics_requested.emit())
	_btn_close.pressed.connect(func() -> void: hide_guide(true))


func _build_styles() -> void:
	_style_tab_active = StyleBoxFlat.new()
	_style_tab_active.bg_color = Color.html("#E8B84B")
	_style_tab_active.border_color = Color(0.72, 0.51, 0.12, 1.0)
	_style_tab_active.border_width_bottom = 3
	_style_tab_active.set_corner_radius_all(10)
	_style_tab_active.content_margin_left = 14.0
	_style_tab_active.content_margin_right = 14.0
	_style_tab_active.content_margin_top = 7.0
	_style_tab_active.content_margin_bottom = 7.0

	_style_tab_idle = StyleBoxFlat.new()
	_style_tab_idle.bg_color = Color(0.145, 0.212, 0.314, 1.0)
	_style_tab_idle.border_color = Color(0.91, 0.72, 0.29, 0.35)
	_style_tab_idle.set_border_width_all(1)
	_style_tab_idle.set_corner_radius_all(10)
	_style_tab_idle.content_margin_left = 14.0
	_style_tab_idle.content_margin_right = 14.0
	_style_tab_idle.content_margin_top = 7.0
	_style_tab_idle.content_margin_bottom = 7.0

	_style_cream_card = StyleBoxFlat.new()
	_style_cream_card.bg_color = Color(0.98, 0.953, 0.89, 1.0)
	_style_cream_card.border_color = Color(0.72, 0.56, 0.22, 0.75)
	_style_cream_card.set_border_width_all(2)
	_style_cream_card.border_width_bottom = 3
	_style_cream_card.set_corner_radius_all(10)
	_style_cream_card.content_margin_left = 12.0
	_style_cream_card.content_margin_right = 12.0
	_style_cream_card.content_margin_top = 8.0
	_style_cream_card.content_margin_bottom = 8.0

	_style_muted_card = StyleBoxFlat.new()
	_style_muted_card.bg_color = Color(0.145, 0.196, 0.282, 0.86)
	_style_muted_card.border_color = Color(0.45, 0.54, 0.68, 0.35)
	_style_muted_card.set_border_width_all(1)
	_style_muted_card.set_corner_radius_all(10)
	_style_muted_card.content_margin_left = 12.0
	_style_muted_card.content_margin_right = 12.0
	_style_muted_card.content_margin_top = 8.0
	_style_muted_card.content_margin_bottom = 8.0


func show_guide(initial_tab: String = "universal", include_controls_tab: bool = false) -> void:
	var am_p: Node = get_node_or_null("/root/AudioManager")
	if am_p != null and am_p.has_method("play_ui_paper_flip"):
		am_p.call("play_ui_paper_flip")
	if initial_tab == "points" or initial_tab == "rules":
		initial_tab = "universal"
	_refresh_from_score_manager()
	_tab_controls_btn.visible = include_controls_tab
	if initial_tab == "controls" and not include_controls_tab:
		initial_tab = "universal"
	_select_tab(initial_tab)
	visible = true
	var tab_ctrls: Array[Control] = [_tab_controls_btn, _tab_universal_btn, _tab_destinations_btn, _tab_career_btn, _tab_stars_btn]
	var im: Node = get_node_or_null("/root/InputManager")
	if im != null and im.has_method("wire_focus_chain"):
		im.call("wire_focus_chain", tab_ctrls, true, true)
	_btn_close.focus_mode = Control.FOCUS_ALL
	_btn_close.grab_focus()
	if _controls_demo != null:
		_controls_demo.reset_learned()

	_card.pivot_offset = _card.size * 0.5
	_card.scale = Vector2(0.92, 0.92)
	_card.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(_card, "modulate:a", 1.0, 0.16)
	tw.tween_property(_card, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func hide_guide(emit_signal: bool = false) -> void:
	visible = false
	if emit_signal:
		closed.emit()


func _select_tab(tab_id: String) -> void:
	_active_tab = tab_id
	_page_controls.visible = (tab_id == "controls")
	_page_universal.visible = (tab_id == "universal")
	_page_destinations.visible = (tab_id == "destinations")
	_page_career.visible = (tab_id == "career")
	_page_stars.visible = (tab_id == "stars")

	var pairs: Array = [
		[_tab_controls_btn, tab_id == "controls"],
		[_tab_universal_btn, tab_id == "universal"],
		[_tab_destinations_btn, tab_id == "destinations"],
		[_tab_career_btn, tab_id == "career"],
		[_tab_stars_btn, tab_id == "stars"],
	]
	for p: Array in pairs:
		var b: Button = p[0] as Button
		var active: bool = bool(p[1])
		b.add_theme_stylebox_override("normal", _style_tab_active if active else _style_tab_idle)
		b.add_theme_stylebox_override("hover", _style_tab_active if active else _style_tab_idle)
		b.add_theme_color_override("font_color", Color.html("#182436") if active else Color.html("#FAF3E3"))


func _clear_children(n: Node) -> void:
	for ch: Node in n.get_children():
		n.remove_child(ch)
		ch.queue_free()


func _make_entry_card(heading: String, val_text: String, note: String, muted: bool = false) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _style_muted_card if muted else _style_cream_card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	panel.add_child(vbox)

	var top := HBoxContainer.new()
	vbox.add_child(top)

	var title_lbl := Label.new()
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 15)
	title_lbl.add_theme_color_override("font_color", Color.html("#CBD5E1") if muted else Color.html("#182436"))
	title_lbl.text = heading
	top.add_child(title_lbl)

	if not val_text.is_empty():
		var val_lbl := Label.new()
		val_lbl.add_theme_font_size_override("font_size", 14)
		val_lbl.add_theme_color_override("font_color", Color.html("#94A3B8") if muted else Color.html("#B45309"))
		val_lbl.text = val_text
		top.add_child(val_lbl)

	var note_lbl := Label.new()
	note_lbl.add_theme_font_size_override("font_size", 13)
	note_lbl.add_theme_color_override("font_color", Color.html("#94A3B8") if muted else Color.html("#334155"))
	note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_lbl.text = note
	vbox.add_child(note_lbl)
	return panel


func _refresh_from_score_manager() -> void:
	var sm: Node = get_node_or_null("/root/ScoreManager")
	var cfg: ScoringConfig = ScoringConfig.new()
	if sm != null:
		if sm.has_method("reload_config"):
			sm.call("reload_config")
		var loaded_cfg: ScoringConfig = sm.get("config") as ScoringConfig
		if loaded_cfg != null:
			cfg = loaded_cfg

	# 1) Universal Rules (Applies across EVERY destination — zero destination-specific targets)
	_clear_children(_universal_grid)
	var universal_entries: Array[Array] = [
		["Direct Drop", "+%d" % cfg.direct_drop_pts, "Unsolicited correspondence. Mildly rude, remarkably effective."],
		["Perfect Drop", "+%d" % (cfg.direct_drop_pts + cfg.perfect_drop_bonus_pts), "Dead-center delivery. Gravity does the editorial work."],
		["Face-to-Face Rumor Huddle", "+%d x Chain" % cfg.confirmed_huddle_base_pts, "Rumors travel strictly by mouth. Two citizens meet, whisper, and panic."],
		["Swoop Whisper", "+%d" % cfg.swoop_whisper_pts, "Low-altitude flyby briefing. Works even when your pouch is empty."],
		["Clean Officer Escape", "+%d" % cfg.officer_escape_pts, "Outfly or juke a pursuing Officer for 4s. Zero arrests on record."],
		["Chain Multiplier", "1.0x -> 2.5x", "Keep conversations active within %.1fs. 3 hits = 1.5x, 5 = 2.0x, 8+ = 2.5x." % cfg.chain_window_sec],
		["Mail Posts (3/3)", "3 Envelopes", "Fly over any Mail Post to automatically restore your mail pouch whenever supplies run dry."],
		["Officer Pursuit & Panic (0-100%)", "-%d%% on Trip" % cfg.shush_panic_penalty, "Officers spot low passes. Tripping resets Chain; you never get arrested."],
		["Whispers & Buzz (Casebook [B])", "0% -> 100%", "Whispers track active citizen huddles. Buzz tracks town-wide rumor momentum (Escalation / Drama Max)."],
	]
	for item: Array in universal_entries:
		_universal_grid.add_child(_make_entry_card(String(item[0]), String(item[1]), String(item[2]), false))

	# 2) Destination Bonuses (Driven dynamically from WorldRegistry)
	_clear_children(_destinations_list)
	for w: Dictionary in WorldRegistry.get_all_worlds(cfg):
		var coming_soon: bool = bool(w.get("coming_soon", false))
		var header := Label.new()
		header.add_theme_font_size_override("font_size", 16)
		if coming_soon:
			header.add_theme_color_override("font_color", Color.html("#94A3B8"))
			header.text = "%s  (Coming Soon)" % String(w.get("title", ""))
			_destinations_list.add_child(header)
			_destinations_list.add_child(_make_entry_card("Sealed Dossier", "LOCKED", String(w.get("bonuses_note", "Destination dossier sealed. Bonus entries pending.")), true))
		else:
			header.add_theme_color_override("font_color", Color.html("#F5C542"))
			header.text = "%s  (Active)" % String(w.get("title", ""))
			_destinations_list.add_child(header)
			var grid := GridContainer.new()
			grid.columns = 2
			grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_theme_constant_override("h_separation", 10)
			grid.add_theme_constant_override("v_separation", 8)
			_destinations_list.add_child(grid)
			var bonuses: Array = w.get("bonuses", []) as Array
			for b_var: Variant in bonuses:
				var b: Dictionary = b_var as Dictionary
				grid.add_child(_make_entry_card(String(b.get("title", "")), String(b.get("val", "")), String(b.get("note", "")), false))

	# 3) All Worlds (Combined Career Ledger from SaveManager)
	_clear_children(_career_grid)
	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	var stats: Dictionary = {
		"combined_points": 0,
		"total_stars": 0,
		"max_stars": 3,
		"lifetime_perfect_drops": 0,
		"total_rumors_started": 0,
		"total_officer_escapes": 0,
		"highest_single_run_score": 0,
		"career_rank": "Probationary Bird",
	}
	if save_mgr != null and save_mgr.has_method("get_career_stats"):
		stats = save_mgr.call("get_career_stats") as Dictionary
	_career_rank_lbl.text = "Career Rank: %s" % String(stats.get("career_rank", "Probationary Bird"))
	var career_cards: Array[Array] = [
		["Combined Career Points", _fmt_num(int(stats.get("combined_points", 0))), "Lifetime score accumulated across all playable destinations."],
		["Total Crown Stars", "%d / %d" % [int(stats.get("total_stars", 0)), int(stats.get("max_stars", 3))], "Scales automatically as new cities unlock."],
		["Lifetime Perfect Drops", str(int(stats.get("lifetime_perfect_drops", 0))), "Center-mass deliveries logged in official pigeon archives."],
		["Total Rumors Started", str(int(stats.get("total_rumors_started", 0))), "Citizens successfully persuaded to question local authority."],
		["Total Officer Escapes", str(int(stats.get("total_officer_escapes", 0))), "Pursuing Officers outmaneuvered cleanly without incident."],
		["Highest Single-Run Score", _fmt_num(int(stats.get("highest_single_run_score", 0))), "Personal record for one uninterrupted municipal spiral."],
	]
	for cc: Array in career_cards:
		_career_grid.add_child(_make_entry_card(String(cc[0]), String(cc[1]), String(cc[2]), false))

	# 4) Stars & Finale
	_star1_body.text = "Escalate town panic and complete the finale sequence. Respectable debut."
	_star2_body.text = "Clear %s pts OR trigger %d destination stunts. People will talk." % [_fmt_num(cfg.star2_score_req), cfg.star2_setpieces_req]
	_star3_body.text = (
		"Clear %s pts, trigger %d+ stunts, AND intercept the finale escape (or finish under %ds hitting all 3)."
		% [_fmt_num(cfg.star3_score_req), cfg.star3_setpieces_req, int(cfg.star3_fast_time_sec)]
	)


func _fmt_num(n: int) -> String:
	var s: String = str(n)
	if s.length() <= 3:
		return s
	return s.substr(0, s.length() - 3) + "," + s.substr(s.length() - 3)
