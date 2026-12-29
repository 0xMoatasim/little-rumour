class_name PlayerPigeon
extends CharacterBody3D

signal state_changed(new_state: int)
signal player_took_off()
signal player_entered_hover()
signal player_swoop_teased()
signal letter_state_changed(has_letter: bool)
signal letters_changed(held: int, max_count: int)
signal rumour_letter_dropped(drop_pos: Vector3, has_ground: bool)
signal rumour_letter_dropped_detailed(drop_pos: Vector3, has_ground: bool, is_perfect: bool)
signal action_drop_triggered(origin: Vector3, reticle_pos: Vector3, has_ground: bool)
signal swoop_tease_triggered()
signal taunt_chirp_triggered(origin: Vector3)

enum State {
	GROUND_WALK = 0,
	FLYING = 1,
	PERCHED_HOVER = 2,
}

@export var camera_rig: Node3D = null

@export_group("Ground Movement")
@export var ground_max_speed: float = 9.2
@export var ground_accel: float = 24.0
@export var ground_decel: float = 24.0
@export var ground_turn_speed: float = 18.0
@export var ground_gravity: float = 26.0
@export var min_landing_normal_y: float = 0.65

@export_group("Flight & Takeoff")
@export var takeoff_impulse: float = 9.4
@export var takeoff_forward_boost: float = 4.6
@export var flight_cruise_speed: float = 17.5
@export var flight_accel: float = 13.0
@export var flight_decel: float = 8.5
@export var flight_turn_speed: float = 12.5
@export var climb_speed: float = 10.2
@export var climb_accel: float = 16.5
@export var glide_sink_speed: float = 1.45
@export var dive_speed: float = 18.5
@export var vertical_damping: float = 10.5
@export var max_altitude: float = 45.0

@export_group("Hover & Precision")
@export var hover_max_speed: float = 5.6
@export var hover_damping: float = 14.0
@export var hover_sink_speed: float = 0.08
@export var auto_hover_when_idle: bool = true

@export_group("City Wind Boundaries")
@export var playable_half_x: float = 54.0
@export var playable_half_z: float = 54.0
@export var wind_push_accel: float = 40.0

@export_group("Visual Feel & Animation")
@export var max_bank_angle_deg: float = 34.0
@export var bank_lerp_speed: float = 10.0
@export var max_pitch_angle_deg: float = 25.0
@export var pitch_lerp_speed: float = 9.0
@export var walk_flap_fold_deg: float = 68.0
@export var climb_flap_speed: float = 17.0
@export var glide_flap_speed: float = 3.6
@export var scarf_sway_gain: float = 1.0

@export_group("Ground Shadow & Reticle")
@export var reticle_base_scale: float = 0.85
@export var reticle_altitude_scale: float = 0.055
@export var reticle_max_scale: float = 1.9
@export var shadow_base_scale: float = 0.78
@export var shadow_min_scale: float = 0.34
@export var surface_offset_y: float = 0.03

@onready var _visual_root: Node3D = $VisualRoot
@onready var _hero_model: Node3D = $VisualRoot/HeroModel
@onready var _beak_letter: Node3D = $VisualRoot/BeakLetter
@onready var _feather_trail: GPUParticles3D = $FeatherTrailParticles
@onready var _takeoff_burst: GPUParticles3D = $TakeoffBurstParticles
@onready var _ground_ray: RayCast3D = $GroundRay
@onready var _shadow_pivot: Node3D = $ShadowAndReticlePivot
@onready var _projected_shadow: MeshInstance3D = $ShadowAndReticlePivot/ProjectedShadow
@onready var _drop_reticle: MeshInstance3D = $ShadowAndReticlePivot/DropReticle
@onready var _click_cue: Label3D = $ShadowAndReticlePivot/ClickCue

var _body_pivot: Node3D = null
var _wing_left: Node3D = null
var _wing_right: Node3D = null
var _tail_pivot: Node3D = null
var _head_pivot: Node3D = null
var _brow_left: Node3D = null
var _brow_right: Node3D = null
var _crown_pivot: Node3D = null
var _beak_tip_anchor: Node3D = null
var _scarf_tail_1: Node3D = null
var _scarf_tail_2: Node3D = null
var _foot_left: Node3D = null
var _foot_right: Node3D = null
var _spy_shades: Node3D = null
var _golden_bowtie: Node3D = null
var _press_fedora: Node3D = null
var _golden_monocle: Node3D = null
var _trench_collar: Node3D = null

var _head_base_pos: Vector3 = Vector3(0.0, 0.21, 0.155)
var _crown_base_y: float = 0.255
var _brow_base_y: float = 0.158

var current_state: int = State.GROUND_WALK
var current_altitude: float = 0.0
var horizontal_speed: float = 0.0
var has_ground_below: bool = false
var letters_held: int = 0
var max_letters: int = 3
var has_letter: bool = false
var drop_lock_on_active: bool = false
var controls_locked: bool = false
var reticle_world_pos: Vector3 = Vector3.ZERO

var _reticle_mat: ShaderMaterial = null
var _cam_fwd: Vector3 = Vector3.FORWARD
var _cam_right: Vector3 = Vector3.RIGHT
var _move_dir: Vector3 = Vector3.ZERO
var _horiz_vel: Vector3 = Vector3.ZERO
var _ground_normal: Vector3 = Vector3.UP
var _surface_right: Vector3 = Vector3.RIGHT
var _surface_fwd: Vector3 = Vector3.FORWARD
var _surface_basis: Basis = Basis.IDENTITY

const INPUT_BUFFER_TIME: float = 0.12

var _buf_ascend_timer: float = 0.0
var _buf_drop_timer: float = 0.0
var _buf_tease_timer: float = 0.0
var _drop_cooldown_timer: float = 0.0
var _tease_cooldown_timer: float = 0.0
var cinematic_override_active: bool = false
var _cinematic_blink_timer: float = 0.0
var _dive_kinetic_charge: float = 0.0
var _dive_surge_timer: float = 0.0
var _timing_cycle: float = 0.0
var _timing_in_window: bool = false
var _was_descending: bool = false

var _visual_yaw: float = 0.0
var _bank_rad: float = 0.0
var _pitch_rad: float = 0.0
var _hazard_timers: Dictionary = {
	"wet_wing": 0.0,
	"glare_drift": 0.0,
	"dizzy_halo": 0.0,
	"snack_trance": 0.0,
	"luggage_tag": 0.0,
	"snow_puff": 0.0,
	"steam_fog": 0.0,
}
var _wet_gloom_root: Node3D = null
var _glare_halo: MeshInstance3D = null
var _dizzy_stars_root: Node3D = null
var _snow_puff_cap: Node3D = null
var _steam_fog_ring: Node3D = null
var _flap_phase: float = 0.0
var _walk_phase: float = 0.0
var _scarf_phase: float = 0.0
var _squash_y: float = 1.0
var _takeoff_grace_timer: float = 0.0
var _coyote_grounded_timer: float = 0.14
var _swoop_boost_timer: float = 0.0
var _trail_active: bool = false
var _hover_emitted: bool = false
var _intro_emote_timer: float = 0.0
var _wedge_timer: float = 0.0

var _vfx_pool_root: Node3D = null
var _reticle_dots: Array[MeshInstance3D] = []
var _aviator_goggles: Node3D = null
var _alpine_beanie: Node3D = null
var _harbor_cap: Node3D = null
var _pearl_tiara: Node3D = null
var _beanie_pom: MeshInstance3D = null
var _wind_flutter_t: float = 0.0
var _reticle_dot_mat: StandardMaterial3D = null
var _arc_dots: Array[MeshInstance3D] = []
var _arc_dot_mat: StandardMaterial3D = null
var _surface_probe_query: PhysicsRayQueryParameters3D = null
var _body_base_pos: Vector3 = Vector3.ZERO
var _spawn_input_grace_timer: float = 0.0


func _ready() -> void:
	if camera_rig == null and get_parent() != null:
		camera_rig = get_parent().get_node_or_null("HeroCameraRig") as Node3D

	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	floor_stop_on_slope = true
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.12
	safe_margin = 0.025

	velocity = Vector3.ZERO
	_horiz_vel = Vector3.ZERO
	_move_dir = Vector3.ZERO
	_visual_yaw = rotation.y
	_bind_hero_glb_rig()
	_build_cosmetics()
	_build_hazard_fx()
	sync_cosmetic_from_save()
	_beak_letter.visible = false
	_shadow_pivot.top_level = true
	_shadow_pivot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	_feather_trail.emitting = false
	_takeoff_burst.emitting = false

	if _drop_reticle != null:
		_drop_reticle.visible = false
		if _drop_reticle.mesh != null:
			_reticle_mat = _drop_reticle.mesh.surface_get_material(0) as ShaderMaterial
	_build_conforming_reticle_and_arc_pool()
	set_has_letter(false)

	# Initial floor snap so frame 1 starts strictly in GROUND_WALK cleanly above ground
	velocity = Vector3(0.0, -1.5, 0.0)
	move_and_slide()
	velocity = Vector3.ZERO
	_horiz_vel = Vector3.ZERO
	_coyote_grounded_timer = 0.16

	_ground_ray.force_raycast_update()
	_update_shadow_and_reticle()
	_shadow_pivot.reset_physics_interpolation()
	reset_physics_interpolation()
	state_changed.emit(current_state)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_clear_controls_and_momentum()
		var im_f: Node = get_node_or_null("/root/InputManager")
		if im_f != null and im_f.has_method("clear_all_held_inputs"):
			im_f.call("clear_all_held_inputs")
		if DisplayServer.get_name() != "headless":
			Input.stop_joy_vibration(0)


func _clear_controls_and_momentum() -> void:
	_move_dir = Vector3.ZERO
	_horiz_vel = Vector3.ZERO
	velocity = Vector3.ZERO
	horizontal_speed = 0.0
	_buf_ascend_timer = 0.0
	_buf_drop_timer = 0.0
	_buf_tease_timer = 0.0
	_swoop_boost_timer = 0.0
	_dive_kinetic_charge = 0.0
	_was_descending = false


func clear_input_and_velocity() -> void:
	_clear_controls_and_momentum()
	_spawn_input_grace_timer = 0.15
	if is_inside_tree():
		reset_physics_interpolation()


func add_turntable_visual_spin(delta_rad: float) -> void:
	_visual_yaw = wrapf(_visual_yaw + delta_rad, -PI, PI)
	if _visual_root != null:
		_visual_root.rotation.y = _visual_yaw


