class_name ComicBubble3D
extends Node3D

@onready var _viewport: SubViewport = $SubViewport
@onready var _sprite: Sprite3D = $Sprite3D
@onready var _panel: PanelContainer = $SubViewport/Root/BubblePanel
@onready var _label: Label = $SubViewport/Root/BubblePanel/Margin/TextLabel
@onready var _pointer: Polygon2D = $SubViewport/Root/Pointer
@onready var _pointer_fill: Polygon2D = $SubViewport/Root/PointerFill

const MAX_VISIBLE_BUBBLES: int = 4
const MAX_BUBBLE_WIDTH: float = 280.0
const VIEWPORT_W: float = 360.0
const POINTER_ANCHOR_Y: float = 172.0
static var _active_list: Array[ComicBubble3D] = []

const SHORT_RUMOR_POOLS: Dictionary = {
	"world_01": ["MAYOR = 3 PIGEONS?!", "NO WAY!!", "MY COFFEE!!", "CHECK THE POND!"],
	"world_02": ["FLIGHT TO MARS?!", "GATE 999?!", "MY SOCKS!!", "NOT A PLANE, SIR!"],
	"world_03": ["YETI ATE CHEESE?!", "FONDUE LIFT?!", "TOO SLIPPERY!", "MY SKIS!!"],
	"world_04": ["PARROT IS BOSS?!", "FAKE PEARL?!", "ACHOO!!", "GRAB THE HAT!"],
}


static func get_short_rumor_pool(level_id: String) -> Array:
	return SHORT_RUMOR_POOLS.get(level_id, SHORT_RUMOR_POOLS["world_01"]) as Array


static func get_active_count() -> int:
	var n: int = 0
	for b: ComicBubble3D in _active_list:
		if b != null and is_instance_valid(b) and b.visible:
			n += 1
	return n


static func clear_all_bubbles() -> void:
	for b: ComicBubble3D in _active_list:
		if b != null and is_instance_valid(b):
			b.visible = false
			b._auto_hide = false
	_active_list.clear()

var _hide_timer: float = 0.0
var _auto_hide: bool = false


func _ready() -> void:
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_sprite.texture = _viewport.get_texture()
	if _label != null:
		_label.add_theme_font_size_override("font_size", 24)
		_label.add_theme_color_override("font_color", Color.html("#141E2E"))
	if _panel != null:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color.html("#FFFBF0")
		sb.border_color = Color.html("#141E2E")
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(12)
		sb.content_margin_left = 14.0
		sb.content_margin_right = 14.0
		sb.content_margin_top = 8.0
		sb.content_margin_bottom = 8.0
		_panel.add_theme_stylebox_override("panel", sb)
	visible = false


func _process(delta: float) -> void:
	if visible and _sprite != null:
		var cam: Camera3D = get_viewport().get_camera_3d()
		if cam != null:
			var dist: float = cam.global_position.distance_to(global_position)
			var comp: float = clampf(0.85 + dist * 0.020, 0.85, 1.38)
			_sprite.scale = Vector3.ONE * comp
	if _auto_hide and visible:
		_hide_timer -= delta
		if _hide_timer <= 0.0:
			_auto_hide = false
			_active_list.erase(self)
			var tw: Tween = create_tween()
			tw.tween_property(self, "scale", Vector3(0.01, 0.01, 0.01), 0.14)
			tw.tween_callback(func() -> void: visible = false)


func _layout_auto_bubble(text_str: String) -> void:
	_label.text = text_str
	var f: Font = _label.get_theme_default_font()
	var fsize: int = _label.get_theme_font_size("font_size")
	var pad_x: float = 40.0 # StyleBox 14*2 + Margin 6*2
	var max_text_w: float = MAX_BUBBLE_WIDTH - pad_x
	var single_w: float = max_text_w
	if f != null:
		single_w = f.get_string_size(text_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	var target_label_w: float = clampf(single_w + 8.0, 96.0, max_text_w)
	_label.custom_minimum_size = Vector2(target_label_w, 0.0)

	var text_size: Vector2 = Vector2(target_label_w, float(fsize) * 1.4)
	if f != null:
		text_size = f.get_multiline_string_size(text_str, HORIZONTAL_ALIGNMENT_CENTER, target_label_w, fsize)
	var panel_w: float = clampf(target_label_w + pad_x, 140.0, MAX_BUBBLE_WIDTH)
	var panel_h: float = clampf(text_size.y + 30.0, 56.0, 154.0)
	var px: float = (VIEWPORT_W - panel_w) * 0.5
	var py: float = POINTER_ANCHOR_Y - panel_h
	_panel.position = Vector2(px, py)
	_panel.size = Vector2(panel_w, panel_h)
	_pointer.position = Vector2(VIEWPORT_W * 0.5, POINTER_ANCHOR_Y + 2.0)
	_pointer_fill.position = Vector2(VIEWPORT_W * 0.5, POINTER_ANCHOR_Y - 2.0)


func pop_line(text_str: String, duration: float = 0.0) -> void:
	_layout_auto_bubble(text_str)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	visible = true
	scale = Vector3(0.05, 0.05, 0.05)

	_active_list.erase(self)
	_active_list.append(self)
	while _active_list.size() > MAX_VISIBLE_BUBBLES:
		var oldest: ComicBubble3D = _active_list.pop_front()
		if oldest != null and is_instance_valid(oldest) and oldest != self:
			oldest.visible = false
			oldest._auto_hide = false

	var eff_dur: float = duration if duration > 0.0 else 2.2
	_auto_hide = true
	_hide_timer = eff_dur

	var tw: Tween = create_tween()
	tw.tween_property(self, "scale", Vector3(1.14, 1.14, 1.14), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector3.ONE, 0.11)
