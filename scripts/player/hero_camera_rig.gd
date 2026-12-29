class_name HeroCameraRig
extends Node3D

signal cold_open_finished()

@export var target_pigeon: PlayerPigeon = null

@export_group("Orbit & Lower-Third Framing")
@export var mouse_sensitivity: float = 0.0026
@export var min_pitch_deg: float = -65.0
@export var max_pitch_deg: float = 45.0
@export var initial_pitch_deg: float = -16.0
@export var target_height_offset: float = 0.88
@export var follow_damping_horiz: float = 14.5
@export var follow_damping_vert: float = 11.0
@export var look_ahead_distance: float = 1.1
@export var look_ahead_damping: float = 7.5

@export_group("Dynamic State Framing")
@export var walk_spring_length: float = 3.5
@export var hover_spring_length: float = 4.1
@export var fly_spring_length: float = 5.35
@export var walk_fov: float = 66.0
@export var hover_fov: float = 69.0
@export var fly_fov: float = 75.0
@export var framing_damping: float = 7.2

@export_group("Cold Open Settle")
@export var intro_hero_spring_length: float = 2.05
@export var intro_hero_fov: float = 54.0
@export var intro_hero_yaw_deg: float = 22.0
@export var intro_hero_pitch_deg: float = -9.0

@onready var _camera_pivot: Node3D = $CameraPivot
@onready var _spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var _camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D

var _yaw_rad: float = 0.0
var _pitch_rad: float = 0.0
var _smoothed_anchor: Vector3 = Vector3.ZERO
var _look_ahead: Vector3 = Vector3.ZERO
var _target_spring_len: float = 3.5
var _smoothed_cam_z: float = 3.5
var _target_fov: float = 66.0
var _desired_pos: Vector3 = Vector3.ZERO
var _horiz_vel_dir: Vector3 = Vector3.ZERO
var _idle_mouse_timer: float = 1.0

var _cinematic_active: bool = false
var _handoff_active: bool = false
var _focus_punch_active: bool = false
var _focus_punch_timer: float = 0.0
var mouse_capture_blocked: bool = false
var _sens_mult: float = 1.0
var _ctrl_sens_mult: float = 1.0
var _shake_enabled: bool = true
var _auto_follow_cam: bool = true
var _invert_y_sign: float = 1.0
var _camera_mode: int = 0 # 0:TITLE 1:INTRO 2:PLAYING 3:FINALE 4:SNAPSHOT 5:VICTORY
var _middle_dragging: bool = false
var _shake_timer: float = 0.0
var _shake_duration: float = 0.1
var _shake_strength: float = 0.0
var _rng := RandomNumberGenerator.new()
var _handoff_elapsed: float = 0.0
var _handoff_duration: float = 1.0
var _handoff_start_pos: Vector3 = Vector3.ZERO
var _handoff_start_yaw: float = 0.0
var _handoff_start_pitch: float = 0.0
var _handoff_start_spring: float = 3.5
var _handoff_start_fov: float = 66.0


func _ready() -> void:
	if target_pigeon == null and get_parent() != null:
		target_pigeon = get_parent().get_node_or_null("PlayerPigeon") as PlayerPigeon

	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	_pitch_rad = deg_to_rad(initial_pitch_deg)
	_camera_pivot.rotation = Vector3(_pitch_rad, _yaw_rad, 0.0)
	_spring_arm.spring_length = walk_spring_length
	_camera.fov = walk_fov
	_camera.current = true

	if target_pigeon != null:
		_spring_arm.add_excluded_object(target_pigeon.get_rid())
		_yaw_rad = target_pigeon.rotation.y
		_camera_pivot.rotation.y = _yaw_rad
		_smoothed_anchor = target_pigeon.global_position
		_smoothed_anchor.y += target_height_offset
		global_position = _smoothed_anchor
		reset_physics_interpolation()

	refresh_settings()


func set_camera_mode(mode_id: int) -> void:
	_camera_mode = mode_id


func refresh_settings() -> void:
	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	if save_mgr != null and save_mgr.has_method("get_setting"):
		_sens_mult = clampf(float(save_mgr.call("get_setting", "mouse_sensitivity", 1.0)), 0.25, 2.5)
		_ctrl_sens_mult = clampf(float(save_mgr.call("get_setting", "controller_sensitivity", 1.0)), 0.3, 2.5)
		_shake_enabled = bool(save_mgr.call("get_setting", "screen_shake_enabled", true))
		_auto_follow_cam = bool(save_mgr.call("get_setting", "auto_follow_cam", true))
		_invert_y_sign = -1.0 if bool(save_mgr.call("get_setting", "invert_y", false)) else 1.0


func trigger_micro_shake(strength: float = 0.16, duration: float = 0.20) -> void:
	if not _shake_enabled:
		return
	_shake_strength = maxf(_shake_strength, strength)
	_shake_duration = maxf(0.05, duration)
	_shake_timer = _shake_duration


func get_camera_mode_name() -> String:
	if _focus_punch_active:
		return "FOCUS_PUNCH"
	if _cinematic_active:
		return "CINEMATIC"
	if _handoff_active:
		return "HANDOFF"
	return "FOLLOW"