func _build_cosmetics() -> void:
	# 1) Mini Spy Sunglasses (sleek matte dark shades perched neatly on beak ridge)
	if _head_pivot != null and _spy_shades == null:
		_spy_shades = Node3D.new()
		_spy_shades.name = "MiniSpySunglasses"
		_spy_shades.position = Vector3(0.0, 0.135, 0.155)
		_spy_shades.visible = false

		var frame_mat := StandardMaterial3D.new()
		frame_mat.albedo_color = Color(0.08, 0.09, 0.12, 1.0)
		frame_mat.roughness = 0.25
		frame_mat.metallic = 0.55

		var lens_l := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.085, 0.048, 0.018)
		lens_l.mesh = lm
		lens_l.position = Vector3(-0.056, 0.0, 0.0)
		lens_l.material_override = frame_mat
		_spy_shades.add_child(lens_l)

		var lens_r := MeshInstance3D.new()
		lens_r.mesh = lm
		lens_r.position = Vector3(0.056, 0.0, 0.0)
		lens_r.material_override = frame_mat
		_spy_shades.add_child(lens_r)

		var bridge := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.040, 0.014, 0.018)
		bridge.mesh = bm
		bridge.position = Vector3(0.0, 0.010, 0.0)
		bridge.material_override = frame_mat
		_spy_shades.add_child(bridge)
		_head_pivot.add_child(_spy_shades)

	# 2) Golden Bowtie (awarded for collecting all 5/5 Golden Breadcrumbs)
	if _body_pivot != null and _golden_bowtie == null:
		_golden_bowtie = Node3D.new()
		_golden_bowtie.name = "GoldenBowtie"
		_golden_bowtie.position = Vector3(0.0, 0.145, 0.215)
		_golden_bowtie.visible = false

		var gold_mat := StandardMaterial3D.new()
		gold_mat.albedo_color = Color(0.96, 0.77, 0.22, 1.0)
		gold_mat.metallic = 0.72
		gold_mat.roughness = 0.28

		var wing_l := MeshInstance3D.new()
		var wm := PrismMesh.new()
		wm.size = Vector3(0.09, 0.075, 0.025)
		wing_l.mesh = wm
		wing_l.rotation_degrees = Vector3(0.0, 0.0, -90.0)
		wing_l.position = Vector3(-0.055, 0.0, 0.0)
		wing_l.material_override = gold_mat
		_golden_bowtie.add_child(wing_l)

		var wing_r := MeshInstance3D.new()
		wing_r.mesh = wm
		wing_r.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		wing_r.position = Vector3(0.055, 0.0, 0.0)
		wing_r.material_override = gold_mat
		_golden_bowtie.add_child(wing_r)

		var knot := MeshInstance3D.new()
		var km := SphereMesh.new()
		km.radius = 0.024
		km.height = 0.048
		knot.mesh = km
		knot.material_override = gold_mat
		_golden_bowtie.add_child(knot)
		_body_pivot.add_child(_golden_bowtie)

	# 3) Press Fedora (classic reporter hat with crisp cream band)
	if _head_pivot != null and _press_fedora == null:
		_press_fedora = Node3D.new()
		_press_fedora.name = "PressFedora"
		_press_fedora.position = Vector3(0.0, 0.195, 0.0)
		_press_fedora.visible = false

		var felt_mat := StandardMaterial3D.new()
		felt_mat.albedo_color = Color.html("#131D2D")
		felt_mat.roughness = 0.86

		var band_mat := StandardMaterial3D.new()
		band_mat.albedo_color = Color.html("#F5C542")
		band_mat.roughness = 0.72

		var brim := MeshInstance3D.new()
		var brim_m := CylinderMesh.new()
		brim_m.top_radius = 0.22
		brim_m.bottom_radius = 0.23
		brim_m.height = 0.024
		brim.mesh = brim_m
		brim.material_override = felt_mat
		_press_fedora.add_child(brim)

		var crown := MeshInstance3D.new()
		var crown_m := CylinderMesh.new()
		crown_m.top_radius = 0.115
		crown_m.bottom_radius = 0.135
		crown_m.height = 0.115
		crown.mesh = crown_m
		crown.position = Vector3(0.0, 0.068, 0.0)
		crown.material_override = felt_mat
		_press_fedora.add_child(crown)

		var band := MeshInstance3D.new()
		var band_m := CylinderMesh.new()
		band_m.top_radius = 0.136
		band_m.bottom_radius = 0.138
		band_m.height = 0.026
		band.mesh = band_m
		band.position = Vector3(0.0, 0.028, 0.0)
		band.material_override = band_mat
		_press_fedora.add_child(band)

		# Little tilted PRESS card tucked into hatband
		var card := MeshInstance3D.new()
		var card_m := BoxMesh.new()
		card_m.size = Vector3(0.085, 0.055, 0.012)
		card.mesh = card_m
		card.position = Vector3(0.115, 0.052, 0.065)
		card.rotation_degrees = Vector3(0.0, -32.0, -14.0)
		var card_mat := StandardMaterial3D.new()
		card_mat.albedo_color = Color.html("#F8F4E6")
		card_mat.roughness = 0.85
		card.material_override = card_mat
		_press_fedora.add_child(card)
		_head_pivot.add_child(_press_fedora)

	# 4) Golden Monocle (distinguished brass spy lens + glint)
	if _head_pivot != null and _golden_monocle == null:
		_golden_monocle = Node3D.new()
		_golden_monocle.name = "GoldenMonocle"
		_golden_monocle.position = Vector3(0.062, 0.138, 0.158)
		_golden_monocle.visible = false

		var brass_mat := StandardMaterial3D.new()
		brass_mat.albedo_color = Color.html("#F5C542")
		brass_mat.metallic = 0.78
		brass_mat.roughness = 0.28

		var rim := MeshInstance3D.new()
		var rim_m := TorusMesh.new()
		rim_m.inner_radius = 0.036
		rim_m.outer_radius = 0.048
		rim.mesh = rim_m
		rim.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		rim.material_override = brass_mat
		_golden_monocle.add_child(rim)

		var glass := MeshInstance3D.new()
		var glass_m := CylinderMesh.new()
		glass_m.top_radius = 0.035
		glass_m.bottom_radius = 0.035
		glass_m.height = 0.008
		glass.mesh = glass_m
		glass.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		var glass_mat := StandardMaterial3D.new()
		glass_mat.albedo_color = Color(0.75, 0.92, 1.0, 0.42)
		glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass_mat.roughness = 0.18
		glass.material_override = glass_mat
		_golden_monocle.add_child(glass)
		_head_pivot.add_child(_golden_monocle)

	# 5) Detective Trench Collar (upturned cream spy collar)
	if _body_pivot != null and _trench_collar == null:
		_trench_collar = Node3D.new()
		_trench_collar.name = "TrenchCollar"
		_trench_collar.position = Vector3(0.0, 0.165, 0.055)
		_trench_collar.visible = false

		var coat_mat := StandardMaterial3D.new()
		coat_mat.albedo_color = Color.html("#E5DAC0")
		coat_mat.roughness = 0.86

		var col_l := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.032, 0.135, 0.18)
		col_l.mesh = cm
		col_l.position = Vector3(-0.145, 0.025, 0.0)
		col_l.rotation_degrees = Vector3(8.0, 14.0, 24.0)
		col_l.material_override = coat_mat
		_trench_collar.add_child(col_l)

		var col_r := MeshInstance3D.new()
		col_r.mesh = cm
		col_r.position = Vector3(0.145, 0.025, 0.0)
		col_r.rotation_degrees = Vector3(8.0, -14.0, -24.0)
		col_r.material_override = coat_mat
		_trench_collar.add_child(col_r)

		var back_c := MeshInstance3D.new()
		var bcm := BoxMesh.new()
		bcm.size = Vector3(0.28, 0.14, 0.036)
		back_c.mesh = bcm
		back_c.position = Vector3(0.0, 0.03, -0.095)
		back_c.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
		back_c.material_override = coat_mat
		_trench_collar.add_child(back_c)
		_body_pivot.add_child(_trench_collar)

	# 6) Aviator Goggles & Flight Cap (Airport)
	if _head_pivot != null and _aviator_goggles == null:
		_aviator_goggles = Node3D.new()
		_aviator_goggles.name = "AviatorGoggles"
		_aviator_goggles.position = Vector3(0.0, 0.22, 0.06)
		_aviator_goggles.visible = false
		var cap_m := StandardMaterial3D.new()
		cap_m.albedo_color = Color.html("#5A3E2B")
		cap_m.roughness = 0.84
		var g_cap := MeshInstance3D.new()
		var gcm := SphereMesh.new()
		gcm.radius = 0.165
		gcm.height = 0.18
		g_cap.mesh = gcm
		g_cap.material_override = cap_m
		_aviator_goggles.add_child(g_cap)
		var lens_m := StandardMaterial3D.new()
		lens_m.albedo_color = Color.html("#6CC4E8")
		lens_m.roughness = 0.16
		lens_m.metallic = 0.45
		for sx: float in [-0.075, 0.075]:
			var l := MeshInstance3D.new()
			var lm := CylinderMesh.new()
			lm.top_radius = 0.048
			lm.bottom_radius = 0.048
			lm.height = 0.04
			l.mesh = lm
			l.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			l.position = Vector3(sx, -0.02, 0.12)
			l.material_override = lens_m
			_aviator_goggles.add_child(l)
		_head_pivot.add_child(_aviator_goggles)

	# 7) Alpine Knit Beanie (with bouncy pom-pom!)
	if _head_pivot != null and _alpine_beanie == null:
		_alpine_beanie = Node3D.new()
		_alpine_beanie.name = "AlpineKnitBeanie"
		_alpine_beanie.position = Vector3(0.0, 0.25, 0.0)
		_alpine_beanie.visible = false
		var knit_m := StandardMaterial3D.new()
		knit_m.albedo_color = Color.html("#C23A32")
		knit_m.roughness = 0.90
		var b_cap := MeshInstance3D.new()
		var bcm := SphereMesh.new()
		bcm.radius = 0.16
		bcm.height = 0.20
		b_cap.mesh = bcm
		b_cap.material_override = knit_m
		_alpine_beanie.add_child(b_cap)
		_beanie_pom = MeshInstance3D.new()
		var bpm := SphereMesh.new()
		bpm.radius = 0.055
		bpm.height = 0.11
		_beanie_pom.mesh = bpm
		var pom_m := StandardMaterial3D.new()
		pom_m.albedo_color = Color.html("#F5EFE2")
		pom_m.roughness = 0.90
		_beanie_pom.material_override = pom_m
		_beanie_pom.position = Vector3(0.0, 0.13, 0.0)
		_alpine_beanie.add_child(_beanie_pom)
		_head_pivot.add_child(_alpine_beanie)

	# 8) Harbor Captain Cap (gold anchor trim!)
	if _head_pivot != null and _harbor_cap == null:
		_harbor_cap = Node3D.new()
		_harbor_cap.name = "HarborCaptainCap"
		_harbor_cap.position = Vector3(0.0, 0.27, 0.02)
		_harbor_cap.visible = false
		var c_top := MeshInstance3D.new()
		var ctm := CylinderMesh.new()
		ctm.top_radius = 0.17
		ctm.bottom_radius = 0.15
		ctm.height = 0.09
		c_top.mesh = ctm
		var cw_m := StandardMaterial3D.new()
		cw_m.albedo_color = Color.html("#F5F2EA")
		cw_m.roughness = 0.84
		c_top.material_override = cw_m
		_harbor_cap.add_child(c_top)
		var visor := MeshInstance3D.new()
		var vm := BoxMesh.new()
		vm.size = Vector3(0.20, 0.03, 0.12)
		visor.mesh = vm
		var vn_m := StandardMaterial3D.new()
		vn_m.albedo_color = Color.html("#182B46")
		vn_m.roughness = 0.72
		visor.material_override = vn_m
		visor.position = Vector3(0.0, -0.04, 0.13)
		_harbor_cap.add_child(visor)
		_head_pivot.add_child(_harbor_cap)

	# 9) Pearl Market Tiara (glossy mini iridescent pearl crest!)
	if _head_pivot != null and _pearl_tiara == null:
		_pearl_tiara = Node3D.new()
		_pearl_tiara.name = "PearlMarketTiara"
		_pearl_tiara.position = Vector3(0.0, 0.28, 0.04)
		_pearl_tiara.visible = false
		var tiara_g := StandardMaterial3D.new()
		tiara_g.albedo_color = Color.html("#E8BE4A")
		tiara_g.roughness = 0.24
		tiara_g.metallic = 0.78
		var pearl_m := StandardMaterial3D.new()
		pearl_m.albedo_color = Color.html("#FFF7FC")
		pearl_m.roughness = 0.10
		pearl_m.metallic = 0.30
		pearl_m.emission_enabled = true
		pearl_m.emission = Color.html("#FFEBF7")
		pearl_m.emission_energy_multiplier = 0.45
		var band := MeshInstance3D.new()
		var bm := TorusMesh.new()
		bm.inner_radius = 0.11
		bm.outer_radius = 0.135
		band.mesh = bm
		band.material_override = tiara_g
		_pearl_tiara.add_child(band)
		for px: float in [-0.07, 0.0, 0.07]:
			var pr := MeshInstance3D.new()
			var pm := SphereMesh.new()
			pm.radius = 0.042 if px == 0.0 else 0.028
			pm.height = pm.radius * 2.0
			pr.mesh = pm
			pr.material_override = pearl_m
			pr.position = Vector3(px, 0.055 if px == 0.0 else 0.035, 0.10)
			_pearl_tiara.add_child(pr)
		_head_pivot.add_child(_pearl_tiara)


