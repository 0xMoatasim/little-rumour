class_name BusyCitizen
extends Node3D

signal infected(citizen: BusyCitizen)
signal citizen_calmed(citizen: BusyCitizen)
signal officer_hijacked(officer: BusyCitizen)
signal gossip_huddle_completed(speaker: BusyCitizen, listener: BusyCitizen)
signal flyer_read_completed(citizen: BusyCitizen)
signal mayor_panicked(mayor: BusyCitizen)
signal officer_bumped(officer: BusyCitizen)
signal officer_pursuit_escaped(officer: BusyCitizen)
signal officer_tripped_on_player(officer: BusyCitizen)
signal officer_backup_requested(officer: BusyCitizen, target_pos: Vector3)
signal tourist_photo_viral(tourist: BusyCitizen)
signal journalist_reached_newsstand(journalist: BusyCitizen)

enum Routine {
	SIDEWALK_COMMUTER = 0,
	BENCH_READER = 1,
	CHATTER = 2,
	SHOPKEEPER = 3,
	MAYOR = 4,
}

enum RumorState {
	UNAWARE = 0,
	SHOCKED = 1,
	SEEKING_FRIEND = 2,
	TALKING_HUDDLE = 3,
	LISTENING_HUDDLE = 4,
	PANIC_RUNNING = 5,
	MAYOR_MELTDOWN = 6,
	READING_FLYER = 7,
}

const TALK_HUDDLE_DURATION: float = 1.60
const SHUSH_WARN_DURATION: float = 3.50
const BUZZ_HYPE_MULT_MAX: float = 1.25
const PERSONAL_SPACE_RADIUS: float = 1.65
const MIN_HARD_SEPARATION: float = 1.22

@export var routine: int = Routine.SIDEWALK_COMMUTER
@export var waypoints: PackedVector3Array = PackedVector3Array()
@export var home_facing_yaw: float = 0.0
@export var standup_street_offset: Vector3 = Vector3.ZERO
@export var outfit_color: Color = Color(0.22, 0.45, 0.65, 1.0)
@export var secondary_color: Color = Color(0.76, 0.31, 0.23, 1.0)
@export var hat_style: int = 0
@export var prop_style: int = 0
@export var has_glasses: bool = false
@export var is_mayor: bool = false
@export var archetype: String = "commuter"
@export var wardrobe_config: Dictionary = {}
@export var show_hat: bool = true
@export var hand_prop_mode: String = "auto"

const SCENE_COMMUTER: PackedScene = preload("res://assets/models/characters/citizen_commuter.glb")
const SCENE_BAKER: PackedScene = preload("res://assets/models/characters/citizen_baker.glb")
const SCENE_FLORIST: PackedScene = preload("res://assets/models/characters/citizen_florist.glb")
const SCENE_OFFICER: PackedScene = preload("res://assets/models/characters/citizen_officer.glb")
const SCENE_TOURIST: PackedScene = preload("res://assets/models/characters/citizen_tourist.glb")
const SCENE_JOURNALIST: PackedScene = preload("res://assets/models/characters/citizen_journalist.glb")
const SCENE_GRANDMA: PackedScene = preload("res://assets/models/characters/citizen_grandma.glb")
const SCENE_WAITER: PackedScene = preload("res://assets/models/characters/citizen_waiter.glb")
const SHUSH_SHADER: Shader = preload("res://shaders/shush_warning_ring.gdshader")

@onready var _rig: Node3D = $Rig
@onready var _sweatdrop: Node3D = $Rig/Sweatdrop
@onready var _bubble: ComicBubble3D = $ComicBubble
@onready var _wall_probe: RayCast3D = $WallProbe
@onready var _feeler_left: RayCast3D = get_node_or_null("FeelerLeft") as RayCast3D
@onready var _feeler_right: RayCast3D = get_node_or_null("FeelerRight") as RayCast3D
@onready var _ground_snap: RayCast3D = get_node_or_null("GroundSnapRay") as RayCast3D
@onready var _nav_agent: NavigationAgent3D = get_node_or_null("NavigationAgent3D") as NavigationAgent3D

var _model_root: Node3D = null
var _pelvis: Node3D = null
var _torso: Node3D = null
var _head_pivot: Node3D = null
var _brow_left: Node3D = null
var _brow_right: Node3D = null
var _hat_pivot: Node3D = null
var _arm_l: Node3D = null
var _arm_r: Node3D = null
var _leg_l: Node3D = null
var _leg_r: Node3D = null
var _hand_prop_socket: Node3D = null
var _stick_pivot: Node3D = null
var _collar_whistle: Node3D = null

var _pelvis_base_y: float = 0.72
var _brow_base_y: float = 0.29
var _hat_base_pos: Vector3 = Vector3.ZERO
var _hat_base_rot: Vector3 = Vector3.ZERO
var _sweat_base_pos: Vector3 = Vector3(-0.24, 0.28, 0.04)

# Runtime visual cues (speech-runner icon, 3-dot huddle line, Officer warning ring)
var _role_cue_lbl: Label3D = null
var _talk_dots_holder: Node3D = null
var _talk_dots: Array[MeshInstance3D] = []
var _shush_warn_mesh: MeshInstance3D = null
var _shush_warn_mat: ShaderMaterial = null
var _sight_cone_mesh: MeshInstance3D = null
var _sight_cone_mat: StandardMaterial3D = null
var _nav_target_cached: Vector3 = Vector3.INF
var _nav_repath_timer: float = 0.0
var _debug_target_pos: Vector3 = Vector3.ZERO

var rumor_state: int = RumorState.UNAWARE
var is_infected: bool = false
var _all_citizens: Array[BusyCitizen] = []
var _wp_index: int = 0
var _pause_timer: float = 0.0
var _state_timer: float = 0.0
var _spread_cooldown: float = 0.0
var _spreads_remaining: int = 2
var _spread_target: BusyCitizen = null
var _incoming_talker: BusyCitizen = null
var reserved_by_id: int = -1
var _state_watchdog: float = 0.0
var _huddle_partner: BusyCitizen = null
var _huddle_elapsed: float = 0.0
var _huddle_stage: int = 0
var _perfect_speed_mult: float = 1.0

var _swoop_startle_timer: float = 0.0
var _duck_timer: float = 0.0
var _anim_phase: float = 0.0
var _sweat_phase: float = 0.0
var _panic_bubble_timer: float = 2.0
var _panic_goal: Vector3 = Vector3(0.0, 0.24, -30.5)
var _meltdown_center: Vector3 = Vector3(0.0, 0.24, -32.2)
var _meltdown_angle: float = 0.0

var _stuck_check_timer: float = 0.0
var _stuck_watchdog_elapsed: float = 0.0
var _watchdog_anchor_pos: Vector3 = Vector3.ZERO
var _last_progress_pos: Vector3 = Vector3.ZERO
var _unstuck_node_idx: int = -1
var _unstuck_timer: float = 0.0

var shush_patrol_enabled: bool = false
var _home_pos: Vector3 = Vector3.ZERO
var _home_yaw: float = 0.0
var _shush_target: BusyCitizen = null
var _shush_cooldown: float = 0.0
var _shush_calms_left: int = 3
var _shush_warn_timer: float = 0.0
var _stumble_timer: float = 0.0
var _yield_timer: float = 0.0
var _yield_cooldown: float = 0.0
var _clumsy_hop_timer: float = 0.0
var _current_vel: Vector3 = Vector3.ZERO

# Lure & Flyer realistic triggers
var _bell_lure_timer: float = 0.0
var _bell_lure_pos: Vector3 = Vector3.ZERO
var _flyer_target_pos: Vector3 = Vector3.ZERO
var _has_flyer_target: bool = false
var _flyer_read_timer: float = 0.0
var _in_finale_dance: bool = false
var _in_finale_frozen: bool = false
var _finale_pose_variant: String = "fists"
var _finale_phase_offset: float = 0.0

# Officer Pursuit + New Character Comedy States
var is_pursuing_player: bool = false
var _pursuit_target_pos: Vector3 = Vector3.ZERO
var _pursuit_lost_timer: float = 0.0
var _pursuit_cooldown: float = 0.0
var _officer_tripped_timer: float = 0.0
var _officer_pant_timer: float = 0.0
var _chirp_distract_timer: float = 0.0
var _chirp_distract_pos: Vector3 = Vector3.ZERO
var _journalist_newsstand_rush: bool = false
var _journalist_newsstand_pos: Vector3 = Vector3(-13.8, 0.0, 9.8)
var _waiter_wobble_timer: float = 0.0
var _active_slot_facing: Vector3 = Vector3.ZERO
var _has_claimed_slot: bool = false
var _whistle_fx_timer: float = 0.0
var _hurdle_vault_timer: float = 0.0
var _hurdle_wobble_timer: float = 0.0
var _backup_called: bool = false
var _officer_whistle_cd_msec: int = -10000
var _slip_pond_timer: float = 0.0
var _slip_stage: int = 0
var _slip_home_rim: Vector3 = Vector3.ZERO
var _rescue_target: BusyCitizen = null
var _rescue_timer: float = 0.0
var _car_dodge_timer: float = 0.0
var _car_dodge_dir: Vector3 = Vector3.ZERO

static var stuck_recoveries_total: int = 0
static var path_failures_total: int = 0
static var whistle_count_total: int = 0
static var global_buzz_speed_mult: float = 1.0
static var global_whistle_cooldown_msec: int = -10000
static var _slip_global_cooldown_msec: int = 0
static var _shared_outfit_mats: Dictionary = {}
static var _shared_rumor_bank: RumorBank = null

static func get_rumor_bank() -> RumorBank:
	if _shared_rumor_bank == null:
		_shared_rumor_bank = RumorBank.new()
	return _shared_rumor_bank

func _pick_rumor_line(target: String, hop_count: int) -> String:
	var bank: RumorBank = get_rumor_bank()
	if bank != null:
		var line: String = bank.pick_text(archetype, target, hop_count, "", get_instance_id())
		if not line.is_empty():
			return line
	return GOSSIP_LINES[randi() % GOSSIP_LINES.size()]

const GOSSIP_LINES: PackedStringArray = [
	"Confirmed: antennae under the top hat.",
	"Wait—did you hear that dispatch?!",
	"According to sources: strictly extraterrestrial.",
	"Please tell me the bakery is still open.",
	"My cat filed a formal complaint about this.",
	"To Town Hall. Immediately. Calmly.",
	"Unacceptable. Also fascinating.",
]

const FINALE_LINES: PackedStringArray = [
	"Fascinating. Completely unhinged.",
	"The pigeon clearly outranks all of us.",
	"Documenting this for my book club.",
	"Is he green?! Asking professionally.",
	"History is being made on this pavement.",
]

const TOWN_HALL_TARGETS: Array[Vector3] = [
	Vector3(-4.8, 0.24, -30.5),
	Vector3(0.0, 0.24, -29.8),
	Vector3(4.8, 0.24, -30.5),
	Vector3(-2.6, 0.24, -32.2),
	Vector3(2.8, 0.24, -32.2),
]


func _ready() -> void:
	_home_pos = position
	_home_yaw = rotation.y
	_anim_phase = fmod(absf(global_position.x * 1.7 + global_position.z * 2.3), 6.28)
	_last_progress_pos = global_position
	_panic_goal = TOWN_HALL_TARGETS[randi() % TOWN_HALL_TARGETS.size()]
	_panic_bubble_timer = 1.5 + randf() * 2.5
	_apply_appearance()
	_wp_index = 1 if waypoints.size() >= 2 else 0
	_build_runtime_intent_cues()
	if _sweatdrop != null:
		_sweatdrop.visible = false

	if routine == Routine.BENCH_READER:
		_apply_seated_pose(true)


