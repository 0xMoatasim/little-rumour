class_name ControlsMiniDemo
extends Control

# All 7 Core Mechanics Visual Onboarding Strip ("FIELD BASICS • TRY ALL"):
# Move | Fly | Dive | Hover | Drop | Swoop | Chirp
# Strictly zero points, multipliers, or scoring math.
# Highlights next untried tile in warm gold, ticks off in ANY order with
# emerald green (#4ADE80) vector checkmark badge + chime, and tucks on 7/7 or Skip All.

signal all_controls_tried()
signal close_requested()

const KEYS_ORDER: Array[String] = ["move", "fly", "dive", "hover", "drop", "swoop", "chirp"]
const LABELS_MAP: Dictionary = {
	"move": "Move",
	"fly": "Fly",
	"dive": "Dive",
	"hover": "Hover",
	"drop": "Drop",
	"swoop": "Swoop",
	"chirp": "Chirp",
}

@onready var _progress_lbl: Label = $Card/Margin/VBox/TopRow/ProgressPill/Txt
@onready var _skip_btn: Button = $Card/Margin/VBox/TopRow/SkipBtn

@onready var _tiles: Dictionary = {
	"move": $Card/Margin/VBox/TilesRow/MoveTile,
	"fly": $Card/Margin/VBox/TilesRow/FlyTile,
	"dive": $Card/Margin/VBox/TilesRow/DiveTile,
	"hover": $Card/Margin/VBox/TilesRow/HoverTile,
	"drop": $Card/Margin/VBox/TilesRow/DropTile,
	"swoop": $Card/Margin/VBox/TilesRow/SwoopTile,
	"chirp": $Card/Margin/VBox/TilesRow/ChirpTile,
}
@onready var _canvases: Dictionary = {
	"move": $Card/Margin/VBox/TilesRow/MoveTile/V/Stage/Canvas,
	"fly": $Card/Margin/VBox/TilesRow/FlyTile/V/Stage/Canvas,
	"dive": $Card/Margin/VBox/TilesRow/DiveTile/V/Stage/Canvas,
	"hover": $Card/Margin/VBox/TilesRow/HoverTile/V/Stage/Canvas,
	"drop": $Card/Margin/VBox/TilesRow/DropTile/V/Stage/Canvas,
	"swoop": $Card/Margin/VBox/TilesRow/SwoopTile/V/Stage/Canvas,
	"chirp": $Card/Margin/VBox/TilesRow/ChirpTile/V/Stage/Canvas,
}
@onready var _badges: Dictionary = {
	"move": $Card/Margin/VBox/TilesRow/MoveTile/V/Stage/CheckBadge,
	"fly": $Card/Margin/VBox/TilesRow/FlyTile/V/Stage/CheckBadge,
	"dive": $Card/Margin/VBox/TilesRow/DiveTile/V/Stage/CheckBadge,
	"hover": $Card/Margin/VBox/TilesRow/HoverTile/V/Stage/CheckBadge,
	"drop": $Card/Margin/VBox/TilesRow/DropTile/V/Stage/CheckBadge,
	"swoop": $Card/Margin/VBox/TilesRow/SwoopTile/V/Stage/CheckBadge,
	"chirp": $Card/Margin/VBox/TilesRow/ChirpTile/V/Stage/CheckBadge,
}
@onready var _caps: Dictionary = {
	"move": $Card/Margin/VBox/TilesRow/MoveTile/V/Cap,
	"fly": $Card/Margin/VBox/TilesRow/FlyTile/V/Cap,
	"dive": $Card/Margin/VBox/TilesRow/DiveTile/V/Cap,
	"hover": $Card/Margin/VBox/TilesRow/HoverTile/V/Cap,
	"drop": $Card/Margin/VBox/TilesRow/DropTile/V/Cap,
	"swoop": $Card/Margin/VBox/TilesRow/SwoopTile/V/Cap,
	"chirp": $Card/Margin/VBox/TilesRow/ChirpTile/V/Cap,
}

@export var auto_tuck_on_learn: bool = true