func apply_wardrobe_slots(slots: Dictionary) -> void:
	var head_id: String = str(slots.get("head", ""))
	var eyes_id: String = str(slots.get("eyes", ""))
	var neck_id: String = str(slots.get("neck", ""))
	if _crown_pivot != null:
		_crown_pivot.visible = (head_id == "")
	if _spy_shades != null:
		_spy_shades.visible = (eyes_id == "spy_shades")
	if _golden_monocle != null:
		_golden_monocle.visible = (eyes_id == "golden_monocle")
	if _golden_bowtie != null:
		_golden_bowtie.visible = (neck_id == "golden_bowtie")
	if _trench_collar != null:
		_trench_collar.visible = (neck_id == "trench_collar")
	if _press_fedora != null:
		_press_fedora.visible = (head_id == "press_fedora")
	if _aviator_goggles != null:
		_aviator_goggles.visible = (head_id == "aviator_goggles")
	if _alpine_beanie != null:
		_alpine_beanie.visible = (head_id == "alpine_beanie")
	if _harbor_cap != null:
		_harbor_cap.visible = (head_id == "harbor_cap")
	if _pearl_tiara != null:
		_pearl_tiara.visible = (head_id == "pearl_tiara")


func play_feather_shake_off() -> void:
	apply_wardrobe_slots({"head": "", "eyes": "", "neck": ""})
	if _body_pivot != null:
		var tw: Tween = create_tween()
		tw.tween_property(_body_pivot, "rotation:z", 0.36, 0.07)
		tw.tween_property(_body_pivot, "rotation:z", -0.36, 0.08)
		tw.tween_property(_body_pivot, "rotation:z", 0.24, 0.07)
		tw.tween_property(_body_pivot, "rotation:z", 0.0, 0.08)
	if _takeoff_burst != null:
		_takeoff_burst.restart()
		_takeoff_burst.emitting = true
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_slide_whistle"):
		am.call("play_slide_whistle")


func apply_wind_impulse(wind_vec: Vector3, dt: float) -> void:
	_wind_flutter_t += dt
	if not is_finite(wind_vec.x) or not is_finite(wind_vec.y) or not is_finite(wind_vec.z):
		return
	# Never push a stationary, grounded, or idle-hovering pigeon horizontally on its own
	if current_state == State.FLYING and (horizontal_speed > 0.5 or _move_dir.length_squared() > 0.01):
		velocity.x += wind_vec.x * dt * 0.42
		velocity.z += wind_vec.z * dt * 0.42
	if current_state != State.GROUND_WALK and wind_vec.y > 0.1 and (current_state == State.FLYING or Input.is_action_pressed("fly_ascend")):
		velocity.y = maxf(velocity.y, minf(6.5, velocity.y + wind_vec.y * dt * 1.4))
	var flutter: float = sin(_wind_flutter_t * (10.0 + wind_vec.length() * 1.8)) * 0.14
	if _trench_collar != null and _trench_collar.visible:
		_trench_collar.rotation.z = flutter
	if _beanie_pom != null and _alpine_beanie != null and _alpine_beanie.visible:
		_beanie_pom.position.x = flutter * 0.28


func apply_cosmetic(cosmetic_id: String) -> void:
	if cosmetic_id == "none":
		apply_wardrobe_slots({"head": "", "eyes": "", "neck": ""})
		return
	var slot_n: String = WardrobeManager.get_item_slot(cosmetic_id)
	var slots: Dictionary = {"head": "", "eyes": "", "neck": ""}
	if slot_n != "":
		slots[slot_n] = cosmetic_id
	apply_wardrobe_slots(slots)


func sync_cosmetic_from_save() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("is_auto_adapt_world") and bool(sm.call("is_auto_adapt_world")):
		var lid: String = "world_01"
		var sc: Node = get_tree().current_scene if get_tree() != null else get_parent()
		if sc != null:
			var sn: String = sc.name.to_lower()
			if sn.contains("airport"):
				lid = "world_02"
			elif sn.contains("alpine"):
				lid = "world_03"
			elif sn.contains("harbor"):
				lid = "world_04"
		apply_wardrobe_slots(WardrobeManager.get_world_auto_slots(lid))
		return
	if sm != null and sm.has_method("get_equipped_slots"):
		apply_wardrobe_slots(sm.call("get_equipped_slots") as Dictionary)
		return
	var eq: String = "default"
	if sm != null and sm.has_method("get_equipped_cosmetic"):
		eq = String(sm.call("get_equipped_cosmetic"))
	apply_cosmetic(eq)


func _build_conforming_reticle_and_arc_pool() -> void:
	_vfx_pool_root = Node3D.new()
	_vfx_pool_root.name = "PigeonTrajectoryPool"
	_vfx_pool_root.top_level = true
	add_child(_vfx_pool_root)

	_surface_probe_query = PhysicsRayQueryParameters3D.new()
	_surface_probe_query.collision_mask = 1

	var r_mesh := SphereMesh.new()
	r_mesh.radius = 0.09
	r_mesh.height = 0.05
	r_mesh.radial_segments = 8
	r_mesh.rings = 4
	_reticle_dot_mat = StandardMaterial3D.new()
	_reticle_dot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_reticle_dot_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_reticle_dot_mat.albedo_color = Color(0.98, 0.82, 0.22, 0.92)
	r_mesh.material = _reticle_dot_mat
	for _i: int in range(16):
		var rd := MeshInstance3D.new()
		rd.mesh = r_mesh
		rd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rd.visible = false
		_vfx_pool_root.add_child(rd)
		_reticle_dots.append(rd)

	var a_mesh := SphereMesh.new()
	a_mesh.radius = 0.055
	a_mesh.height = 0.11
	a_mesh.radial_segments = 7
	a_mesh.rings = 4
	_arc_dot_mat = StandardMaterial3D.new()
	_arc_dot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_arc_dot_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_arc_dot_mat.albedo_color = Color(0.99, 0.92, 0.56, 0.82)
	a_mesh.material = _arc_dot_mat
	for _j: int in range(10):
		var ad := MeshInstance3D.new()
		ad.mesh = a_mesh
		ad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ad.visible = false
		_vfx_pool_root.add_child(ad)
		_arc_dots.append(ad)


func _unhandled_input(event: InputEvent) -> void:
	if controls_locked or cinematic_override_active:
		return
	if event is InputEventMouseButton:
		if _spawn_input_grace_timer > 0.0:
			return
		if get_viewport().gui_get_hovered_control() != null:
			return
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_MIDDLE:
			return
		# Only discrete clicks can trigger drop/swoop; never alter movement/steering
		if not mb.pressed:
			return
	if event.is_action_pressed("action_drop"):
		_buf_drop_timer = INPUT_BUFFER_TIME
	elif event.is_action_pressed("swoop_whisper"):
		_buf_tease_timer = INPUT_BUFFER_TIME
	elif event.is_action_pressed("taunt_chirp"):
		_trigger_taunt_chirp()