func _build_runtime_intent_cues() -> void:
	_role_cue_lbl = Label3D.new()
	_role_cue_lbl.position = Vector3(0.0, 2.24, 0.0)
	_role_cue_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_role_cue_lbl.font_size = 38
	_role_cue_lbl.outline_size = 10
	_role_cue_lbl.visible = false
	add_child(_role_cue_lbl)

	_talk_dots_holder = Node3D.new()
	_talk_dots_holder.visible = false
	add_child(_talk_dots_holder)
	var sm := SphereMesh.new()
	sm.radius = 0.065
	sm.height = 0.13
	sm.radial_segments = 8
	sm.rings = 4
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.albedo_color = Color(1.0, 0.85, 0.22, 1.0)
	sm.material = dmat
	for i: int in range(3):
		var d := MeshInstance3D.new()
		d.mesh = sm
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_talk_dots_holder.add_child(d)
		_talk_dots.append(d)

	if archetype == "officer":
		var pm := PlaneMesh.new()
		pm.size = Vector2(3.2, 3.2)
		_shush_warn_mat = ShaderMaterial.new()
		_shush_warn_mat.shader = SHUSH_SHADER
		_shush_warn_mat.set_shader_parameter("progress", 0.0)
		pm.material = _shush_warn_mat
		_shush_warn_mesh = MeshInstance3D.new()
		_shush_warn_mesh.mesh = pm
		_shush_warn_mesh.position = Vector3(0.0, 0.05, 0.0)
		_shush_warn_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shush_warn_mesh.visible = false
		add_child(_shush_warn_mesh)

		# Ground-conforming Patrol Sight Cone (10.5m forward -Z, 100 deg arc matching VisionRadar3D!)
		_sight_cone_mat = StandardMaterial3D.new()
		_sight_cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_sight_cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_sight_cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_sight_cone_mat.albedo_color = Color(0.55, 0.72, 0.90, 0.14)
		var cm := ArrayMesh.new()
		var verts := PackedVector3Array()
		var segs: int = 16
		var half_ang: float = deg_to_rad(50.0)
		var cone_len: float = 10.5
		for si: int in range(segs):
			var a0: float = lerpf(-half_ang, half_ang, float(si) / float(segs))
			var a1: float = lerpf(-half_ang, half_ang, float(si + 1) / float(segs))
			verts.append(Vector3(0.0, 0.06, 0.0))
			verts.append(Vector3(sin(a0) * cone_len, 0.06, -cos(a0) * cone_len))
			verts.append(Vector3(sin(a1) * cone_len, 0.06, -cos(a1) * cone_len))
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		cm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_sight_cone_mesh = MeshInstance3D.new()
		_sight_cone_mesh.mesh = cm
		_sight_cone_mesh.material_override = _sight_cone_mat
		_sight_cone_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_sight_cone_mesh)


func reset_citizen_for_run() -> void:
	visible = true
	position = _home_pos
	rotation.y = _home_yaw
	rumor_state = RumorState.UNAWARE
	is_infected = false
	_wp_index = 1 if waypoints.size() >= 2 else 0
	_pause_timer = 0.0
	_state_timer = 0.0
	_spread_cooldown = 0.0
	_spreads_remaining = 2
	_spread_target = null
	_incoming_talker = null
	reserved_by_id = -1
	_state_watchdog = 0.0
	_huddle_partner = null
	_huddle_elapsed = 0.0
	_huddle_stage = 0
	_perfect_speed_mult = 1.0
	_swoop_startle_timer = 0.0
	_duck_timer = 0.0
	_shush_target = null
	_shush_cooldown = 0.0
	_shush_calms_left = 3
	_shush_warn_timer = 0.0
	_stumble_timer = 0.0
	_yield_timer = 0.0
	_yield_cooldown = 0.0
	_clumsy_hop_timer = 0.0
	_current_vel = Vector3.ZERO
	_bell_lure_timer = 0.0
	_has_flyer_target = false
	_flyer_read_timer = 0.0
	_in_finale_dance = false
	_in_finale_frozen = false
	shush_patrol_enabled = false
	is_pursuing_player = false
	_pursuit_lost_timer = 0.0
	_pursuit_cooldown = 0.0
	_officer_tripped_timer = 0.0
	_officer_pant_timer = 0.0
	_chirp_distract_timer = 0.0
	_journalist_newsstand_rush = false
	_waiter_wobble_timer = 0.0
	_has_claimed_slot = false
	_whistle_fx_timer = 0.0
	_hurdle_vault_timer = 0.0
	_hurdle_wobble_timer = 0.0
	_backup_called = false
	_slip_pond_timer = 0.0
	_slip_stage = 0
	_rescue_target = null
	_rescue_timer = 0.0
	_car_dodge_timer = 0.0
	StandingSlotRegistry.release_slot(get_instance_id())
	_nav_target_cached = Vector3.INF
	_rig.rotation = Vector3.ZERO
	_rig.position = Vector3.ZERO
	if _sight_cone_mesh != null:
		_sight_cone_mesh.visible = (archetype == "officer")
	if _sight_cone_mat != null:
		_sight_cone_mat.albedo_color = Color(0.55, 0.72, 0.90, 0.16)
	if _sweatdrop != null:
		_sweatdrop.visible = false
	if _bubble != null:
		_bubble.visible = false
	if _role_cue_lbl != null:
		_role_cue_lbl.visible = false
	if _talk_dots_holder != null:
		_talk_dots_holder.visible = false
	if _shush_warn_mesh != null:
		_shush_warn_mesh.visible = false
	if _hat_pivot != null:
		_hat_pivot.position = _hat_base_pos
		_hat_pivot.rotation = _hat_base_rot
	if routine == Routine.BENCH_READER:
		_apply_seated_pose(true)
	else:
		_apply_seated_pose(false)


func register_crowd_list(citizens: Array[BusyCitizen]) -> void:
	_all_citizens = citizens


func is_in_shush_warning_window() -> bool:
	return archetype == "officer" and (_shush_warn_timer > 0.05 or _shush_target != null)


func attract_by_clock_bell(lure_pos: Vector3) -> void:
	if is_infected or is_mayor or rumor_state != RumorState.UNAWARE:
		return
	if routine == Routine.BENCH_READER:
		return
	_bell_lure_pos = lure_pos
	_bell_lure_timer = 7.5
	_pause_timer = 0.0
	if _bubble != null:
		_bubble.pop_line("?", 1.8)


func assign_flyer_pickup(flyer_pos: Vector3) -> void:
	if is_infected or is_mayor or rumor_state != RumorState.UNAWARE:
		return
	if reserved_by_id != -1 and reserved_by_id != get_instance_id():
		return
	if routine == Routine.BENCH_READER:
		_apply_seated_pose(false)
		if standup_street_offset.length_squared() > 0.01:
			global_position += standup_street_offset
	reserved_by_id = get_instance_id()
	_state_watchdog = 10.0
	_flyer_target_pos = flyer_pos
	_has_flyer_target = true
	_pause_timer = 0.0
	if _bubble != null:
		_bubble.pop_line("Breaking flyer?", 1.8)


func enter_slapstick_crowd_dance(pose_variant: String = "fists") -> void:
	_in_finale_dance = true
	_in_finale_frozen = false
	_finale_pose_variant = pose_variant
	_finale_phase_offset = float(get_instance_id() % 97) * 0.37
	if routine == Routine.BENCH_READER:
		_apply_seated_pose(false)
		if standup_street_offset.length_squared() > 0.01:
			global_position += standup_street_offset
	if _rig != null:
		_rig.rotation = Vector3.ZERO
		_rig.position = Vector3.ZERO
	if _sweatdrop != null:
		_sweatdrop.visible = true
	if _role_cue_lbl != null:
		_role_cue_lbl.visible = false
	if _talk_dots_holder != null:
		_talk_dots_holder.visible = false
	if _shush_warn_mesh != null:
		_shush_warn_mesh.visible = false
	if _bubble != null and randf() < 0.45:
		_bubble.pop_line(FINALE_LINES[randi() % FINALE_LINES.size()], 5.5)


func enter_finale_stand_frozen() -> void:
	_in_finale_dance = false
	_in_finale_frozen = true
	if _role_cue_lbl != null:
		_role_cue_lbl.visible = false
	if _talk_dots_holder != null:
		_talk_dots_holder.visible = false
	if _shush_warn_mesh != null:
		_shush_warn_mesh.visible = false
	if _bubble != null:
		_bubble.visible = false


func _get_character_scene() -> PackedScene:
	match archetype:
		"baker":
			return SCENE_BAKER
		"florist":
			return SCENE_FLORIST
		"officer":
			return SCENE_OFFICER
		"tourist":
			return SCENE_TOURIST
		"journalist":
			return SCENE_JOURNALIST
		"grandma":
			return SCENE_GRANDMA
		"waiter":
			return SCENE_WAITER
		_:
			return SCENE_COMMUTER


func _find_rig(node_name: String) -> Node3D:
	if _model_root == null:
		return null
	return _model_root.find_child(node_name, true, false) as Node3D


func _apply_appearance() -> void:
	var packed: PackedScene = _get_character_scene()
	if packed != null:
		_model_root = packed.instantiate() as Node3D
		if _model_root != null:
			_model_root.rotation.y = PI
			_rig.add_child(_model_root)
			AssetStyleApplier.apply_style_to_node(_model_root, "character")
			var is_uniform_role: bool = (
				is_mayor
				or archetype == "officer"
				or (routine == Routine.SHOPKEEPER and (archetype == "baker" or archetype == "florist"))
			)
			if not is_uniform_role:
				if not wardrobe_config.is_empty():
					AssetStyleApplier.apply_citizen_customization(_model_root, wardrobe_config)
				else:
					AssetStyleApplier.apply_wardrobe_tint(_model_root, outfit_color, secondary_color, 0.72)

	_pelvis = _find_rig("Pelvis")
	_torso = _find_rig("Torso")
	_head_pivot = _find_rig("Head")
	_brow_left = _find_rig("Brow_L")
	_brow_right = _find_rig("Brow_R")
	_hat_pivot = _find_rig("HatPivot")
	_arm_l = _find_rig("Arm_L")
	_arm_r = _find_rig("Arm_R")
	_leg_l = _find_rig("Leg_L")
	_leg_r = _find_rig("Leg_R")
	_hand_prop_socket = _find_rig("HandPropSocket")
	_stick_pivot = _find_rig("StickPivot")
	_collar_whistle = _find_rig("CollarWhistle")

	if _hat_pivot != null and archetype != "officer" and not is_mayor:
		_hat_pivot.visible = show_hat

	if _pelvis != null:
		_pelvis_base_y = _pelvis.position.y
	if _brow_left != null:
		_brow_base_y = _brow_left.position.y
	if _hat_pivot != null:
		_hat_base_pos = _hat_pivot.position
		_hat_base_rot = _hat_pivot.rotation

	if _sweatdrop != null and _head_pivot != null:
		_sweatdrop.reparent(_head_pivot, false)
		_sweat_base_pos = Vector3(-0.24, 0.30, 0.04)
		_sweatdrop.position = _sweat_base_pos

	if _hand_prop_socket != null and archetype != "officer" and not is_mayor:
		var mode: String = hand_prop_mode
		if mode == "auto":
			if archetype == "commuter":
				mode = "newspaper" if (prop_style == 4 or routine == Routine.BENCH_READER) else "briefcase"
			elif archetype == "florist":
				mode = "flowers" if (routine == Routine.SHOPKEEPER or prop_style == 5) else "none"
		for child: Node in _hand_prop_socket.get_children():
			var n_lower: String = child.name.to_lower()
			match mode:
				"none":
					child.visible = false
				"newspaper":
					child.visible = ("news" in n_lower)
				"briefcase":
					child.visible = ("briefcase" in n_lower)
				"flowers":
					child.visible = ("bouquet" in n_lower or "bloom" in n_lower)
				_:
					pass

	if _head_pivot != null and archetype == "commuter":
		for child: Node in _head_pivot.get_children():
			if "glasses" in child.name.to_lower():
				child.visible = has_glasses