func start_cinematic_sequence() -> void:
	_cinematic_active = true
	_handoff_active = false


func set_cinematic_pose(anchor: Vector3, yaw_rad: float, pitch_rad: float, spring_len: float, fov_val: float, snap: bool = false) -> void:
	_cinematic_active = true
	_handoff_active = false
	_smoothed_anchor = anchor
	global_position = anchor
	_yaw_rad = yaw_rad
	_pitch_rad = pitch_rad
	_camera_pivot.rotation = Vector3(_pitch_rad, _yaw_rad, 0.0)
	_spring_arm.spring_length = spring_len
	_camera.fov = fov_val
	if snap:
		reset_physics_interpolation()


func play_hero_focus_punch(world_target: Vector3, hold_sec: float = 0.88, custom_yaw: float = 0.36) -> void:
	_cinematic_active = true
	_handoff_active = false
	_focus_punch_active = true
	_focus_punch_timer = maxf(0.25, hold_sec)
	_smoothed_anchor = world_target + Vector3(0.0, 1.45, 0.0)
	global_position = _smoothed_anchor
	_yaw_rad = custom_yaw
	_pitch_rad = deg_to_rad(-11.0)
	_camera_pivot.rotation = Vector3(_pitch_rad, _yaw_rad, 0.0)
	_spring_arm.spring_length = 4.1
	_camera.fov = 52.0


func start_smooth_handoff(duration: float = 1.0) -> void:
	_focus_punch_active = false
	if target_pigeon == null:
		_cinematic_active = false
		_handoff_active = false
		cold_open_finished.emit()
		return
	_cinematic_active = false
	_handoff_active = true
	_handoff_elapsed = 0.0
	_handoff_duration = maxf(0.20, duration)
	_handoff_start_pos = global_position
	_handoff_start_yaw = _yaw_rad
	_handoff_start_pitch = _pitch_rad
	_handoff_start_spring = _spring_arm.spring_length
	_handoff_start_fov = _camera.fov


func start_cold_open_settle(duration: float = 2.2) -> void:
	if target_pigeon == null:
		return
	var start_pos: Vector3 = target_pigeon.global_position + Vector3(0.0, 0.45, 0.0)
	set_cinematic_pose(
		start_pos,
		target_pigeon.rotation.y + deg_to_rad(intro_hero_yaw_deg),
		deg_to_rad(intro_hero_pitch_deg),
		intro_hero_spring_length,
		intro_hero_fov,
		true
	)
	start_smooth_handoff(duration)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_middle_dragging = false


func _unhandled_input(event: InputEvent) -> void:
	if _cinematic_active or _handoff_active:
		_middle_dragging = false
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_MIDDLE:
			_middle_dragging = mb.pressed
	elif event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		if motion.relative.length_squared() > 4.0:
			_idle_mouse_timer = 0.0
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or _middle_dragging:
			# Guard against HTML5 pointer-lock/first-frame warp spikes
			if motion.relative.length() > 140.0:
				return
			_yaw_rad -= motion.relative.x * mouse_sensitivity * _sens_mult
			_pitch_rad -= motion.relative.y * mouse_sensitivity * _sens_mult * _invert_y_sign
			_pitch_rad = clampf(_pitch_rad, deg_to_rad(min_pitch_deg), deg_to_rad(max_pitch_deg))