func _physics_process(raw_delta: float) -> void:
	var delta: float = minf(raw_delta, 0.05)

	if _spawn_input_grace_timer > 0.0:
		_spawn_input_grace_timer = maxf(0.0, _spawn_input_grace_timer - delta)

	if _takeoff_grace_timer > 0.0:
		_takeoff_grace_timer = maxf(0.0, _takeoff_grace_timer - delta)
	if _swoop_boost_timer > 0.0:
		_swoop_boost_timer = maxf(0.0, _swoop_boost_timer - delta)
	if _buf_ascend_timer > 0.0:
		_buf_ascend_timer = maxf(0.0, _buf_ascend_timer - delta)
	if _buf_drop_timer > 0.0:
		_buf_drop_timer = maxf(0.0, _buf_drop_timer - delta)
	if _buf_tease_timer > 0.0:
		_buf_tease_timer = maxf(0.0, _buf_tease_timer - delta)
	if _drop_cooldown_timer > 0.0:
		_drop_cooldown_timer = maxf(0.0, _drop_cooldown_timer - delta)
	if _tease_cooldown_timer > 0.0:
		_tease_cooldown_timer = maxf(0.0, _tease_cooldown_timer - delta)
	if _dive_surge_timer > 0.0:
		_dive_surge_timer = maxf(0.0, _dive_surge_timer - delta)
	if _pouch_recover_timer > 0.0:
		_pouch_recover_timer = maxf(0.0, _pouch_recover_timer - delta)
	if _chirp_cooldown > 0.0:
		_chirp_cooldown = maxf(0.0, _chirp_cooldown - delta)

	# Update contracting golden Perfect Drop timing ring when locked on target (forgiving ~0.55s window)
	if drop_lock_on_active and has_letter and not controls_locked and not cinematic_override_active:
		_timing_cycle = fmod(_timing_cycle + delta * (0.90 / _perfect_window_scale), 1.0)
		var ring_r: float = lerpf(0.49, 0.24, _timing_cycle)
		var min_r: float = 0.26 + (1.0 - _perfect_window_scale) * 0.02
		var max_r: float = 0.40 - (1.0 - _perfect_window_scale) * 0.02
		_timing_in_window = (ring_r >= min_r and ring_r <= max_r) or is_diving_fast() or is_dive_surging()
		if _reticle_mat != null:
			_reticle_mat.set_shader_parameter("timing_active", 1.0)
			_reticle_mat.set_shader_parameter("timing_radius", ring_r)
			_reticle_mat.set_shader_parameter("timing_in_window", 1.0 if _timing_in_window else 0.0)
		if _click_cue != null:
			var im: Node = get_node_or_null("/root/InputManager")
			var drop_p: String = String(im.call("prompt", "drop")) if im != null and im.has_method("prompt") else "[CLICK]"
			_click_cue.visible = true
			_click_cue.text = "%s PERFECT! ✉" % drop_p if _timing_in_window else "%s ✉" % drop_p
			_click_cue.modulate = Color(1.0, 0.90, 0.25, 1.0) if _timing_in_window else Color(0.34, 0.96, 0.6, 1.0)
	else:
		_timing_cycle = 0.0
		_timing_in_window = false
		if _reticle_mat != null:
			_reticle_mat.set_shader_parameter("timing_active", 0.0)
			_reticle_mat.set_shader_parameter("timing_in_window", 0.0)
		if _click_cue != null:
			_click_cue.visible = false

	if cinematic_override_active:
		if _cinematic_blink_timer > 0.0:
			_cinematic_blink_timer = maxf(0.0, _cinematic_blink_timer - delta)
		_ground_ray.force_raycast_update()
		_update_shadow_and_reticle()
		return

	if controls_locked:
		var hm_lock: Node = get_node_or_null("/root/HapticsManager")
		if hm_lock != null and hm_lock.has_method("set_continuous_dive_hum"):
			hm_lock.call("set_continuous_dive_hum", false)
		_buf_ascend_timer = 0.0
		_buf_drop_timer = 0.0
		_buf_tease_timer = 0.0
		_move_dir = Vector3.ZERO
		_decelerate_horizontal_to_zero(ground_decel * ground_max_speed, delta)
		velocity.y = maxf(velocity.y - ground_gravity * delta, -10.0)
		move_and_slide()
		horizontal_speed = 0.0
		_update_visual_rig(delta, false, false)
		if _intro_emote_timer > 0.0:
			_intro_emote_timer = maxf(0.0, _intro_emote_timer - delta)
			var e_wave: float = sin(_intro_emote_timer * 18.0)
			if _head_pivot != null:
				_head_pivot.rotation.z = sin(_intro_emote_timer * 5.2) * 0.24
				_head_pivot.rotation.y = sin(_intro_emote_timer * 3.8) * 0.28
			if _wing_left != null:
				_wing_left.rotation.z = deg_to_rad(walk_flap_fold_deg) - absf(e_wave) * 0.42
			if _wing_right != null:
				_wing_right.rotation.z = -deg_to_rad(walk_flap_fold_deg) + absf(e_wave) * 0.42
			if _brow_left != null and _brow_right != null:
				_brow_left.position.y = _brow_base_y + 0.014
				_brow_right.position.y = _brow_base_y + 0.014
				_brow_left.rotation.z = 0.14
				_brow_right.rotation.z = -0.14
		else:
			if _head_pivot != null:
				_head_pivot.rotation.z = lerpf(_head_pivot.rotation.z, 0.0, 1.0 - exp(-8.0 * delta))
				_head_pivot.rotation.y = lerpf(_head_pivot.rotation.y, 0.0, 1.0 - exp(-8.0 * delta))
			if _brow_left != null and _brow_right != null:
				_brow_left.position.y = lerpf(_brow_left.position.y, _brow_base_y, 1.0 - exp(-10.0 * delta))
				_brow_right.position.y = lerpf(_brow_right.position.y, _brow_base_y, 1.0 - exp(-10.0 * delta))
				_brow_left.rotation.z = lerpf(_brow_left.rotation.z, 0.0, 1.0 - exp(-10.0 * delta))
				_brow_right.rotation.z = lerpf(_brow_right.rotation.z, 0.0, 1.0 - exp(-10.0 * delta))
		_ground_ray.force_raycast_update()
		_update_shadow_and_reticle()
		return

	_read_camera_axes()
	_read_move_input()
	_step_hazard_statuses(delta)

	if Input.is_action_just_pressed("fly_ascend"):
		_buf_ascend_timer = INPUT_BUFFER_TIME
		var am_f: Node = get_node_or_null("/root/AudioManager")
		if am_f != null and am_f.has_method("play_wing_flap"):
			am_f.call("play_wing_flap")
	if Input.is_action_just_pressed("dive_boost") and current_state != State.GROUND_WALK:
		var am_d: Node = get_node_or_null("/root/AudioManager")
		if am_d != null and am_d.has_method("play_dive_rush"):
			am_d.call("play_dive_rush")

	if _buf_drop_timer > 0.0 and _drop_cooldown_timer <= 0.0:
		_buf_drop_timer = 0.0
		_drop_cooldown_timer = 0.14
		var am_dr: Node = get_node_or_null("/root/AudioManager")
		if am_dr != null and am_dr.has_method("play_letter_drop"):
			am_dr.call("play_letter_drop")
		_trigger_action_drop()
	if _buf_tease_timer > 0.0 and _tease_cooldown_timer <= 0.0:
		_buf_tease_timer = 0.0
		_tease_cooldown_timer = 0.25
		_trigger_swoop_tease()

	var ascend_just_pressed: bool = (_buf_ascend_timer > 0.0)
	var ascend_held: bool = Input.is_action_pressed("fly_ascend")
	var descend_held: bool = Input.is_action_pressed("dive_boost")
	var hover_held: bool = Input.is_action_pressed("hover_brake")
	var has_move_input: bool = _move_dir.length_squared() > 0.001

	match current_state:
		State.GROUND_WALK:
			_process_ground_walk(delta, ascend_just_pressed, has_move_input)
		State.FLYING:
			_process_flying(delta, ascend_held, descend_held, hover_held, has_move_input)
		State.PERCHED_HOVER:
			_process_perched_hover(delta, ascend_held, descend_held, hover_held, has_move_input)

	move_and_slide()

	# Anti-wedge & abyss safety recovery
	if global_position.y < -2.0:
		global_position = Vector3(0.0, 3.6, 0.0)
		velocity = Vector3.ZERO
	if has_move_input and is_on_wall() and Vector2(velocity.x, velocity.z).length() < 0.35:
		_wedge_timer += delta
		if _wedge_timer >= 0.60:
			_wedge_timer = 0.0
			velocity.y = maxf(velocity.y, 4.8)
	else:
		_wedge_timer = 0.0

	if current_state != State.GROUND_WALK and _takeoff_grace_timer <= 0.0:
		if is_on_floor() and get_floor_normal().y >= min_landing_normal_y and velocity.y <= 0.35:
			_enter_ground_walk()

	if global_position.y > max_altitude - 3.5:
		var over_y: float = global_position.y - (max_altitude - 3.5)
		velocity.y -= over_y * 12.0 * delta
	if global_position.y > max_altitude:
		global_position.y = max_altitude
		if velocity.y > 0.0:
			velocity.y = 0.0

	# Soft wind-push perimeter tightly around the 5 districts before outer Alpine backdrop
	var over_x: float = absf(global_position.x) - playable_half_x
	if over_x > 0.0:
		velocity.x -= signf(global_position.x) * (wind_push_accel * clampf(over_x * 0.65, 0.25, 2.2)) * delta
		if absf(global_position.x) > playable_half_x + 2.6:
			global_position.x = signf(global_position.x) * (playable_half_x + 2.6)

	var over_z: float = absf(global_position.z) - playable_half_z
	if over_z > 0.0:
		velocity.z -= signf(global_position.z) * (wind_push_accel * clampf(over_z * 0.65, 0.25, 2.2)) * delta
		if absf(global_position.z) > playable_half_z + 2.6:
			global_position.z = signf(global_position.z) * (playable_half_z + 2.6)

	horizontal_speed = Vector2(velocity.x, velocity.z).length()
	_update_visual_rig(delta, ascend_held, descend_held)
	_update_particles(ascend_held)
	_ground_ray.force_raycast_update()
	_update_shadow_and_reticle()


func play_intro_hero_emote() -> void:
	_intro_emote_timer = 1.9


func reset_for_intro(spawn_pos: Vector3) -> void:
	global_position = spawn_pos
	velocity = Vector3.ZERO
	rotation = Vector3.ZERO
	_visual_yaw = 0.0
	_bank_rad = 0.0
	_pitch_rad = 0.0
	if _head_pivot != null:
		_head_pivot.rotation = Vector3.ZERO
	_intro_emote_timer = 0.0
	controls_locked = true
	drop_lock_on_active = false
	clear_all_hazard_statuses()
	set_finale_clean_scarf(false)
	set_letters(0)
	_enter_ground_walk()
	reset_physics_interpolation()