func _apply_seated_pose(seated: bool) -> void:
	if seated:
		_rig.position.y = -0.30
		if _leg_l != null:
			_leg_l.rotation.x = deg_to_rad(-78.0)
		if _leg_r != null:
			_leg_r.rotation.x = deg_to_rad(-78.0)
		if _arm_r != null:
			_arm_r.rotation.x = deg_to_rad(-55.0)
		if _arm_l != null:
			_arm_l.rotation.x = deg_to_rad(-42.0)
		rotation.y = home_facing_yaw
	else:
		_rig.position.y = 0.0
		if _leg_l != null:
			_leg_l.rotation.x = 0.0
		if _leg_r != null:
			_leg_r.rotation.x = 0.0


func _physics_process(raw_delta: float) -> void:
	var delta: float = minf(raw_delta, 0.05)
	_anim_phase += delta
	if _spread_cooldown > 0.0:
		_spread_cooldown = maxf(0.0, _spread_cooldown - delta)

	if _sweatdrop != null and _sweatdrop.visible:
		_sweat_phase += delta * 2.4
		var drop_cycle: float = fmod(_sweat_phase, 1.0)
		_sweatdrop.position.y = lerpf(_sweat_base_pos.y + 0.08, _sweat_base_pos.y - 0.14, drop_cycle)
		var base_sc: float = 1.55 if is_mayor else 1.0
		var sc: float = base_sc * (1.0 if drop_cycle < 0.8 else lerpf(1.0, 0.2, (drop_cycle - 0.8) / 0.2))
		_sweatdrop.scale = Vector3(sc, sc, sc)

	_update_expression_brows(delta)

	if _pursuit_cooldown > 0.0:
		_pursuit_cooldown = maxf(0.0, _pursuit_cooldown - delta)

	if _waiter_wobble_timer > 0.0:
		_waiter_wobble_timer = maxf(0.0, _waiter_wobble_timer - delta)
		if _arm_r != null:
			_arm_r.rotation.x = -1.65 + sin(_anim_phase * 22.0) * 0.25
			_arm_r.rotation.z = sin(_anim_phase * 18.0) * 0.35

	if _car_dodge_timer > 0.0:
		_car_dodge_timer = maxf(0.0, _car_dodge_timer - delta)
		global_position.x += _car_dodge_dir.x * 4.2 * delta
		global_position.z += _car_dodge_dir.z * 4.2 * delta
		_enforce_minimum_separation()
		_animate_walk(delta, 4.4, true)
		return

	if _slip_pond_timer > 0.0:
		_process_pond_slip(delta)
		return

	if _rescue_target != null:
		_process_pond_rescue(delta)
		return

	if _officer_tripped_timer > 0.0:
		_officer_tripped_timer = maxf(0.0, _officer_tripped_timer - delta)
		_rig.rotation.x = lerpf(_rig.rotation.x, deg_to_rad(-78.0) if _officer_tripped_timer > 0.7 else 0.0, 12.0 * delta)
		_rig.position.y = 0.32 if _officer_tripped_timer > 0.7 else lerpf(_rig.position.y, 0.0, 12.0 * delta)
		if _hat_pivot != null:
			_hat_pivot.rotation.z = 0.38
		_enforce_minimum_separation()
		return

	if _officer_pant_timer > 0.0:
		_officer_pant_timer = maxf(0.0, _officer_pant_timer - delta)
		if _torso != null:
			_torso.rotation.x = lerpf(_torso.rotation.x, 0.42 if _officer_pant_timer > 0.4 else 0.0, 10.0 * delta)
		_animate_idle(delta, 0.2)
		return

	if _sight_cone_mesh != null and archetype == "officer":
		_sight_cone_mesh.visible = not is_infected and not _in_finale_dance and _officer_tripped_timer <= 0.0
		if _sight_cone_mat != null:
			if is_pursuing_player:
				var pulse: float = 0.22 + absf(sin(_anim_phase * 9.0)) * 0.16
				_sight_cone_mat.albedo_color = Color(0.96, 0.38, 0.24, pulse)
			else:
				_sight_cone_mat.albedo_color = Color(0.55, 0.72, 0.90, 0.16)

	if _in_finale_frozen:
		_rig.position.y = lerpf(_rig.position.y, 0.0, 10.0 * delta)
		_animate_idle(delta, 0.35)
		return

	if _in_finale_dance:
		# Varied planted-feet crowd reactions around the Koi Pond (NO running in place!)
		var ph: float = _anim_phase * 8.5 + _finale_phase_offset
		if _leg_l != null:
			_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, 12.0 * delta)
		if _leg_r != null:
			_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, 12.0 * delta)
		if _pelvis != null:
			_pelvis.position.y = _pelvis_base_y + absf(sin(ph * 0.45)) * 0.025
		match _finale_pose_variant:
			"point":
				if _torso != null:
					_torso.rotation.x = -0.10
					_torso.rotation.y = -0.12 + sin(ph * 0.35) * 0.06
				if _arm_r != null:
					_arm_r.rotation.x = -1.52 + sin(ph * 0.8) * 0.08
					_arm_r.rotation.z = -0.12
				if _arm_l != null:
					_arm_l.rotation.x = -0.65
					_arm_l.rotation.z = 0.25
				if _head_pivot != null:
					_head_pivot.rotation.y = sin(ph * 0.3) * 0.10
					_head_pivot.rotation.x = -0.04
				_rig.position.y = 0.0
			"laugh":
				if _torso != null:
					_torso.rotation.x = 0.14 + sin(ph * 1.4) * 0.08
					_torso.rotation.y = sin(ph * 0.5) * 0.10
				if _arm_l != null:
					_arm_l.rotation.x = -1.05 + sin(ph * 1.4) * 0.16
					_arm_l.rotation.z = -0.35
				if _arm_r != null:
					_arm_r.rotation.x = -1.05 + cos(ph * 1.4) * 0.16
					_arm_r.rotation.z = 0.35
				if _head_pivot != null:
					_head_pivot.rotation.x = 0.16 + sin(ph * 1.4) * 0.10
				_rig.position.y = absf(sin(ph * 0.7)) * 0.045
			"clap":
				if _torso != null:
					_torso.rotation.x = -0.05 + sin(ph * 0.6) * 0.04
					_torso.rotation.y = sin(ph * 0.3) * 0.06
				var clap_in: float = absf(sin(ph * 1.15)) * 0.28
				if _arm_l != null:
					_arm_l.rotation.x = -1.65
					_arm_l.rotation.z = -0.22 - clap_in
				if _arm_r != null:
					_arm_r.rotation.x = -1.65
					_arm_r.rotation.z = 0.22 + clap_in
				if _head_pivot != null:
					_head_pivot.rotation.x = -0.06 + sin(ph * 0.6) * 0.05
				_rig.position.y = maxf(0.0, sin(ph * 0.55)) * 0.04
			"tourist_flash":
				if _torso != null:
					_torso.rotation.x = -0.08
					_torso.rotation.y = sin(ph * 0.25) * 0.06
				if _arm_l != null:
					_arm_l.rotation.x = -1.85
					_arm_l.rotation.z = -0.25
				if _arm_r != null:
					_arm_r.rotation.x = -1.85
					_arm_r.rotation.z = 0.25
				if _head_pivot != null:
					_head_pivot.rotation.x = 0.06
					_head_pivot.rotation.y = sin(ph * 0.25) * 0.08
				_rig.position.y = 0.0
			_:
				if _torso != null:
					_torso.rotation.y = sin(ph * 0.45) * 0.10
					_torso.rotation.x = -0.06 + sin(ph) * 0.05
				if _arm_l != null:
					_arm_l.rotation.x = -2.75 + sin(ph) * 0.28
					_arm_l.rotation.z = 0.20 + sin(ph * 0.5) * 0.08
				if _arm_r != null:
					_arm_r.rotation.x = -2.75 + cos(ph) * 0.28
					_arm_r.rotation.z = -0.20 - sin(ph * 0.5) * 0.08
				if _head_pivot != null:
					_head_pivot.rotation.y = sin(ph * 0.35) * 0.14
					_head_pivot.rotation.x = -0.08 + sin(ph) * 0.04
				_rig.position.y = maxf(0.0, sin(ph * 0.5)) * 0.075
		return

	if _stumble_timer > 0.0:
		_stumble_timer = maxf(0.0, _stumble_timer - delta)
		# Officer heel-skid + dignified cap straighten exception
		var skid_dir: Vector3 = -global_basis.z * (1.2 * (_stumble_timer / 1.8))
		global_position.x += skid_dir.x * delta
		global_position.z += skid_dir.z * delta
		_enforce_minimum_separation()
		if _stumble_timer > 0.8:
			if _torso != null:
				_torso.rotation.x = -0.18
			if _hat_pivot != null:
				_hat_pivot.position.y = _hat_base_pos.y + absf(sin(_anim_phase * 14.0)) * 0.12
				_hat_pivot.rotation.z = sin(_anim_phase * 10.0) * 0.18
		else:
			if _torso != null:
				_torso.rotation.x = lerpf(_torso.rotation.x, 0.0, 10.0 * delta)
			if _arm_r != null:
				_arm_r.rotation.x = lerpf(_arm_r.rotation.x, -1.55, 10.0 * delta)
			if _hat_pivot != null:
				_hat_pivot.position = _hat_pivot.position.lerp(_hat_base_pos, 10.0 * delta)
				_hat_pivot.rotation = _hat_pivot.rotation.lerp(_hat_base_rot, 10.0 * delta)
			if _stumble_timer <= 0.0:
				if _hat_pivot != null:
					_hat_pivot.position = _hat_base_pos
					_hat_pivot.rotation = _hat_base_rot
				if _torso != null:
					_torso.rotation.x = 0.0
				if _arm_r != null:
					_arm_r.rotation.x = 0.0
		_animate_idle(delta, 0.0)
		return

	if _clumsy_hop_timer > 0.0:
		_clumsy_hop_timer = maxf(0.0, _clumsy_hop_timer - delta)
		if _arm_l != null:
			_arm_l.rotation.z = 0.55 + sin(_anim_phase * 18.0) * 0.35
		if _arm_r != null:
			_arm_r.rotation.z = -0.55 - sin(_anim_phase * 18.0) * 0.35
		_enforce_minimum_separation()

	if _yield_cooldown > 0.0:
		_yield_cooldown = maxf(0.0, _yield_cooldown - delta)
	if _yield_timer > 0.0:
		_yield_timer = maxf(0.0, _yield_timer - delta)
		_current_vel = Vector3.ZERO
		_animate_idle(delta, 0.25)
		if _head_pivot != null:
			_head_pivot.rotation.x = sin((0.40 - _yield_timer) * 14.0) * 0.22
		return

	# NPC LOD: hide non-critical thought bubbles on far NPCs
	if _bubble != null and _bubble.visible and rumor_state != RumorState.TALKING_HUDDLE and rumor_state != RumorState.LISTENING_HUDDLE:
		if is_far_lod():
			_bubble.visible = false

	match rumor_state:
		RumorState.UNAWARE:
			_process_daily_routine(delta)
		RumorState.READING_FLYER:
			_process_reading_flyer(delta)
		RumorState.SHOCKED:
			_state_timer -= delta
			_animate_idle(delta, 0.4)
			if _state_timer <= 0.0:
				if is_mayor:
					rumor_state = RumorState.MAYOR_MELTDOWN
				else:
					rumor_state = RumorState.SEEKING_FRIEND
					_state_watchdog = 12.0
					_claim_next_friend()
		RumorState.SEEKING_FRIEND:
			_process_seeking_friend(delta)
		RumorState.TALKING_HUDDLE:
			_process_talking_huddle(delta)
		RumorState.LISTENING_HUDDLE:
			_process_listening_huddle(delta)
		RumorState.PANIC_RUNNING:
			_process_panic_running(delta)
		RumorState.MAYOR_MELTDOWN:
			_process_mayor_meltdown(delta)


