class_name VictoryOverlay
extends CanvasLayer

# "THE DAILY CRUMB" Front Page Finale Summary:
# Defaults to an unobstructed lower-third drawer so the live Koi Pond Mayor aftermath stays visible,
# with Expand Newspaper / Hide Card controls, dynamic UPCOMING EDITIONS from WorldRegistry,
# Crown Stars, NEW BEST! stamp, Next Star Cue, and Level 2 Next Level preview.

signal keep_flying_requested()
signal replay_requested()
signal main_menu_requested()
signal destinations_requested()

@onready var _backdrop: ColorRect = $Backdrop
@onready var _card: PanelContainer = $LayoutRoot/NewspaperCard
@onready var _expand_btn: Button = $LayoutRoot/NewspaperCard/Margin/VBox/Masthead/MastHBox/ExpandBtn
@onready var _hide_btn: Button = $LayoutRoot/NewspaperCard/Margin/VBox/Masthead/MastHBox/HideBtn
@onready var _show_card_btn: Button = $LayoutRoot/ShowCardBtn

@onready var _headline_lbl: Label = $LayoutRoot/NewspaperCard/Margin/VBox/HeadlineRow/Headline
@onready var _new_best_stamp: PanelContainer = $LayoutRoot/NewspaperCard/Margin/VBox/HeadlineRow/NewBestStamp
@onready var _subhead_lbl: Label = $LayoutRoot/NewspaperCard/Margin/VBox/Subhead

@onready var _title_badge_lbl: Label = $LayoutRoot/NewspaperCard/Margin/VBox/CompactStatusRow/TitleBadge/TitleText
@onready var _style_tag: PanelContainer = $LayoutRoot/NewspaperCard/Margin/VBox/CompactStatusRow/StyleBadge
@onready var _stars: Array[TextureRect] = [
	$LayoutRoot/NewspaperCard/Margin/VBox/CompactStatusRow/StarsRow/Star0,
	$LayoutRoot/NewspaperCard/Margin/VBox/CompactStatusRow/StarsRow/Star1,
	$LayoutRoot/NewspaperCard/Margin/VBox/CompactStatusRow/StarsRow/Star2,
]

@onready var _story_row: HBoxContainer = $LayoutRoot/NewspaperCard/Margin/VBox/StoryRow
@onready var _snapshot_rect: TextureRect = $LayoutRoot/NewspaperCard/Margin/VBox/StoryRow/PhotoFrame/PhotoVBox/SnapshotRect
@onready var _fallback_seal: PanelContainer = $LayoutRoot/NewspaperCard/Margin/VBox/StoryRow/PhotoFrame/PhotoVBox/FallbackSeal
@onready var _photo_caption: Label = $LayoutRoot/NewspaperCard/Margin/VBox/StoryRow/PhotoFrame/PhotoVBox/PhotoCaption
@onready var _quote1: Label = $LayoutRoot/NewspaperCard/Margin/VBox/StoryRow/RightCol/WitnessQuote1
@onready var _quote2: Label = $LayoutRoot/NewspaperCard/Margin/VBox/StoryRow/RightCol/WitnessQuote2

@onready var _stats_lbl: Label = $LayoutRoot/NewspaperCard/Margin/VBox/StatsLabel
@onready var _metrics_lbl: Label = $LayoutRoot/NewspaperCard/Margin/VBox/MetricsLabel
@onready var _next_star_cue: Label = $LayoutRoot/NewspaperCard/Margin/VBox/NextStarCue

