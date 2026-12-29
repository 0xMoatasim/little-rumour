class_name StorybookUIFX
extends RefCounted

# Shared "Cozy Storybook" palette, StyleBox builders, and non-blocking micro-tweens.
# Palette:
#   - Frosted twilight navy: #1e243b (~93% opacity)
#   - Warm parchment:        #fdfaf3 (ink text #1a2233)
#   - Storybook gold:        #e6b84c
#   - Wax-seal crimson:      #d63a3a

const COL_NAVY := Color(0.118, 0.141, 0.231, 0.93)
const COL_NAVY_DEEP := Color(0.086, 0.106, 0.180, 0.96)
const COL_PARCHMENT := Color(0.992, 0.980, 0.953, 1.0)
const COL_INK := Color(0.102, 0.133, 0.200, 1.0)
const COL_GOLD := Color(0.902, 0.722, 0.298, 1.0)
const COL_GOLD_HOVER := Color(0.965, 0.808, 0.420, 1.0)
const COL_GOLD_BORDER := Color(0.604, 0.420, 0.071, 1.0)
const COL_CRIMSON := Color(0.839, 0.227, 0.227, 1.0)
const COL_SHADOW := Color(0.039, 0.055, 0.110, 0.48)


static func _reduce_motion(node: Node) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	var sm: Node = node.get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_setting"):
		return bool(sm.call("get_setting", "reduce_motion", false))
	return false


static func make_modal_panel(radius: int = 16, border_w: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = COL_NAVY
	sb.border_color = COL_GOLD
	sb.set_border_width_all(border_w)
	sb.border_width_bottom = border_w + 2
	sb.set_corner_radius_all(radius)
	sb.shadow_color = COL_SHADOW
	sb.shadow_size = 18
	sb.shadow_offset = Vector2(0, 6)
	return sb


static func make_pill_panel(radius: int = 14, border_alpha: float = 0.70) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = COL_NAVY
	sb.border_color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, border_alpha)
	sb.set_border_width_all(1)
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	sb.shadow_color = COL_SHADOW
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	return sb


static func make_parchment_card(radius: int = 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = COL_PARCHMENT
	sb.border_color = COL_GOLD
	sb.set_border_width_all(2)
	sb.border_width_bottom = 4
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	sb.shadow_color = Color(0.039, 0.055, 0.110, 0.25)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	return sb


static func make_gold_button(hovered: bool = false, pressed: bool = false, radius: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.84, 0.64, 0.22, 1.0) if pressed else (COL_GOLD_HOVER if hovered else COL_GOLD)
	sb.border_color = COL_INK if hovered else COL_GOLD_BORDER
	sb.set_border_width_all(2 if hovered else 1)
	sb.border_width_bottom = 2 if pressed else 3
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 9.0 if pressed else 8.0
	sb.content_margin_bottom = 7.0 if pressed else 8.0
	sb.shadow_color = COL_SHADOW
	sb.shadow_size = 8 if hovered else 6
	sb.shadow_offset = Vector2(0, 3)
	return sb


static func make_navy_button(hovered: bool = false, pressed: bool = false, radius: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.11, 0.18, 0.96) if pressed else (Color(0.165, 0.200, 0.325, 0.97) if hovered else COL_NAVY)
	sb.border_color = COL_GOLD if hovered else Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.55)
	sb.set_border_width_all(2 if hovered else 1)
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	sb.shadow_color = COL_SHADOW
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 2)
	return sb


static func make_stat_pill(bg: Color, border_col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 9.0
	sb.content_margin_right = 9.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	return sb


static func style_gold_button(btn: Button, radius: int = 12) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	var sb_n := make_gold_button(false, false, radius)
	var sb_h := make_gold_button(true, false, radius)
	var sb_p := make_gold_button(false, true, radius)
	btn.add_theme_color_override("font_color", COL_INK)
	btn.add_theme_color_override("font_hover_color", COL_INK)
	btn.add_theme_color_override("font_focus_color", COL_INK)
	btn.add_theme_color_override("font_pressed_color", COL_INK)
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("focus", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)


static func style_navy_button(btn: Button, accent_crimson: bool = false, radius: int = 12) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	var sb_n := make_navy_button(false, false, radius)
	var sb_h := make_navy_button(true, false, radius)
	var sb_p := make_navy_button(false, true, radius)
	if accent_crimson:
		sb_h.border_color = COL_CRIMSON
		btn.add_theme_color_override("font_color", Color(0.992, 0.94, 0.94, 1.0))
		btn.add_theme_color_override("font_hover_color", Color(1.0, 0.65, 0.65, 1.0))
		btn.add_theme_color_override("font_focus_color", Color(1.0, 0.65, 0.65, 1.0))
	else:
		btn.add_theme_color_override("font_color", COL_PARCHMENT)
		btn.add_theme_color_override("font_hover_color", COL_GOLD)
		btn.add_theme_color_override("font_focus_color", COL_GOLD)
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("focus", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)


static func attach_button_fx(btn: BaseButton, hover_scale: float = 1.03) -> void:
	if btn == null or not is_instance_valid(btn) or btn.has_meta("storybook_fx_wired"):
		return
	btn.set_meta("storybook_fx_wired", true)
	btn.resized.connect(func() -> void:
		if is_instance_valid(btn):
			btn.pivot_offset = btn.size * 0.5
	)
	btn.pivot_offset = btn.size * 0.5
	var anim_fn := func(target_s: Vector2) -> void:
		if not is_instance_valid(btn) or not btn.is_inside_tree() or btn.disabled:
			return
		btn.pivot_offset = btn.size * 0.5
		if _reduce_motion(btn):
			btn.scale = Vector2.ONE
			return
		if btn.has_meta("_fx_tw"):
			var prev: Variant = btn.get_meta("_fx_tw")
			if prev is Tween and (prev as Tween).is_valid():
				(prev as Tween).kill()
		var tw: Tween = btn.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(btn, "scale", target_s, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		btn.set_meta("_fx_tw", tw)
	btn.mouse_entered.connect(func() -> void: anim_fn.call(Vector2(hover_scale, hover_scale)))
	btn.mouse_exited.connect(func() -> void: anim_fn.call(Vector2.ONE))
	btn.focus_entered.connect(func() -> void: anim_fn.call(Vector2(hover_scale, hover_scale)))
	btn.focus_exited.connect(func() -> void: anim_fn.call(Vector2.ONE))
	btn.button_down.connect(func() -> void: anim_fn.call(Vector2(0.97, 0.97)))
	btn.button_up.connect(func() -> void:
		var s: float = hover_scale if btn.is_hovered() else 1.0
		anim_fn.call(Vector2(s, s))
	)


static func fade_modal_in(card: Control, dim: ColorRect = null) -> void:
	if card == null or not is_instance_valid(card) or not card.is_inside_tree():
		return
	if _reduce_motion(card):
		card.modulate.a = 1.0
		card.scale = Vector2.ONE
		if dim != null and is_instance_valid(dim):
			dim.modulate.a = 1.0
		return
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2(0.94, 0.94)
	card.modulate.a = 0.0
	var tw: Tween = card.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(card, "modulate:a", 1.0, 0.16)
	tw.tween_property(card, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if dim != null and is_instance_valid(dim):
		dim.modulate.a = 0.0
		tw.tween_property(dim, "modulate:a", 1.0, 0.14)