func exit_active_state() -> void:
	if _talk_dots_holder != null:
		_talk_dots_holder.visible = false
	if _spread_target != null and is_instance_valid(_spread_target):
		if _spread_target._incoming_talker == self:
			_spread_target._incoming_talker = null
		if _spread_target.reserved_by_id == get_instance_id():
			_spread_target.reserved_by_id = -1
	_spread_target = null
	if _huddle_partner != null and is_instance_valid(_huddle_partner):
		if _huddle_partner._incoming_talker == self:
			_huddle_partner._incoming_talker = null
		if _huddle_partner.reserved_by_id == get_instance_id():
			_huddle_partner.reserved_by_id = -1
		if _huddle_partner._huddle_partner == self:
			_huddle_partner._huddle_partner = null
		if _huddle_partner.rumor_state == RumorState.LISTENING_HUDDLE:
			_huddle_partner.rumor_state = RumorState.UNAWARE
	_huddle_partner = null
	_incoming_talker = null
	reserved_by_id = -1
	_state_watchdog = 0.0
	_has_claimed_slot = false
	StandingSlotRegistry.release_slot(get_instance_id())


func _claim_next_friend() -> bool:
	_spread_target = _find_nearest_unclaimed_friend()
	if _spread_target == null:
		_enter_buzzing_town_hall()
		return false
	_spread_target._incoming_talker = self
	_spread_target.reserved_by_id = get_instance_id()
	return true


func _process_daily_routine(delta: float) -> void:
	if _swoop_startle_timer > 0.0:
		_swoop_startle_timer = maxf(0.0, _swoop_startle_timer - delta)

	# 1. Notice & walk to landed Newsstand Flyer
	if _has_flyer_target:
		if _role_cue_lbl != null:
			_role_cue_lbl.visible = false
		var fdist: float = global_position.distance_to(_flyer_target_pos)
		if fdist <= 1.35:
			_has_flyer_target = false
			rumor_state = RumorState.READING_FLYER
			_flyer_read_timer = 1.05
			if _bubble != null:
				_bubble.pop_line("READING...", 1.0)
			return
		var hop_f: Vector3 = CityWaypointGraph.get_next_waypoint_pos(global_position, _flyer_target_pos)
		_steer_with_avoidance(hop_f, 3.6, delta)
		_animate_walk(delta, 3.8)
		_check_unstuck(delta)
		return

	# 1.5 Officer Pursuit (Non-violent comedic chase!)
	if archetype == "officer" and is_pursuing_player and not is_infected:
		_process_officer_pursuit(delta)
		return

	# 1.6 Distracted by [C] Taunt Chirp
	if archetype == "officer" and _chirp_distract_timer > 0.0 and not is_infected:
		_chirp_distract_timer -= delta
		_face_target(_chirp_distract_pos, delta)
		_animate_idle(delta, 0.4)
		return

	# 2. Officer Shush Intercept (with 3.5s warning ring over active talk huddles / panickers)
	if archetype == "officer" and shush_patrol_enabled and _shush_calms_left > 0:
		_shush_cooldown = maxf(0.0, _shush_cooldown - delta)
		if _shush_target == null or not is_instance_valid(_shush_target) or not _is_shushable(_shush_target):
			_shush_target = _find_nearest_shush_target()
			_shush_warn_timer = 0.0

		if _shush_target != null and _shush_cooldown <= 0.0:
			if _role_cue_lbl != null:
				_role_cue_lbl.text = "SHUSH!"
				_role_cue_lbl.modulate = Color(0.38, 0.80, 1.0, 1.0)
				_role_cue_lbl.outline_modulate = Color(0.094, 0.141, 0.212, 1.0)
				_role_cue_lbl.visible = true

			var s_dist: float = global_position.distance_to(_shush_target.global_position)
			if s_dist <= 3.6:
				_face_target(_shush_target.global_position, delta)
				_animate_idle(delta, 0.2)
				_shush_warn_timer += delta
				if _shush_warn_mesh != null and _shush_warn_mat != null:
					_shush_warn_mesh.visible = true
					_shush_warn_mat.set_shader_parameter("progress", clampf(_shush_warn_timer / SHUSH_WARN_DURATION, 0.0, 1.0))
				if _shush_warn_timer >= SHUSH_WARN_DURATION:
					_execute_officer_shush()
				return
			else:
				_shush_warn_timer = maxf(0.0, _shush_warn_timer - delta * 2.0)
				if _shush_warn_mesh != null:
					_shush_warn_mesh.visible = _shush_warn_timer > 0.05
				var shush_dest: Vector3 = CityWaypointGraph.get_next_waypoint_pos(global_position, _shush_target.global_position)
				_steer_with_avoidance(shush_dest, 3.65, delta)
				_animate_walk(delta, 3.9)
				_check_unstuck(delta)
				return
	else:
		if _shush_warn_mesh != null:
			_shush_warn_mesh.visible = false
		if _role_cue_lbl != null and rumor_state == RumorState.UNAWARE:
			_role_cue_lbl.visible = false

	# 3. Clock Tower Bell Lure (curious migration toward Plaza/Town Hall!)
	if _bell_lure_timer > 0.0:
		_bell_lure_timer -= delta
		if global_position.distance_to(_bell_lure_pos) > 3.2:
			var lure_hop: Vector3 = CityWaypointGraph.get_next_waypoint_pos(global_position, _bell_lure_pos)
			_steer_with_avoidance(lure_hop, 3.3, delta)
			_animate_walk(delta, 3.5)
			_check_unstuck(delta)
			return

	# 4. Normal Named Daily Schedules
	match routine:
		Routine.SIDEWALK_COMMUTER:
			if waypoints.size() >= 2:
				if _pause_timer > 0.0 and _swoop_startle_timer <= 0.0:
					_pause_timer -= delta
					if _has_claimed_slot and _active_slot_facing.length_squared() > 0.01:
						var syaw: float = atan2(-_active_slot_facing.x, -_active_slot_facing.z)
						rotation.y = lerp_angle(rotation.y, syaw, minf(1.0, 6.5 * delta))
					_animate_idle(delta, 0.5)
					_enforce_minimum_separation()
					return
				if _has_claimed_slot:
					_has_claimed_slot = false
					StandingSlotRegistry.release_slot(get_instance_id())
				var tgt: Vector3 = waypoints[_wp_index]
				var spd: float = 4.4 if _swoop_startle_timer > 0.0 else 2.55
				if _steer_with_avoidance(tgt, spd, delta):
					_wp_index = (_wp_index + 1) % waypoints.size()
					if _wp_index % 2 == 1 and _swoop_startle_timer <= 0.0:
						var slot: Dictionary = StandingSlotRegistry.claim_nearest_unclaimed(get_instance_id(), global_position, 5.5)
						if not slot.is_empty():
							_has_claimed_slot = true
							global_position = (slot["world_pos"] as Vector3)
							_active_slot_facing = (slot["facing_dir"] as Vector3)
						_pause_timer = randf_range(3.0, 5.5)
				_animate_walk(delta, spd)
				_check_unstuck(delta)
			else:
				_animate_idle(delta, 1.0)

		Routine.BENCH_READER:
			if _duck_timer > 0.0:
				_duck_timer = maxf(0.0, _duck_timer - delta)
				if _head_pivot != null:
					_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, deg_to_rad(32.0), 10.0 * delta)
				if _arm_r != null:
					_arm_r.rotation.x = lerpf(_arm_r.rotation.x, deg_to_rad(-88.0), 10.0 * delta)
			else:
				if _head_pivot != null:
					_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, sin(_anim_phase * 1.1) * 0.12 + 0.14, 6.0 * delta)
				if _arm_r != null:
					_arm_r.rotation.x = lerpf(_arm_r.rotation.x, deg_to_rad(-55.0) + sin(_anim_phase * 1.8) * 0.05, 6.0 * delta)

		Routine.CHATTER:
			rotation.y = lerp_angle(rotation.y, home_facing_yaw, 5.0 * delta)
			if _arm_r != null:
				_arm_r.rotation.x = sin(_anim_phase * 4.2) * 0.32 - 0.32
			if _arm_l != null:
				_arm_l.rotation.x = -sin(_anim_phase * 4.2) * 0.24 - 0.22
			if _head_pivot != null:
				_head_pivot.rotation.y = sin(_anim_phase * 2.0) * 0.22
			if _torso != null:
				_torso.rotation.y = sin(_anim_phase * 2.0) * 0.08

		Routine.SHOPKEEPER:
			rotation.y = lerp_angle(rotation.y, home_facing_yaw, 5.0 * delta)
			if _arm_r != null:
				_arm_r.rotation.x = sin(_anim_phase * 3.6) * 0.40 - 0.42
			if _arm_l != null:
				_arm_l.rotation.x = cos(_anim_phase * 2.4) * 0.16 - 0.15
			if _torso != null:
				_torso.rotation.z = sin(_anim_phase * 2.2) * 0.05

		Routine.MAYOR:
			rotation.y = lerp_angle(rotation.y, home_facing_yaw, 5.0 * delta)
			if _arm_r != null:
				_arm_r.rotation.x = sin(_anim_phase * 4.8) * 0.50 - 0.60
			if _arm_l != null:
				_arm_l.rotation.x = cos(_anim_phase * 3.8) * 0.38 - 0.42
			if _head_pivot != null:
				_head_pivot.rotation.y = sin(_anim_phase * 1.8) * 0.26
			if _torso != null:
				_torso.rotation.y = sin(_anim_phase * 1.8) * 0.10


func _process_reading_flyer(delta: float) -> void:
	_flyer_read_timer -= delta
	_state_watchdog -= delta
	if _head_pivot != null:
		_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, 0.35, 8.0 * delta)
	if _arm_r != null:
		_arm_r.rotation.x = lerpf(_arm_r.rotation.x, -0.75, 8.0 * delta)
	if _flyer_read_timer <= 0.0 or _state_watchdog <= -1.0:
		if _head_pivot != null:
			_head_pivot.rotation.x = 0.0
		reserved_by_id = -1
		catch_rumor(false)
		flyer_read_completed.emit(self)