@onready var _teaser_section: VBoxContainer = $LayoutRoot/NewspaperCard/Margin/VBox/TeaserSection
@onready var _teaser2_kicker: Label = $LayoutRoot/NewspaperCard/Margin/VBox/TeaserSection/TeasersRow/Level2Card/V/Top/Kicker
@onready var _teaser2_head: Label = $LayoutRoot/NewspaperCard/Margin/VBox/TeaserSection/TeasersRow/Level2Card/V/Head
@onready var _teaser3_kicker: Label = $LayoutRoot/NewspaperCard/Margin/VBox/TeaserSection/TeasersRow/Level3Card/V/Top/Kicker
@onready var _teaser3_head: Label = $LayoutRoot/NewspaperCard/Margin/VBox/TeaserSection/TeasersRow/Level3Card/V/Head

@onready var _btn_next_level: Button = $LayoutRoot/NewspaperCard/Margin/VBox/ButtonsRow/NextLevelBtn
@onready var _btn_keep_flying: Button = $LayoutRoot/NewspaperCard/Margin/VBox/ButtonsRow/KeepFlyingBtn
@onready var _btn_replay: Button = $LayoutRoot/NewspaperCard/Margin/VBox/ButtonsRow/ReplayBtn
@onready var _btn_menu: Button = $LayoutRoot/NewspaperCard/Margin/VBox/ButtonsRow/MenuBtn

@onready var _next_preview: PanelContainer = $LayoutRoot/NextLevelPreview
@onready var _preview_tag: Label = $LayoutRoot/NextLevelPreview/Margin/V/Top/Tag
@onready var _preview_body: Label = $LayoutRoot/NextLevelPreview/Margin/V/Body
@onready var _preview_dest_btn: Button = $LayoutRoot/NextLevelPreview/Margin/V/Row/DestinationsBtn
@onready var _preview_back_btn: Button = $LayoutRoot/NextLevelPreview/Margin/V/Row/BackBtn

var _is_expanded: bool = false
var _badges_row: HFlowContainer = null
var _chain_row: PanelContainer = null
var _chain_box: HBoxContainer = null
var _btn_save_page: Button = null
var _last_snapshot: ImageTexture = null
var _save_toast_timer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_expand_btn.pressed.connect(_toggle_expanded)
	_hide_btn.pressed.connect(_hide_card_only)
	_show_card_btn.pressed.connect(_show_card_again)
	_btn_next_level.pressed.connect(_open_next_level_preview)
	_btn_keep_flying.pressed.connect(func() -> void: keep_flying_requested.emit())
	_btn_replay.pressed.connect(func() -> void: replay_requested.emit())
	_btn_menu.pressed.connect(func() -> void: main_menu_requested.emit())
	_preview_dest_btn.pressed.connect(func() -> void:
		_next_preview.visible = false
		destinations_requested.emit()
	)
	_preview_back_btn.pressed.connect(func() -> void: _next_preview.visible = false)
	_build_run_badges_row()
	_build_mutation_chain_row()
	_build_save_page_button()


func _process(delta: float) -> void:
	if _save_toast_timer > 0.0:
		_save_toast_timer -= delta
		if _save_toast_timer <= 0.0 and _btn_save_page != null:
			_btn_save_page.text = "Save Front Page"


func _build_mutation_chain_row() -> void:
	var vbox: VBoxContainer = _card.get_node_or_null("Margin/VBox") as VBoxContainer
	if vbox == null:
		return
	_chain_row = PanelContainer.new()
	_chain_row.name = "MutationChainPanel"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.95, 0.91, 0.80, 0.98)
	sb.border_color = Color(0.075, 0.114, 0.176, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	_chain_row.add_theme_stylebox_override("panel", sb)
	var inner_v := VBoxContainer.new()
	inner_v.add_theme_constant_override("separation", 3)
	var header := Label.new()
	header.text = "HOW IT STARTED  →  HOW IT ENDED"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 10)
	header.add_theme_color_override("font_color", Color.html("#131D2D"))
	inner_v.add_child(header)
	_chain_box = HBoxContainer.new()
	_chain_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_chain_box.add_theme_constant_override("separation", 6)
	inner_v.add_child(_chain_box)
	_chain_row.add_child(inner_v)
	_chain_row.visible = false
	vbox.add_child(_chain_row)
	if _teaser_section != null:
		vbox.move_child(_chain_row, _teaser_section.get_index())


