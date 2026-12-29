class_name RumourLetterPickup
extends Area3D

signal picked_up(pigeon: PlayerPigeon)

@onready var _visual: Node3D = $Visual
@onready var _sunbeam: MeshInstance3D = $SunbeamHotspot
@onready var _guide_arrow: Node3D = $GuideArrow
@onready var _intro_badge: Label3D = $IntroBadge

@export var respawn_enabled: bool = false
@export var respawn_delay: float = 10.0

var is_collected: bool = false
var _bob_phase: float = 0.0
var _base_y: float = 0.0
var _visual_home_pos: Vector3 = Vector3.ZERO
var _beam_mat: ShaderMaterial = null
var _pulling_pigeon: PlayerPigeon = null
var _pull_elapsed: float = 0.0
var _pull_start_world: Vector3 = Vector3.ZERO
var _respawn_timer: float = 0.0
var _cached_pigeon: PlayerPigeon = null
var _pigeon_scan_cd: float = 0.0
const PULL_DURATION: float = 0.24


func _ready() -> void:
	_visual_home_pos = _visual.position
	_base_y = _visual.position.y
	if _sunbeam.mesh != null:
		var base_mat: Material = _sunbeam.mesh.surface_get_material(0)
		if base_mat is ShaderMaterial:
			_beam_mat = base_mat.duplicate() as ShaderMaterial
			_sunbeam.set_surface_override_material(0, _beam_mat)
	if _guide_arrow != null:
		_guide_arrow.visible = false
	if _intro_badge != null:
		_intro_badge.visible = false
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_bob_phase += delta

	if _guide_arrow != null and _guide_arrow.visible:
		_guide_arrow.position.y = 1.68 + sin(_bob_phase * 5.0) * 0.18
		_guide_arrow.rotation.y += delta * 2.2

	if _pulling_pigeon != null:
		_pull_elapsed += delta
		var t: float = clampf(_pull_elapsed / PULL_DURATION, 0.0, 1.0)
		var ease_t: float = t * t * (3.0 - 2.0 * t)
		var target_w: Vector3 = _pulling_pigeon.global_position + Vector3(0.0, 0.45, 0.0)
		_visual.global_position = _pull_start_world.lerp(target_w, ease_t)
		_visual.rotation.y += delta * 10.0
		var s: float = lerpf(1.0, 0.45, ease_t)
		_visual.scale = Vector3(s, s, s)
		if t >= 1.0:
			_finish_collection()
		return

	if is_collected:
		if respawn_enabled and _respawn_timer > 0.0:
			_respawn_timer -= delta
			if _respawn_timer <= 0.0:
				reset_pickup()
		return

	# Generous 3D cylindrical auto-refill check in physics_process (zero button press required!)
	if visible:
		if _cached_pigeon == null or not is_instance_valid(_cached_pigeon):
			_pigeon_scan_cd -= delta
			if _pigeon_scan_cd <= 0.0:
				_pigeon_scan_cd = 0.35
				var tree := get_tree()
				if tree != null:
					for p_node: Node in tree.get_nodes_in_group("player"):
						if p_node is PlayerPigeon:
							_cached_pigeon = p_node as PlayerPigeon
							break
		var pig: PlayerPigeon = _cached_pigeon
		if pig != null and is_instance_valid(pig) and pig.letters_held < pig.max_letters and pig.visible and not pig.cinematic_override_active:
			var dx: float = pig.global_position.x - global_position.x
			var dz: float = pig.global_position.z - global_position.z
			var dy: float = pig.global_position.y - global_position.y
			if dx * dx + dz * dz <= 4.2 * 4.2 and dy >= -2.0 and dy <= 5.8:
				pig.set_letters(pig.max_letters)
				_start_pull(pig)
				return

	_visual.rotation.y += delta * 1.9
	_visual.position.y = _base_y + sin(_bob_phase * 2.8) * 0.14


func set_guide_arrow_visible(enabled: bool) -> void:
	if _guide_arrow != null:
		_guide_arrow.visible = enabled and not is_collected


func set_intro_badge_visible(enabled: bool) -> void:
	if _intro_badge != null:
		_intro_badge.visible = enabled and not is_collected


func reset_pickup() -> void:
	is_collected = false
	_pulling_pigeon = null
	_pull_elapsed = 0.0
	visible = true
	monitoring = true
	_visual.visible = true
	_visual.position = _visual_home_pos
	_visual.scale = Vector3.ONE
	if _beam_mat != null:
		_beam_mat.set_shader_parameter("fade_alpha", 1.0)


func _on_body_entered(body: Node3D) -> void:
	if is_collected or _pulling_pigeon != null:
		return
	if body is PlayerPigeon:
		var pigeon: PlayerPigeon = body as PlayerPigeon
		if pigeon.letters_held >= pigeon.max_letters:
			return
		_start_pull(pigeon)


func _start_pull(pigeon: PlayerPigeon) -> void:
	is_collected = true
	set_deferred("monitoring", false)
	set_guide_arrow_visible(false)
	set_intro_badge_visible(false)
	_pulling_pigeon = pigeon
	_pull_elapsed = 0.0
	_pull_start_world = _visual.global_position


func _finish_collection() -> void:
	var pigeon: PlayerPigeon = _pulling_pigeon
	_pulling_pigeon = null
	_visual.visible = false
	_visual.position = _visual_home_pos
	_visual.scale = Vector3.ONE
	if respawn_enabled:
		_respawn_timer = respawn_delay
	if pigeon != null:
		pigeon.set_letters(pigeon.max_letters)
	if _beam_mat != null:
		var tw: Tween = create_tween()
		tw.tween_method(_set_beam_alpha, 1.0, 0.0, 0.45)
		tw.tween_callback(func() -> void: visible = false)
	else:
		visible = false
	if pigeon != null:
		picked_up.emit(pigeon)


func _set_beam_alpha(val: float) -> void:
	if _beam_mat != null:
		_beam_mat.set_shader_parameter("fade_alpha", val)