func _process_seeking_friend(delta: float) -> void:
	if _journalist_newsstand_rush and archetype == "journalist":
		var ndist: float = global_position.distance_to(_journalist_newsstand_pos)
		if ndist <= 2.4:
			_journalist_newsstand_rush = false
			if _bubble != null:
				_bubble.pop_line("STOP THE PRESSES!", 3.0)
			journalist_reached_newsstand.emit(self)
		else:
			var nhop: Vector3 = CityWaypointGraph.get_next_waypoint_pos(global_position, _journalist_newsstand_pos)
			_steer_with_avoidance(nhop, 4.6, delta)
			_animate_walk(delta, 4.8, true)
			_check_unstuck(delta)
			return

	if _spreads_remaining <= 0:
		exit_active_state()
		_enter_buzzing_town_hall()
		return

	_state_watchdog -= delta
	if _state_watchdog <= 0.0:
		exit_active_state()
		if _spreads_remaining > 0:
			_state_watchdog = 12.0
			if not _claim_next_friend():
				return
		else:
			_enter_buzzing_town_hall()
			return

	if _spread_target == null or not is_instance_valid(_spread_target) or _spread_target.is_infected or _spread_target.rumor_state != RumorState.UNAWARE:
		exit_active_state()
		_state_watchdog = 12.0
		if not _claim_next_friend():
			return

	if _role_cue_lbl != null:
		_role_cue_lbl.text = "💬"
		_role_cue_lbl.modulate = Color(1.0, 0.72, 0.22, 1.0)
		_role_cue_lbl.outline_modulate = Color(0.094, 0.141, 0.212, 1.0)
		_role_cue_lbl.visible = true

	var dist: float = global_position.distance_to(_spread_target.global_position)
	if dist >= 1.50 and dist <= 1.85 and _spread_cooldown <= 0.0:
		_begin_talk_huddle(_spread_target)
		var am_hud: Node = get_node_or_null("/root/AudioManager")
		if am_hud != null and am_hud.has_method("play_voice_babble"):
			am_hud.call("play_voice_babble", "citizen_huddle")
	elif dist < 1.50:
		var push_away: Vector3 = (global_position - _spread_target.global_position)
		push_away.y = 0.0
		if push_away.length_squared() > 0.001:
			var sep_step: Vector3 = push_away.normalized() * 1.65
			_steer_with_avoidance(global_position + sep_step, 3.0, delta)
	else:
		var run_spd: float = 3.9 * _perfect_speed_mult * global_buzz_speed_mult
		if archetype == "grandma":
			run_spd *= 1.48
		var hop_dest: Vector3 = CityWaypointGraph.get_next_waypoint_pos(global_position, _spread_target.global_position)
		_steer_with_avoidance(hop_dest, run_spd, delta)
		_animate_walk(delta, run_spd * 1.15, archetype == "grandma")
		_check_unstuck(delta)


func _begin_talk_huddle(listener: BusyCitizen) -> void:
	rumor_state = RumorState.TALKING_HUDDLE
	_state_watchdog = 2.40
	_huddle_partner = listener
	_huddle_elapsed = 0.0
	_huddle_stage = 0
	listener.enter_listening_huddle(self)
	if _bubble != null:
		_bubble.pop_line("Pardon me, brief update—", 0.75)


func enter_listening_huddle(speaker: BusyCitizen) -> void:
	rumor_state = RumorState.LISTENING_HUDDLE
	_state_watchdog = 2.40
	_huddle_partner = speaker
	_incoming_talker = speaker
	reserved_by_id = speaker.get_instance_id()
	if routine == Routine.BENCH_READER:
		_apply_seated_pose(false)
		if standup_street_offset.length_squared() > 0.01:
			global_position += standup_street_offset


func _process_talking_huddle(delta: float) -> void:
	_state_watchdog -= delta
	if _huddle_partner == null or not is_instance_valid(_huddle_partner) or _huddle_partner.rumor_state != RumorState.LISTENING_HUDDLE or _state_watchdog <= 0.0:
		_abort_huddle()
		return

	_face_target(_huddle_partner.global_position, delta)
	_huddle_elapsed += delta
	_current_vel = Vector3.ZERO

	# Maintain crisp 1.55m-1.85m face-to-face personal spacing during huddle
	var sep_v: Vector3 = global_position - _huddle_partner.global_position
	sep_v.y = 0.0
	var sep_d: float = sep_v.length()
	if sep_d > 0.05 and sep_d < 1.55:
		var n_sep: Vector3 = sep_v / sep_d
		global_position += n_sep * ((1.58 - sep_d) * minf(1.0, 6.0 * delta))

	# Alternating talk gestures + head nods
	if _leg_l != null:
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, 10.0 * delta)
	if _leg_r != null:
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, 10.0 * delta)
	if _arm_r != null:
		_arm_r.rotation.x = -0.65 + sin(_anim_phase * 11.0) * 0.38
	if _arm_l != null:
		_arm_l.rotation.x = -0.45 + cos(_anim_phase * 11.0) * 0.30
	if _head_pivot != null:
		_head_pivot.rotation.x = sin(_anim_phase * 9.0) * 0.14

	# Visible 3-dot mouth-to-mouth whisper link!
	if _talk_dots_holder != null:
		_talk_dots_holder.visible = true
		var mouth_a: Vector3 = global_position + Vector3(0.0, 1.48, 0.0)
		var mouth_b: Vector3 = _huddle_partner.global_position + Vector3(0.0, 1.48, 0.0)
		for i: int in range(_talk_dots.size()):
			var lt: float = fmod(_huddle_elapsed * 1.4 + float(i) * 0.33, 1.0)
			var p: Vector3 = mouth_a.lerp(mouth_b, lt)
			p.y += sin(lt * PI) * 0.18
			_talk_dots[i].global_position = p

	if _huddle_stage == 0 and _huddle_elapsed >= 0.60:
		_huddle_stage = 1
		if _huddle_partner._bubble != null:
			_huddle_partner._bubble.pop_line("...", 0.7)
	elif _huddle_stage == 1 and _huddle_elapsed >= 1.15:
		_huddle_stage = 2
		if _huddle_partner._bubble != null:
			_huddle_partner._bubble.pop_line("wait—WHAT?!", 0.7)

	var target_huddle_dur: float = 1.05 if archetype == "grandma" else TALK_HUDDLE_DURATION
	if _huddle_elapsed >= target_huddle_dur:
		var listener: BusyCitizen = _huddle_partner
		_huddle_partner = null
		_spread_target = null
		if _talk_dots_holder != null:
			_talk_dots_holder.visible = false
		listener._incoming_talker = null
		listener.reserved_by_id = -1
		listener._huddle_partner = null
		listener.catch_rumor(false, _perfect_speed_mult > 1.05)
		gossip_huddle_completed.emit(self, listener)
		_spreads_remaining -= 1
		_spread_cooldown = 1.1
		if _spreads_remaining > 0:
			rumor_state = RumorState.SEEKING_FRIEND
			_state_watchdog = 12.0
		else:
			_enter_buzzing_town_hall()


func _process_listening_huddle(delta: float) -> void:
	_state_watchdog -= delta
	if _huddle_partner == null or not is_instance_valid(_huddle_partner) or _huddle_partner.rumor_state != RumorState.TALKING_HUDDLE or _state_watchdog <= 0.0:
		_incoming_talker = null
		reserved_by_id = -1
		_huddle_partner = null
		rumor_state = RumorState.UNAWARE
		return
	_face_target(_huddle_partner.global_position, delta)
	_animate_idle(delta, 0.3)
	if _head_pivot != null:
		_head_pivot.rotation.x = sin(_anim_phase * 7.0) * 0.12


func _abort_huddle() -> void:
	exit_active_state()
	if is_infected:
		if _spreads_remaining > 0:
			rumor_state = RumorState.SEEKING_FRIEND
			_state_watchdog = 12.0
		else:
			_enter_buzzing_town_hall()


func _enter_buzzing_town_hall() -> void:
	rumor_state = RumorState.PANIC_RUNNING
	if _role_cue_lbl != null:
		_role_cue_lbl.visible = false
	if _talk_dots_holder != null:
		_talk_dots_holder.visible = false


func _process_panic_running(delta: float) -> void:
	_panic_bubble_timer -= delta
	if _panic_bubble_timer <= 0.0:
		_panic_bubble_timer = 3.6 + randf() * 3.0
		if _bubble != null:
			_bubble.pop_line(_pick_rumor_line("panic_shout", 3), 2.4)

	var d2: float = global_position.distance_squared_to(_panic_goal)
	if d2 < 2.5:
		_panic_goal = TOWN_HALL_TARGETS[randi() % TOWN_HALL_TARGETS.size()]
	var spd: float = 4.2 * _perfect_speed_mult * global_buzz_speed_mult
	var hop_dest: Vector3 = CityWaypointGraph.get_next_waypoint_pos(global_position, _panic_goal)
	_steer_with_avoidance(hop_dest, spd, delta)
	_animate_walk(delta, spd * 1.15, true)
	_check_unstuck(delta)


func _process_mayor_meltdown(delta: float) -> void:
	_meltdown_angle += delta * 1.95
	var target_pos := Vector3(
		_meltdown_center.x + cos(_meltdown_angle) * 5.2,
		_meltdown_center.y,
		_meltdown_center.z + sin(_meltdown_angle * 1.4) * 3.4
	)
	_steer_with_avoidance(target_pos, 5.4, delta)
	_animate_walk(delta, 6.0, true)


func _is_shushable(c: BusyCitizen) -> bool:
	if c == self or c.is_mayor or c.archetype == "officer":
		return false
	return c.rumor_state == RumorState.TALKING_HUDDLE or c.rumor_state == RumorState.SEEKING_FRIEND


func _find_nearest_shush_target() -> BusyCitizen:
	var best: BusyCitizen = null
	var best_d2: float = 28.0 * 28.0
	for c: BusyCitizen in _all_citizens:
		if not is_instance_valid(c) or not _is_shushable(c):
			continue
		var d2: float = global_position.distance_squared_to(c.global_position)
		if c.rumor_state == RumorState.TALKING_HUDDLE:
			d2 *= 0.45
		if d2 < best_d2:
			best_d2 = d2
			best = c
	return best


func _execute_officer_shush() -> void:
	_shush_warn_timer = 0.0
	if _shush_warn_mesh != null:
		_shush_warn_mesh.visible = false
	if _role_cue_lbl != null:
		_role_cue_lbl.visible = false
	if _bubble != null:
		_bubble.pop_line("CALM DOWN!", 2.2)

	if _shush_target != null and is_instance_valid(_shush_target):
		var tgt: BusyCitizen = _shush_target
		if tgt.rumor_state == RumorState.TALKING_HUDDLE and tgt._huddle_partner != null and is_instance_valid(tgt._huddle_partner):
			var partner: BusyCitizen = tgt._huddle_partner
			tgt._abort_huddle()
			partner.calm_down_from_officer()
		tgt.calm_down_from_officer()

	_shush_calms_left -= 1
	_shush_cooldown = 6.5
	_shush_target = null


func calm_down_from_officer() -> void:
	if is_mayor:
		return
	if rumor_state == RumorState.TALKING_HUDDLE or rumor_state == RumorState.LISTENING_HUDDLE or rumor_state == RumorState.SEEKING_FRIEND:
		exit_active_state()
	if not is_infected:
		rumor_state = RumorState.UNAWARE
		return
	is_infected = false
	rumor_state = RumorState.UNAWARE
	_spread_target = null
	_incoming_talker = null
	reserved_by_id = -1
	_huddle_partner = null
	if _role_cue_lbl != null:
		_role_cue_lbl.visible = false
	if _talk_dots_holder != null:
		_talk_dots_holder.visible = false
	if _sweatdrop != null:
		_sweatdrop.visible = false
	if _bubble != null:
		_bubble.pop_line("Filing that away quietly.", 1.8)
	citizen_calmed.emit(self)


