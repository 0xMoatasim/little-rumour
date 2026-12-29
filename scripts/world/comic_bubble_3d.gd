class_name ComicBubble3D
extends Node3D

@onready var _card: MeshInstance3D = $BubbleCard
@onready var _label: Label3D = $TextLabel

const MAX_VISIBLE_BUBBLES: int = 4
const MAX_BUBBLE_WIDTH: float = 280.0
const VIEWPORT_W: float = 360.0
const POINTER_ANCHOR_Y: float = 172.0
static var _active_list: Array = []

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
	for b_var: Variant in _active_list:
		if b_var != null and is_instance_valid(b_var):
			var b: ComicBubble3D = b_var as ComicBubble3D
			if b != null and b.visible:
				n += 1
	return n


static func clear_all_bubbles() -> void:
	for b_var: Variant in _active_list:
		if b_var != null and is_instance_valid(b_var):
			var b: ComicBubble3D = b_var as ComicBubble3D
			if b != null:
				b.visible = false
				b._auto_hide = false
	_active_list.clear()

var _hide_timer: float = 0.0
var _auto_hide: bool = false
var _card_mat: ShaderMaterial = null
var _base_card_w: float = 1.45
var _base_card_h: float = 0.72
var _active_tween: Tween = null


func _ready() -> void:
	visible = false


func _exit_tree() -> void:
	_active_list.erase(self)
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	_active_tween = null


func _ensure_card_mat() -> void:
	if _card_mat != null or _card == null:
		return
	var mat: Material = _card.get_surface_override_material(0)
	if mat is ShaderMaterial:
		_card_mat = mat.duplicate() as ShaderMaterial
		_card_mat.render_priority = 5
		_card.set_surface_override_material(0, _card_mat)


func _process(delta: float) -> void:
	if visible and _card != null:
		var cam: Camera3D = get_viewport().get_camera_3d()
		if cam != null:
			var dist: float = cam.global_position.distance_to(global_position)
			var comp: float = clampf(0.85 + dist * 0.020, 0.85, 1.38)
			_card.scale = Vector3(_base_card_w * comp, _base_card_h * comp, 1.0)
			if _label != null:
				_label.scale = Vector3.ONE * comp
				_label.position.y = _base_card_h * comp * 0.58
			_card.position.y = _base_card_h * comp * 0.50
	if _auto_hide and visible:
		_hide_timer -= delta
		if _hide_timer <= 0.0:
			_auto_hide = false
			_active_list.erase(self)
			if _active_tween != null and _active_tween.is_valid():
				_active_tween.kill()
			_active_tween = create_tween()
			_active_tween.tween_property(self, "scale", Vector3(0.01, 0.01, 0.01), 0.14)
			_active_tween.tween_callback(func() -> void:
				if is_instance_valid(self):
					visible = false
			)


func _layout_auto_bubble(text_str: String) -> void:
	if _label == null:
		return
	_ensure_card_mat()
	_label.text = text_str
	var clean_len: int = text_str.strip_edges().length()
	var lines: int = maxi(1, int(ceil(float(clean_len) / 17.0)))
	if lines > 3:
		lines = 3
	var approx_cols: float = minf(float(maxi(6, clean_len)), 17.0)
	_base_card_w = clampf(0.55 + approx_cols * 0.088, 0.96, 2.05)
	_base_card_h = clampf(0.36 + float(lines) * 0.21, 0.58, 1.15)
	if _card != null:
		_card.scale = Vector3(_base_card_w, _base_card_h, 1.0)
		_card.position.y = _base_card_h * 0.50
	if _label != null:
		_label.position.y = _base_card_h * 0.58
		_label.width = clampf(_base_card_w * 175.0, 150.0, 320.0)
	if _card_mat != null:
		_card_mat.set_shader_parameter("box_aspect", clampf(_base_card_w / maxf(0.1, _base_card_h), 0.75, 4.5))


func pop_line(text_str: String, duration: float = 0.0) -> void:
	_layout_auto_bubble(text_str)
	visible = true
	scale = Vector3(0.05, 0.05, 0.05)

	_active_list.erase(self)
	_active_list.append(self)
	while _active_list.size() > MAX_VISIBLE_BUBBLES:
		var oldest_v: Variant = _active_list.pop_front()
		if oldest_v != null and is_instance_valid(oldest_v):
			var oldest: ComicBubble3D = oldest_v as ComicBubble3D
			if oldest != null and oldest != self:
				oldest.visible = false
				oldest._auto_hide = false

	var eff_dur: float = duration if duration > 0.0 else 2.2
	_auto_hide = true
	_hide_timer = eff_dur

	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	_active_tween = create_tween()
	_active_tween.tween_property(self, "scale", Vector3(1.14, 1.14, 1.14), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(self, "scale", Vector3.ONE, 0.11)
