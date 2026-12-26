class_name StarterNpcPair
extends Node3D

signal rumour_received()
signal teased_by_player()

@export var drop_accept_radius: float = 4.6

@onready var _npc_a: Node3D = $NpcA
@onready var _npc_b: Node3D = $NpcB
@onready var _model_a: Node3D = $NpcA/Model
@onready var _model_b: Node3D = $NpcB/Model
@onready var _bubble_a: ComicBubble3D = $NpcA/ComicBubble
@onready var _bubble_b: ComicBubble3D = $NpcB/ComicBubble
@onready var _sunbeam: MeshInstance3D = $SunbeamHotspot
@onready var _guide_arrow: Node3D = $GuideArrow
@onready var _intro_badge: Label3D = $IntroBadge
@onready var _confetti: GPUParticles3D = $ConfettiBurst
@onready var _falling_letter: Node3D = $FallingLetter

var _a_head: Node3D = null
var _a_arm_l: Node3D = null
var _a_arm_r: Node3D = null
var _a_brow_l: Node3D = null
var _a_brow_r: Node3D = null
var _b_head: Node3D = null
var _b_arm_l: Node3D = null
var _b_arm_r: Node3D = null
var _b_brow_l: Node3D = null
var _b_brow_r: Node3D = null
var _brow_base_y: float = 0.29

var has_received_rumour: bool = false
var _idle_phase: float = 0.0
var _beam_mat: ShaderMaterial = null
var _line_index: int = 0
var _letter_flying: bool = false
var _letter_flight_t: float = 0.0
var _letter_start_w: Vector3 = Vector3.ZERO
const LETTER_DROP_DURATION: float = 0.26

const COMIC_LINES: PackedStringArray = [
	"According to this envelope: extraterrestrial.",
	"Did a pigeon just file a formal briefing?!",
	"He IS unusually fond of shiny antennas.",
	"I must inform three committees immediately.",
]


func _ready() -> void:
	if _sunbeam.mesh != null:
		var base_mat: Material = _sunbeam.mesh.surface_get_material(0)
		if base_mat is ShaderMaterial:
			_beam_mat = base_mat.duplicate() as ShaderMaterial
			_sunbeam.set_surface_override_material(0, _beam_mat)

	if _guide_arrow != null:
		_guide_arrow.visible = false
	if _intro_badge != null:
		_intro_badge.visible = false
	if _falling_letter != null:
		_falling_letter.visible = false
	if _confetti != null:
		_confetti.emitting = false

	_bind_starter_models()
	_show_idle_chat()


func _physics_process(delta: float) -> void:
	_idle_phase += delta

	if _guide_arrow != null and _guide_arrow.visible:
		_guide_arrow.position.y = 3.25 + sin(_idle_phase * 5.0) * 0.22
		_guide_arrow.rotation.y += delta * 2.0

	if _letter_flying and _falling_letter != null:
		_letter_flight_t += delta
		var t: float = clampf(_letter_flight_t / LETTER_DROP_DURATION, 0.0, 1.0)
		var target_w: Vector3 = global_position + Vector3(0.0, 1.35, 0.0)
		var p: Vector3 = _letter_start_w.lerp(target_w, t)
		p.y += sin(t * PI) * 0.45
		_falling_letter.global_position = p
		_falling_letter.rotation.y += delta * 14.0
		_falling_letter.rotation.z = sin(t * 18.0) * 0.35
		if t >= 1.0:
			_letter_flying = false
			_falling_letter.visible = false
			_complete_rumour_impact()
		return

	if not has_received_rumour:
		if _a_head != null:
			_a_head.rotation.y = sin(_idle_phase * 2.1) * 0.14
			_a_head.rotation.x = sin(_idle_phase * 3.0) * 0.06
		if _a_arm_r != null:
			_a_arm_r.rotation.x = -0.35 + sin(_idle_phase * 4.2) * 0.24
		if _a_arm_l != null:
			_a_arm_l.rotation.x = -0.20 - sin(_idle_phase * 4.2) * 0.18
		if _b_head != null:
			_b_head.rotation.y = sin(_idle_phase * 2.1 + 1.4) * 0.14
			_b_head.rotation.x = sin(_idle_phase * 3.0 + 1.1) * 0.06
		if _b_arm_r != null:
			_b_arm_r.rotation.x = -0.45 + cos(_idle_phase * 3.8) * 0.22
		if _b_arm_l != null:
			_b_arm_l.rotation.x = -0.25 + sin(_idle_phase * 3.8) * 0.20
		if _bubble_a != null:
			_bubble_a.position.y = 2.28 + sin(_idle_phase * 3.4) * 0.05
		if _bubble_b != null:
			_bubble_b.position.y = 2.34 + sin(_idle_phase * 3.4 + 2.1) * 0.05
	else:
		var flail: float = sin(_idle_phase * 14.0)
		for arm_l: Node3D in [_a_arm_l, _b_arm_l]:
			if arm_l != null:
				arm_l.rotation.x = -2.35 + flail * 0.45
				arm_l.rotation.z = 0.24
		for arm_r: Node3D in [_a_arm_r, _b_arm_r]:
			if arm_r != null:
				arm_r.rotation.x = -2.35 - flail * 0.45
				arm_r.rotation.z = -0.24
		for brow_l: Node3D in [_a_brow_l, _b_brow_l]:
			if brow_l != null:
				brow_l.position.y = _brow_base_y + 0.032
				brow_l.rotation.z = 0.26
		for brow_r: Node3D in [_a_brow_r, _b_brow_r]:
			if brow_r != null:
				brow_r.position.y = _brow_base_y + 0.032
				brow_r.rotation.z = -0.26


