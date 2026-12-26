class_name SkipHeroButton
extends Button

# Hero Skip Button used consistently across HeroIntroCinematic, OnboardingDemoOverlay,
# and FIELD BASICS (ControlsMiniDemo):
# - Warm-gold fill with 2px cream/gold rim, breathing border glow, soft drop shadow
# - Diagonal sheen sweep every ~4.5s
# - Custom vector double-chevron '>>' + dark-navy [TAB] / (Y) keycap pill
# - Smooth 1.05x hover scale & soft click tick

@export var label_text: String = "Skip All"
@export var compact_mode: bool = false

var _anim_t: float = 0.0
var _hovering: bool = false
var _pressing: bool = false
var _target_scale: float = 1.0
var _cur_scale: float = 1.0
var _using_gamepad: bool = false


func _ready() -> void:
	flat = true
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if not text.is_empty():
		label_text = text
		text = ""
	var im: Node = get_node_or_null("/root/InputManager")
	if im != null:
		if im.has_method("is_using_gamepad"):
			_using_gamepad = bool(im.call("is_using_gamepad"))
		if im.has_signal("input_device_changed"):
			im.connect("input_device_changed", func(g: bool) -> void:
				_using_gamepad = g
				queue_redraw()
			)
	mouse_entered.connect(func() -> void:
		_hovering = true
		_target_scale = 1.05
		queue_redraw()
	)
	mouse_exited.connect(func() -> void:
		_hovering = false
		_pressing = false
		_target_scale = 1.0
		queue_redraw()
	)
	button_down.connect(func() -> void:
		_pressing = true
		_target_scale = 0.96
		queue_redraw()
	)
	button_up.connect(func() -> void:
		_pressing = false
		_target_scale = 1.05 if _hovering else 1.0
		queue_redraw()
	)
	pressed.connect(func() -> void:
		var am: Node = get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_ui_tick"):
			am.call("play_ui_tick")
	)


func set_hero_label(lbl: String) -> void:
	label_text = lbl
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_t += delta
	pivot_offset = size * 0.5
	_cur_scale = lerpf(_cur_scale, _target_scale, minf(1.0, delta * 16.0))
	scale = Vector2(_cur_scale, _cur_scale)
	queue_redraw()


func _draw() -> void:
	if size.x < 12.0 or size.y < 12.0:
		return
	var r := Rect2(Vector2.ZERO, size)
	var rad: float = minf(size.y * 0.5, 16.0)

	# 1) Soft drop shadow
	var sh_sb := StyleBoxFlat.new()
	sh_sb.bg_color = Color(0.04, 0.06, 0.11, 0.48)
	sh_sb.set_corner_radius_all(int(rad))
	draw_style_box(sh_sb, Rect2(Vector2(0.0, 3.0), size))

	# 2) Distinct Alert-Coral fill + crisp cream rim (clearly differentiated from gold primary CTAs!)
	var pulse: float = 0.5 + 0.5 * sin(_anim_t * 2.8)
	var bg_col: Color = Color.html("#F06E5B") if _hovering else Color.html("#E15A46")
	if _pressing:
		bg_col = Color.html("#C44533")
	var rim_col: Color = Color.html("#FFF6E6").lerp(Color.html("#FFD5CC"), pulse * 0.35)

	var pill_sb := StyleBoxFlat.new()
	pill_sb.bg_color = bg_col
	pill_sb.border_color = rim_col
	pill_sb.set_border_width_all(2)
	pill_sb.set_corner_radius_all(int(rad))
	draw_style_box(pill_sb, r)

	# 3) Subtle diagonal sheen sweep every ~5.5s
	var sweep_cycle: float = fmod(_anim_t, 5.5)
	if sweep_cycle < 0.72:
		var t: float = sweep_cycle / 0.72
		var sx: float = lerpf(-28.0, size.x + 28.0, t)
		var pts := PackedVector2Array([
			Vector2(sx - 12.0, 2.0),
			Vector2(sx + 6.0, 2.0),
			Vector2(sx - 6.0, size.y - 2.0),
			Vector2(sx - 24.0, size.y - 2.0),
		])
		draw_colored_polygon(pts, Color(1.0, 0.96, 0.92, 0.28 * sin(t * PI)))

	# 4) Crisp Cream Label + Vector Double-Chevron '>>' + Dark-Navy [TAB] / (Y) Keycap Pill
	var font: Font = ThemeDB.fallback_font
	var f_size: int = 12 if compact_mode else 14
	var cap_txt: String = "(Y)" if _using_gamepad else "TAB"
	var cap_w: float = 34.0 if compact_mode else 40.0
	var cap_h: float = size.y - (8.0 if compact_mode else 12.0)
	var cap_x: float = size.x - cap_w - (7.0 if compact_mode else 9.0)
	var cap_y: float = (size.y - cap_h) * 0.5

	# Dark-navy keycap pill
	var cap_sb := StyleBoxFlat.new()
	cap_sb.bg_color = Color.html("#131D2D")
	cap_sb.border_color = Color(0.98, 0.95, 0.89, 0.45)
	cap_sb.set_border_width_all(1)
	cap_sb.set_corner_radius_all(6)
	draw_style_box(cap_sb, Rect2(cap_x, cap_y, cap_w, cap_h))

	if font != null:
		draw_string(font, Vector2(cap_x, cap_y + cap_h * 0.5 + float(f_size - 2) * 0.36), cap_txt, HORIZONTAL_ALIGNMENT_CENTER, cap_w, f_size - 2, Color.html("#FAF3E3"))

	# Vector Double-Chevron (crisp cream against coral)
	var chev_x: float = cap_x - (16.0 if compact_mode else 18.0)
	var cy: float = size.y * 0.5
	var ch_s: float = 3.5 if compact_mode else 4.2
	for offset_x: float in [0.0, ch_s + 1.4]:
		var cpts := PackedVector2Array([
			Vector2(chev_x + offset_x, cy - ch_s),
			Vector2(chev_x + offset_x + ch_s, cy),
			Vector2(chev_x + offset_x, cy + ch_s),
		])
		draw_polyline(cpts, Color.html("#FFF8EE"), 2.0, true)

	# Text label cleanly left of chevrons
	if font != null:
		var lbl_w: float = maxf(24.0, chev_x - 10.0)
		draw_string(font, Vector2(8.0, cy + float(f_size) * 0.36), label_text, HORIZONTAL_ALIGNMENT_CENTER, lbl_w, f_size, Color.html("#FFF8EE"))