func _find_nearest_unclaimed_friend() -> BusyCitizen:
	var best: BusyCitizen = null
	var best_d2: float = 160.0 * 160.0
	for c: BusyCitizen in _all_citizens:
		if c == self or not is_instance_valid(c):
			continue
		if c.rumor_state != RumorState.UNAWARE or c.is_infected or c.is_mayor:
			continue
		if c.reserved_by_id != -1 and c.reserved_by_id != get_instance_id():
			continue
		if c._incoming_talker != null and is_instance_valid(c._incoming_talker) and c._incoming_talker != self:
			continue
		var d2: float = global_position.distance_squared_to(c.global_position)
		if d2 < best_d2:
			best_d2 = d2
			best = c
	return best


func catch_rumor(direct_drop: bool = false, perfect_boost: bool = false) -> void:
	if perfect_boost:
		_perfect_speed_mult = 1.30
	if is_infected:
		if direct_drop and _bubble != null:
			_bubble.pop_line(_pick_rumor_line("drop_reaction", 0), 2.8)
		return

	exit_active_state()
	is_infected = true
	_has_flyer_target = false
	_bell_lure_timer = 0.0
	_incoming_talker = null
	reserved_by_id = -1
	_shush_warn_timer = 0.0
	if _shush_warn_mesh != null:
		_shush_warn_mesh.visible = false
	if _role_cue_lbl != null:
		_role_cue_lbl.visible = false

	if routine == Routine.BENCH_READER:
		_apply_seated_pose(false)
		if standup_street_offset.length_squared() > 0.01:
			global_position += standup_street_offset
		else:
			global_position = CityWaypointGraph.get_node_pos(CityWaypointGraph.find_nearest_node(global_position))

	_state_timer = 0.72
	_spreads_remaining = (3 if direct_drop else 2) + (1 if perfect_boost else 0)
	_last_progress_pos = global_position
	_stuck_check_timer = 0.0
	if _sweatdrop != null:
		_sweatdrop.visible = true

	if is_mayor:
		rumor_state = RumorState.SHOCKED
		_state_timer = 0.85
		_pop_mayor_hat()
		if _bubble != null:
			_bubble.pop_line("I AM NOT AN ALIEN!!", 5.0)
		if _sweatdrop != null:
			_sweatdrop.scale = Vector3(1.55, 1.55, 1.55)
		var am_me: Node = get_node_or_null("/root/AudioManager")
		if am_me != null and am_me.has_method("play_voice_babble"):
			am_me.call("play_voice_babble", "mayor_exposed")
		mayor_panicked.emit(self)
	elif archetype == "officer" and direct_drop:
		is_pursuing_player = false
		if _sight_cone_mesh != null:
			_sight_cone_mesh.visible = false
		rumor_state = RumorState.SHOCKED
		_state_timer = 0.65
		if _bubble != null:
			_bubble.pop_line("OH NO, HE IS AN ALIEN!!", 3.5)
		officer_hijacked.emit(self)
	elif archetype == "tourist":
		rumor_state = RumorState.SHOCKED
		_trigger_tourist_camera_flash()
		if _bubble != null:
			_bubble.pop_line("OH! POSTCARD MATERIAL!", 3.2)
		tourist_photo_viral.emit(self)
	elif archetype == "journalist":
		rumor_state = RumorState.SHOCKED
		_journalist_newsstand_rush = true
		if _bubble != null:
			_bubble.pop_line("SOURCES SAY: ALIEN.", 3.4)
	elif archetype == "grandma":
		rumor_state = RumorState.SHOCKED
		_spreads_remaining = 3
		if _bubble != null:
			_bubble.pop_line("WAIT TILL MARTHA HEARS!", 3.2)
	else:
		rumor_state = RumorState.SHOCKED
		if direct_drop and randf() < 0.16:
			_clumsy_hop_timer = 0.65
			if _bubble != null:
				_bubble.pop_line("Oops, pardon!", 2.4)
		elif _bubble != null:
			_bubble.pop_line(_pick_rumor_line("huddle_whisper", 1), 3.0)
		if direct_drop:
			var am_cd: Node = get_node_or_null("/root/AudioManager")
			if am_cd != null and am_cd.has_method("play_voice_babble"):
				var v_role: String = archetype if archetype in ["baker", "grandma", "florist", "tourist", "journalist", "waiter"] else "citizen_drop"
				am_cd.call("play_voice_babble", v_role)

	if archetype == "baker" and direct_drop:
		_play_baker_baguette_juggle()

	_play_shock_hop()
	_enforce_minimum_separation()
	infected.emit(self)