func reset_for_gameplay(spawn_pos: Vector3, start_letters: int = 3) -> void:
	cinematic_override_active = false
	global_position = spawn_pos
	velocity = Vector3.ZERO
	_horiz_vel = Vector3.ZERO
	_move_dir = Vector3.ZERO
	horizontal_speed = 0.0
	rotation = Vector3.ZERO
	_visual_yaw = 0.0
	_bank_rad = 0.0
	_pitch_rad = 0.0
	_flap_phase = 0.0
	_walk_phase = 0.0
	_spawn_input_grace_timer = 0.25
	if _head_pivot != null:
		_head_pivot.rotation = Vector3.ZERO
	if _body_pivot != null:
		_body_pivot.position = _body_base_pos
	_intro_emote_timer = 0.0
	_buf_ascend_timer = 0.0
	_buf_drop_timer = 0.0
	_buf_tease_timer = 0.0
	_swoop_boost_timer = 0.0
	_dive_kinetic_charge = 0.0
	_was_descending = false
	controls_locked = false
	drop_lock_on_active = false
	clear_all_hazard_statuses()
	set_finale_clean_scarf(false)
	set_letters(start_letters)
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state if is_inside_tree() else null
	var landed_on_perch: bool = false
	if space_state != null:
		var q := PhysicsRayQueryParameters3D.create(spawn_pos + Vector3(0.0, 0.25, 0.0), spawn_pos + Vector3(0.0, -0.45, 0.0), 1)
		var hit: Dictionary = space_state.intersect_ray(q)
		if not hit.is_empty():
			var hp: Vector3 = hit["position"] as Vector3
			var hn: Vector3 = hit["normal"] as Vector3
			if hn.y >= min_landing_normal_y:
				global_position = Vector3(spawn_pos.x, hp.y + 0.01, spawn_pos.z)
				landed_on_perch = true
	if landed_on_perch:
		_enter_ground_walk()
	else:
		_hover_emitted = true
		_set_state(State.PERCHED_HOVER)
	if _ground_ray != null:
		_ground_ray.force_raycast_update()
	_update_shadow_and_reticle()
	if _shadow_pivot != null:
		_shadow_pivot.reset_physics_interpolation()
	reset_physics_interpolation()


func set_cinematic_hero_pose(
	world_pos: Vector3,
	yaw_rad: float,
	flying_pose: bool,
	wing_flap_rad: float,
	scarf_wind: float,
	head_tilt_z: float,
	head_yaw: float,
	brow_squint: float = 0.0,
	trail_on: bool = false
) -> void:
	cinematic_override_active = true
	controls_locked = true
	global_position = world_pos
	_visual_yaw = yaw_rad
	_visual_root.rotation = Vector3(0.0, yaw_rad, 0.0)
	_visual_root.scale = Vector3.ONE
	_feather_trail.emitting = trail_on
	if _wing_left != null and _wing_right != null:
		if flying_pose:
			_wing_left.rotation = Vector3(-0.06, -0.1, -wing_flap_rad)
			_wing_right.rotation = Vector3(-0.06, 0.1, wing_flap_rad)
		else:
			var fold: float = deg_to_rad(walk_flap_fold_deg)
			_wing_left.rotation = Vector3(-0.08, -0.24, fold)
			_wing_right.rotation = Vector3(-0.08, 0.24, -fold)
	if _head_pivot != null:
		_head_pivot.rotation = Vector3(0.0, head_yaw, head_tilt_z)
	if _brow_left != null and _brow_right != null:
		var blink_drop: float = -0.028 if _cinematic_blink_timer > 0.0 else 0.0
		_brow_left.position.y = _brow_base_y - absf(brow_squint) * 0.015 + blink_drop
		_brow_right.position.y = _brow_base_y - absf(brow_squint) * 0.015 + blink_drop
		_brow_left.rotation.z = -brow_squint * 0.26
		_brow_right.rotation.z = brow_squint * 0.26
	_scarf_phase += 0.12 * maxf(1.0, scarf_wind)
	if _scarf_tail_1 != null:
		_scarf_tail_1.rotation.x = 0.25 * scarf_wind
		_scarf_tail_1.rotation.y = sin(_scarf_phase) * 0.22 * scarf_wind
	if _scarf_tail_2 != null:
		_scarf_tail_2.rotation.x = 0.18 * scarf_wind
		_scarf_tail_2.rotation.y = sin(_scarf_phase - 0.9) * 0.28 * scarf_wind
	if _crown_pivot != null:
		_crown_pivot.position.y = _crown_base_y + sin(_scarf_phase * 0.6) * 0.014


func set_finale_clean_scarf(clean: bool) -> void:
	if _visual_root == null:
		return
	for n: String in ["SatchelBody", "SatchelBuckle", "SatchelFlap", "SatchelLetter", "TealCollar"]:
		var node: Node = _visual_root.find_child(n, true, false)
		if node is Node3D:
			(node as Node3D).visible = not clean


func trigger_cinematic_blink() -> void:
	_cinematic_blink_timer = 0.12


func set_drop_lock_on(enabled: bool) -> void:
	if _click_cue != null:
		_click_cue.visible = enabled and letters_held > 0
	if drop_lock_on_active == enabled:
		return
	drop_lock_on_active = enabled
	_refresh_reticle_style()


func set_has_letter(enabled: bool) -> void:
	set_letters(max_letters if enabled else 0)


func set_letters(count: int) -> void:
	letters_held = clampi(count, 0, max_letters)
	has_letter = letters_held > 0
	if not has_letter:
		drop_lock_on_active = false
	if _click_cue != null:
		_click_cue.visible = drop_lock_on_active and has_letter
	if _beak_letter != null:
		_beak_letter.visible = has_letter
	_refresh_reticle_style()
	letter_state_changed.emit(has_letter)
	letters_changed.emit(letters_held, max_letters)


func _refresh_reticle_style() -> void:
	if _reticle_dot_mat != null:
		if has_letter and drop_lock_on_active:
			_reticle_dot_mat.albedo_color = Color(0.28, 0.96, 0.58, 0.98)
		elif has_letter:
			_reticle_dot_mat.albedo_color = Color(1.0, 0.84, 0.16, 0.94)
		else:
			_reticle_dot_mat.albedo_color = Color(0.75, 0.90, 0.98, 0.65)
	if _arc_dot_mat != null:
		if has_letter and drop_lock_on_active and _timing_in_window:
			_arc_dot_mat.albedo_color = Color(1.0, 0.92, 0.28, 0.95)
		elif has_letter and drop_lock_on_active:
			_arc_dot_mat.albedo_color = Color(0.32, 0.96, 0.58, 0.90)
		else:
			_arc_dot_mat.albedo_color = Color(0.99, 0.92, 0.56, 0.78)
	if _reticle_mat == null:
		return
	if has_letter and drop_lock_on_active:
		_reticle_mat.set_shader_parameter("ring_color", Color(1.0, 0.86, 0.22, 1.0))
		_reticle_mat.set_shader_parameter("ring_alpha", 0.96)
		_reticle_mat.set_shader_parameter("pulse_speed", 8.5)
	elif has_letter:
		_reticle_mat.set_shader_parameter("ring_color", Color(0.84, 0.93, 1.0, 1.0))
		_reticle_mat.set_shader_parameter("ring_alpha", 0.44)
		_reticle_mat.set_shader_parameter("pulse_speed", 2.4)
	else:
		_reticle_mat.set_shader_parameter("ring_color", Color(0.75, 0.90, 0.98, 1.0))
		_reticle_mat.set_shader_parameter("ring_alpha", 0.32)
		_reticle_mat.set_shader_parameter("pulse_speed", 2.0)


func _decelerate_horizontal_to_zero(decel_speed: float, delta: float) -> void:
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	hv = hv.move_toward(Vector3.ZERO, decel_speed * delta)
	velocity.x = hv.x
	velocity.z = hv.z


func _process_ground_walk(delta: float, ascend_just_pressed: bool, has_move_input: bool) -> void:
	if ascend_just_pressed:
		_buf_ascend_timer = 0.0
		_trigger_takeoff(has_move_input)
		return

	if is_on_floor():
		_coyote_grounded_timer = 0.12
	else:
		_coyote_grounded_timer = maxf(0.0, _coyote_grounded_timer - delta)
		if _coyote_grounded_timer <= 0.0:
			_set_state(State.FLYING)
			return

	if has_move_input:
		var weight: float = 1.0 - exp(-ground_accel * delta)
		velocity.x = lerpf(velocity.x, _move_dir.x * ground_max_speed, weight)
		velocity.z = lerpf(velocity.z, _move_dir.z * ground_max_speed, weight)
	else:
		_decelerate_horizontal_to_zero(ground_decel * 2.2, delta)

	_horiz_vel.x = velocity.x
	_horiz_vel.z = velocity.z
	velocity.y = 0.0 if is_on_floor() else maxf(velocity.y - ground_gravity * delta, -12.0)

	if has_move_input and Vector2(_move_dir.x, _move_dir.z).length() > 0.1:
		var target_yaw: float = atan2(-_move_dir.x, -_move_dir.z)
		var g_turn: float = ground_turn_speed * (0.82 if has_hazard_status("snow_puff") else 1.0)
		_visual_yaw = lerp_angle(_visual_yaw, target_yaw, 1.0 - exp(-g_turn * delta))


