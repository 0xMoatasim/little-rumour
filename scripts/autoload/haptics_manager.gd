extends Node

# Global HapticsManager autoload:
# Drives crisp, SaveManager-scaled controller vibration pulses and continuous dive air-hum,
# clearing rumble cleanly on release, Pause, Reset, Quit, and Window Focus Loss.

var vibration_enabled: bool = true
var vibration_strength: float = 0.85

var _dive_hum_active: bool = false
var _cooldowns: Dictionary = {}
var last_pulse_tag: String = ""
var _sim_rumble_until_msec: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	refresh_settings()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		stop_all_vibration()


func refresh_settings() -> void:
	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	if save_mgr != null and save_mgr.has_method("get_setting"):
		vibration_enabled = bool(save_mgr.call("get_setting", "vibration_enabled", true))
		vibration_strength = clampf(float(save_mgr.call("get_setting", "vibration_strength", 0.85)), 0.0, 1.0)
	if not vibration_enabled or vibration_strength <= 0.01:
		stop_all_vibration()


func pulse(weak: float, strong: float, duration: float, tag: String = "", cooldown_sec: float = 0.0) -> void:
	if not vibration_enabled or vibration_strength <= 0.01:
		return
	var now_ms: int = Time.get_ticks_msec()
	if not tag.is_empty() and cooldown_sec > 0.0:
		if _cooldowns.has(tag) and (now_ms - int(_cooldowns[tag])) < int(cooldown_sec * 1000.0):
			return
		_cooldowns[tag] = now_ms
	last_pulse_tag = tag
	_sim_rumble_until_msec = maxi(_sim_rumble_until_msec, now_ms + int(duration * 1000.0))
	if DisplayServer.get_name() == "headless":
		return
	var w: float = clampf(weak * vibration_strength, 0.0, 1.0)
	var s: float = clampf(strong * vibration_strength, 0.0, 1.0)
	for pad_id: int in Input.get_connected_joypads():
		Input.start_joy_vibration(pad_id, w, s, duration)


func set_continuous_dive_hum(active: bool) -> void:
	if not vibration_enabled or vibration_strength <= 0.01:
		active = false
	if _dive_hum_active == active:
		return
	_dive_hum_active = active
	if DisplayServer.get_name() == "headless":
		return
	if active:
		var hum: float = clampf(0.18 * vibration_strength, 0.0, 1.0)
		for pad_id: int in Input.get_connected_joypads():
			Input.start_joy_vibration(pad_id, hum, 0.0, 0.45)
	else:
		for pad_id: int in Input.get_connected_joypads():
			Input.stop_joy_vibration(pad_id)


func stop_all_vibration() -> void:
	_dive_hum_active = false
	_sim_rumble_until_msec = 0
	if DisplayServer.get_name() == "headless":
		return
	Input.stop_joy_vibration(0)
	for pad_id: int in Input.get_connected_joypads():
		Input.stop_joy_vibration(pad_id)


func is_rumble_active() -> bool:
	return _dive_hum_active or Time.get_ticks_msec() < _sim_rumble_until_msec


func on_wing_takeoff() -> void:
	pulse(0.32, 0.14, 0.14, "takeoff", 0.25)


func on_perfect_drop() -> void:
	pulse(0.55, 0.72, 0.22, "perfect_drop", 0.18)


func on_clock_bell_dong() -> void:
	pulse(0.45, 0.90, 0.42, "bell_dong", 0.40)


func on_officer_spot() -> void:
	pulse(0.65, 0.40, 0.20, "officer_spot", 0.50)


func on_pond_splash(heavy: bool = false) -> void:
	pulse(0.55 if heavy else 0.34, 0.75 if heavy else 0.42, 0.32 if heavy else 0.20, "splash", 0.22)


func on_mayor_plunge() -> void:
	pulse(0.85, 1.0, 0.55, "mayor_plunge", 0.50)