func _play_baker_baguette_juggle() -> void:
	if _arm_r != null:
		var b_tw: Tween = create_tween()
		b_tw.tween_property(_arm_r, "rotation:x", -1.45, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		b_tw.tween_property(_arm_r, "rotation:x", -0.25, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func react_to_swoop(in_reverse_window: bool = false) -> void:
	if archetype == "officer" and not is_infected:
		if is_in_shush_warning_window() or in_reverse_window:
			_shush_warn_timer = 0.0
			if _shush_warn_mesh != null:
				_shush_warn_mesh.visible = false
			if _role_cue_lbl != null:
				_role_cue_lbl.visible = false
			if in_reverse_window:
				catch_rumor(true, true)
				return
			_stumble_timer = 1.8
			_shush_target = null
			_shush_cooldown = 4.5
			if _bubble != null:
				_bubble.pop_line("Whoa—excuse me!", 2.0)
			officer_bumped.emit(self)
			return
		# Officer startled off-guard: heel-skid + cap adjustment with quiet dignity
		_stumble_timer = 1.5
		if _bubble != null:
			_bubble.pop_line("Whoa—excuse me!", 2.0)
		return

	if routine == Routine.BENCH_READER and rumor_state == RumorState.UNAWARE:
		_duck_timer = 2.0
		if _bubble != null:
			_bubble.pop_line("Unsolicited breeze.", 1.8)
		return

	if archetype == "journalist" and not is_infected:
		if _bubble != null:
			_bubble.pop_line("Unverified flapping. Next!", 2.0)
		_play_shock_hop()
		return

	if archetype == "waiter":
		_waiter_wobble_timer = 1.4
		if _sweatdrop != null:
			_sweatdrop.visible = true
		if _bubble != null:
			_bubble.pop_line("WHOA—THE CROISSANTS!", 2.2)
		_play_shock_hop()
		return

	if archetype == "baker":
		_play_baker_baguette_juggle()

	# Check nearby SlipperyEdgeZone by Koi Pond for hilarious slip-and-rescue!
	if not is_mayor and archetype != "officer" and _slip_pond_timer <= 0.0:
		var now_slip: int = Time.get_ticks_msec()
		if now_slip - _slip_global_cooldown_msec > 20000:
			var decor: PlazaDecor = get_parent().get_node_or_null("Environment/TownDecor") as PlazaDecor if get_parent() != null else null
			if decor != null and decor.is_near_slippery_pond_edge(global_position):
				_slip_global_cooldown_msec = now_slip
				_trigger_pond_slip(decor.get_pond_center())
				return

	_swoop_startle_timer = 2.6
	_pause_timer = 0.0
	if randf() < 0.18:
		_clumsy_hop_timer = 0.60
		if _sweatdrop != null:
			_sweatdrop.visible = true
		if _bubble != null and not is_mayor:
			_bubble.pop_line("Oops, pardon!", 2.0)
	elif _bubble != null:
		_bubble.pop_line("Unscheduled aviation." if not is_mayor else "I have a scheduled briefing.", 2.0)
	_play_shock_hop()
	_enforce_minimum_separation()


func _pop_mayor_hat() -> void:
	if _hat_pivot == null:
		return
	var tw := create_tween()
	tw.tween_property(_hat_pivot, "position", _hat_base_pos + Vector3(0.15, 1.35, -0.10), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_hat_pivot, "rotation", Vector3(0.45, TAU, -1.2), 0.28)
	tw.tween_property(_hat_pivot, "position", _hat_base_pos + Vector3(0.03, 0.02, -0.02), 0.36).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_hat_pivot, "rotation", _hat_base_rot + Vector3(0.18, 0.25, -0.28), 0.36)


func _play_shock_hop() -> void:
	var tw := create_tween()
	tw.tween_property(_rig, "position:y", 0.52, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_rig, "scale", Vector3(0.9, 1.18, 0.9), 0.13)
	tw.tween_property(_rig, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_rig, "scale", Vector3.ONE, 0.15)


func _enforce_minimum_separation() -> void:
	if _in_finale_dance or routine == Routine.BENCH_READER:
		return
	var min_d2: float = MIN_HARD_SEPARATION * MIN_HARD_SEPARATION
	for other: BusyCitizen in _all_citizens:
		if other == self or not is_instance_valid(other) or other.routine == Routine.BENCH_READER:
			continue
		var ox: float = global_position.x - other.global_position.x
		var oz: float = global_position.z - other.global_position.z
		var od2: float = ox * ox + oz * oz
		if od2 <= 0.0001:
			var ang: float = float(get_instance_id() % 360) * 0.01745
			global_position.x += cos(ang) * 0.55
			global_position.z += sin(ang) * 0.55
		elif od2 < min_d2:
			var od: float = sqrt(od2)
			var push: float = (MIN_HARD_SEPARATION - od) * 0.55
			global_position.x += (ox / od) * push
			global_position.z += (oz / od) * push


func get_debug_target_pos() -> Vector3:
	return _debug_target_pos


func is_far_lod() -> bool:
	var vp: Viewport = get_viewport()
	if vp == null:
		return false
	var cam: Camera3D = vp.get_camera_3d()
	if cam == null:
		return false
	return cam.global_position.distance_squared_to(global_position) > (36.0 * 36.0)


func is_pos_in_sight_cone(world_pos: Vector3) -> bool:
	if archetype != "officer" or is_infected or _officer_tripped_timer > 0.0:
		return false
	if is_far_lod():
		return false
	return VisionRadar3D.can_see_target_throttled(self, world_pos, 10.5, 100.0, 100)


func start_officer_pursuit(player_pos: Vector3) -> void:
	if archetype != "officer" or is_infected or _pursuit_cooldown > 0.0 or _officer_tripped_timer > 0.0:
		return
	if not VisionRadar3D.can_see_target(self, player_pos, 10.5, 100.0, 1.50, 0.65):
		return
	if not is_pursuing_player:
		is_pursuing_player = true
		_pursuit_lost_timer = 0.0
		_shush_target = null
		_shush_warn_timer = 0.0
		if _shush_warn_mesh != null:
			_shush_warn_mesh.visible = false
		var now_ms: int = Time.get_ticks_msec()
		if (now_ms - global_whistle_cooldown_msec) >= 8000 and (now_ms - _officer_whistle_cd_msec) >= 8000:
			global_whistle_cooldown_msec = now_ms
			_officer_whistle_cd_msec = now_ms
			whistle_count_total += 1
			_spawn_whistle_ring_fx()
			var am: Node = get_node_or_null("/root/AudioManager")
			if am != null and am.has_method("play_officer_whistle"):
				am.call("play_officer_whistle")
			if am != null and am.has_method("play_voice_babble"):
				am.call("play_voice_babble", "officer_hey")
			var hm: Node = get_node_or_null("/root/HapticsManager")
			if hm != null and hm.has_method("on_officer_spot"):
				hm.call("on_officer_spot")
		if _bubble != null:
			var lines: PackedStringArray = ["HOLD IT, MENACE!", "UNLICENSED AEROBICS!", "STOP! OFFICIAL STICK!", "DROP THE MEMO!"]
			_bubble.pop_line(lines[randi() % lines.size()], 2.8)
	_pursuit_target_pos = player_pos


func step_aside_for_car(car_pos: Vector3) -> void:
	if is_mayor or _car_dodge_timer > 0.0:
		return
	var away: Vector3 = global_position - car_pos
	away.y = 0.0
	if away.length_squared() < 0.01:
		away = Vector3.RIGHT
	_car_dodge_dir = away.normalized()
	_car_dodge_timer = 0.75
	if _bubble != null:
		_bubble.pop_line("Coming through!!", 1.5)


func _trigger_pond_slip(pond_c: Vector3) -> void:
	_slip_pond_timer = 4.4
	_slip_stage = 0
	_slip_home_rim = global_position
	if _bubble != null:
		_bubble.pop_line("WHOA—COLD!!", 2.6)
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_splash_plop"):
		am.call("play_splash_plop")
	if am != null and am.has_method("play_voice_babble"):
		am.call("play_voice_babble", "citizen_slip")
	var hm_sl: Node = get_node_or_null("/root/HapticsManager")
	if hm_sl != null and hm_sl.has_method("on_pond_splash"):
		hm_sl.call("on_pond_splash", false)
	WaterSplashVFX.spawn_splash(get_parent(), pond_c + Vector3(2.2, 0.0, 0.0), 1.05, true)
	# Summon 1 conscious nearby citizen inside VisionRadar3D to rescue!
	for other: BusyCitizen in _all_citizens:
		if other == self or not is_instance_valid(other) or other.is_mayor or other._rescue_target != null or other._slip_pond_timer > 0.0:
			continue
		if VisionRadar3D.can_see_target(other, global_position, 13.5, 160.0):
			other.assign_pond_rescue(self, _slip_home_rim + Vector3(0.0, 0.0, 1.35))
			break


func assign_pond_rescue(slipped_friend: BusyCitizen, dry_rim_pos: Vector3) -> void:
	_rescue_target = slipped_friend
	_rescue_timer = 4.6
	_slip_home_rim = dry_rim_pos
	if _bubble != null:
		_bubble.pop_line("Hold on, I've got you!", 2.4)
	var am_r: Node = get_node_or_null("/root/AudioManager")
	if am_r != null and am_r.has_method("play_voice_babble"):
		am_r.call("play_voice_babble", "citizen_rescue")


func _process_pond_slip(delta: float) -> void:
	_slip_pond_timer -= delta
	if _slip_pond_timer > 3.4:
		# Goofy slip-flail into shallow rim water
		_rig.rotation.x = deg_to_rad(-28.0)
		_rig.position.y = sin((4.4 - _slip_pond_timer) * 6.0) * 0.12 - 0.35
		if _arm_l != null:
			_arm_l.rotation.z = 0.8 + sin(_anim_phase * 20.0) * 0.5
		if _arm_r != null:
			_arm_r.rotation.z = -0.8 - sin(_anim_phase * 20.0) * 0.5
	elif _slip_pond_timer > 0.8:
		# Treading water clutching rim + anime sweatdrop
		_rig.rotation.x = 0.0
		_rig.position.y = -0.45 + sin(_anim_phase * 5.0) * 0.05
		if _sweatdrop != null:
			_sweatdrop.visible = true
	else:
		# Pulled back onto cobblestone shaking off droplets!
		_rig.position.y = lerpf(_rig.position.y, 0.0, minf(1.0, delta * 8.0))
		_rig.rotation.z = sin(_anim_phase * 28.0) * 0.18
		if _slip_stage == 0:
			_slip_stage = 1
			if _bubble != null:
				_bubble.pop_line("My favorite socks!", 2.6)
	if _slip_pond_timer <= 0.0:
		_rig.position.y = 0.0
		_rig.rotation = Vector3.ZERO


func _process_pond_rescue(delta: float) -> void:
	_rescue_timer -= delta
	if _rescue_target == null or not is_instance_valid(_rescue_target) or _rescue_timer <= 0.0:
		_rescue_target = null
		_torso.rotation.x = 0.0 if _torso != null else 0.0
		return
	if global_position.distance_to(_slip_home_rim) > 1.4:
		_steer_with_avoidance(_slip_home_rim, 4.0, delta)
		_animate_walk(delta, 4.2, true)
	else:
		_face_target(_rescue_target.global_position, delta)
		if _torso != null:
			_torso.rotation.x = 0.35
		if _arm_r != null:
			_arm_r.rotation.x = -1.45
		_animate_idle(delta, 0.2)


func distract_by_chirp(chirp_pos: Vector3) -> bool:
	if archetype != "officer" or is_infected:
		return false
	is_pursuing_player = false
	_shush_target = null
	_shush_warn_timer = 0.0
	if _shush_warn_mesh != null:
		_shush_warn_mesh.visible = false
	_chirp_distract_timer = 2.6
	_chirp_distract_pos = chirp_pos
	if _bubble != null:
		_bubble.pop_line("Wait—who said that?!", 2.0)
	return true


func _process_officer_pursuit(delta: float) -> void:
	var p_node: Node3D = get_parent().get_node_or_null("PlayerPigeon") as Node3D if get_parent() != null else null
	if p_node != null:
		var alt: float = p_node.global_position.y - global_position.y
		var d_sq: float = global_position.distance_squared_to(p_node.global_position)
		if d_sq <= 3.24 and alt <= 2.4:
			# Comedic faceplant slide! Hero pigeon hops safely, Officer never arrests!
			is_pursuing_player = false
			_pursuit_cooldown = 4.8
			_officer_tripped_timer = 2.4
			_rig.position.y = 0.0
			if _bubble != null:
				_bubble.pop_line("Oof—my dignity!", 2.4)
			var am_oof: Node = get_node_or_null("/root/AudioManager")
			if am_oof != null and am_oof.has_method("play_voice_babble"):
				am_oof.call("play_voice_babble", "officer_oof")
			_spawn_citation_slip()
			officer_tripped_on_player.emit(self)
			return
		if alt <= 4.5 and is_pos_in_sight_cone(p_node.global_position):
			_pursuit_target_pos = p_node.global_position
			_pursuit_lost_timer = 0.0
		else:
			_pursuit_lost_timer += delta
			if _pursuit_lost_timer >= 2.8 or alt > 5.5:
				is_pursuing_player = false
				_pursuit_cooldown = 4.2
				_officer_pant_timer = 2.2
				_rig.position.y = 0.0
				if _hat_pivot != null:
					_hat_pivot.rotation.z = 0.25
				if _bubble != null:
					_bubble.pop_line("Where'd that bird go...", 2.4)
				officer_pursuit_escaped.emit(self)
				return

	# Backup radio call (NO whistle loop!) + vigorous stick waving
	if not _backup_called:
		_backup_called = true
		officer_backup_requested.emit(self, _pursuit_target_pos)

	# Officer hurdles over nearby low benches/planters or wobbles clumsily
	if _hurdle_vault_timer > 0.0:
		_hurdle_vault_timer = maxf(0.0, _hurdle_vault_timer - delta)
		_rig.position.y = sin((_hurdle_vault_timer / 0.45) * PI) * 0.72
	elif _hurdle_wobble_timer > 0.0:
		_hurdle_wobble_timer = maxf(0.0, _hurdle_wobble_timer - delta)
		_rig.rotation.z = sin(_anim_phase * 22.0) * 0.24
	elif (_wall_probe != null and _wall_probe.is_colliding()):
		if randf() < 0.35:
			_hurdle_wobble_timer = 0.65
			if _bubble != null:
				_bubble.pop_line("WHOA—STILL ON DUTY!", 1.8)
		else:
			_hurdle_vault_timer = 0.45

	var hop: Vector3 = CityWaypointGraph.get_next_waypoint_pos(global_position, _pursuit_target_pos)
	_steer_with_avoidance(hop, 4.8, delta)
	_animate_walk(delta, 5.2, true)
	# Wave striped patrol stick high overhead!
	if _arm_r != null:
		_arm_r.rotation.x = -2.25 + sin(_anim_phase * 18.0) * 0.55
		_arm_r.rotation.z = 0.25 + cos(_anim_phase * 16.0) * 0.22
	if _stick_pivot != null:
		_stick_pivot.rotation.z = sin(_anim_phase * 22.0) * 0.42
	if _collar_whistle != null:
		_collar_whistle.position.y = 0.42 if _whistle_fx_timer > 0.75 else 0.38
	_check_unstuck(delta)


func _spawn_whistle_ring_fx() -> void:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.06
	tm.outer_radius = 0.11
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.96, 0.85, 0.30, 0.92)
	tm.material = mat
	ring.mesh = tm
	ring.position = Vector3(0.0, 1.58, -0.35)
	ring.rotation.x = PI * 0.5
	add_child(ring)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(4.5, 4.5, 4.5), 0.45)
	tw.tween_property(ring, "position:y", 2.05, 0.45)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.45)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(ring):
			ring.queue_free()
	)


func _spawn_citation_slip() -> void:
	var slip := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.32, 0.22)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.html("#FFF8E6")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pm.material = mat
	slip.mesh = pm
	slip.position = Vector3(0.0, 1.35, -0.4)
	add_child(slip)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(slip, "position:y", 0.08, 1.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(slip, "rotation:z", 1.8, 1.2)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(slip):
			slip.queue_free()
	)


func _trigger_tourist_camera_flash() -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_camera_shutter"):
		am.call("play_camera_shutter")
	var flash := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.45
	sm.height = 0.90
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.98, 0.85, 0.85)
	sm.material = mat
	flash.mesh = sm
	flash.position = Vector3(0.0, 1.35, -0.45)
	add_child(flash)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(flash, "scale", Vector3(2.8, 2.8, 2.8), 0.24)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.24)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(flash):
			flash.queue_free()
	)