func _process_flying(
	delta: float,
	ascend_held: bool,
	descend_held: bool,
	hover_held: bool,
	has_move_input: bool
) -> void:
	if hover_held or (auto_hover_when_idle and not has_move_input and not ascend_held and not descend_held):
		_set_state(State.PERCHED_HOVER)
		_process_perched_hover(delta, ascend_held, descend_held, hover_held, has_move_input)
		return

	var speed_cap: float = flight_cruise_speed + (4.5 if _swoop_boost_timer > 0.0 else 0.0) + (flight_cruise_speed * 0.45 if _dive_surge_timer > 0.0 else 0.0)
	if has_letter and drop_lock_on_active and _dive_surge_timer <= 0.0:
		speed_cap *= 0.76
	if has_move_input:
		var rate: float = flight_accel * (1.35 if (has_letter and drop_lock_on_active) else 1.0)
		var h_weight: float = 1.0 - exp(-rate * delta)
		velocity.x = lerpf(velocity.x, _move_dir.x * speed_cap, h_weight)
		velocity.z = lerpf(velocity.z, _move_dir.z * speed_cap, h_weight)
	elif _swoop_boost_timer <= 0.0 and _dive_surge_timer <= 0.0:
		_decelerate_horizontal_to_zero(flight_decel * 3.0, delta)
	else:
		_decelerate_horizontal_to_zero(flight_decel * 1.4, delta)

	# Dive-Sling Kinetic Momentum: charge while diving [SHIFT], convert on pull-up!
	var hm_dive: Node = get_node_or_null("/root/HapticsManager")
	if hm_dive != null and hm_dive.has_method("set_continuous_dive_hum"):
		hm_dive.call("set_continuous_dive_hum", descend_held)
	if descend_held:
		_dive_kinetic_charge = minf(1.0, _dive_kinetic_charge + delta * 1.65)
		_was_descending = true
	else:
		if _was_descending and _dive_kinetic_charge >= 0.35:
			_dive_surge_timer = 1.85 * _dive_kinetic_charge
			var fwd_dx: float = -sin(_visual_yaw)
			var fwd_dz: float = -cos(_visual_yaw)
			velocity.x += fwd_dx * (8.5 * _dive_kinetic_charge)
			velocity.z += fwd_dz * (8.5 * _dive_kinetic_charge)
			velocity.y = maxf(velocity.y, 5.2 * _dive_kinetic_charge)
			_takeoff_burst.restart()
			_takeoff_burst.emitting = true
			var am := get_node_or_null("/root/AudioManager")
			if am != null and am.has_method("play_intro_whoosh"):
				am.call("play_intro_whoosh")
			_dive_kinetic_charge = 0.0
		else:
			_dive_kinetic_charge = maxf(0.0, _dive_kinetic_charge - delta * 1.6)
		_was_descending = false

	var target_vy: float = -glide_sink_speed
	var v_rate: float = vertical_damping
	if has_hazard_status("wet_wing"):
		target_vy = -glide_sink_speed * 1.22
	if ascend_held:
		target_vy = climb_speed * (0.75 if has_hazard_status("wet_wing") else 1.0)
		v_rate = climb_accel
	elif descend_held:
		target_vy = -dive_speed
		v_rate = climb_accel
	if has_hazard_status("glare_drift"):
		velocity.x += sin(_scarf_phase * 2.5) * 3.2 * delta

	velocity.y = lerpf(velocity.y, target_vy, 1.0 - exp(-v_rate * delta))

	if has_move_input and Vector2(_move_dir.x, _move_dir.z).length() > 0.1:
		var target_yaw: float = atan2(-_move_dir.x, -_move_dir.z)
		var f_turn: float = flight_turn_speed * (0.82 if has_hazard_status("snow_puff") else 1.0)
		_visual_yaw = lerp_angle(_visual_yaw, target_yaw, 1.0 - exp(-f_turn * delta))


func _process_perched_hover(
	delta: float,
	ascend_held: bool,
	descend_held: bool,
	hover_held: bool,
	has_move_input: bool
) -> void:
	if hover_held and not _hover_emitted:
		_hover_emitted = true
		player_entered_hover.emit()

	if not hover_held and (has_move_input or ascend_held or descend_held):
		_set_state(State.FLYING)
		_process_flying(delta, ascend_held, descend_held, hover_held, has_move_input)
		return

	if has_move_input:
		var h_weight: float = 1.0 - exp(-hover_damping * delta)
		velocity.x = lerpf(velocity.x, _move_dir.x * hover_max_speed, h_weight)
		velocity.z = lerpf(velocity.z, _move_dir.z * hover_max_speed, h_weight)
	elif _swoop_boost_timer <= 0.0:
		_decelerate_horizontal_to_zero(hover_damping * 2.5, delta)
	else:
		_decelerate_horizontal_to_zero(hover_damping * 1.2, delta)

	var target_vy: float = -hover_sink_speed
	if ascend_held:
		target_vy = climb_speed * 0.75
	elif descend_held:
		target_vy = -dive_speed * 0.55

	velocity.y = lerpf(velocity.y, target_vy, 1.0 - exp(-vertical_damping * delta))

	if has_move_input and Vector2(_move_dir.x, _move_dir.z).length() > 0.1:
		var target_yaw: float = atan2(-_move_dir.x, -_move_dir.z)
		_visual_yaw = lerp_angle(_visual_yaw, target_yaw, 1.0 - exp(-flight_turn_speed * 1.15 * delta))


func _trigger_takeoff(has_move_input: bool) -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	_takeoff_grace_timer = 0.14
	velocity.y = takeoff_impulse
	if has_move_input:
		velocity.x += _move_dir.x * takeoff_forward_boost
		velocity.z += _move_dir.z * takeoff_forward_boost
	_squash_y = 1.24
	_takeoff_burst.restart()
	_takeoff_burst.emitting = true
	_set_state(State.FLYING)
	var hm_to: Node = get_node_or_null("/root/HapticsManager")
	if hm_to != null and hm_to.has_method("on_wing_takeoff"):
		hm_to.call("on_wing_takeoff")
	player_took_off.emit()


func _enter_ground_walk() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	velocity.y = 0.0
	_squash_y = 0.76
	_coyote_grounded_timer = 0.12
	_hover_emitted = false
	_set_state(State.GROUND_WALK)


func _set_state(next_state: int) -> void:
	if current_state == next_state:
		return
	current_state = next_state
	if current_state == State.GROUND_WALK:
		motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
		var hm_st: Node = get_node_or_null("/root/HapticsManager")
		if hm_st != null and hm_st.has_method("set_continuous_dive_hum"):
			hm_st.call("set_continuous_dive_hum", false)
	else:
		motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	state_changed.emit(current_state)


func _trigger_action_drop() -> void:
	if _pouch_recover_timer > 0.0:
		return
	_squash_y = 1.18
	_flap_phase += 1.4
	if letters_held > 0:
		var dive_bonus: bool = is_diving_fast() or is_dive_surging()
		var was_perfect: bool = drop_lock_on_active and (_timing_in_window or dive_bonus)
		var drop_point: Vector3 = reticle_world_pos if has_ground_below else global_position
		if was_perfect:
			_takeoff_burst.restart()
			_takeoff_burst.emitting = true
		set_letters(letters_held - 1)
		rumour_letter_dropped.emit(drop_point, has_ground_below)
		rumour_letter_dropped_detailed.emit(drop_point, has_ground_below, was_perfect)
	action_drop_triggered.emit(global_position, reticle_world_pos, has_ground_below)


var _pouch_recover_timer: float = 0.0
var _chirp_cooldown: float = 0.0
var _perfect_window_scale: float = 1.05


func set_perfect_window_tightness(scale_val: float) -> void:
	_perfect_window_scale = clampf(scale_val, 0.72, 1.15)


func is_diving_fast() -> bool:
	return current_state != State.GROUND_WALK and Input.is_action_pressed("dive_boost")


func is_dive_surging() -> bool:
	return _dive_surge_timer > 0.0


func trigger_wind_ring_boost() -> void:
	_dive_surge_timer = 1.85
	var fwd_x: float = -sin(_visual_yaw)
	var fwd_z: float = -cos(_visual_yaw)
	velocity.x += fwd_x * 6.5
	velocity.z += fwd_z * 6.5
	if _takeoff_burst != null:
		_takeoff_burst.restart()
		_takeoff_burst.emitting = true
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_intro_whoosh"):
		am.call("play_intro_whoosh")


func trigger_pouch_recovery(duration: float = 2.0) -> void:
	_pouch_recover_timer = maxf(_pouch_recover_timer, duration)


func is_pouch_recovering() -> bool:
	return _pouch_recover_timer > 0.0


func dodge_hop_from_officer() -> void:
	_squash_y = 1.30
	velocity.y = maxf(velocity.y, 7.2)
	if _takeoff_burst != null:
		_takeoff_burst.restart()
		_takeoff_burst.emitting = true
	if current_state == State.GROUND_WALK:
		_set_state(State.FLYING)


func _trigger_taunt_chirp() -> void:
	if _chirp_cooldown > 0.0:
		return
	_chirp_cooldown = 0.75
	_squash_y = 1.28
	if _head_pivot != null:
		_head_pivot.rotation.x = -0.32
	if _takeoff_burst != null:
		_takeoff_burst.restart()
		_takeoff_burst.emitting = true
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null:
		if am.has_method("play_taunt_chirp"):
			am.call("play_taunt_chirp")
		if am.has_method("play_voice_babble"):
			am.call("play_voice_babble", "pigeon")
	taunt_chirp_triggered.emit(global_position)


func _trigger_swoop_tease() -> void:
	_squash_y = 0.80
	if current_state != State.GROUND_WALK:
		_swoop_boost_timer = 0.34
		var fwd_x: float = -sin(_visual_yaw)
		var fwd_z: float = -cos(_visual_yaw)
		velocity.x += fwd_x * 9.5
		velocity.z += fwd_z * 9.5
		velocity.y -= 1.8
		_takeoff_burst.restart()
		_takeoff_burst.emitting = true
	else:
		velocity.y = maxf(velocity.y, 4.2)
		var fwd_gx: float = -sin(_visual_yaw)
		var fwd_gz: float = -cos(_visual_yaw)
		velocity.x += fwd_gx * 5.5
		velocity.z += fwd_gz * 5.5
	player_swoop_teased.emit()
	swoop_tease_triggered.emit()