func _populate_mutation_chain(chain: Array) -> void:
	if _chain_row == null or _chain_box == null:
		return
	for ch: Node in _chain_box.get_children():
		ch.queue_free()
	if chain.is_empty():
		_chain_row.visible = false
		return
	var step_sb := StyleBoxFlat.new()
	step_sb.bg_color = Color.html("#131D2D")
	step_sb.border_color = Color.html("#F5C542")
	step_sb.set_border_width_all(1)
	step_sb.set_corner_radius_all(5)
	step_sb.content_margin_left = 7.0
	step_sb.content_margin_right = 7.0
	step_sb.content_margin_top = 3.0
	step_sb.content_margin_bottom = 3.0
	for i: int in range(chain.size()):
		if i > 0:
			var arr := Label.new()
			arr.text = "→"
			arr.add_theme_font_size_override("font_size", 13)
			arr.add_theme_color_override("font_color", Color.html("#E15A46"))
			_chain_box.add_child(arr)
		var entry: Dictionary = chain[i] as Dictionary if typeof(chain[i]) == TYPE_DICTIONARY else {}
		var role: String = String(entry.get("archetype", "CITIZEN")).to_upper()
		var claim: String = String(entry.get("claim", ""))
		if claim.length() > 38:
			claim = claim.substr(0, 35) + "..."
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", step_sb)
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lb := Label.new()
		lb.text = "%s: \"%s\"" % [role, claim]
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.add_theme_font_size_override("font_size", 10)
		lb.add_theme_color_override("font_color", Color.html("#F8F4E6"))
		pc.add_child(lb)
		_chain_box.add_child(pc)


func _build_save_page_button() -> void:
	var btn_row: HBoxContainer = _card.get_node_or_null("Margin/VBox/ButtonsRow") as HBoxContainer
	if btn_row == null:
		return
	_btn_save_page = Button.new()
	_btn_save_page.name = "SavePageBtn"
	_btn_save_page.text = "Save Front Page"
	_btn_save_page.focus_mode = Control.FOCUS_ALL
	var ref_sb: StyleBox = _btn_keep_flying.get_theme_stylebox("normal")
	if ref_sb != null:
		_btn_save_page.add_theme_stylebox_override("normal", ref_sb)
		_btn_save_page.add_theme_stylebox_override("hover", ref_sb)
	_btn_save_page.pressed.connect(_on_save_front_page_pressed)
	btn_row.add_child(_btn_save_page)
	btn_row.move_child(_btn_save_page, mini(1, btn_row.get_child_count() - 1))


func _on_save_front_page_pressed() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_ui_tick"):
		am.call("play_ui_tick")
	if DisplayServer.get_name() == "headless":
		return
	# Expand temporarily so the saved PNG captures the full newspaper front page
	var img: Image = null
	var vp: Viewport = get_viewport()
	if vp != null and vp.get_texture() != null:
		await RenderingServer.frame_post_draw
		if not is_instance_valid(self) or not is_inside_tree():
			return
		vp = get_viewport()
		if vp != null and vp.get_texture() != null:
			img = vp.get_texture().get_image()
	elif _last_snapshot != null:
		img = _last_snapshot.get_image()
	if img == null or img.is_empty():
		return
	if OS.has_feature("web"):
		var png_buf: PackedByteArray = img.save_png_to_buffer()
		var fname_web: String = "daily_crumb_%d.png" % Time.get_unix_time_from_system()
		JavaScriptBridge.download_buffer(png_buf, fname_web, "image/png")
		if _btn_save_page != null:
			_btn_save_page.text = "Downloaded!"
			_save_toast_timer = 2.4
		return
	var save_path: String = "user://daily_crumb_%d.png" % Time.get_unix_time_from_system()
	var err: Error = img.save_png(save_path)
	if _btn_save_page != null:
		_btn_save_page.text = "Saved PNG!" if err == OK else "Save Failed"
		_save_toast_timer = 2.4