func _bind_starter_models() -> void:
	if _model_a != null:
		AssetStyleApplier.apply_style_to_node(_model_a, "character")
		AssetStyleApplier.apply_citizen_customization(_model_a, {
			"coat": Color.html("#2D6E7E"),
			"pants": Color.html("#2D2829"),
			"shirt": Color.html("#F5E5B8"),
			"accent": Color.html("#D9822B"),
			"hair": Color.html("#5E3824"),
			"skin": Color.html("#F2C6AA"),
			"shoe": Color.html("#3E271C"),
		})
		_a_head = _model_a.find_child("Head", true, false) as Node3D
		_a_arm_l = _model_a.find_child("Arm_L", true, false) as Node3D
		_a_arm_r = _model_a.find_child("Arm_R", true, false) as Node3D
		_a_brow_l = _model_a.find_child("Brow_L", true, false) as Node3D
		_a_brow_r = _model_a.find_child("Brow_R", true, false) as Node3D
		if _a_brow_l != null:
			_brow_base_y = _a_brow_l.position.y
		var sock_a: Node3D = _model_a.find_child("HandPropSocket", true, false) as Node3D
		if sock_a != null:
			for ch: Node in sock_a.get_children():
				ch.visible = ("briefcase" in ch.name.to_lower())
	if _model_b != null:
		AssetStyleApplier.apply_style_to_node(_model_b, "character")
		AssetStyleApplier.apply_citizen_customization(_model_b, {
			"coat": Color.html("#C24D64"),
			"pants": Color.html("#E6D7BA"),
			"shirt": Color.html("#8FBFA6"),
			"accent": Color.html("#6A3D7A"),
			"hat": Color.html("#C24D64"),
			"hair": Color.html("#CFA054"),
			"skin": Color.html("#F4CBB2"),
			"shoe": Color.html("#5C3A28"),
		})
		_b_head = _model_b.find_child("Head", true, false) as Node3D
		_b_arm_l = _model_b.find_child("Arm_L", true, false) as Node3D
		_b_arm_r = _model_b.find_child("Arm_R", true, false) as Node3D
		_b_brow_l = _model_b.find_child("Brow_L", true, false) as Node3D
		_b_brow_r = _model_b.find_child("Brow_R", true, false) as Node3D
		var hat_b: Node3D = _model_b.find_child("HatPivot", true, false) as Node3D
		if hat_b != null:
			hat_b.visible = false
		var sock_b: Node3D = _model_b.find_child("HandPropSocket", true, false) as Node3D
		if sock_b != null:
			for ch: Node in sock_b.get_children():
				ch.visible = false


