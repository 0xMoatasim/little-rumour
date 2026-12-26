class_name TitleDioramaDirector
extends Node

# Modern 12-Second Looping Main Menu Diorama Director:
# - Strictly does NOT touch TitleOverlay buttons, layout, or callbacks
# - 3/4 Hero Pigeon facing camera & angled ~32 deg toward 'Play' on the right rule-of-thirds
# - Open sky-blue & soft midground directly behind hero crown (Town Hall + Clock Tower + Fountain)
# - Sleek lower-right stone ledge (~13% height) dressed lightly with marigold pot & crumbs
# - Seamless 12s beat loop: Smug Hook (0-3.2s) -> Town Scandal (3.2-6.8s) -> Double-Take (6.8-10s) -> Reset (10-12s)
# - Gentle micro mouse parallax (+/-0.18m, +/-2 deg) without locking cursor
# - Compatibility-safe rim light & subtle Title-only distance haze (restored cleanly on gameplay!)

const LOOP_DUR: float = 12.0

# Open south-plaza sightline straight toward Town Hall (0,0.24,-48) & Clock Tower (14.5,0.24,-43.5)
const HERO_PERCH_POS: Vector3 = Vector3(1.18, 1.56, 4.95)
const HERO_BASE_YAW_DEG: float = 148.0 # faces camera + ~32 deg toward 'Play' on left!
const CAM_ANCHOR_BASE: Vector3 = Vector3(0.05, 1.88, 4.65)
const CAM_BASE_YAW_DEG: float = -4.0
const CAM_BASE_PITCH_DEG: float = -5.5
const CAM_SPRING_LEN: float = 4.35
const CAM_FOV: float = 44.0 # Telephoto cinematic framing

var is_active: bool = false
var _loop_t: float = 0.0
var _hover_boost_t: float = 0.0
var _dest_glance_t: float = 0.0
var _parallax_cur: Vector2 = Vector2.ZERO
var _saved_fog_enabled: bool = false
var _saved_fog_density: float = 0.0
var _saved_fog_color: Color = Color(0.75, 0.85, 0.96, 1.0)
var _fog_captured: bool = false

var _pigeon: PlayerPigeon = null
var _camera_rig: HeroCameraRig = null
var _decor: PlazaDecor = null
var _world_env: WorldEnvironment = null


func setup(pigeon: PlayerPigeon, camera_rig: HeroCameraRig, decor: PlazaDecor, world_env: WorldEnvironment) -> void:
	_pigeon = pigeon
	_camera_rig = camera_rig
	_decor = decor
	_world_env = world_env
	if _world_env != null and _world_env.environment != null and not _fog_captured:
		_fog_captured = true
		_saved_fog_enabled = _world_env.environment.fog_enabled
		_saved_fog_density = _world_env.environment.fog_density
		_saved_fog_color = _world_env.environment.fog_light_color


func start_title_diorama() -> void:
	is_active = true
	_loop_t = 0.0
	_hover_boost_t = 0.0
	_dest_glance_t = 0.0
	_parallax_cur = Vector2.ZERO

	# Subtle Title-only atmospheric distance haze for crisp figure-ground separation
	if _world_env != null and _world_env.environment != null:
		var env: Environment = _world_env.environment
		env.fog_enabled = true
		env.fog_light_color = Color.html("#B7DCF7")
		env.fog_density = 0.0042
		env.fog_aerial_perspective = 0.0

	if _decor != null:
		_decor.set_title_diorama_active(true)

	if _pigeon != null:
		_pigeon.cinematic_override_active = true
		_pigeon.controls_locked = true
		_pigeon.set_letters(1) # Wax-sealed CLASSIFIED envelope in beak!
		_pigeon.set_cinematic_hero_pose(
			HERO_PERCH_POS, deg_to_rad(HERO_BASE_YAW_DEG), false, 0.0, 1.0, 0.04, 0.0, 0.0, false
		)
		_pigeon.reset_physics_interpolation()

	if _camera_rig != null:
		_camera_rig.set_cinematic_pose(
			CAM_ANCHOR_BASE,
			deg_to_rad(CAM_BASE_YAW_DEG),
			deg_to_rad(CAM_BASE_PITCH_DEG),
			CAM_SPRING_LEN,
			CAM_FOV,
			true
		)


func stop_title_diorama() -> void:
	if not is_active and _decor == null:
		return
	is_active = false
	_hover_boost_t = 0.0
	_dest_glance_t = 0.0
	if _decor != null:
		_decor.set_title_diorama_active(false)
	# Restore exact original gameplay fog settings untouched
	if _fog_captured and _world_env != null and _world_env.environment != null:
		var env: Environment = _world_env.environment
		env.fog_enabled = _saved_fog_enabled
		env.fog_density = _saved_fog_density
		env.fog_light_color = _saved_fog_color


func trigger_play_hover_react() -> void:
	_hover_boost_t = 1.05
	if _pigeon != null:
		_pigeon.set_letters(1)
		_pigeon.trigger_cinematic_blink()


func trigger_destinations_glance() -> void:
	_dest_glance_t = 1.25