func _build_hazard_fx() -> void:
	if _visual_root == null:
		return
	# Anime gloom lines for wet_wing
	_wet_gloom_root = Node3D.new()
	_wet_gloom_root.name = "HazardWetGloom"
	_wet_gloom_root.visible = false
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color(0.24, 0.36, 0.56, 0.85)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var bar_m := BoxMesh.new()
	bar_m.size = Vector3(0.035, 0.42, 0.035)
	for lx: float in [-0.24, 0.0, 0.24]:
		var b := MeshInstance3D.new()
		b.mesh = bar_m
		b.material_override = gm
		b.position = Vector3(lx, 0.92 + (0.08 if lx == 0.0 else 0.0), 0.14)
		_wet_gloom_root.add_child(b)
	_visual_root.add_child(_wet_gloom_root)

	# Faint glare shimmer ring for glare_drift
	_glare_halo = MeshInstance3D.new()
	_glare_halo.name = "HazardGlareHalo"
	_glare_halo.visible = false
	var tm := TorusMesh.new()
	tm.inner_radius = 0.34
	tm.outer_radius = 0.40
	var glm := StandardMaterial3D.new()
	glm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glm.albedo_color = Color(1.0, 0.94, 0.62, 0.55)
	glm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glare_halo.mesh = tm
	_glare_halo.material_override = glm
	_glare_halo.position = Vector3(0.0, 0.52, -0.10)
	_visual_root.add_child(_glare_halo)

	# Orbiting dizzy stars for dizzy_halo / snack_trance / luggage_tag
	_dizzy_stars_root = Node3D.new()
	_dizzy_stars_root.name = "HazardDizzyStars"
	_dizzy_stars_root.visible = false
	var sm := SphereMesh.new()
	sm.radius = 0.055
	sm.height = 0.11
	var st_mat := StandardMaterial3D.new()
	st_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	st_mat.albedo_color = Color.html("#F5C542")
	for si: int in range(3):
		var a: float = TAU * float(si) / 3.0
		var s := MeshInstance3D.new()
		s.mesh = sm
		s.material_override = st_mat
		s.position = Vector3(cos(a) * 0.28, 1.05, sin(a) * 0.28)
		_dizzy_stars_root.add_child(s)
	_visual_root.add_child(_dizzy_stars_root)

	# Miniature snowman-cap + carrot nose for snow_puff (Level 3 Alpine hazard)
	_snow_puff_cap = Node3D.new()
	_snow_puff_cap.name = "HazardSnowPuffCap"
	_snow_puff_cap.visible = false
	var sn_mat := StandardMaterial3D.new()
	sn_mat.albedo_color = Color.html("#DCEAF7")
	sn_mat.roughness = 0.90
	var sn_base := MeshInstance3D.new()
	var sbm := SphereMesh.new()
	sbm.radius = 0.16
	sbm.height = 0.28
	sn_base.mesh = sbm
	sn_base.material_override = sn_mat
	sn_base.position = Vector3(0.0, 0.96, 0.04)
	_snow_puff_cap.add_child(sn_base)
	var sn_head := MeshInstance3D.new()
	var shm := SphereMesh.new()
	shm.radius = 0.105
	shm.height = 0.20
	sn_head.mesh = shm
	sn_head.material_override = sn_mat
	sn_head.position = Vector3(0.0, 1.15, 0.04)
	_snow_puff_cap.add_child(sn_head)
	var carrot := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.005
	cm.bottom_radius = 0.025
	cm.height = 0.11
	carrot.mesh = cm
	var car_mat := StandardMaterial3D.new()
	car_mat.albedo_color = Color.html("#F97316")
	car_mat.roughness = 0.80
	carrot.material_override = car_mat
	carrot.position = Vector3(0.0, 1.15, -0.09)
	carrot.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_snow_puff_cap.add_child(carrot)
	_visual_root.add_child(_snow_puff_cap)

	# Cartoon steam-swirl / foggy-goggles wobble for steam_fog (Level 4 Harbor hazard)
	_steam_fog_ring = Node3D.new()
	_steam_fog_ring.name = "HazardSteamFogRing"
	_steam_fog_ring.visible = false
	var st_fmat := StandardMaterial3D.new()
	st_fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	st_fmat.albedo_color = Color(0.95, 0.96, 0.98, 0.62)
	st_fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var sp_m := SphereMesh.new()
	sp_m.radius = 0.14
	sp_m.height = 0.22
	for fi: int in range(4):
		var a: float = TAU * float(fi) / 4.0
		var fp := MeshInstance3D.new()
		fp.mesh = sp_m
		fp.material_override = st_fmat
		fp.position = Vector3(cos(a) * 0.34, 0.72, sin(a) * 0.34)
		_steam_fog_ring.add_child(fp)
	_visual_root.add_child(_steam_fog_ring)


func apply_hazard_status(status_id: String, duration: float) -> void:
	if not _hazard_timers.has(status_id):
		return
	_hazard_timers[status_id] = maxf(float(_hazard_timers[status_id]), duration)


func clear_hazard_status(status_id: String) -> void:
	if _hazard_timers.has(status_id):
		_hazard_timers[status_id] = 0.0


func clear_all_hazard_statuses() -> void:
	for k: String in _hazard_timers.keys():
		_hazard_timers[k] = 0.0
	if _wet_gloom_root != null:
		_wet_gloom_root.visible = false
	if _glare_halo != null:
		_glare_halo.visible = false
	if _dizzy_stars_root != null:
		_dizzy_stars_root.visible = false
	if _snow_puff_cap != null:
		_snow_puff_cap.visible = false
	if _steam_fog_ring != null:
		_steam_fog_ring.visible = false
	if _visual_root != null:
		_visual_root.scale = Vector3.ONE
	Input.stop_joy_vibration(0)


func has_hazard_status(status_id: String) -> bool:
	return float(_hazard_timers.get(status_id, 0.0)) > 0.0


func get_hazard_timer(status_id: String) -> float:
	return float(_hazard_timers.get(status_id, 0.0))


func _step_hazard_statuses(delta: float) -> void:
	for k: String in _hazard_timers.keys():
		var t: float = float(_hazard_timers[k])
		if t > 0.0:
			_hazard_timers[k] = maxf(0.0, t - delta)
	var is_wet: bool = has_hazard_status("wet_wing")
	var is_glare: bool = has_hazard_status("glare_drift")
	var is_dizzy: bool = has_hazard_status("dizzy_halo") or has_hazard_status("snack_trance") or has_hazard_status("luggage_tag")
	var is_snow: bool = has_hazard_status("snow_puff")
	var is_steam: bool = has_hazard_status("steam_fog")
	if is_steam and Input.is_action_pressed("dive_boost"):
		clear_hazard_status("steam_fog")
		is_steam = false
	if _wet_gloom_root != null:
		_wet_gloom_root.visible = is_wet
	if _glare_halo != null:
		_glare_halo.visible = is_glare
		if is_glare:
			_glare_halo.rotation.y += delta * 4.5
	if _dizzy_stars_root != null:
		_dizzy_stars_root.visible = is_dizzy
		if is_dizzy:
			_dizzy_stars_root.rotation.y += delta * 5.2
	if _snow_puff_cap != null:
		_snow_puff_cap.visible = is_snow
		if is_snow:
			_snow_puff_cap.rotation.z = sin(_scarf_phase * 9.0) * 0.14
	if _steam_fog_ring != null:
		_steam_fog_ring.visible = is_steam
		if is_steam:
			_steam_fog_ring.rotation.y += delta * 4.8


func _read_camera_axes() -> void:
	var cam: Camera3D = null
	if camera_rig is HeroCameraRig:
		cam = (camera_rig as HeroCameraRig).get_active_camera()
	if cam == null:
		cam = get_viewport().get_camera_3d()

	if cam != null:
		var cam_basis: Basis = cam.global_basis
		_cam_fwd.x = -cam_basis.z.x
		_cam_fwd.y = 0.0
		_cam_fwd.z = -cam_basis.z.z
		if _cam_fwd.length_squared() < 0.0001:
			_cam_fwd = Vector3.FORWARD
		else:
			_cam_fwd = _cam_fwd.normalized()

		_cam_right.x = cam_basis.x.x
		_cam_right.y = 0.0
		_cam_right.z = cam_basis.x.z
		if _cam_right.length_squared() < 0.0001:
			_cam_right = Vector3.RIGHT
		else:
			_cam_right = _cam_right.normalized()
	else:
		_cam_fwd = Vector3.FORWARD
		_cam_right = Vector3.RIGHT


func _read_move_input() -> void:
	var input_v: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back", 0.18)
	if input_v.length() <= 0.1:
		_move_dir = Vector3.ZERO
		return
	var input_x: float = input_v.x
	var input_fwd: float = -input_v.y

	_move_dir.x = _cam_right.x * input_x + _cam_fwd.x * input_fwd
	_move_dir.y = 0.0
	_move_dir.z = _cam_right.z * input_x + _cam_fwd.z * input_fwd
	if _move_dir.length_squared() > 1.0:
		_move_dir = _move_dir.normalized()