func _steer_with_avoidance(target: Vector3, speed: float, delta: float) -> bool:
	var active_target: Vector3 = target
	if _unstuck_timer > 0.0 and _unstuck_node_idx >= 0:
		_unstuck_timer -= delta
		active_target = CityWaypointGraph.get_node_pos(_unstuck_node_idx)

	# Keep bridge crossings strictly centered on right-hand bridge deck passing lanes
	if active_target.x >= 22.5 and active_target.x <= 36.5 and (absf(active_target.z - (-1.0)) < 3.0 or absf(active_target.z - (-24.0)) < 3.0):
		var going_east: bool = active_target.x > global_position.x
		active_target = CityPathfinding.get_bridge_lane_waypoint(active_target, going_east)

	_debug_target_pos = active_target

	# Query NavigationAgent3D path when baked navmesh is ready
	if _nav_agent != null and NavigationServer3D.map_get_iteration_id(_nav_agent.get_navigation_map()) > 0:
		_nav_repath_timer -= delta
		if _nav_repath_timer <= 0.0 or _nav_target_cached.distance_squared_to(active_target) > 0.45:
			_nav_target_cached = active_target
			_nav_repath_timer = 0.20
			_nav_agent.target_position = active_target
		var next_pt: Vector3 = _nav_agent.get_next_path_position()
		if next_pt.distance_squared_to(global_position) > 0.09:
			active_target = next_pt

	var dx: float = active_target.x - global_position.x
	var dz: float = active_target.z - global_position.z
	var dist_sq: float = dx * dx + dz * dz
	if dist_sq < 0.20:
		if _unstuck_timer > 0.0:
			_unstuck_timer = 0.0
		_current_vel = Vector3.ZERO
		return true

	var dist: float = sqrt(dist_sq)
	var dir_x: float = dx / dist
	var dir_z: float = dz / dist

	if _wall_probe != null and _wall_probe.is_colliding():
		var col_n: Vector3 = _wall_probe.get_collision_normal()
		var tang_x: float = -col_n.z
		var tang_z: float = col_n.x
		if tang_x * dir_x + tang_z * dir_z < 0.0:
			tang_x = -tang_x
			tang_z = -tang_z
		dir_x = (dir_x * 0.25 + tang_x * 0.85 + col_n.x * 0.35)
		dir_z = (dir_z * 0.25 + tang_z * 0.85 + col_n.z * 0.35)
		var dl: float = sqrt(dir_x * dir_x + dir_z * dir_z)
		if dl > 0.001:
			dir_x /= dl
			dir_z /= dl

	# Forward-left / forward-right feeler avoidance around streetlamps & bridge rails
	var right_x: float = -dir_z
	var right_z: float = dir_x
	if _feeler_left != null and _feeler_left.is_colliding():
		dir_x += right_x * 0.65
		dir_z += right_z * 0.65
	if _feeler_right != null and _feeler_right.is_colliding():
		dir_x -= right_x * 0.65
		dir_z -= right_z * 0.65

	# Soft clearance repulsion from registered streetlamps/planters/benches
	for ob: Dictionary in ObstacleRegistry.get_all():
		var ob_dx: float = global_position.x - float(ob["x"])
		var ob_dz: float = global_position.z - float(ob["z"])
		var clear_r: float = float(ob["radius"]) + 0.35
		var ob_d2: float = ob_dx * ob_dx + ob_dz * ob_dz
		if ob_d2 > 0.0001 and ob_d2 < clear_r * clear_r:
			var ob_d: float = sqrt(ob_d2)
			var push_o: float = (clear_r - ob_d) * 3.2
			dir_x += (ob_dx / ob_d) * push_o
			dir_z += (ob_dz / ob_d) * push_o

	var fn_len: float = sqrt(dir_x * dir_x + dir_z * dir_z)
	if fn_len > 0.001:
		dir_x /= fn_len
		dir_z /= fn_len

	var sep_x: float = 0.0
	var sep_z: float = 0.0
	var pass_bias_x: float = 0.0
	var pass_bias_z: float = 0.0
	var p_rad2: float = PERSONAL_SPACE_RADIUS * PERSONAL_SPACE_RADIUS

	for other: BusyCitizen in _all_citizens:
		if other == self or not is_instance_valid(other):
			continue
		var ox: float = global_position.x - other.global_position.x
		var oz: float = global_position.z - other.global_position.z
		var od2: float = ox * ox + oz * oz
		if od2 <= 0.0001:
			continue

		# Polite wide aisle (>= 1.8m) when Mayor panics toward his car
		if other.is_mayor and other.rumor_state == RumorState.MAYOR_MELTDOWN and od2 < 4.41:
			var od_m: float = sqrt(od2)
			var push_m: float = (2.1 - od_m) * 2.4
			sep_x += (ox / od_m) * push_m
			sep_z += (oz / od_m) * push_m
			continue

		if od2 < p_rad2:
			var od: float = sqrt(od2)
			var push: float = (PERSONAL_SPACE_RADIUS - od) * 1.9
			sep_x += (ox / od) * push
			sep_z += (oz / od) * push

			# Courtesy yielding when facing tight pinch-points (< 1.25m)
			if od < 1.25 and _yield_cooldown <= 0.0 and not is_mayor and get_instance_id() < other.get_instance_id():
				_yield_timer = 0.45
				_yield_cooldown = 2.8

		# Right-hand passing lane when oncoming within 3.2m
		if od2 < 10.24 and other._current_vel.length_squared() > 0.25:
			var od_p: float = sqrt(od2)
			var rel_fwd: float = (-ox * dir_x - oz * dir_z) / od_p
			var vel_dot: float = (dir_x * other._current_vel.x + dir_z * other._current_vel.z) / maxf(0.1, other._current_vel.length())
			if rel_fwd > 0.35 and vel_dot < -0.20:
				var strength: float = (3.2 - od_p) * 0.75
				pass_bias_x += right_x * strength
				pass_bias_z += right_z * strength

	var move_x: float = dir_x * speed + sep_x + pass_bias_x
	var move_z: float = dir_z * speed + sep_z + pass_bias_z
	var move_len: float = sqrt(move_x * move_x + move_z * move_z)
	if move_len > speed:
		move_x = (move_x / move_len) * speed
		move_z = (move_z / move_len) * speed

	_current_vel = Vector3(move_x, 0.0, move_z)
	global_position.x += move_x * delta
	global_position.z += move_z * delta
	if _ground_snap != null and _ground_snap.is_colliding():
		var snap_y: float = _ground_snap.get_collision_point().y
		global_position.y = lerpf(global_position.y, snap_y, minf(1.0, 14.0 * delta))
	else:
		global_position.y = lerpf(global_position.y, active_target.y, minf(1.0, 8.0 * delta))
	_enforce_minimum_separation()

	if move_len > 0.1:
		var tgt_yaw: float = atan2(-move_x, -move_z)
		rotation.y = lerp_angle(rotation.y, tgt_yaw, minf(1.0, 10.0 * delta))

	return dist <= 0.60 and _unstuck_timer <= 0.0


func _check_unstuck(delta: float) -> void:
	if _watchdog_anchor_pos == Vector3.ZERO:
		_watchdog_anchor_pos = global_position
	if global_position.distance_squared_to(_watchdog_anchor_pos) > 0.25:
		_watchdog_anchor_pos = global_position
		_stuck_watchdog_elapsed = 0.0
	else:
		_stuck_watchdog_elapsed += delta
		if _stuck_watchdog_elapsed > 6.0:
			_stuck_watchdog_elapsed = 0.0
			_watchdog_anchor_pos = global_position
			stuck_recoveries_total += 1
			path_failures_total += 1
			if _has_claimed_slot:
				_has_claimed_slot = false
				StandingSlotRegistry.release_slot(get_instance_id())
			reserved_by_id = -1
			_nav_target_cached = Vector3.INF
			if waypoints.size() >= 2:
				_wp_index = (_wp_index + 1) % waypoints.size()
			var idx_w: int = CityWaypointGraph.find_nearest_node(global_position)
			_unstuck_node_idx = idx_w
			_unstuck_timer = 1.6
			global_position = global_position.lerp(CityWaypointGraph.get_node_pos(idx_w), 0.65)
			return

	_stuck_check_timer += delta
	if _stuck_check_timer < 1.2:
		return
	_stuck_check_timer = 0.0
	var moved_sq: float = global_position.distance_squared_to(_last_progress_pos)
	_last_progress_pos = global_position
	if moved_sq < 0.09:
		stuck_recoveries_total += 1
		var idx: int = CityWaypointGraph.find_nearest_node(global_position)
		_unstuck_node_idx = idx
		_unstuck_timer = 1.4
		var safe_pos: Vector3 = CityWaypointGraph.get_node_pos(idx)
		global_position = global_position.lerp(safe_pos, 0.55)


func _face_target(target: Vector3, delta: float) -> void:
	var dx: float = target.x - global_position.x
	var dz: float = target.z - global_position.z
	if dx * dx + dz * dz > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-dx, -dz), minf(1.0, 10.0 * delta))


func _animate_walk(delta: float, speed_mul: float, panic_arms: bool = false) -> void:
	var walk_t: float = _anim_phase * (speed_mul * 2.1)
	var swing: float = sin(walk_t)
	if _leg_l != null:
		_leg_l.rotation.x = -swing * 0.62
	if _leg_r != null:
		_leg_r.rotation.x = swing * 0.62
	if _pelvis != null:
		_pelvis.position.y = _pelvis_base_y + absf(swing) * 0.045
	if _torso != null:
		_torso.rotation.y = swing * 0.12

	if panic_arms:
		var flail: float = sin(_anim_phase * 15.0)
		if _arm_l != null:
			_arm_l.rotation.x = -2.45 + flail * 0.45
			_arm_l.rotation.z = 0.24
		if _arm_r != null:
			_arm_r.rotation.x = -2.45 - flail * 0.45
			_arm_r.rotation.z = -0.24
	else:
		if _arm_l != null:
			_arm_l.rotation.x = swing * 0.50
			_arm_l.rotation.z = 0.0
		if _arm_r != null:
			_arm_r.rotation.z = 0.0
			if prop_style == 0:
				_arm_r.rotation.x = -swing * 0.50
			else:
				_arm_r.rotation.x = deg_to_rad(-28.0) - swing * 0.14

	if _head_pivot != null:
		_head_pivot.rotation.y = lerpf(_head_pivot.rotation.y, sin(_anim_phase * 9.0) * 0.22 if panic_arms else 0.0, 6.0 * delta)


func _animate_idle(delta: float, gain: float) -> void:
	if _leg_l != null:
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, 8.0 * delta)
	if _leg_r != null:
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, 8.0 * delta)
	if _pelvis != null:
		_pelvis.position.y = lerpf(_pelvis.position.y, _pelvis_base_y, 8.0 * delta)
	if _torso != null:
		_torso.rotation.y = lerpf(_torso.rotation.y, 0.0, 8.0 * delta)
	if _arm_l != null:
		_arm_l.rotation.x = lerpf(_arm_l.rotation.x, 0.0, 8.0 * delta)
		_arm_l.rotation.z = lerpf(_arm_l.rotation.z, 0.0, 8.0 * delta)
	if _arm_r != null:
		_arm_r.rotation.x = lerpf(_arm_r.rotation.x, -0.15 if prop_style > 0 else 0.0, 8.0 * delta)
		_arm_r.rotation.z = lerpf(_arm_r.rotation.z, 0.0, 8.0 * delta)
	if _head_pivot != null:
		_head_pivot.rotation.y = sin(_anim_phase * 1.4) * 0.25 * gain


func _update_expression_brows(delta: float) -> void:
	if _brow_left == null or _brow_right == null:
		return
	var target_y_off: float = 0.0
	var target_rot_z: float = 0.0
	match rumor_state:
		RumorState.SHOCKED, RumorState.PANIC_RUNNING, RumorState.MAYOR_MELTDOWN:
			target_y_off = 0.032
			target_rot_z = 0.26
		RumorState.SEEKING_FRIEND, RumorState.TALKING_HUDDLE:
			target_y_off = 0.022
			target_rot_z = -0.16
		_:
			if _duck_timer > 0.0 or _swoop_startle_timer > 0.0:
				target_y_off = 0.026
				target_rot_z = 0.22
	_brow_left.position.y = lerpf(_brow_left.position.y, _brow_base_y + target_y_off, 10.0 * delta)
	_brow_right.position.y = lerpf(_brow_right.position.y, _brow_base_y + target_y_off, 10.0 * delta)
	_brow_left.rotation.z = lerpf(_brow_left.rotation.z, target_rot_z, 10.0 * delta)
	_brow_right.rotation.z = lerpf(_brow_right.rotation.z, -target_rot_z, 10.0 * delta)