func _build_run_badges_row() -> void:
	var vbox: VBoxContainer = _card.get_node_or_null("Margin/VBox") as VBoxContainer
	if vbox == null:
		return
	_badges_row = HFlowContainer.new()
	_badges_row.name = "RunBadgesRow"
	_badges_row.alignment = FlowContainer.ALIGNMENT_CENTER
	_badges_row.add_theme_constant_override("h_separation", 8)
	_badges_row.add_theme_constant_override("v_separation", 4)
	_badges_row.visible = false
	vbox.add_child(_badges_row)
	if _teaser_section != null:
		vbox.move_child(_badges_row, _teaser_section.get_index())


func _populate_run_badges(badges: Array) -> void:
	if _badges_row == null:
		return
	for ch: Node in _badges_row.get_children():
		ch.queue_free()
	var chip_sb := StyleBoxFlat.new()
	chip_sb.bg_color = Color(0.14, 0.21, 0.31, 0.96)
	chip_sb.border_color = Color(0.95, 0.76, 0.26, 0.90)
	chip_sb.set_border_width_all(1)
	chip_sb.set_corner_radius_all(8)
	chip_sb.content_margin_left = 8.0
	chip_sb.content_margin_right = 8.0
	chip_sb.content_margin_top = 2.0
	chip_sb.content_margin_bottom = 2.0
	for b: Variant in badges:
		var lbl_txt: String = String(b.get("label", b)) if typeof(b) == TYPE_DICTIONARY else String(b)
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", chip_sb)
		var lb := Label.new()
		lb.text = "STAMP: %s" % lbl_txt
		lb.add_theme_font_size_override("font_size", 11)
		lb.add_theme_color_override("font_color", Color(0.98, 0.85, 0.36, 1.0))
		pc.add_child(lb)
		_badges_row.add_child(pc)