func _physics_process(raw_delta: float) -> void:
	var delta: float = minf(raw_delta, 0.05)

	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		if _shake_timer <= 0.0:
			_shake_strength = 0.0

	if _focus_punch_active:
		_focus_punch_timer -= delta
		_yaw_rad += delta * 0.24
		_camera_pivot.rotation = Vector3(_pitch_rad, _yaw_rad, 0.0)
		if _focus_punch_timer <= 0.0:
			_focus_punch_active = false
			start_smooth_handoff(0.55)
		return

	if target_pigeon == null or _cinematic_active:
		return

	if _handoff_active:
		_handoff_elapsed += delta
		var raw_t: float = clampf(_handoff_elapsed / _handoff_duration, 0.0, 1.0)
		var ease_t: float = raw_t * raw_t * (3.0 - 2.0 * raw_t)
		var goal_pos: Vector3 = target_pigeon.global_position
		goal_pos.y += target_height_offset
		var goal_yaw: float = target_pigeon.rotation.y
		var goal_pitch: float = deg_to_rad(initial_pitch_deg)

		_smoothed_anchor = _handoff_start_pos.lerp(goal_pos, ease_t)
		global_position = _smoothed_anchor
		_yaw_rad = lerp_angle(_handoff_start_yaw, goal_yaw, ease_t)
		_pitch_rad = lerpf(_handoff_start_pitch, goal_pitch, ease_t)
		_spring_arm.spring_length = lerpf(_handoff_start_spring, walk_spring_length, ease_t)
		_smoothed_cam_z = _spring_arm.spring_length
		_camera.fov = lerpf(_handoff_start_fov, walk_fov, ease_t)
		_camera_pivot.rotation = Vector3(_pitch_rad, _yaw_rad, 0.0)

		if raw_t >= 1.0:
			_handoff_active = false
			_idle_mouse_timer = 0.0
			_smoothed_cam_z = minf(_spring_arm.get_hit_length(), walk_spring_length)
			cold_open_finished.emit()
		return

	_idle_mouse_timer += delta
	# Right-Stick Gamepad Camera Look (0.18 radial deadzone + sensitivity scaling)
	var im_cam: Node = get_node_or_null("/root/InputManager")
	if im_cam != null and im_cam.has_method("get_look_vector"):
		var look_v: Vector2 = im_cam.call("get_look_vector") as Vector2
		if look_v.length_squared() > 0.0001:
			_yaw_rad -= look_v.x * 2.45 * _ctrl_sens_mult * delta
			_pitch_rad -= look_v.y * 1.95 * _ctrl_sens_mult * _invert_y_sign * delta
			_pitch_rad = clampf(_pitch_rad, deg_to_rad(min_pitch_deg), deg_to_rad(max_pitch_deg))
			_idle_mouse_timer = 0.0

	# Beginner / Trackpad Auto-Follow Assist ONLY while flying fast (never twist camera on GROUND_WALK/idle strafe)
	if _auto_follow_cam and _idle_mouse_timer > 1.8 and target_pigeon.current_state == PlayerPigeon.State.FLYING and target_pigeon.horizontal_speed > 2.5:
		var flight_yaw: float = atan2(-target_pigeon.velocity.x, -target_pigeon.velocity.z)
		_yaw_rad = lerp_angle(_yaw_rad, flight_yaw, 1.0 - exp(-1.1 * delta))

	_camera_pivot.rotation.x = _pitch_rad
	_camera_pivot.rotation.y = _yaw_rad

	match target_pigeon.current_state:
		PlayerPigeon.State.GROUND_WALK:
			_target_spring_len = walk_spring_length
			_target_fov = walk_fov
		PlayerPigeon.State.PERCHED_HOVER:
			_target_spring_len = hover_spring_length
			_target_fov = hover_fov
		_:
			_target_spring_len = fly_spring_length
			var is_dive: bool = target_pigeon.has_method("is_diving_fast") and bool(target_pigeon.call("is_diving_fast"))
			var is_surge: bool = target_pigeon.has_method("is_dive_surging") and bool(target_pigeon.call("is_dive_surging"))
			_target_fov = 78.0 if is_dive else (74.5 if is_surge else 68.0)

	var frame_weight: float = 1.0 - exp(-framing_damping * delta)
	_spring_arm.spring_length = lerpf(_spring_arm.spring_length, _target_spring_len, frame_weight)
	var hit_len: float = _spring_arm.get_hit_length()
	if hit_len < _smoothed_cam_z:
		_smoothed_cam_z = lerpf(_smoothed_cam_z, hit_len, minf(1.0, delta * 24.0))
	else:
		_smoothed_cam_z = lerpf(_smoothed_cam_z, minf(hit_len, _spring_arm.spring_length), 1.0 - exp(-5.0 * delta))
	_camera.fov = lerpf(_camera.fov, _target_fov, frame_weight)

	var vel: Vector3 = target_pigeon.velocity
	_horiz_vel_dir.x = vel.x
	_horiz_vel_dir.y = 0.0
	_horiz_vel_dir.z = vel.z
	var speed_norm: float = clampf(_horiz_vel_dir.length() / maxf(target_pigeon.flight_cruise_speed, 1.0), 0.0, 1.0)
	if _horiz_vel_dir.length_squared() > 0.04:
		_horiz_vel_dir = _horiz_vel_dir.normalized() * (look_ahead_distance * speed_norm)
	else:
		_horiz_vel_dir = Vector3.ZERO

	var la_weight: float = 1.0 - exp(-look_ahead_damping * delta)
	_look_ahead = _look_ahead.lerp(_horiz_vel_dir, la_weight)

	_desired_pos = target_pigeon.global_position
	_desired_pos.y += target_height_offset
	_desired_pos += _look_ahead

	var h_w: float = 1.0 - exp(-follow_damping_horiz * delta)
	var v_w: float = 1.0 - exp(-follow_damping_vert * delta)
	_smoothed_anchor.x = lerpf(_smoothed_anchor.x, _desired_pos.x, h_w)
	_smoothed_anchor.z = lerpf(_smoothed_anchor.z, _desired_pos.z, h_w)
	_smoothed_anchor.y = lerpf(_smoothed_anchor.y, _desired_pos.y, v_w)

	var shake_off: Vector3 = Vector3.ZERO
	if _shake_enabled and _shake_timer > 0.0:
		var fade: float = _shake_timer / maxf(_shake_duration, 0.01)
		var amp: float = _shake_strength * fade
		shake_off = Vector3(_rng.randf_range(-amp, amp), _rng.randf_range(-amp, amp), 0.0)

	global_position = _smoothed_anchor + shake_off
	if _camera != null and _spring_arm != null:
		_camera.position.z = minf(_camera.position.z, _smoothed_cam_z)


func _process(_delta: float) -> void:
	pass


func get_active_camera() -> Camera3D:
	return _camera