func is_pos_in_drop_zone(world_pos: Vector3) -> bool:
	var dx: float = world_pos.x - global_position.x
	var dz: float = world_pos.z - global_position.z
	return (dx * dx + dz * dz) <= (drop_accept_radius * drop_accept_radius)


func set_guide_arrow_visible(enabled: bool) -> void:
	if _guide_arrow != null:
		_guide_arrow.visible = enabled and not has_received_rumour


func set_intro_badge_visible(enabled: bool) -> void:
	if _intro_badge != null:
		_intro_badge.visible = enabled


func show_intro_preview_bubble() -> void:
	if _bubble_a != null:
		_bubble_a.pop_line("?!")
	if _bubble_b != null:
		_bubble_b.pop_line("...")


func reset_pair() -> void:
	has_received_rumour = false
	_letter_flying = false
	_line_index = 0
	for n: Node3D in [_a_arm_l, _a_arm_r, _b_arm_l, _b_arm_r]:
		if n != null:
			n.rotation = Vector3.ZERO
	for b: Node3D in [_a_brow_l, _a_brow_r, _b_brow_l, _b_brow_r]:
		if b != null:
			b.position.y = _brow_base_y
			b.rotation = Vector3.ZERO
	if _falling_letter != null:
		_falling_letter.visible = false
	if _beam_mat != null:
		_beam_mat.set_shader_parameter("fade_alpha", 1.0)
	_show_idle_chat()


func launch_homing_letter(start_world_pos: Vector3) -> bool:
	if _falling_letter == null:
		_complete_rumour_impact()
		return true

	_letter_start_w = start_world_pos + Vector3(0.0, 0.35, 0.0)
	_letter_flight_t = 0.0
	_letter_flying = true
	_falling_letter.visible = true
	_falling_letter.global_position = _letter_start_w
	set_guide_arrow_visible(false)
	set_intro_badge_visible(false)
	return true


func receive_rumour_drop(drop_pos: Vector3) -> bool:
	if not is_pos_in_drop_zone(drop_pos):
		return false
	_complete_rumour_impact()
	return true


func trigger_tease_react() -> void:
	_pop_comic_reactions()
	_play_shock_hop(_npc_a, 0.0)
	_play_shock_hop(_npc_b, 0.04)
	if _confetti != null:
		_confetti.restart()
		_confetti.emitting = true
	teased_by_player.emit()


func _show_idle_chat() -> void:
	if _bubble_a != null:
		_bubble_a.pop_line("Routine morning.")
	if _bubble_b != null:
		_bubble_b.pop_line("Entirely normal.")


func _complete_rumour_impact() -> void:
	has_received_rumour = true
	set_guide_arrow_visible(false)
	set_intro_badge_visible(false)
	_pop_comic_reactions()
	_play_shock_hop(_npc_a, 0.0)
	_play_shock_hop(_npc_b, 0.06)

	if _confetti != null:
		_confetti.restart()
		_confetti.emitting = true

	if _beam_mat != null:
		var tw: Tween = create_tween()
		tw.tween_method(_set_beam_alpha, 1.0, 0.0, 0.55)

	rumour_received.emit()


func _pop_comic_reactions() -> void:
	var line_a: String = COMIC_LINES[_line_index % COMIC_LINES.size()]
	var line_b: String = COMIC_LINES[(_line_index + 1) % COMIC_LINES.size()]
	_line_index += 2
	if _bubble_a != null:
		_bubble_a.pop_line(line_a)
	if _bubble_b != null:
		_bubble_b.pop_line(line_b)


func _play_shock_hop(npc: Node3D, delay_sec: float) -> void:
	var tw: Tween = create_tween()
	if delay_sec > 0.0:
		tw.tween_interval(delay_sec)
	tw.tween_property(npc, "position:y", 0.62, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(npc, "scale", Vector3(0.88, 1.22, 0.88), 0.14)
	tw.tween_property(npc, "position:y", 0.0, 0.20).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(npc, "scale", Vector3(1.14, 0.84, 1.14), 0.09)
	tw.tween_property(npc, "scale", Vector3.ONE, 0.12)


func _set_beam_alpha(val: float) -> void:
	if _beam_mat != null:
		_beam_mat.set_shader_parameter("fade_alpha", val)