func show_daily_crumb(stats: Dictionary) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_newspaper_thwap"):
		am.call("play_newspaper_thwap")

	var stars: int = clampi(int(stats.get("stars", 3)), 1, 3)
	var peak_panic: int = int(stats.get("peak_panic", 100))
	var max_chain: int = int(stats.get("max_chain", 1))
	var set_pieces: int = int(stats.get("set_pieces", 0))
	var clear_sec: float = float(stats.get("clear_time", 60.0))
	var style_bonus: bool = bool(stats.get("style_bonus", false))
	var new_best: bool = bool(stats.get("new_best", false))
	var perfect_drops: int = int(stats.get("perfect_drops", 0))
	var pigeon_title: String = String(stats.get("pigeon_title", "SNIPER COURIER"))
	var story_twist: int = int(stats.get("story_twist", 0))
	var quotes: Array = stats.get("witness_quotes", []) as Array
	var snap: ImageTexture = stats.get("snapshot", null) as ImageTexture
	_last_snapshot = snap
	var mut_chain: Array = stats.get("mutation_chain", []) as Array
	_populate_mutation_chain(mut_chain)

	var total_score: int = int(stats.get("total_score", 0))
	var drops_score: int = int(stats.get("drops_score", 0))
	var chains_score: int = int(stats.get("chains_score", 0))
	var setpieces_score: int = int(stats.get("setpieces_score", 0))
	var finale_score: int = int(stats.get("finale_score", 0))
	var best_score: int = maxi(total_score, int(stats.get("best_score", total_score)))

	match story_twist:
		1:
			_headline_lbl.text = "MAYOR ACTUALLY 3 PIGEONS IN A SUIT!"
			_subhead_lbl.text = "\"Feathers flew mid-speech right before the emergency koi-pond dive.\""
			_photo_caption.text = "ACTUAL PHOTO: Three cooing officials treading pond water."
		2:
			_headline_lbl.text = "SECRET CROISSANT AGENDA EXPOSED!"
			_subhead_lbl.text = "\"Mayoral pastry concealment unraveled live beside the carp lagoon.\""
			_photo_caption.text = "ACTUAL PHOTO: Flaky evidence floating near the lily pads."
		_:
			_headline_lbl.text = "MAYOR EXPOSED AS ALIEN!"
			_subhead_lbl.text = "\"He jumped right in to avoid answering one question.\""
			_photo_caption.text = "ACTUAL PHOTO: Top hat adrift while citizens watch from shore."

	_new_best_stamp.visible = new_best
	_title_badge_lbl.text = pigeon_title
	_style_tag.visible = style_bonus

	if quotes.size() >= 1:
		_quote1.text = String(quotes[0])
	if quotes.size() >= 2:
		_quote2.text = String(quotes[1])

	if snap != null:
		_snapshot_rect.texture = snap
		_snapshot_rect.visible = true
		_fallback_seal.visible = false
	else:
		_snapshot_rect.visible = false
		_fallback_seal.visible = true

	var mins: int = int(clear_sec) / 60
	var secs: int = int(clear_sec) % 60
	_stats_lbl.text = "Drops: +%d   |   Chains: +%d   |   Set-Pieces: +%d   |   Finale: +%d   |   TOTAL: %d  (Best: %d)" % [
		drops_score, chains_score, setpieces_score, finale_score, total_score, best_score
	]
	_metrics_lbl.text = "Peak Panic: %d%%   |   Perfect Drops: %d   |   Max Chain: %d   |   Set-Pieces: %d / 3   |   Time: %d:%02d" % [
		peak_panic, perfect_drops, max_chain, set_pieces, mins, secs
	]

	for i: int in range(3):
		if i < stars:
			_stars[i].modulate = Color(1.0, 0.90, 0.34, 1.0)
		else:
			_stars[i].modulate = Color(0.55, 0.56, 0.60, 0.40)

	if stars < 3:
		_next_star_cue.visible = true
		if total_score < 2400:
			_next_star_cue.text = "3-Crown Goal: Reach 2,400+ pts + stunts & pond plunge — nearly scandalous enough."
		else:
			_next_star_cue.text = "3-Crown Goal: Trigger more city stunts & expose the Mayor faster!"
	else:
		_next_star_cue.visible = false

	_sync_upcoming_editions()
	var badges_arr: Array = stats.get("run_badges", []) as Array
	_populate_run_badges(badges_arr)
	_next_preview.visible = false
	_show_card_btn.visible = false
	_card.visible = true
	_set_expanded(false)

	visible = true
	var v_btns: Array[Control] = [_btn_next_level, _btn_keep_flying, _btn_replay, _btn_menu]
	var im: Node = get_node_or_null("/root/InputManager")
	if im != null and im.has_method("wire_focus_chain"):
		im.call("wire_focus_chain", v_btns, true, true)
	var p_btns: Array[Control] = [_preview_dest_btn, _preview_back_btn]
	if im != null and im.has_method("wire_focus_chain"):
		im.call("wire_focus_chain", p_btns, true, true)
	_expand_btn.focus_mode = Control.FOCUS_ALL
	_hide_btn.focus_mode = Control.FOCUS_ALL
	_show_card_btn.focus_mode = Control.FOCUS_ALL
	_btn_next_level.grab_focus()
	_card.pivot_offset = Vector2(_card.size.x * 0.5, _card.size.y)
	_card.scale = Vector2(0.95, 0.95)
	_card.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(_card, "modulate:a", 1.0, 0.24)
	tw.tween_property(_card, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _sync_upcoming_editions() -> void:
	var worlds: Array[Dictionary] = WorldRegistry.get_all_worlds()
	var upcoming: Array[Dictionary] = []
	for w: Dictionary in worlds:
		if bool(w.get("coming_soon", false)):
			upcoming.append(w)
	if upcoming.size() >= 1:
		var w2: Dictionary = upcoming[0]
		_teaser2_kicker.text = "%d. %s" % [int(w2.get("order", 2)), String(w2.get("title", "Skyline Airport")).to_upper()]
		_teaser2_head.text = String(w2.get("subtitle", "Terminals, Luggage Carousels & Tarmac Guards"))
		_preview_tag.text = "LEVEL %d: %s" % [int(w2.get("order", 2)), String(w2.get("title", "Skyline Airport")).to_upper()]
		_preview_body.text = "%s\n\nNext stop for high-altitude municipal gossip." % String(w2.get("dossier", w2.get("subtitle", "")))
	if upcoming.size() >= 2:
		var w3: Dictionary = upcoming[1]
		_teaser3_kicker.text = "%d. %s" % [int(w3.get("order", 3)), String(w3.get("title", "Swiss Alpine Village")).to_upper()]
		_teaser3_head.text = String(w3.get("subtitle", "Terraced Chalets, Cable-Car Gondolas & Echo Horns"))


func _set_expanded(expanded: bool) -> void:
	_is_expanded = expanded
	_story_row.visible = expanded
	_teaser_section.visible = expanded
	if _chain_row != null:
		_chain_row.visible = expanded and _chain_box != null and _chain_box.get_child_count() > 0
	if _badges_row != null:
		_badges_row.visible = expanded and _badges_row.get_child_count() > 0
	_expand_btn.text = "Collapse" if expanded else "Expand Newspaper"
	_backdrop.color = Color(0.05, 0.08, 0.14, 0.44 if expanded else 0.0)
	if expanded:
		_card.anchor_top = 0.5
		_card.anchor_bottom = 0.5
		_card.offset_left = -430.0
		_card.offset_right = 430.0
		_card.offset_top = -290.0
		_card.offset_bottom = 290.0
	else:
		_card.anchor_top = 1.0
		_card.anchor_bottom = 1.0
		_card.offset_left = -410.0
		_card.offset_right = 410.0
		_card.offset_top = -256.0
		_card.offset_bottom = -14.0


func _toggle_expanded() -> void:
	_set_expanded(not _is_expanded)


func _hide_card_only() -> void:
	_card.visible = false
	_next_preview.visible = false
	_backdrop.color = Color(0.05, 0.08, 0.14, 0.0)
	_show_card_btn.visible = true
	_show_card_btn.grab_focus()


func _show_card_again() -> void:
	_show_card_btn.visible = false
	_card.visible = true
	_set_expanded(_is_expanded)
	_btn_next_level.grab_focus()


func _open_next_level_preview() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	var unlocked_l2: bool = false
	if sm != null and sm.has_method("get_world_record"):
		var rec: Dictionary = sm.call("get_world_record", "world_02_skyline_airport") as Dictionary
		unlocked_l2 = bool(rec.get("unlocked", false))
	if unlocked_l2 and ResourceLoader.exists("res://scenes/levels/SkylineAirport.tscn"):
		Engine.time_scale = 1.0
		var hm: Node = get_node_or_null("/root/HapticsManager")
		if hm != null and hm.has_method("stop_all_vibration"):
			hm.call("stop_all_vibration")
		Input.stop_joy_vibration(0)
		var im_v: Node = get_node_or_null("/root/InputManager")
		if im_v != null and im_v.has_method("clear_all_held_inputs"):
			im_v.call("clear_all_held_inputs")
		visible = false
		LoadingOverlay.transition_to_scene(get_tree(), "res://scenes/levels/SkylineAirport.tscn", "Taking Flight to Skyline Airport", "Checking luggage & runway gusts...")
		return
	_next_preview.visible = true
	_preview_dest_btn.grab_focus()


func hide_overlay() -> void:
	_next_preview.visible = false
	_show_card_btn.visible = false
	visible = false
