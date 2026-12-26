class_name WindSystem
extends Node3D

# Living Wind System across ALL 4 levels (OpenGL 3.3 safe):
# - Drifting curved translucent wind-ribbon streaks + level-matched particles
# - Non-frustrating wind physics: gentle horizontal breeze + helpful updraft columns
# - Drives secondary flutter on Pigeon's scarf/collar/beanie & soft wind-whoosh SFX

var level_id: String = "world_01"
var _pigeon: Node3D = null
var _base_wind: Vector3 = Vector3(2.2, 0.0, 0.8)
var _updrafts: Array[Vector3] = []
var _ribbons: Array[Dictionary] = []
var _particles: Array[Dictionary] = []
var _time_t: float = 0.0
var _gust_cd: float = 8.0


func setup(p_level_id: String, p_pigeon: Node3D = null, p_updrafts: Array[Vector3] = []) -> void:
	level_id = p_level_id
	_pigeon = p_pigeon
	_updrafts = p_updrafts.duplicate()
	match level_id:
		"world_01":
			_base_wind = Vector3(1.8, 0.0, 0.6)
			if _updrafts.is_empty():
				_updrafts = [Vector3(0.0, 0.0, -1.0), Vector3(-16.0, 0.0, -6.0)]
		"world_02":
			_base_wind = Vector3(4.2, 0.0, 0.4)
			if _updrafts.is_empty():
				_updrafts = [Vector3(-12.0, 0.0, 2.0), Vector3(12.0, 0.0, -24.0)]
		"world_03":
			_base_wind = Vector3(2.8, 0.0, 1.4)
			if _updrafts.is_empty():
				_updrafts = [Vector3(-28.0, 0.0, 26.0), Vector3(19.0, 0.0, 26.0), Vector3(0.0, 0.0, -10.0)]
		"world_04":
			_base_wind = Vector3(-2.4, 0.0, 1.2)
			if _updrafts.is_empty():
				_updrafts = [Vector3(-10.0, 0.0, 12.0), Vector3(14.0, 0.0, -10.0)]
	_build_wind_visuals()


func get_wind_at(pos: Vector3) -> Vector3:
	if not is_finite(pos.x) or not is_finite(pos.y) or not is_finite(pos.z):
		return Vector3.ZERO
	var gust_mod: float = 0.85 + 0.35 * sin(_time_t * 0.55)
	var w: Vector3 = _base_wind * gust_mod
	for u: Vector3 in _updrafts:
		var dx: float = pos.x - u.x
		var dz: float = pos.z - u.z
		if (dx * dx + dz * dz) <= 36.0:
			w.y += 4.2 if level_id == "world_03" else 3.0
	return w


func _build_wind_visuals() -> void:
	var m_rib := StandardMaterial3D.new()
	m_rib.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_rib.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_rib.albedo_color = Color(0.95, 0.98, 1.0, 0.34)
	var bm := BoxMesh.new()
	bm.size = Vector3(4.5, 0.06, 0.08)
	for i: int in range(8):
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = m_rib
		var bp := Vector3(-28.0 + float(i) * 8.0, 4.5 + float(i % 3) * 2.2, -18.0 + float((i * 7) % 36))
		mi.position = bp
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_ribbons.append({"node": mi, "base": bp, "phase": float(i) * 0.9})

	# Level-appropriate lightweight wind particles (petals / jet sparks / snow / sea spray)
	var p_col := Color.html("#F6A5B8")
	if level_id == "world_02":
		p_col = Color.html("#E2F2FF")
	elif level_id == "world_03":
		p_col = Color.html("#EEF6FF")
	elif level_id == "world_04":
		p_col = Color.html("#CBEFFF")
	var m_pt := StandardMaterial3D.new()
	m_pt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_pt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_pt.albedo_color = Color(p_col.r, p_col.g, p_col.b, 0.72)
	var sm := SphereMesh.new()
	sm.radius = 0.09
	sm.height = 0.12
	for j: int in range(12):
		var pi := MeshInstance3D.new()
		pi.mesh = sm
		pi.material_override = m_pt
		var pbase := Vector3(-24.0 + float((j * 5) % 48), 2.5 + float(j % 4) * 1.4, -16.0 + float((j * 7) % 34))
		pi.position = pbase
		pi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pi)
		_particles.append({"node": pi, "base": pbase, "phase": float(j) * 0.7})


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_time_t += dt

	var w_dir: Vector3 = _base_wind.normalized() if _base_wind.length_squared() > 0.01 else Vector3.RIGHT
	var yaw: float = atan2(-w_dir.x, -w_dir.z)
	for rb: Dictionary in _ribbons:
		var rn: MeshInstance3D = rb["node"] as MeshInstance3D
		var bp: Vector3 = rb["base"] as Vector3
		var ph: float = float(rb["phase"])
		var shift: float = fmod(_time_t * _base_wind.length() * 2.2 + ph * 4.0, 48.0) - 24.0
		rn.position = bp + w_dir * shift + Vector3(0.0, sin(_time_t * 2.0 + ph) * 0.35, 0.0)
		rn.rotation.y = yaw + PI * 0.5

	for pt: Dictionary in _particles:
		var pn: MeshInstance3D = pt["node"] as MeshInstance3D
		var bp2: Vector3 = pt["base"] as Vector3
		var ph2: float = float(pt["phase"])
		var shift2: float = fmod(_time_t * _base_wind.length() * 1.6 + ph2 * 3.0, 36.0) - 18.0
		pn.position = bp2 + w_dir * shift2 + Vector3(0.0, sin(_time_t * 2.4 + ph2) * 0.45, 0.0)

	# Gentle pigeon wind drift + secondary wardrobe flutter + soft gust SFX
	if _pigeon != null and is_instance_valid(_pigeon):
		var cur_w: Vector3 = get_wind_at(_pigeon.global_position)
		if _pigeon.has_method("apply_wind_impulse"):
			_pigeon.call("apply_wind_impulse", cur_w, dt)
		_gust_cd -= dt
		if _gust_cd <= 0.0:
			_gust_cd = 11.5
			var am: Node = get_node_or_null("/root/AudioManager")
			if am != null and am.has_method("play_thermal_whoosh"):
				am.call("play_thermal_whoosh")