func _update_visual_rig(delta: float, ascend_held: bool, descend_held: bool) -> void:
	_squash_y = lerpf(_squash_y, 1.0, 1.0 - exp(-12.0 * delta))
	var inv_xz: float = 1.0 / sqrt(maxf(0.55, _squash_y))
	var wet_mult: Vector3 = Vector3(1.18, 0.96, 1.18) if has_hazard_status("wet_wing") else Vector3.ONE
	_visual_root.scale = Vector3(inv_xz * wet_mult.x, _squash_y * wet_mult.y, inv_xz * wet_mult.z)

	var desired_bank: float = 0.0
	var desired_pitch: float = 0.0

	if current_state != State.GROUND_WALK and Vector2(_move_dir.x, _move_dir.z).length() > 0.1:
		var target_yaw: float = atan2(-_move_dir.x, -_move_dir.z)
		var yaw_err: float = wrapf(target_yaw - _visual_yaw, -PI, PI)
		desired_bank = clampf(-yaw_err * 0.95, -deg_to_rad(max_bank_angle_deg), deg_to_rad(max_bank_angle_deg))

	if current_state != State.GROUND_WALK:
		var climb_ratio: float = clampf(velocity.y / maxf(climb_speed, 1.0), -1.2, 1.0)
		desired_pitch = climb_ratio * deg_to_rad(max_pitch_angle_deg)
		if descend_held:
			desired_pitch = -deg_to_rad(max_pitch_angle_deg * 1.15)

	_bank_rad = lerpf(_bank_rad, desired_bank, 1.0 - exp(-bank_lerp_speed * delta))
	_pitch_rad = lerpf(_pitch_rad, desired_pitch, 1.0 - exp(-pitch_lerp_speed * delta))

	_visual_root.rotation.y = _visual_yaw
	_visual_root.rotation.x = _pitch_rad
	_visual_root.rotation.z = _bank_rad

	if current_state == State.GROUND_WALK:
		var fold_rad: float = deg_to_rad(walk_flap_fold_deg)
		var breath: float = sin(_scarf_phase * 0.65) * 0.03
		if _wing_left != null:
			_wing_left.rotation = Vector3(-0.08, -0.24, fold_rad + breath)
		if _wing_right != null:
			_wing_right.rotation = Vector3(-0.08, 0.24, -fold_rad - breath)

		if _body_pivot != null:
			_body_pivot.position = _body_base_pos
		if horizontal_speed > 0.35:
			_walk_phase += delta * (horizontal_speed * 2.4)
			var waddle: float = sin(_walk_phase)
			_visual_root.rotation.z += waddle * 0.075
			if _head_pivot != null:
				_head_pivot.position = _head_base_pos + Vector3(0.0, 0.0, maxf(0.0, sin(_walk_phase * 2.0)) * 0.042)
				_head_pivot.rotation.x = sin(_walk_phase * 2.0) * 0.12
			if _foot_left != null:
				_foot_left.rotation.x = waddle * 0.55
			if _foot_right != null:
				_foot_right.rotation.x = -waddle * 0.55
			if _tail_pivot != null:
				_tail_pivot.rotation.y = waddle * 0.10
				_tail_pivot.rotation.x = -0.05
		else:
			if _head_pivot != null:
				_head_pivot.position = _head_base_pos
				_head_pivot.rotation.x = 0.0
			if _foot_left != null:
				_foot_left.rotation.x = 0.0
			if _foot_right != null:
				_foot_right.rotation.x = 0.0
			if _tail_pivot != null:
				_tail_pivot.rotation.y = 0.0
				_tail_pivot.rotation.x = 0.0
	else:
		if _foot_left != null:
			_foot_left.rotation.x = 0.85
		if _foot_right != null:
			_foot_right.rotation.x = 0.85
		if _head_pivot != null:
			_head_pivot.position = _head_base_pos
			_head_pivot.rotation.x = _pitch_rad * 0.35

		var flap_rate: float = glide_flap_speed
		var flap_amp: float = 0.12
		var base_dihedral: float = 0.12
		if ascend_held:
			flap_rate = climb_flap_speed
			flap_amp = 0.78
			base_dihedral = 0.25
		elif current_state == State.PERCHED_HOVER:
			flap_rate = 5.2
			flap_amp = 0.22
			base_dihedral = 0.18
		elif descend_held:
			flap_rate = 2.0
			flap_amp = 0.05
			base_dihedral = -0.45

		_flap_phase += delta * flap_rate
		var wing_z: float = base_dihedral + sin(_flap_phase) * flap_amp
		if _body_pivot != null:
			var hover_bob: float = sin(_flap_phase) * (0.022 if current_state == State.PERCHED_HOVER and not ascend_held else 0.0)
			_body_pivot.position = _body_base_pos + Vector3(0.0, hover_bob, 0.0)
		var wing_sweep: float = 0.45 if descend_held else 0.08
		if _wing_left != null:
			_wing_left.rotation = Vector3(-0.06, -wing_sweep, -wing_z)
		if _wing_right != null:
			_wing_right.rotation = Vector3(-0.06, wing_sweep, wing_z)
		if _tail_pivot != null:
			_tail_pivot.rotation.x = _pitch_rad * 0.45
			_tail_pivot.rotation.y = clampf(-_bank_rad * 0.35, -0.25, 0.25)

	if _brow_left != null and _brow_right != null and _intro_emote_timer <= 0.0:
		var target_brow_z: float = -0.24 if descend_held else (0.10 if has_letter else 0.0)
		var target_brow_y: float = _brow_base_y + (0.008 if has_letter and not descend_held else 0.0)
		_brow_left.rotation.z = lerpf(_brow_left.rotation.z, target_brow_z, 1.0 - exp(-10.0 * delta))
		_brow_right.rotation.z = lerpf(_brow_right.rotation.z, -target_brow_z, 1.0 - exp(-10.0 * delta))
		_brow_left.position.y = lerpf(_brow_left.position.y, target_brow_y, 1.0 - exp(-10.0 * delta))
		_brow_right.position.y = lerpf(_brow_right.position.y, target_brow_y, 1.0 - exp(-10.0 * delta))

	var total_speed: float = velocity.length()
	_scarf_phase += delta * (4.5 + total_speed * 1.15)
	var flutter_x: float = (0.10 + minf(total_speed * 0.045, 0.52)) * scarf_sway_gain
	var flutter_y: float = sin(_scarf_phase) * (0.07 + minf(total_speed * 0.016, 0.20)) * scarf_sway_gain
	if _scarf_tail_1 != null:
		_scarf_tail_1.rotation.x = flutter_x
		_scarf_tail_1.rotation.y = flutter_y
	if _scarf_tail_2 != null:
		_scarf_tail_2.rotation.x = flutter_x * 0.45 + sin(_scarf_phase - 0.9) * 0.14
		_scarf_tail_2.rotation.y = sin(_scarf_phase - 0.9) * (0.09 + minf(total_speed * 0.018, 0.24)) * scarf_sway_gain

	if _crown_pivot != null:
		var crown_bob: float = 0.0 if (current_state == State.GROUND_WALK and horizontal_speed <= 0.1) else sin(_scarf_phase * 0.9) * 0.014
		_crown_pivot.position.y = _crown_base_y + crown_bob
		_crown_pivot.rotation.y = 0.0 if (current_state == State.GROUND_WALK and horizontal_speed <= 0.1) else sin(_scarf_phase * 0.45) * 0.16


func _bind_hero_glb_rig() -> void:
	if _hero_model == null:
		return
	AssetStyleApplier.apply_style_to_node(_hero_model, "hero")
	_body_pivot = _find_rig_node("BodyPivot")
	if _body_pivot != null:
		_body_base_pos = _body_pivot.position
	_wing_left = _find_rig_node("Wing_L")
	_wing_right = _find_rig_node("Wing_R")
	_tail_pivot = _find_rig_node("TailPivot")
	_head_pivot = _find_rig_node("Head")
	_brow_left = _find_rig_node("Brow_L")
	_brow_right = _find_rig_node("Brow_R")
	_crown_pivot = _find_rig_node("CrownPivot")
	_beak_tip_anchor = _find_rig_node("BeakTipAnchor")
	_scarf_tail_1 = _find_rig_node("ScarfTail_1")
	_scarf_tail_2 = _find_rig_node("ScarfTail_2")
	_foot_left = _find_rig_node("Foot_L")
	_foot_right = _find_rig_node("Foot_R")

	if _head_pivot != null:
		_head_base_pos = _head_pivot.position
	if _crown_pivot != null:
		_crown_base_y = _crown_pivot.position.y
	if _brow_left != null:
		_brow_base_y = _brow_left.position.y
	if _beak_letter != null and _beak_tip_anchor != null:
		_beak_letter.reparent(_beak_tip_anchor, false)
		_beak_letter.position = Vector3.ZERO
		_beak_letter.rotation = Vector3(0.22, 0.0, 0.0)


func _find_rig_node(node_name: String) -> Node3D:
	if _hero_model == null:
		return null
	return _hero_model.find_child(node_name, true, false) as Node3D


func _update_particles(ascend_held: bool) -> void:
	var should_emit: bool = current_state != State.GROUND_WALK and (ascend_held or horizontal_speed > 9.0)
	if should_emit != _trail_active:
		_trail_active = should_emit
		_feather_trail.emitting = should_emit


func _update_shadow_and_reticle() -> void:
	if cinematic_override_active:
		_shadow_pivot.visible = false
		for rd: MeshInstance3D in _reticle_dots:
			rd.visible = false
		for ad: MeshInstance3D in _arc_dots:
			ad.visible = false
		return
	if _ground_ray.is_colliding():
		has_ground_below = true
		reticle_world_pos = _ground_ray.get_collision_point()
		_ground_normal = _ground_ray.get_collision_normal()
		current_altitude = maxf(0.0, global_position.y - reticle_world_pos.y)

		_shadow_pivot.visible = true
		_shadow_pivot.global_position = reticle_world_pos + _ground_normal * surface_offset_y

		_surface_right = Vector3.FORWARD.cross(_ground_normal)
		if _surface_right.length_squared() < 0.0001:
			_surface_right = Vector3.RIGHT
		else:
			_surface_right = _surface_right.normalized()
		_surface_fwd = _ground_normal.cross(_surface_right).normalized()
		# Right-handed orthonormal basis (+Z = -forward) so determinant is +1 (no negative scale mirror flip)
		_surface_basis = Basis(_surface_right, _ground_normal, -_surface_fwd)
		_shadow_pivot.global_basis = _surface_basis

		var sh_scale: float = clampf(shadow_base_scale - current_altitude * 0.025, shadow_min_scale, shadow_base_scale)
		_projected_shadow.scale = Vector3(sh_scale, sh_scale, sh_scale)
		if _drop_reticle != null:
			_drop_reticle.visible = has_ground_below and (has_letter or current_altitude > 0.25 or current_state != State.GROUND_WALK) and not cinematic_override_active
			var ps: float = lerpf(0.68, 1.08, 1.0 - _timing_cycle) if (drop_lock_on_active and _timing_in_window) else (0.98 if drop_lock_on_active else 0.82)
			_drop_reticle.scale = Vector3(ps, ps, ps)

		# Surface-conforming 16-bead target ring clamped strictly to ground/ledge surfaces (never clips benches/fountain!)
		var show_ring: bool = (has_letter or current_altitude > 0.25 or current_state != State.GROUND_WALK) and not cinematic_override_active
		if show_ring and not _reticle_dots.is_empty():
			var ring_r: float = clampf(0.88 + current_altitude * 0.018, 0.88, 1.28)
			if has_letter and drop_lock_on_active:
				ring_r *= 1.12
			var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
			var phase_spin: float = Time.get_ticks_msec() * 0.0016
			for i: int in range(_reticle_dots.size()):
				var rd: MeshInstance3D = _reticle_dots[i]
				var ang: float = phase_spin + float(i) * (TAU / float(_reticle_dots.size()))
				var sx: float = reticle_world_pos.x + cos(ang) * ring_r
				var sz: float = reticle_world_pos.z + sin(ang) * ring_r
				_surface_probe_query.from = Vector3(sx, reticle_world_pos.y + 0.65, sz)
				_surface_probe_query.to = Vector3(sx, reticle_world_pos.y - 1.05, sz)
				var hit: Dictionary = space_state.intersect_ray(_surface_probe_query)
				if not hit.is_empty():
					var hp: Vector3 = hit["position"] as Vector3
					var hn: Vector3 = hit["normal"] as Vector3
					if absf(hp.y - reticle_world_pos.y) <= 0.65 and hn.y >= 0.5:
						rd.visible = true
						rd.global_position = hp + hn * 0.035
						continue
				rd.visible = false
		else:
			for rd: MeshInstance3D in _reticle_dots:
				rd.visible = false

		# Parabolic Beak-to-Target Drop Preview Arc while airborne with envelopes
		var show_arc: bool = has_letter and current_altitude > 0.45 and not cinematic_override_active
		if show_arc and not _arc_dots.is_empty():
			var start_p: Vector3 = _beak_tip_anchor.global_position if _beak_tip_anchor != null else (global_position + Vector3(0.0, 0.35, 0.0))
			var end_p: Vector3 = reticle_world_pos + Vector3(0.0, 0.08, 0.0)
			var arch_h: float = minf(1.35, current_altitude * 0.24)
			var flow_shift: float = fmod(Time.get_ticks_msec() * 0.0012, 0.10)
			for j: int in range(_arc_dots.size()):
				var ad: MeshInstance3D = _arc_dots[j]
				var t: float = clampf((float(j) / float(_arc_dots.size())) + flow_shift, 0.04, 0.96)
				var p: Vector3 = start_p.lerp(end_p, t)
				p.y += sin(t * PI) * arch_h
				ad.global_position = p
				var sc: float = lerpf(0.60, 1.15, t)
				ad.scale = Vector3(sc, sc, sc)
				ad.visible = true
		else:
			for ad: MeshInstance3D in _arc_dots:
				ad.visible = false
	else:
		has_ground_below = false
		current_altitude = max_altitude
		_shadow_pivot.visible = false
		for rd: MeshInstance3D in _reticle_dots:
			rd.visible = false
		for ad: MeshInstance3D in _arc_dots:
			ad.visible = false
