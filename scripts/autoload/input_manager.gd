extends Node

# Global InputManager autoload:
# - Ensures native Gamepad (Xbox / PS / Switch / Generic) bindings alongside Keyboard + Mouse
# - Radial deadzone filtering (0.18) on Left & Right analog sticks
# - Real-time last-device detection & automatic keycap <-> button prompt swapping
# - Reusable focus-neighbor wiring for controller menu navigation

signal input_device_changed(is_gamepad: bool)

const STICK_DEADZONE: float = 0.18

var using_gamepad: bool = false
var controller_connected: bool = false
var _last_joy_device: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_refresh_connected_joypads()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_ensure_gamepad_bindings()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		clear_all_held_inputs()


func clear_all_held_inputs() -> void:
	for act: StringName in [
		&"move_left", &"move_right", &"move_forward", &"move_back",
		&"fly_ascend", &"dive_boost", &"hover_brake",
		&"action_drop", &"swoop_whisper", &"taunt_chirp", &"cursor_peek",
	]:
		if InputMap.has_action(act) and Input.is_action_pressed(act):
			Input.action_release(act)


func _refresh_connected_joypads() -> void:
	var pads: Array[int] = Input.get_connected_joypads()
	controller_connected = not pads.is_empty()
	if controller_connected:
		_last_joy_device = pads[0]


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	_refresh_connected_joypads()
	if connected:
		_last_joy_device = device
	elif not controller_connected and using_gamepad:
		using_gamepad = false
		input_device_changed.emit(false)


func _ensure_gamepad_bindings() -> void:
	# Left Stick + D-Pad movement
	_add_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0, STICK_DEADZONE)
	_add_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0, STICK_DEADZONE)
	_add_joy_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0, STICK_DEADZONE)
	_add_joy_axis("move_back", JOY_AXIS_LEFT_Y, 1.0, STICK_DEADZONE)
	_add_joy_btn("move_forward", JOY_BUTTON_DPAD_UP)
	_add_joy_btn("move_back", JOY_BUTTON_DPAD_DOWN)
	_add_joy_btn("move_left", JOY_BUTTON_DPAD_LEFT)
	_add_joy_btn("move_right", JOY_BUTTON_DPAD_RIGHT)

	# Core Pigeon Flight & Actions
	_add_joy_btn("fly_ascend", JOY_BUTTON_A)
	_add_joy_axis("dive_boost", JOY_AXIS_TRIGGER_LEFT, 1.0, 0.22)
	_add_joy_btn("hover_brake", JOY_BUTTON_LEFT_SHOULDER)
	_add_joy_axis("action_drop", JOY_AXIS_TRIGGER_RIGHT, 1.0, 0.22)
	_add_joy_btn("action_drop", JOY_BUTTON_X)
	_add_joy_btn("swoop_whisper", JOY_BUTTON_B)
	_add_joy_btn("taunt_chirp", JOY_BUTTON_Y)

	# Menus & HUD
	_add_joy_btn("ui_pause", JOY_BUTTON_START)
	_add_joy_btn("toggle_points", JOY_BUTTON_BACK)
	_add_joy_btn("ui_skip_intro", JOY_BUTTON_BACK)

	# Standard UI focus navigation on controllers
	_add_joy_btn("ui_up", JOY_BUTTON_DPAD_UP)
	_add_joy_btn("ui_down", JOY_BUTTON_DPAD_DOWN)
	_add_joy_btn("ui_left", JOY_BUTTON_DPAD_LEFT)
	_add_joy_btn("ui_right", JOY_BUTTON_DPAD_RIGHT)
	_add_joy_axis("ui_up", JOY_AXIS_LEFT_Y, -1.0, 0.45)
	_add_joy_axis("ui_down", JOY_AXIS_LEFT_Y, 1.0, 0.45)
	_add_joy_axis("ui_left", JOY_AXIS_LEFT_X, -1.0, 0.45)
	_add_joy_axis("ui_right", JOY_AXIS_LEFT_X, 1.0, 0.45)
	_add_joy_btn("ui_accept", JOY_BUTTON_A)
	_add_joy_btn("ui_cancel", JOY_BUTTON_B)


func _add_joy_btn(action: StringName, btn_idx: JoyButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, STICK_DEADZONE)
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton and (ev as InputEventJoypadButton).button_index == btn_idx:
			return
	var jb := InputEventJoypadButton.new()
	jb.button_index = btn_idx
	jb.device = -1
	InputMap.action_add_event(action, jb)