var _anim_t: float = 0.0
var _learned: Dictionary = {}
var _style_idle: StyleBoxFlat = null
var _style_next: StyleBoxFlat = null
var _style_done: StyleBoxFlat = null
var _tuck_pending: bool = false
var _tuck_timer: float = 0.0
var _using_gamepad: bool = false


func _ready() -> void:
	_build_tile_styles()
	if _skip_btn != null:
		_skip_btn.disabled = false
		_skip_btn.mouse_filter = Control.MOUSE_FILTER_STOP
		_skip_btn.pressed.connect(func() -> void: close_requested.emit())
	var im: Node = get_node_or_null("/root/InputManager")
	if im != null:
		if im.has_method("is_using_gamepad"):
			_using_gamepad = bool(im.call("is_using_gamepad"))
		if im.has_signal("input_device_changed"):
			im.connect("input_device_changed", func(g: bool) -> void: _using_gamepad = g)

	(_canvases["move"] as Control).draw.connect(_draw_move_tile)
	(_canvases["fly"] as Control).draw.connect(_draw_fly_tile)
	(_canvases["dive"] as Control).draw.connect(_draw_dive_tile)
	(_canvases["hover"] as Control).draw.connect(_draw_hover_tile)
	(_canvases["drop"] as Control).draw.connect(_draw_drop_tile)
	(_canvases["swoop"] as Control).draw.connect(_draw_swoop_tile)
	(_canvases["chirp"] as Control).draw.connect(_draw_chirp_tile)

	for k: String in KEYS_ORDER:
		var b: Control = _badges[k] as Control
		b.draw.connect(func() -> void: _draw_emerald_check_badge(b))

	reset_learned()


func _build_tile_styles() -> void:
	_style_idle = StyleBoxFlat.new()
	_style_idle.bg_color = Color(0.133, 0.196, 0.294, 0.96)
	_style_idle.border_color = Color(0.91, 0.72, 0.29, 0.35)
	_style_idle.set_border_width_all(1)
	_style_idle.set_corner_radius_all(10)
	_style_idle.content_margin_left = 4.0
	_style_idle.content_margin_right = 4.0
	_style_idle.content_margin_top = 3.0
	_style_idle.content_margin_bottom = 3.0

	_style_next = StyleBoxFlat.new()
	_style_next.bg_color = Color(0.18, 0.25, 0.37, 0.98)
	_style_next.border_color = Color(0.96, 0.77, 0.26, 0.95)
	_style_next.set_border_width_all(2)
	_style_next.set_corner_radius_all(10)
	_style_next.content_margin_left = 4.0
	_style_next.content_margin_right = 4.0
	_style_next.content_margin_top = 3.0
	_style_next.content_margin_bottom = 3.0

	_style_done = StyleBoxFlat.new()
	_style_done.bg_color = Color(0.09, 0.30, 0.21, 0.96)
	_style_done.border_color = Color(0.29, 0.87, 0.50, 0.98)
	_style_done.set_border_width_all(2)
	_style_done.set_corner_radius_all(10)
	_style_done.content_margin_left = 4.0
	_style_done.content_margin_right = 4.0
	_style_done.content_margin_top = 3.0
	_style_done.content_margin_bottom = 3.0


func reset_learned() -> void:
	for k: String in KEYS_ORDER:
		_learned[k] = false
	_tuck_pending = false
	_tuck_timer = 0.0
	_refresh_tile_states()


func set_close_button_visible(show_close: bool) -> void:
	if _skip_btn != null:
		_skip_btn.visible = show_close


