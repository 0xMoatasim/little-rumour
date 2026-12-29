class_name LoadingOverlay
extends CanvasLayer

# Lightweight root-mounted transition shield so WebGL/WASM browsers immediately paint
# a "Taking Flight..." card and yield frames instead of triggering Page Unresponsive.

const ROOT_NODE_NAME: String = "_TinyRumorLoadingOverlay"

var _backdrop: ColorRect = null
var _title_lbl: Label = null
var _sub_lbl: Label = null
var _base_text: String = "Taking Flight"
var _anim_t: float = 0.0
var _active: bool = false


func _ready() -> void:
	layer = 125
	process_mode = Node.PROCESS_MODE_ALWAYS

	_backdrop = ColorRect.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.075, 0.106, 0.169, 0.96)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.add_child(center)

	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.118, 0.145, 0.224, 1.0)
	sb.border_color = Color(0.902, 0.722, 0.298, 0.92)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 36.0
	sb.content_margin_right = 36.0
	sb.content_margin_top = 24.0
	sb.content_margin_bottom = 24.0
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 26)
	_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.95, 0.86, 1.0))
	_title_lbl.text = "Taking Flight..."
	vb.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_size_override("font_size", 14)
	_sub_lbl.add_theme_color_override("font_color", Color(0.902, 0.722, 0.298, 1.0))
	_sub_lbl.text = "Packing extra-juicy rumors..."
	vb.add_child(_sub_lbl)

	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_t += delta * 2.8
	var dots: String = ".".repeat((int(_anim_t) % 3) + 1)
	if _title_lbl != null:
		_title_lbl.text = _base_text + dots


static func ensure(tree: SceneTree) -> LoadingOverlay:
	if tree == null or tree.root == null:
		return null
	var existing: LoadingOverlay = tree.root.get_node_or_null(ROOT_NODE_NAME) as LoadingOverlay
	if existing != null and is_instance_valid(existing):
		return existing
	var ov := LoadingOverlay.new()
	ov.name = ROOT_NODE_NAME
	tree.root.add_child(ov)
	return ov


static func show_status(tree: SceneTree, title_text: String = "Taking Flight", sub_text: String = "Preparing rooftops & gossip...") -> void:
	if DisplayServer.get_name() == "headless":
		return
	var ov: LoadingOverlay = ensure(tree)
	if ov == null:
		return
	ov._base_text = title_text.trim_suffix("...")
	ov._anim_t = 0.0
	if ov._title_lbl != null:
		ov._title_lbl.text = ov._base_text + "..."
	if ov._sub_lbl != null:
		ov._sub_lbl.text = sub_text
	ov._active = true
	ov.visible = true


static func hide_status(tree: SceneTree) -> void:
	if tree == null or tree.root == null:
		return
	var ov: LoadingOverlay = tree.root.get_node_or_null(ROOT_NODE_NAME) as LoadingOverlay
	if ov != null and is_instance_valid(ov):
		ov._active = false
		ov.visible = false


static func transition_to_scene(tree: SceneTree, target_path: String, title_text: String = "Taking Flight", sub_text: String = "Preparing destination...") -> void:
	if tree == null or target_path.is_empty() or not ResourceLoader.exists(target_path):
		return
	if DisplayServer.get_name() == "headless":
		tree.paused = false
		tree.call_deferred("change_scene_to_file", target_path)
		return
	show_status(tree, title_text, sub_text)
	await tree.process_frame
	await tree.process_frame
	if not is_instance_valid(tree):
		return
	tree.paused = false
	tree.change_scene_to_file(target_path)
