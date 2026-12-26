class_name ClockTower
extends StaticBody3D

# Iconic European Clock Tower overlooking Town Hall Courtyard with fly-through Brass Belfry Bell

signal bell_rung(origin: Vector3, first_time: bool)

@onready var _minute_hand_n: Node3D = $ClockFaceN/MinutePivot
@onready var _minute_hand_s: Node3D = $ClockFaceS/MinutePivot
@onready var _minute_hand_e: Node3D = $ClockFaceE/MinutePivot
@onready var _minute_hand_w: Node3D = $ClockFaceW/MinutePivot
@onready var _bell_pivot: Node3D = $BelfryBellPivot
@onready var _flight_ring: MeshInstance3D = $BelfryFlightRing
@onready var _bell_trigger: Area3D = $BelfryBellTrigger
@onready var _shockwave_ring: MeshInstance3D = $BellShockwaveRing
@onready var _dong_label: Label3D = $DongLabel

var has_been_rung: bool = false
var _ring_cooldown: float = 0.0
var _swing_energy: float = 0.0
var _bell_phase: float = 0.0
var _shockwave_mat: StandardMaterial3D = null


func _ready() -> void:
	if _shockwave_ring != null:
		_shockwave_ring.visible = false
		if _shockwave_ring.mesh != null:
			var m := _shockwave_ring.mesh.surface_get_material(0)
			if m is StandardMaterial3D:
				_shockwave_mat = (m as StandardMaterial3D).duplicate() as StandardMaterial3D
				_shockwave_ring.set_surface_override_material(0, _shockwave_mat)
	if _dong_label != null:
		_dong_label.visible = false
	if _bell_trigger != null:
		_bell_trigger.body_entered.connect(_on_bell_trigger_body_entered)


func _process(delta: float) -> void:
	var step_rot: float = -delta * 0.45
	if _minute_hand_n != null:
		_minute_hand_n.rotation.z += step_rot
	if _minute_hand_s != null:
		_minute_hand_s.rotation.z += step_rot
	if _minute_hand_e != null:
		_minute_hand_e.rotation.z += step_rot
	if _minute_hand_w != null:
		_minute_hand_w.rotation.z += step_rot

	if _ring_cooldown > 0.0:
		_ring_cooldown = maxf(0.0, _ring_cooldown - delta)

	_bell_phase += delta
	if _flight_ring != null and not has_been_rung:
		var pulse: float = 1.0 + sin(_bell_phase * 3.8) * 0.07
		_flight_ring.scale = Vector3(pulse, pulse, pulse)

	if _bell_pivot != null and _swing_energy > 0.005:
		_swing_energy = maxf(0.0, _swing_energy - delta * 0.35)
		_bell_pivot.rotation.z = sin(_bell_phase * 8.5) * _swing_energy
	elif _bell_pivot != null:
		_bell_pivot.rotation.z = lerpf(_bell_pivot.rotation.z, 0.0, 6.0 * delta)


func get_bell_world_pos() -> Vector3:
	return global_position + Vector3(0.0, 16.5, 0.0)


func reset_set_piece() -> void:
	has_been_rung = false
	_ring_cooldown = 0.0
	_swing_energy = 0.0
	if _flight_ring != null:
		_flight_ring.visible = true
	if _dong_label != null:
		_dong_label.visible = false
	if _shockwave_ring != null:
		_shockwave_ring.visible = false


func _on_bell_trigger_body_entered(body: Node3D) -> void:
	if _ring_cooldown > 0.0:
		return
	if body is PlayerPigeon:
		_trigger_bell_ring()


func _trigger_bell_ring() -> void:
	var first_time: bool = not has_been_rung
	has_been_rung = true
	_ring_cooldown = 3.0
	_swing_energy = 0.85

	if _flight_ring != null:
		_flight_ring.visible = false

	if _shockwave_ring != null and _shockwave_mat != null:
		_shockwave_ring.visible = true
		_shockwave_ring.scale = Vector3(0.4, 1.0, 0.4)
		_shockwave_mat.albedo_color.a = 0.92
		var sw_tw: Tween = create_tween()
		sw_tw.set_parallel(true)
		sw_tw.tween_property(_shockwave_ring, "scale", Vector3(38.0, 1.0, 38.0), 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		sw_tw.tween_property(_shockwave_mat, "albedo_color:a", 0.0, 1.15)
		sw_tw.chain().tween_callback(func() -> void: _shockwave_ring.visible = false)

	if _dong_label != null:
		_dong_label.visible = true
		_dong_label.modulate.a = 1.0
		_dong_label.scale = Vector3(0.2, 0.2, 0.2)
		var ltw: Tween = create_tween()
		ltw.tween_property(_dong_label, "scale", Vector3(1.22, 1.22, 1.22), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		ltw.tween_property(_dong_label, "scale", Vector3.ONE, 0.12)
		ltw.tween_interval(2.2)
		ltw.tween_property(_dong_label, "modulate:a", 0.0, 0.45)
		ltw.tween_callback(func() -> void: _dong_label.visible = false)

	bell_rung.emit(get_bell_world_pos(), first_time)