func notify_action(key: String) -> void:
	if not visible or not _learned.has(key):
		return
	var first_time: bool = not bool(_learned[key])
	if not first_time:
		return
	_learned[key] = true
	_refresh_tile_states()

	if key != "fly" and key != "dive":
		var am: Node = get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_demo_check"):
			am.call("play_demo_check")

	var tile: PanelContainer = _tiles[key] as PanelContainer
	if tile != null:
		tile.pivot_offset = tile.size * 0.5
		var tw: Tween = create_tween()
		tw.tween_property(tile, "scale", Vector2(1.06, 1.06), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(tile, "modulate:a", 0.0, 0.14)
		tw.tween_callback(func() -> void: tile.visible = false)

	var done_cnt: int = _get_done_count()
	if auto_tuck_on_learn and done_cnt >= KEYS_ORDER.size() and not _tuck_pending:
		_tuck_pending = true
		_tuck_timer = 0.22


func _play_emerald_sweep() -> void:
	for i: int in range(KEYS_ORDER.size()):
		var tile: PanelContainer = _tiles[KEYS_ORDER[i]] as PanelContainer
		if tile != null:
			tile.pivot_offset = tile.size * 0.5
			var tw: Tween = create_tween()
			tw.tween_interval(float(i) * 0.045)
			tw.tween_property(tile, "scale", Vector2(1.07, 1.07), 0.10)
			tw.tween_property(tile, "scale", Vector2.ONE, 0.12)


func _get_done_count() -> int:
	var c: int = 0
	for k: String in KEYS_ORDER:
		if bool(_learned.get(k, false)):
			c += 1
	return c


func _refresh_tile_states() -> void:
	var found_next: bool = false
	for k: String in KEYS_ORDER:
		var done: bool = bool(_learned.get(k, false))
		var tile: PanelContainer = _tiles[k] as PanelContainer
		var badge: Control = _badges[k] as Control
		var cap: Label = _caps[k] as Label
		if done:
			tile.add_theme_stylebox_override("panel", _style_done)
			badge.visible = true
			badge.queue_redraw()
			cap.text = String(LABELS_MAP[k])
			cap.add_theme_color_override("font_color", Color.html("#4ADE80"))
		else:
			tile.visible = true
			tile.modulate.a = 1.0
			tile.scale = Vector2.ONE
			if not found_next:
				found_next = true
				tile.add_theme_stylebox_override("panel", _style_next)
			else:
				tile.add_theme_stylebox_override("panel", _style_idle)
			badge.visible = false
			cap.text = String(LABELS_MAP[k])
			cap.add_theme_color_override("font_color", Color.html("#FAF3E3"))

	if _progress_lbl != null:
		var d_cnt: int = _get_done_count()
		_progress_lbl.text = "%d / %d" % [d_cnt, KEYS_ORDER.size()]
		_progress_lbl.add_theme_color_override("font_color", Color.html("#4ADE80") if d_cnt >= KEYS_ORDER.size() else Color.html("#F5C542"))


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _skip_btn != null and _skip_btn.visible and event.is_action_pressed("ui_skip_intro"):
		get_viewport().set_input_as_handled()
		close_requested.emit()
		return
	if event.is_action_pressed("move_forward") or event.is_action_pressed("move_back") or event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
		notify_action("move")
	elif event.is_action_pressed("fly_ascend"):
		notify_action("fly")
	elif event.is_action_pressed("dive_boost"):
		notify_action("dive")
	elif event.is_action_pressed("hover_brake"):
		notify_action("hover")
	elif event.is_action_pressed("action_drop"):
		if get_viewport().gui_get_hovered_control() == null:
			notify_action("drop")
	elif event.is_action_pressed("swoop_whisper"):
		if get_viewport().gui_get_hovered_control() == null or event is InputEventKey or event is InputEventJoypadButton:
			notify_action("swoop")
	elif event.is_action_pressed("taunt_chirp"):
		notify_action("chirp")


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_t += delta
	if _tuck_pending:
		_tuck_timer -= delta
		if _tuck_timer <= 0.0:
			_tuck_pending = false
			all_controls_tried.emit()
	for k: String in KEYS_ORDER:
		(_canvases[k] as Control).queue_redraw()


func _draw_emerald_check_badge(b: Control) -> void:
	var c: Vector2 = b.size * 0.5
	var r: float = minf(b.size.x, b.size.y) * 0.46
	b.draw_circle(c, r, Color.html("#4ADE80"))
	b.draw_arc(c, r, 0.0, TAU, 16, Color.html("#064E3B"), 1.4, true)
	var pts := PackedVector2Array([
		c + Vector2(-r * 0.45, 0.0),
		c + Vector2(-r * 0.08, r * 0.38),
		c + Vector2(r * 0.50, -r * 0.36),
	])
	b.draw_polyline(pts, Color.html("#064E3B"), 2.1, true)


func _draw_pigeon_mini(c: Control, pos: Vector2, tilt: float, wing_up: float) -> void:
	var body_col := Color.html("#F8FAFF")
	var slate_col := Color.html("#2D3A5E")
	var scarf_col := Color.html("#D93829")
	var beak_col := Color.html("#F59E0B")
	c.draw_set_transform(pos, tilt, Vector2.ONE)
	c.draw_circle(Vector2.ZERO, 5.4, body_col)
	c.draw_circle(Vector2(4.2, -3.4), 3.3, body_col)
	c.draw_colored_polygon(PackedVector2Array([Vector2(7.0, -3.8), Vector2(10.5, -3.0), Vector2(7.0, -2.0)]), beak_col)
	c.draw_line(Vector2(0.8, -1.2), Vector2(-5.0, 2.0), scarf_col, 2.2)
	c.draw_arc(Vector2(-1.2, -0.8 - wing_up * 3.0), 4.2, PI * 0.9, TAU * 0.95, 8, slate_col, 2.0)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_keycap(c: Control, rect: Rect2, label_txt: String, lit: bool, depressed: bool = false) -> void:
	var r := rect
	if depressed:
		r.position.y += 1.2
	var bg := Color.html("#E8B84B") if lit else Color(0.24, 0.31, 0.43, 1.0)
	var fg := Color.html("#182436") if lit else Color.html("#FAF3E3")
	c.draw_rect(r, bg, true)
	c.draw_rect(r, Color(0.08, 0.12, 0.18, 0.9), false, 1.0)
	var font: Font = ThemeDB.fallback_font
	if font != null:
		c.draw_string(font, Vector2(r.position.x + 1.0, r.position.y + r.size.y - 3.0), label_txt, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 2.0, 9, fg)


func _draw_move_tile() -> void:
	var c := _canvases["move"] as Control
	var w: float = c.size.x
	var h: float = c.size.y
	var cyc: float = fmod(_anim_t, 2.4)
	var active: bool = cyc < 1.5
	var k_txt: String = "L-STK" if _using_gamepad else "WASD"
	_draw_keycap(c, Rect2(4.0, h - 15.0, w - 8.0, 12.0), k_txt, active, active)
	var t: float = clampf(cyc / 1.5, 0.0, 1.0)
	var px: float = lerpf(w * 0.24, w * 0.74, t) if active else w * 0.24
	_draw_pigeon_mini(c, Vector2(px, h * 0.40), -0.10 if active else 0.0, 0.1)


func _draw_fly_tile() -> void:
	var c := _canvases["fly"] as Control
	var w: float = c.size.x
	var h: float = c.size.y
	var cyc: float = fmod(_anim_t, 2.0)
	var active: bool = cyc < 1.25
	_draw_keycap(c, Rect2(4.0, h - 15.0, w - 8.0, 12.0), "(A)" if _using_gamepad else "SPACE", active, active)
	var t: float = clampf(cyc / 1.25, 0.0, 1.0)
	var p_pos := Vector2(lerpf(w * 0.26, w * 0.72, t), lerpf(h * 0.50, h * 0.20, sin(t * PI * 0.5))) if active else Vector2(w * 0.26, h * 0.50)
	_draw_pigeon_mini(c, p_pos, -0.25 * t, sin(_anim_t * 16.0) * 0.9 if active else 0.0)


func _draw_dive_tile() -> void:
	var c := _canvases["dive"] as Control
	var w: float = c.size.x
	var h: float = c.size.y
	var cyc: float = fmod(_anim_t, 2.0)
	var active: bool = cyc < 1.3
	_draw_keycap(c, Rect2(4.0, h - 15.0, w - 8.0, 12.0), "(LT)" if _using_gamepad else "SHIFT", active, active)
	var t: float = clampf(cyc / 1.3, 0.0, 1.0)
	var py: float = lerpf(h * 0.20, h * 0.52, t) if t < 0.65 else lerpf(h * 0.52, h * 0.26, (t - 0.65) / 0.35)
	var px: float = lerpf(w * 0.22, w * 0.76, t)
	c.draw_line(Vector2(w * 0.20, h * 0.20), Vector2(px, py), Color(0.96, 0.77, 0.26, 0.55), 1.6)
	_draw_pigeon_mini(c, Vector2(px, py), 0.45 if t < 0.65 else -0.35, -0.5)


func _draw_hover_tile() -> void:
	var c := _canvases["hover"] as Control
	var w: float = c.size.x
	var h: float = c.size.y
	var active: bool = fmod(_anim_t, 2.0) < 1.2
	_draw_keycap(c, Rect2(4.0, h - 15.0, w - 8.0, 12.0), "(LB)" if _using_gamepad else "Q", active, active)
	var bob: float = sin(_anim_t * 4.5) * 2.0
	var p_pos := Vector2(w * 0.50, h * 0.34 + bob)
	c.draw_arc(p_pos + Vector2(0.0, 7.0), 10.0, 0.0, TAU, 14, Color(0.38, 0.85, 0.98, 0.65 if active else 0.25), 1.4)
	_draw_pigeon_mini(c, p_pos, 0.0, sin(_anim_t * 14.0) * 0.6)


func _draw_drop_tile() -> void:
	var c := _canvases["drop"] as Control
	var w: float = c.size.x
	var h: float = c.size.y
	var cyc: float = fmod(_anim_t, 2.2)
	var active: bool = cyc >= 0.3 and cyc < 1.1
	_draw_keycap(c, Rect2(4.0, h - 15.0, w - 8.0, 12.0), "(RT/X)" if _using_gamepad else "CLICK/E", active, active)
	var npc_x: float = w * 0.68
	var npc_y: float = h - 19.0
	c.draw_circle(Vector2(npc_x, npc_y - 8.0), 3.4, Color.html("#F2C6AA"))
	c.draw_rect(Rect2(npc_x - 3.5, npc_y - 4.5, 7.0, 7.0), Color.html("#3E6990"), true)
	if cyc < 1.4:
		var ey: float = lerpf(4.0, npc_y - 10.0, clampf((cyc - 0.25) / 0.75, 0.0, 1.0))
		c.draw_rect(Rect2(w * 0.28, ey, 9.0, 5.5), Color.html("#FAF3E3"), true)
		c.draw_circle(Vector2(w * 0.28 + 4.5, ey + 2.8), 1.4, Color.html("#D93829"))
	if cyc >= 1.0:
		c.draw_circle(Vector2(npc_x + 9.0, npc_y - 14.0), 5.0, Color.html("#FAF3E3"))


func _draw_swoop_tile() -> void:
	var c := _canvases["swoop"] as Control
	var w: float = c.size.x
	var h: float = c.size.y
	var cyc: float = fmod(_anim_t, 1.8)
	var active: bool = cyc < 1.0
	_draw_keycap(c, Rect2(4.0, h - 15.0, w - 8.0, 12.0), "(B)" if _using_gamepad else "F / RMB", active, active)
	var t: float = clampf(cyc / 1.0, 0.0, 1.0)
	var px: float = lerpf(w * 0.22, w * 0.78, t) if active else w * 0.24
	c.draw_line(Vector2(px - 14.0, h * 0.36), Vector2(px - 4.0, h * 0.36), Color(0.54, 0.94, 0.72, 0.8), 2.0)
	_draw_pigeon_mini(c, Vector2(px, h * 0.36), 0.25, 0.4)


func _draw_chirp_tile() -> void:
	var c := _canvases["chirp"] as Control
	var w: float = c.size.x
	var h: float = c.size.y
	var cyc: float = fmod(_anim_t, 1.8)
	var active: bool = cyc < 0.9
	_draw_keycap(c, Rect2(4.0, h - 15.0, w - 8.0, 12.0), "(Y)" if _using_gamepad else "C", active, active)
	var p_pos := Vector2(w * 0.36, h * 0.40)
	_draw_pigeon_mini(c, p_pos, -0.18 if active else 0.0, 0.3)
	if active:
		var rad: float = 5.0 + cyc * 14.0
		c.draw_arc(p_pos + Vector2(10.0, -4.0), rad, -0.7, 0.7, 8, Color(0.96, 0.77, 0.26, 1.0 - cyc), 1.8)