func tick(delta: float) -> void:
	if not is_active:
		return
	_loop_t = fmod(_loop_t + delta, LOOP_DUR)
	if _hover_boost_t > 0.0:
		_hover_boost_t = maxf(0.0, _hover_boost_t - delta)
	if _dest_glance_t > 0.0:
		_dest_glance_t = maxf(0.0, _dest_glance_t - delta)

	# 1) Gentle micro mouse parallax (+/-0.18m, +/-2 deg) without locking cursor
	var vp := get_viewport()
	var target_px := Vector2.ZERO
	if vp != null:
		var sz: Vector2 = vp.get_visible_rect().size
		if sz.x > 1.0 and sz.y > 1.0:
			var mp: Vector2 = vp.get_mouse_position()
			target_px = Vector2(
				clampf((mp.x / sz.x) * 2.0 - 1.0, -1.0, 1.0),
				clampf((mp.y / sz.y) * 2.0 - 1.0, -1.0, 1.0)
			)
	_parallax_cur = _parallax_cur.lerp(target_px, minf(1.0, delta * 3.2))

	# 2) Choreographed 12s beat state machine
	var body_yaw_deg: float = HERO_BASE_YAW_DEG
	var head_yaw: float = 0.0
	var head_tilt: float = 0.0
	var brow_sq: float = 0.0
	var hop_y: float = 0.0
	var wing_puff: bool = false
	var wing_rad: float = 0.0
	var scarf_w: float = 1.0
	var sparkle_on: bool = false
	var feather_t: float = -1.0
	var cam_drift_x: float = 0.0
	var cam_drift_yaw_deg: float = 0.0

	if _loop_t < 3.2:
		# Beat 1 (0.0-3.2s): Smug Hook — foot-shift, quick glance left toward Play, sly brow tilt
		var u: float = _loop_t / 3.2
		body_yaw_deg = HERO_BASE_YAW_DEG + sin(u * TAU) * 3.5
		scarf_w = 1.05 + sin(u * TAU * 1.5) * 0.25
		if u > 0.28 and u < 0.58:
			var g: float = sin(((u - 0.28) / 0.30) * PI)
			head_yaw = 0.38 * g # Glance left toward 'Play'!
			head_tilt = 0.14 * g
		elif u >= 0.58 and u < 0.90:
			var s: float = sin(((u - 0.58) / 0.32) * PI)
			head_tilt = -0.18 * s
			brow_sq = 0.45 * s
	elif _loop_t < 6.8:
		# Beat 2 (3.2-6.8s): Town Scandal — ~12% camera drift reveals Mayor/Officer/Koi gags
		var u2: float = (_loop_t - 3.2) / 3.6
		var drift: float = sin(u2 * PI)
		cam_drift_x = -0.22 * drift
		cam_drift_yaw_deg = -4.2 * drift
		head_yaw = -0.22 * drift
		head_tilt = 0.08 * drift
		scarf_w = 1.15
	elif _loop_t < 10.0:
		# Beat 3 (6.8-10.0s): Playful Double-Take — feather drift, wing puff, crown glint, micro-hop!
		var u3: float = (_loop_t - 6.8) / 3.2
		feather_t = u3
		if u3 >= 0.18 and u3 < 0.56:
			var p: float = (u3 - 0.18) / 0.38
			var bounce: float = sin(p * PI)
			hop_y = bounce * 0.18
			wing_puff = bounce > 0.18
			wing_rad = 0.32 + bounce * 0.28
			brow_sq = 0.65 * bounce
			sparkle_on = true
			head_tilt = sin(p * TAU) * 0.20
			scarf_w = 1.75
			body_yaw_deg = HERO_BASE_YAW_DEG + sin(p * PI) * 8.0
		elif u3 >= 0.56 and u3 < 0.86:
			var w: float = (u3 - 0.56) / 0.30
			head_yaw = sin(w * TAU * 2.0) * 0.24 # Enticingly wiggle the CLASSIFIED envelope!
			head_tilt = cos(w * TAU) * 0.12
	else:
		# Beat 4 (10.0-12.0s): Seamless reset settle
		var u4: float = (_loop_t - 10.0) / 2.0
		head_tilt = sin(u4 * PI) * 0.05
		scarf_w = 1.0

	# Hover reactivity on 'Play' & 'Destinations'
	if _hover_boost_t > 0.0:
		var hb: float = sin(clampf(1.0 - _hover_boost_t / 1.05, 0.0, 1.0) * PI)
		hop_y = maxf(hop_y, hb * 0.22)
		wing_puff = true
		wing_rad = maxf(wing_rad, 0.28 + hb * 0.30)
		sparkle_on = true
		brow_sq = 0.75 * hb
		scarf_w = 1.85
	elif _dest_glance_t > 0.0:
		var dg: float = sin(clampf(1.0 - _dest_glance_t / 1.25, 0.0, 1.0) * PI)
		head_yaw = lerpf(head_yaw, -0.45, dg)
		head_tilt = lerpf(head_tilt, -0.16, dg)

	var breath_y: float = sin(_loop_t * 2.6) * 0.014
	var p_pos: Vector3 = HERO_PERCH_POS + Vector3(0.0, hop_y + breath_y, 0.0)

	if _pigeon != null:
		_pigeon.set_cinematic_hero_pose(
			p_pos,
			deg_to_rad(body_yaw_deg),
			wing_puff,
			wing_rad,
			scarf_w,
			head_tilt,
			head_yaw,
			brow_sq,
			false
		)

	if _decor != null:
		_decor.update_title_diorama_props(_loop_t, sparkle_on, feather_t)

	if _camera_rig != null:
		var cam_pos: Vector3 = CAM_ANCHOR_BASE + Vector3(cam_drift_x + _parallax_cur.x * 0.18, -_parallax_cur.y * 0.10, 0.0)
		var cam_yaw: float = deg_to_rad(CAM_BASE_YAW_DEG + cam_drift_yaw_deg - _parallax_cur.x * 2.0)
		var cam_pitch: float = deg_to_rad(CAM_BASE_PITCH_DEG - _parallax_cur.y * 1.4)
		_camera_rig.set_cinematic_pose(cam_pos, cam_yaw, cam_pitch, CAM_SPRING_LEN, CAM_FOV, false)