func _add_joy_axis(action: StringName, axis_idx: JoyAxis, axis_val: float, deadzone: float = 0.20) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, deadzone)
	else:
		InputMap.action_set_deadzone(action, deadzone)
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventJoypadMotion:
			var jm_e: InputEventJoypadMotion = ev
			if jm_e.axis == axis_idx and signf(jm_e.axis_value) == signf(axis_val):
				return
	var jm := InputEventJoypadMotion.new()
	jm.axis = axis_idx
	jm.axis_value = axis_val
	jm.device = -1
	InputMap.action_add_event(action, jm)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		if (event as InputEventJoypadButton).pressed:
			_last_joy_device = (event as InputEventJoypadButton).device
			controller_connected = true
			_set_using_gamepad(true)
	elif event is InputEventJoypadMotion:
		var jm: InputEventJoypadMotion = event
		if absf(jm.axis_value) > 0.28:
			_last_joy_device = jm.device
			controller_connected = true
			_set_using_gamepad(true)
	elif event is InputEventKey and (event as InputEventKey).pressed:
		_set_using_gamepad(false)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_set_using_gamepad(false)
	elif event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length_squared() > 16.0:
		_set_using_gamepad(false)


func _set_using_gamepad(val: bool) -> void:
	if using_gamepad == val:
		return
	using_gamepad = val
	input_device_changed.emit(val)


func get_move_vector() -> Vector2:
	var raw: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back", STICK_DEADZONE)
	if raw.length() <= 0.1:
		return Vector2.ZERO
	return raw


func get_look_vector(device_id: int = -1) -> Vector2:
	var dev: int = _last_joy_device if device_id < 0 else device_id
	var rx: float = Input.get_joy_axis(dev, JOY_AXIS_RIGHT_X)
	var ry: float = Input.get_joy_axis(dev, JOY_AXIS_RIGHT_Y)
	var v := Vector2(rx, ry)
	var mag: float = v.length()
	if mag <= STICK_DEADZONE:
		return Vector2.ZERO
	var scaled: float = (mag - STICK_DEADZONE) / (1.0 - STICK_DEADZONE)
	return v.normalized() * clampf(scaled, 0.0, 1.0)


func is_using_gamepad() -> bool:
	return using_gamepad


func get_device_badge_text() -> String:
	if controller_connected or using_gamepad:
		return "Controller Connected"
	return "Keyboard + Mouse"


func prompt(key_id: String) -> String:
	if using_gamepad:
		match key_id:
			"move": return "(L-STICK)"
			"look": return "(R-STICK)"
			"fly": return "(A)"
			"dive": return "(LT)"
			"hover": return "(LB)"
			"drop": return "(RT/X)"
			"swoop": return "(B)"
			"chirp": return "(Y)"
			"pause": return "(START)"
			"skip": return "(Y/BACK)"
			"points": return "(BACK)"
	else:
		match key_id:
			"move": return "[WASD]"
			"look": return "[MOUSE]"
			"fly": return "[SPACE]"
			"dive": return "[SHIFT]"
			"hover": return "[Q]"
			"drop": return "[CLICK]"
			"swoop": return "[F/RMB]"
			"chirp": return "[C]"
			"pause": return "[ESC]"
			"skip": return "[TAB]"
			"points": return "[P]"
	return ""


func wire_focus_chain(items: Array[Control], horizontal: bool = false, wrap: bool = true) -> void:
	var valid: Array[Control] = []
	for item: Control in items:
		if item != null and is_instance_valid(item) and item.visible:
			if item is BaseButton and (item as BaseButton).disabled:
				continue
			item.focus_mode = Control.FOCUS_ALL
			valid.append(item)
	if valid.is_empty():
		return
	for i: int in range(valid.size()):
		var cur: Control = valid[i]
		var prev_idx: int = (i - 1 + valid.size()) % valid.size() if wrap else maxi(0, i - 1)
		var next_idx: int = (i + 1) % valid.size() if wrap else mini(valid.size() - 1, i + 1)
		if horizontal:
			cur.focus_neighbor_left = cur.get_path_to(valid[prev_idx])
			cur.focus_neighbor_right = cur.get_path_to(valid[next_idx])
		else:
			cur.focus_neighbor_top = cur.get_path_to(valid[prev_idx])
			cur.focus_neighbor_bottom = cur.get_path_to(valid[next_idx])
