class_name DynamicAtmosphereDirector
extends Node3D

# Lightweight OpenGL 3.3-safe dynamic atmosphere controller for ALL 4 levels:
# - Cycles to a fresh lighting mood every time a level starts / restarts
# - Gently drifts a visible Sun disc OR Full/Crescent Moon disc + twinkling stars across the sky arc
# - Enforces readable, glare-free caps:
#     DirectionalLight3D.light_energy in [0.55, 0.86]
#     WorldEnvironment.environment.tonemap_exposure in [0.90, 0.96]
#     glow_enabled = false
#     OmniLight3D count <= 6

static var _run_counters: Dictionary = {}

const MOOD_PRESETS: Dictionary = {
	"world_01": [
		{"name": "Golden Morning", "kind": "sun", "light_col": "#FFF0CE", "energy": 0.82, "exposure": 0.92, "top": "#3576C4", "horizon": "#F7D9AA", "ambient": "#8AAED6", "ambient_e": 0.36, "pitch": -32.0, "yaw": -28.0},
		{"name": "Crisp Noon", "kind": "sun", "light_col": "#FFF8E8", "energy": 0.85, "exposure": 0.90, "top": "#2D6FB8", "horizon": "#C9E4F5", "ambient": "#90B4D8", "ambient_e": 0.34, "pitch": -52.0, "yaw": -14.0},
		{"name": "Warm Sunset", "kind": "sun", "light_col": "#FFCEA0", "energy": 0.74, "exposure": 0.93, "top": "#36508A", "horizon": "#F09B6A", "ambient": "#8E84AC", "ambient_e": 0.38, "pitch": -20.0, "yaw": 34.0},
	],
	"world_02": [
		{"name": "Clear Morning", "kind": "sun", "light_col": "#FFF2DA", "energy": 0.82, "exposure": 0.90, "top": "#2E73B8", "horizon": "#CBE2F2", "ambient": "#80A0C4", "ambient_e": 0.35, "pitch": -34.0, "yaw": -24.0},
		{"name": "High Sun", "kind": "sun", "light_col": "#FFF6E6", "energy": 0.84, "exposure": 0.90, "top": "#2A68A8", "horizon": "#BDD7EC", "ambient": "#7E9EC4", "ambient_e": 0.33, "pitch": -54.0, "yaw": -12.0},
		{"name": "Amber Dusk", "kind": "dusk", "light_col": "#FFCAA0", "energy": 0.68, "exposure": 0.93, "top": "#243B6E", "horizon": "#E39B6E", "ambient": "#6E7EA8", "ambient_e": 0.39, "pitch": -19.0, "yaw": 36.0},
	],
	"world_03": [
		{"name": "Alpenglow Dawn", "kind": "sun", "light_col": "#FFE2C8", "energy": 0.78, "exposure": 0.91, "top": "#335B96", "horizon": "#E8B8A8", "ambient": "#869AC0", "ambient_e": 0.36, "pitch": -24.0, "yaw": -36.0},
		{"name": "Bright Alpine Sun", "kind": "sun", "light_col": "#FFF4E0", "energy": 0.82, "exposure": 0.90, "top": "#2C67A8", "horizon": "#C4D8EE", "ambient": "#7DA4CE", "ambient_e": 0.34, "pitch": -44.0, "yaw": -18.0},
		{"name": "Silver Moonlit Snow", "kind": "moon", "light_col": "#B8D2F2", "energy": 0.60, "exposure": 0.95, "top": "#162A52", "horizon": "#456896", "ambient": "#5F80AD", "ambient_e": 0.42, "pitch": -36.0, "yaw": 28.0},
	],
	"world_04": [
		{"name": "Coral Sunset", "kind": "sun", "light_col": "#FFC699", "energy": 0.72, "exposure": 0.93, "top": "#223E70", "horizon": "#E08B5E", "ambient": "#7282A8", "ambient_e": 0.40, "pitch": -20.0, "yaw": -28.0},
		{"name": "Bright Full-Moon Harbor", "kind": "moon", "light_col": "#B4CFF5", "energy": 0.62, "exposure": 0.96, "top": "#142442", "horizon": "#3B5B87", "ambient": "#607FA8", "ambient_e": 0.43, "pitch": -38.0, "yaw": 20.0},
		{"name": "Starry Crescent Twilight", "kind": "moon", "light_col": "#A4C6F2", "energy": 0.56, "exposure": 0.96, "top": "#12203B", "horizon": "#D97E54", "ambient": "#607FA8", "ambient_e": 0.42, "pitch": -32.0, "yaw": 12.0},
	],
}

var level_id: String = "world_01"
var active_mood_name: String = ""
var active_mood_kind: String = "sun"
var _dir_light: DirectionalLight3D = null
var _world_env: WorldEnvironment = null
var _celestial_pivot: Node3D = null
var _stars_root: Node3D = null
var _base_pitch: float = -34.0
var _base_yaw: float = -24.0
var _drift_t: float = 0.0
var _mood_idx: int = 0


func setup(p_level_id: String, dir_light: DirectionalLight3D = null, world_env: WorldEnvironment = null, forced_idx: int = -1) -> void:
	level_id = p_level_id
	_dir_light = dir_light
	_world_env = world_env
	var list: Array = MOOD_PRESETS.get(level_id, MOOD_PRESETS["world_01"]) as Array
	if forced_idx >= 0:
		_mood_idx = forced_idx % list.size()
	else:
		var next_run: int = int(_run_counters.get(level_id, 0))
		_mood_idx = next_run % list.size()
		_run_counters[level_id] = next_run + 1
	_apply_mood(list[_mood_idx] as Dictionary)


func cycle_mood() -> String:
	var list: Array = MOOD_PRESETS.get(level_id, MOOD_PRESETS["world_01"]) as Array
	_mood_idx = (_mood_idx + 1) % list.size()
	_apply_mood(list[_mood_idx] as Dictionary)
	return active_mood_name


func get_mood_kind() -> String:
	return active_mood_kind


func get_mood_name() -> String:
	return active_mood_name


func _apply_mood(preset: Dictionary) -> void:
	active_mood_name = str(preset["name"])
	active_mood_kind = str(preset["kind"])
	_base_pitch = float(preset["pitch"])
	_base_yaw = float(preset["yaw"])

	var clamped_energy: float = clampf(float(preset["energy"]), 0.55, 0.86)
	var clamped_exposure: float = clampf(float(preset["exposure"]), 0.90, 0.96)

	if _dir_light != null and is_instance_valid(_dir_light):
		_dir_light.light_color = Color.html(str(preset["light_col"]))
		_dir_light.light_energy = clamped_energy
		_dir_light.rotation_degrees = Vector3(_base_pitch, _base_yaw, 0.0)

	if _world_env != null and is_instance_valid(_world_env) and _world_env.environment != null:
		var env: Environment = _world_env.environment
		env.tonemap_exposure = clamped_exposure
		env.glow_enabled = false
		env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		env.ambient_light_color = Color.html(str(preset["ambient"]))
		env.ambient_light_energy = float(preset["ambient_e"])
		if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
			var psm: ProceduralSkyMaterial = env.sky.sky_material as ProceduralSkyMaterial
			psm.sky_top_color = Color.html(str(preset["top"]))
			psm.sky_horizon_color = Color.html(str(preset["horizon"]))
			psm.ground_horizon_color = Color.html(str(preset["horizon"])).darkened(0.28)

	_rebuild_celestial_bodies(active_mood_kind)


func _rebuild_celestial_bodies(kind: String) -> void:
	if _celestial_pivot != null:
		_celestial_pivot.queue_free()
	if _stars_root != null:
		_stars_root.queue_free()

	_celestial_pivot = Node3D.new()
	_celestial_pivot.name = "CelestialPivot"
	add_child(_celestial_pivot)

	var disc := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 6.5 if kind == "sun" else 5.2
	sm.height = sm.radius * 2.0
	disc.mesh = sm
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.albedo_color = Color.html("#FFF2C2") if kind == "sun" else Color.html("#EBF2FF")
	disc.material_override = dm
	disc.position = Vector3(-42.0 if kind == "sun" else 42.0, 56.0, -145.0)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.name = "SunDisc" if kind == "sun" else "MoonDisc"
	_celestial_pivot.add_child(disc)

	# Crescent bite for Starry Crescent Twilight
	if active_mood_name.to_lower().contains("crescent"):
		var bite := MeshInstance3D.new()
		var bm := SphereMesh.new()
		bm.radius = 4.6
		bm.height = 9.2
		bite.mesh = bm
		var bm_mat := StandardMaterial3D.new()
		bm_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm_mat.albedo_color = Color.html("#152442")
		bite.material_override = bm_mat
		bite.position = disc.position + Vector3(2.2, 0.9, 1.5)
		bite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_celestial_pivot.add_child(bite)

	# Soft halo
	var halo := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = sm.radius * 1.48
	hm.height = hm.radius * 2.0
	halo.mesh = hm
	var hmat := StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.albedo_color = Color(1.0, 0.92, 0.65, 0.22) if kind == "sun" else Color(0.75, 0.86, 1.0, 0.20)
	halo.material_override = hmat
	halo.position = disc.position
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_celestial_pivot.add_child(halo)

	# Twinkling stars for dusk & moonlit moods
	if kind == "moon" or kind == "dusk":
		_stars_root = Node3D.new()
		_stars_root.name = "TwinklingStars"
		add_child(_stars_root)
		var star_mat := StandardMaterial3D.new()
		star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		star_mat.albedo_color = Color.html("#F2F6FF")
		var stm := SphereMesh.new()
		stm.radius = 0.52
		stm.height = 1.04
		for i: int in range(28):
			var st := MeshInstance3D.new()
			st.mesh = stm
			st.material_override = star_mat
			var ang: float = float(i) * (TAU / 28.0)
			st.position = Vector3(sin(ang) * 145.0, 46.0 + float((i * 13) % 34), -absf(cos(ang)) * 125.0 - 20.0)
			st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_stars_root.add_child(st)


func _process(delta: float) -> void:
	_drift_t += minf(delta, 0.05)
	var yaw_drift: float = sin(_drift_t * 0.06) * 10.0
	var pitch_drift: float = sin(_drift_t * 0.04) * 3.5
	if _dir_light != null and is_instance_valid(_dir_light):
		_dir_light.rotation_degrees = Vector3(_base_pitch + pitch_drift, _base_yaw + yaw_drift, 0.0)
	if _celestial_pivot != null and is_instance_valid(_celestial_pivot):
		_celestial_pivot.rotation_degrees = Vector3(0.0, yaw_drift * 0.6, sin(_drift_t * 0.05) * 2.5)
	if _stars_root != null and is_instance_valid(_stars_root):
		var c: int = _stars_root.get_child_count()
		for i: int in range(c):
			var ch: Node3D = _stars_root.get_child(i) as Node3D
			if ch != null:
				ch.scale = Vector3.ONE * (0.72 + 0.35 * sin(_drift_t * 1.9 + float(i) * 1.13))
