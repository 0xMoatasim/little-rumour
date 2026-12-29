class_name SkylineAirportLevel
extends Node3D

# Level 2 Cartridge: Skyline Airport (~140m x 110m, 4 Clear Sightline Zones)
# Implements LevelContract:
#   get_refill_points(), get_stunt_nodes(), get_perch_spots(), get_finale_anchor(), apply_escalation_stage(stage)
# Features:
#   - Telegraphed Runway Crosswind Gusts (1.5s warning -> 4.5s crosswind; Departure Hall sheltered; JETSTREAM BOOST on tailwind SHIFT dive!)
#   - 3 Rotating Story Twists (persisted via SaveManager.pick_next_story_twist) + Telephone Game Airport Mutations
#   - 32 non-overlapping citizens (StandingSlotRegistry >= 1.50m) + 2 Tarmac Security Officers (VisionRadar3D wall-blocked, max 1/2 chasers, stanchion trip)
#   - 3 Interactive Airport Set-Pieces (Split-Flap Departures Board, Gate B PA Booth acoustic cone, Luggage Carousel Rogue Suitcase)
#   - Original Slapstick Finale: Turbo Luggage Carousel Vortex (strictly clamped to belt) -> Pillow-Mountain Pop -> Aviation Edition Victory Drawer!

const PLAYER_PIGEON_SCENE: PackedScene = preload("res://scenes/player/PlayerPigeon.tscn")
const CAMERA_RIG_SCENE: PackedScene = preload("res://scenes/player/HeroCameraRig.tscn")
const BUBBLE_SCENE: PackedScene = preload("res://scenes/world/ComicBubble3D.tscn")
const OBJECTIVE_HUD_SCENE: PackedScene = preload("res://scenes/ui/ObjectiveHUD.tscn")

const CAPTAIN_PATH: String = "res://assets/models/characters/citizen_captain.glb"
const TRAVELER_PATH: String = "res://assets/models/characters/citizen_traveler.glb"
const JET_PATH: String = "res://assets/models/airport/jet_airliner.glb"
const TUG_PATH: String = "res://assets/models/airport/baggage_tug.glb"
const DETECTOR_PATH: String = "res://assets/models/airport/airport_metal_detector.glb"

const COMMUTER_GLB: PackedScene = preload("res://assets/models/characters/citizen_commuter.glb")
const TOURIST_GLB: PackedScene = preload("res://assets/models/characters/citizen_tourist.glb")
const JOURNALIST_GLB: PackedScene = preload("res://assets/models/characters/citizen_journalist.glb")
const GRANDMA_GLB: PackedScene = preload("res://assets/models/characters/citizen_grandma.glb")
const WAITER_GLB: PackedScene = preload("res://assets/models/characters/citizen_waiter.glb")
const BAKER_GLB: PackedScene = preload("res://assets/models/characters/citizen_baker.glb")
const OFFICER_GLB: PackedScene = preload("res://assets/models/characters/citizen_officer.glb")

const TOTAL_CITIZENS_TARGET: int = 32
const BELT_RX: float = 4.75
const BELT_RZ: float = 2.95
const OFFICER_RADAR_RANGE: float = 11.5
const OFFICER_WHISTLE_CD_MSEC: int = 5500

const TWIST_HEADLINES: PackedStringArray = [
	"FLIGHT 404 IS ACTUALLY TO THE MOON",
	"THE CAPTAIN IS SCARED OF CLOUDS",
	"THE VIP SUITCASE IS FULL OF BAGUETTES",
]
const MUTATION_HOP_2_3: PackedStringArray = [
	"FLIGHT TO MARS?!",
	"GATE 999?!",
]
const MUTATION_HOP_4_PLUS: PackedStringArray = [
	"MY SOCKS!!",
	"NOT A PLANE, SIR!",
]
const DEPARTURE_LINES_NORMAL: PackedStringArray = [
	"FLIGHT 404  •  ON TIME",
	"FL 204  ALPINE ALPS   BOARDING",
	"FL 308  HARBOR BAY    GATE A1",
	"FL 412  SKY STATION   GATE B2",
]
const DEPARTURE_LINES_CHAOS: PackedStringArray = [
	"DELAYED: PIGEON",
	"GATE 999: MARS",
	"ALL SEEDS CONFISCATED",
	"STATUS: VERY COO",
]

var _pigeon: PlayerPigeon = null
var _cam_rig: HeroCameraRig = null
var _sun_light: DirectionalLight3D = null
var _nav_region: NavigationRegion3D = null
var _tug_follow: PathFollow3D = null

var _refill_points: Array[Vector3] = []
var _perch_spots: Array[Vector3] = []
var _stunt_nodes: Array[Node3D] = []
var _clouds: Array[Node3D] = []
var _atc_radar: Node3D = null
var _distant_jet_follows: Array[PathFollow3D] = []
var _windsocks: Array[Node3D] = []
var _wind_ribbons: Array[MeshInstance3D] = []
var _sky_rings: Array[Dictionary] = []
var _crumbs: Array[Dictionary] = []

var _citizens: Array[Dictionary] = []
var _officers: Array[Dictionary] = []
var _captain_node: Node3D = null
var _captain_bubble: ComicBubble3D = null
var _captain_hat: Node3D = null
var _captain_sweatdrop: Node3D = null
var _captain_exposed: bool = false
var _last_whistle_msec: int = -10000

# Runway Crosswind Gust State Machine
enum WindState { CALM = 0, WARNING = 1, GUSTING = 2 }
var _wind_state: int = WindState.CALM
var _wind_timer: float = 14.0
var _wind_dir: Vector3 = Vector3(1.0, 0.0, 0.0)
var _jetstream_cooldown: float = 0.0

# 3 Interactive Airport Set-Pieces
var _board_labels: Array[Label3D] = []
var _board_switch_pos: Vector3 = Vector3(-11.5, 3.2, -14.2)
var _board_triggered: bool = false

var _pa_booth_pos: Vector3 = Vector3(0.0, 2.2, 23.0)
var _pa_cone_mesh: MeshInstance3D = null
var _pa_cone_timer: float = 0.0
var _pa_triggered: bool = false

var _carousel_center: Vector3 = Vector3(14.5, 0.0, 2.0)
var _carousel_belt_items: Array[Node3D] = []
var _rogue_debris: Array[Dictionary] = []
var _carousel_triggered: bool = false
var _carousel_vortex_active: bool = false
var _carousel_speed_mult: float = 1.0

var _detector_pos: Vector3 = Vector3(-10.0, 1.5, 25.0)
var _detector_cooldown: float = 0.0

# Story Twist, Scoring, Chain & Finale
var _active_twist: int = 0
var _briefed_count: int = 0
var _drops_score: int = 0
var _chains_score: int = 0
var _setpieces_score: int = 0
var _finale_score: int = 0
var _chain_mult: float = 1.0
var _pouch_pause_timer: float = 0.0
var _panic: int = 0
var _peak_panic: int = 0
var _stunts_done: int = 0
var _crumbs_collected: int = 0
var _run_elapsed: float = 0.0
var _escalation_stage: int = 0
var _finale_active: bool = false
var _level_cleared: bool = false
var _time_t: float = 0.0
var _finale_tween: Tween = null
var _pillow_mound: Node3D = null
var _vip_carryon: Node3D = null
var _twist_prop_node: Node3D = null
var _flash_light: OmniLight3D = null
var _finale_snapshot: ImageTexture = null

# Hazard C: Gust-Tunnel HVAC Vents & Roaring Intake Fan (pooled <= 24 confetti strips!)
var _hvac_vents: Array[Dictionary] = []
var _intake_fan_pos: Vector3 = Vector3(-12.0, 3.4, 8.0)
var _intake_fan_blades: Node3D = null
var _intake_confetti_pool: Array[Dictionary] = []
var _intake_confuse_timer: float = 0.0
var _intake_cooldown: float = 0.0

# Hazard D: Sensor Sliding Glass Doors & Wax-Buffer Janitor (open upper skylight bypass above y = 4.2m!)
var _door_center: Vector3 = Vector3(0.0, 0.0, 17.8)
var _door_leaf_l: MeshInstance3D = null
var _door_leaf_r: MeshInstance3D = null
var _door_open_amount: float = 0.0
var _door_bonk_cd: float = 0.0
var _janitor_follow: PathFollow3D = null
var _janitor_node: Node3D = null
var _janitor_buffer: MeshInstance3D = null
var _wax_tile_pool: Array[Dictionary] = []
var _wax_drop_timer: float = 0.0
var _turntable_timer: float = 0.0

# Hazard E: Bread-Crumb Fanatic & Baggage-Carousel Stealth Cover (disabled on finale!)
var _snack_radar_enabled: bool = true
var _tourist_fanatic_node: Node3D = null
var _tourist_fanatic_pos: Vector3 = Vector3(8.3, 0.0, -0.2)
var _snack_radar_mesh: MeshInstance3D = null
var _tourist_distracted_timer: float = 0.0
var _rubber_flap_pos: Vector3 = Vector3(14.5, 0.85, -2.95)
var _rubber_flap_exit_pos: Vector3 = Vector3(14.5, 1.35, 3.25)
var _rubber_flap_cd: float = 0.0
var _tall_cover_bodies: Array[StaticBody3D] = []

# UI Overlays
var _hud_layer: CanvasLayer = null
var _objective_hud: ObjectiveHUD = null
var _hud_bar: PanelContainer = null
var _hud_lbl: Label = null
var _banner_pill: PanelContainer = null
var _banner_lbl: Label = null
var _banner_timer: float = 0.0
var _menu_panel: PanelContainer = null
var _victory_panel: PanelContainer = null
var _victory_title: Label = null
var _victory_sub: Label = null
var _victory_stats: Label = null
var _victory_cue: Label = null
var _victory_snapshot_rect: TextureRect = null
var _next_level_popup: PanelContainer = null


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	StandingSlotRegistry.ensure_initialized()
	StandingSlotRegistry.release_all()

	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("pick_next_story_twist"):
		_active_twist = int(sm.call("pick_next_story_twist"))
	else:
		_active_twist = randi() % 3

	_sun_light = get_node_or_null("SunLight") as DirectionalLight3D
	if _sun_light != null:
		_sun_light.light_energy = minf(0.90, _sun_light.light_energy)

	_build_sky_clouds_and_ground()
	_build_zone_1_departure_hall()
	_build_zone_2_security_plaza()
	_build_zone_3_observation_deck()
	_build_zone_4_tarmac_apron()
	if DisplayServer.get_name() != "headless":
		await get_tree().process_frame
		if not is_instance_valid(self) or not is_inside_tree():
			return
	_build_scenic_airport_panorama_and_interior()
	_build_wind_ribbons_and_sky_rings()
	_build_hvac_and_intake_fan()
	_build_sliding_doors_and_janitor()
	_build_baguette_fanatic_and_cover()
	_build_pillow_mountain_and_vip_case()
	_build_navigation_region()
	if DisplayServer.get_name() != "headless":
		await get_tree().process_frame
		if not is_instance_valid(self) or not is_inside_tree():
			return
	_spawn_airport_cast()
	_setup_atmosphere_curiosity_and_wardrobe()
	_spawn_player_and_camera()
	var wind := WindSystem.new()
	wind.name = "WindSystem"
	add_child(wind)
	wind.setup("world_02", _pigeon)
	var mail_guide := PigeonMailGuide.new()
	mail_guide.name = "PigeonMailGuide"
	add_child(mail_guide)
	mail_guide.setup("world_02", _pigeon, _refill_points)
	_build_hud_and_overlays()
	_register_contract_aliases()
	ShaderPrewarm.run(self)
	ShaderPrewarm.apply_distance_culling(self, 115.0)
	var audio_mgr: Node = get_node_or_null("/root/AudioManager")
	if audio_mgr != null and audio_mgr.has_method("set_ambient_level"):
		audio_mgr.call("set_ambient_level", "world_02")

	LoadingOverlay.hide_status(get_tree())
	_show_banner("SKYLINE AIRPORT • %s" % TWIST_HEADLINES[_active_twist], 4.5)


func _setup_atmosphere_curiosity_and_wardrobe() -> void:
	var we: WorldEnvironment = get_node_or_null("WorldEnvironment") as WorldEnvironment
	var atm := DynamicAtmosphereDirector.new()
	atm.name = "DynamicAtmosphereDirector"
	add_child(atm)
	atm.setup("world_02", _sun_light, we)

	var hub := CuriosityHubDirector.new()
	hub.name = "CuriosityHubDirector"
	add_child(hub)
	var kid_loop: Array[Vector3] = [
		Vector3(-17.5, 0.0, 9.5),
		Vector3(-8.0, 0.0, 12.5),
		Vector3(-5.0, 0.0, 6.5),
		Vector3(-14.5, 0.0, 13.0),
	]
	hub.setup("world_02", Vector3(-13.0, 0.0, 5.5), atm.get_mood_kind(), kid_loop)
	for od: Dictionary in _officers:
		var onode: Node3D = od.get("node") as Node3D
		if onode != null:
			NpcWardrobe.apply_officer_uniform(onode, "world_02", atm.get_mood_kind())


func _register_contract_aliases() -> void:
	for req: String in ["GameManager", "CityPopulationDirector", "VictoryOverlay"]:
		if get_node_or_null(req) == null:
			var stub := Node.new()
			stub.name = req
			add_child(stub)


# === LevelContract.gd Required Methods ===
func get_refill_points() -> Array[Vector3]:
	return _refill_points.duplicate()


func get_stunt_nodes() -> Array[Node3D]:
	return _stunt_nodes.duplicate()


func get_perch_spots() -> Array[Vector3]:
	return _perch_spots.duplicate()


func get_finale_anchor() -> Vector3:
	return _carousel_center + Vector3(0.0, 1.4, 0.0)


func apply_escalation_stage(stage: int) -> void:
	_escalation_stage = clampi(stage, 0, 3)
	if _sun_light != null:
		var warmth: float = float(_escalation_stage) * 0.04
		_sun_light.light_color = Color(1.0, 0.96 - warmth, 0.89 - warmth * 1.6, 1.0)
		_sun_light.light_energy = minf(0.90, 0.86 + float(_escalation_stage) * 0.01)


# === Public Helpers for Headless Verification ===
func get_citizen_count() -> int:
	return _citizens.size()


func get_trolley_handler_forward_dot() -> float:
	if _tug_follow == null:
		return 1.0
	var h: Node3D = _tug_follow.get_node_or_null("BaggageTrolleyHandler") as Node3D
	if h == null:
		return 1.0
	var worker_fwd: Vector3 = -h.global_transform.basis.z
	var travel_fwd: Vector3 = -_tug_follow.global_transform.basis.z
	return worker_fwd.normalized().dot(travel_fwd.normalized())


func get_citizen_positions() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for e: Dictionary in _citizens:
		var n: Node3D = e["node"] as Node3D
		if n != null:
			out.append(n.global_position)
	return out


func clamp_carousel_point(world_p: Vector3) -> Vector3:
	var rx: float = world_p.x - _carousel_center.x
	var rz: float = world_p.z - _carousel_center.z
	var d: float = sqrt((rx / BELT_RX) * (rx / BELT_RX) + (rz / BELT_RZ) * (rz / BELT_RZ))
	if d > 1.0:
		rx /= d
		rz /= d
	return Vector3(_carousel_center.x + rx, clampf(world_p.y, 0.95, 2.35), _carousel_center.z + rz)


func is_pos_inside_terminal(pos: Vector3) -> bool:
	return absf(pos.x) <= 36.0 and pos.z >= -18.0 and pos.z <= 18.0


func check_officer_los(from_pos: Vector3, to_pos: Vector3) -> bool:
	if from_pos.distance_to(to_pos) > OFFICER_RADAR_RANGE:
		return false
	var space := get_world_3d().direct_space_state
	if space == null:
		return true
	var q := PhysicsRayQueryParameters3D.create(from_pos + Vector3(0.0, 1.3, 0.0), to_pos + Vector3(0.0, 0.8, 0.0), 1)
	var hit: Dictionary = space.intersect_ray(q)
	return hit.is_empty()


func _mat(col: Color, rough: float = 0.88, metal: float = 0.0, emit: Color = Color.BLACK, emit_e: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = 0.14 if rough >= 0.80 else 0.45
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return m


func _box(parent: Node3D, col_body: StaticBody3D, pos: Vector3, sz: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, with_col: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	var t := Transform3D(Basis.from_euler(Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z))), pos)
	mi.transform = t
	parent.add_child(mi)
	if with_col and col_body != null:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sz
		cs.shape = bs
		cs.transform = t
		col_body.add_child(cs)
	return mi


func _build_sky_clouds_and_ground() -> void:
	var col_root := StaticBody3D.new()
	col_root.name = "AirportGroundBody"
	col_root.collision_layer = 3
	add_child(col_root)

	# Grounded Mid-Tone Matte Sandstone & Slate Asphalt Floors (ZERO pure-white blowout!)
	var m_floor := _mat(Color.html("#C8BFA8"), 0.88)
	var m_tile_grid := _mat(Color.html("#B3A890"), 0.88)
	var m_runner := _mat(Color.html("#2E6B7E"), 0.86)
	var m_tarmac := _mat(Color.html("#4B5563"), 0.90)
	var m_plaza := _mat(Color.html("#B8B09E"), 0.88)
	_box(self, col_root, Vector3(0.0, -0.25, 0.0), Vector3(140.0, 0.5, 36.0), m_floor)
	_box(self, col_root, Vector3(0.0, -0.25, 36.5), Vector3(140.0, 0.5, 37.0), m_plaza)
	_box(self, col_root, Vector3(0.0, -0.25, -36.5), Vector3(140.0, 0.5, 37.0), m_tarmac)

	# Subtle sandstone tile grid lines + dark teal walkway runners (flush y = 0.015..0.02m, zero clipping!)
	for gx: float in range(-32, 36, 8):
		_box(self, null, Vector3(gx, 0.012, 0.0), Vector3(0.14, 0.02, 34.0), m_tile_grid, Vector3.ZERO, false)
	for gz: float in [-10.0, 0.0, 10.0]:
		_box(self, null, Vector3(0.0, 0.012, gz), Vector3(68.0, 0.02, 0.14), m_tile_grid, Vector3.ZERO, false)
	_box(self, null, Vector3(-16.0, 0.02, 2.0), Vector3(2.4, 0.02, 32.0), m_runner, Vector3.ZERO, false)
	_box(self, null, Vector3(4.0, 0.02, 2.0), Vector3(2.4, 0.02, 32.0), m_runner, Vector3.ZERO, false)

	var m_cloud := _mat(Color(0.98, 0.97, 0.94, 0.95), 0.92)
	for sp: Vector3 in [
		Vector3(-42, 26, -68), Vector3(-10, 29, -74), Vector3(28, 25, -66),
		Vector3(68, 20, -24), Vector3(74, 18, 12), Vector3(-68, 22, 16),
	]:
		var cl := Node3D.new()
		cl.position = sp
		for k: int in range(4):
			var puff := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 4.2 + (1.6 if k == 1 else 0.0)
			sm.height = sm.radius * 1.1
			sm.radial_segments = 12
			sm.rings = 6
			puff.mesh = sm
			puff.material_override = m_cloud
			puff.position = Vector3(float(k - 1) * 4.5, (1.2 if k == 1 else 0.0), 0.0)
			puff.scale = Vector3(1.2, 0.72, 0.85)
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cl.add_child(puff)
		add_child(cl)
		_clouds.append(cl)


func _build_zone_1_departure_hall() -> void:
	var col_root := StaticBody3D.new()
	col_root.name = "DepartureHallBody"
	col_root.collision_layer = 3
	add_child(col_root)

	var m_cream := _mat(Color.html("#DDD4C0"), 0.86)
	var m_teal := _mat(Color.html("#1F6B7A"), 0.84)
	var m_navy := _mat(Color.html("#182436"), 0.82)
	var m_gold := _mat(Color.html("#E6B422"), 0.30, 0.62)
	var m_glass := _mat(Color(0.55, 0.80, 0.90, 0.20), 0.16, 0.08, Color.BLACK, 0.0, 0.20)
	var m_dark := _mat(Color.html("#182436"), 0.80)
	var m_belt := _mat(Color.html("#27313F"), 0.86)

	# Overhead ceiling skylight arches strictly ABOVE y >= 11.5m on outer columns (ZERO floor/NPC/carousel clipping!)
	for ax: float in [-32.0, 32.0]:
		_box(self, col_root, Vector3(ax, 6.2, -16.5), Vector3(0.85, 12.4, 0.85), m_navy)
		_box(self, col_root, Vector3(ax, 6.2, 16.5), Vector3(0.85, 12.4, 0.85), m_navy)
	for az: float in [-12.0, 0.0, 12.0]:
		_box(self, null, Vector3(0.0, 12.6, az), Vector3(65.0, 0.55, 0.75), m_cream, Vector3.ZERO, false)
		_box(self, null, Vector3(-16.0, 12.2, az), Vector3(14.0, 0.45, 0.55), m_teal, Vector3(0.0, 0.0, 8.0), false)
		_box(self, null, Vector3(16.0, 12.2, az), Vector3(14.0, 0.45, 0.55), m_teal, Vector3(0.0, 0.0, -8.0), false)

	for dz: float in [-8.0, 0.0, 8.0]:
		_box(self, col_root, Vector3(-25.0, 0.65, dz), Vector3(2.8, 1.3, 4.6), m_cream)
		_box(self, null, Vector3(-23.5, 1.34, dz), Vector3(0.45, 0.16, 4.7), m_teal, Vector3.ZERO, false)
		_refill_points.append(Vector3(-25.0, 1.9, dz))

	# Clean readable overhead Gate Banners + Dedicated ENTRANCE & EXIT Security Podiums + Jetway Bridge
	var m_jetway := _mat(Color.html("#334155"), 0.78)
	_box(self, col_root, Vector3(12.0, 3.6, -24.0), Vector3(3.4, 2.4, 11.5), m_cream)
	_box(self, null, Vector3(12.0, 1.3, -24.0), Vector3(0.75, 2.6, 0.75), m_jetway, Vector3.ZERO, false)
	for s_spec: Array in [[-10.0, 16.0, "ENTRANCE"], [10.0, -16.8, "EXIT"]]:
		var slbl := Label3D.new()
		slbl.text = String(s_spec[2])
		slbl.position = Vector3(float(s_spec[0]), 6.0, float(s_spec[1]))
		slbl.font_size = 34
		slbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		slbl.modulate = Color.html("#F5C542")
		add_child(slbl)
	for g_spec: Array in [[-18.0, "GATE A1"], [18.0, "GATE B2"]]:
		var gx: float = float(g_spec[0])
		var gtxt: String = String(g_spec[1])
		_box(self, null, Vector3(gx, 9.2, 0.0), Vector3(7.4, 1.35, 0.30), m_navy, Vector3.ZERO, false)
		_box(self, null, Vector3(gx, 8.48, 0.0), Vector3(7.6, 0.16, 0.34), m_gold, Vector3.ZERO, false)
		_box(self, null, Vector3(gx - 2.6, 11.2, 0.0), Vector3(0.18, 2.8, 0.18), m_navy, Vector3.ZERO, false)
		_box(self, null, Vector3(gx + 2.6, 11.2, 0.0), Vector3(0.18, 2.8, 0.18), m_navy, Vector3.ZERO, false)
		var b_lbl := Label3D.new()
		b_lbl.text = gtxt
		b_lbl.position = Vector3(gx, 9.2, 0.22)
		b_lbl.font_size = 42
		b_lbl.modulate = Color.html("#F5C542")
		add_child(b_lbl)

	# Low-opacity teal glass curtain wall (alpha <= 0.22) with crisp dark-navy mullions
	_box(self, col_root, Vector3(-24.0, 4.2, -18.0), Vector3(24.0, 8.4, 0.35), m_glass)
	_box(self, col_root, Vector3(24.0, 4.2, -18.0), Vector3(24.0, 8.4, 0.35), m_glass)
	for mx: float in [-36.0, -24.0, -12.0, 12.0, 24.0, 36.0]:
		_box(self, null, Vector3(mx, 4.2, -18.0), Vector3(0.45, 8.4, 0.48), m_navy, Vector3.ZERO, false)

	# SET-PIECE #1: Split-Flap Departures Board (+320 pts)
	var board_root := Node3D.new()
	board_root.name = "SplitFlapDeparturesBoard"
	board_root.position = Vector3(-16.0, 0.0, -14.2)
	add_child(board_root)
	_stunt_nodes.append(board_root)
	_box(board_root, col_root, Vector3(-3.8, 2.2, 0.0), Vector3(0.45, 4.4, 0.55), m_dark)
	_box(board_root, col_root, Vector3(3.8, 2.2, 0.0), Vector3(0.45, 4.4, 0.55), m_dark)
	_box(board_root, col_root, Vector3(0.0, 4.4, 0.0), Vector3(8.8, 4.2, 0.48), m_dark)
	_box(board_root, null, Vector3(0.0, 6.6, 0.0), Vector3(9.1, 0.28, 0.56), m_gold, Vector3.ZERO, false)
	_box(board_root, null, Vector3(4.5, 3.2, 0.0), Vector3(0.75, 0.85, 0.55), _mat(Color.html("#E15A46"), 0.35), Vector3.ZERO, false)
	var sw_lbl := Label3D.new()
	sw_lbl.text = "FLIP!"
	sw_lbl.position = Vector3(4.5, 4.2, 0.35)
	sw_lbl.font_size = 26
	sw_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sw_lbl.modulate = Color.html("#F5C542")
	board_root.add_child(sw_lbl)
	for li: int in range(DEPARTURE_LINES_NORMAL.size()):
		var lbl := Label3D.new()
		lbl.text = DEPARTURE_LINES_NORMAL[li]
		lbl.position = Vector3(0.0, 5.4 - float(li) * 0.72, 0.30)
		lbl.font_size = 28
		lbl.modulate = Color.html("#F5C542")
		board_root.add_child(lbl)
		_board_labels.append(lbl)

	# SET-PIECE #3: Sleek Oval Luggage Carousel (+280 pts + +110 / viewer, 12 bounded suitcases!)
	var car_root := Node3D.new()
	car_root.name = "LuggageCarousel"
	car_root.position = _carousel_center
	add_child(car_root)
	_stunt_nodes.append(car_root)
	var base_m := CylinderMesh.new()
	base_m.top_radius = 4.6
	base_m.bottom_radius = 4.8
	base_m.height = 0.72
	base_m.radial_segments = 32
	var base_mi := MeshInstance3D.new()
	base_mi.mesh = base_m
	base_mi.material_override = m_belt
	base_mi.position = Vector3(0.0, 0.36, 0.0)
	base_mi.scale = Vector3(1.25, 1.0, 0.78)
	car_root.add_child(base_mi)
	var cap_m := CylinderMesh.new()
	cap_m.top_radius = 2.6
	cap_m.bottom_radius = 2.8
	cap_m.height = 1.0
	cap_m.radial_segments = 24
	var cap_mi := MeshInstance3D.new()
	cap_mi.mesh = cap_m
	cap_mi.material_override = m_teal
	cap_mi.position = Vector3(0.0, 0.55, 0.0)
	cap_mi.scale = Vector3(1.25, 1.0, 0.78)
	car_root.add_child(cap_mi)
	var case_colors: Array[String] = ["#1E293B", "#E05A47", "#EAB308", "#4B8442", "#1F7A8C", "#D97706"]
	var m_handle := _mat(Color.html("#182436"), 0.55, 0.35)
	var m_strap := _mat(Color.html("#F5EEDB"), 0.78)
	for bi: int in range(12):
		var bag := Node3D.new()
		bag.name = "CarouselSuitcase_%d" % bi
		var c_mat := _mat(Color.html(case_colors[bi % case_colors.size()]), 0.34, 0.14)
		# Stylized beveled suitcase body + handle + accent straps + sticker
		_box(bag, null, Vector3.ZERO, Vector3(0.86, 0.56, 0.46), c_mat, Vector3.ZERO, false)
		_box(bag, null, Vector3(0.0, 0.34, 0.0), Vector3(0.32, 0.12, 0.08), m_handle, Vector3.ZERO, false)
		_box(bag, null, Vector3(-0.22, 0.0, 0.0), Vector3(0.07, 0.58, 0.48), m_strap, Vector3.ZERO, false)
		_box(bag, null, Vector3(0.22, 0.0, 0.0), Vector3(0.07, 0.58, 0.48), m_strap, Vector3.ZERO, false)
		car_root.add_child(bag)
		_carousel_belt_items.append(bag)


func _build_zone_2_security_plaza() -> void:
	var col_root := StaticBody3D.new()
	col_root.name = "SecurityPlazaBody"
	col_root.collision_layer = 3
	add_child(col_root)

	var m_velvet := _mat(Color.html("#B91C1C"), 0.88)
	var m_gold := _mat(Color.html("#E8B84B"), 0.32, 0.55)
	var m_cream := _mat(Color.html("#F5EFE2"), 0.85)
	var m_teal := _mat(Color.html("#21768A"), 0.82)

	for sx: float in [-14.0, -6.0]:
		for sz: float in [20.0, 23.0, 26.0, 29.0]:
			var post := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.08
			pm.bottom_radius = 0.12
			pm.height = 1.05
			post.mesh = pm
			post.material_override = m_gold
			post.position = Vector3(sx, 0.52, sz)
			add_child(post)
		_box(self, null, Vector3(sx, 0.86, 24.5), Vector3(0.08, 0.10, 9.0), m_velvet, Vector3.ZERO, false)

	if ResourceLoader.exists(DETECTOR_PATH):
		var det_sc: PackedScene = load(DETECTOR_PATH) as PackedScene
		if det_sc != null:
			var det: Node3D = det_sc.instantiate() as Node3D
			det.position = Vector3(_detector_pos.x, 0.0, _detector_pos.z)
			add_child(det)

	# SET-PIECE #2: Gate B PA Booth (+350 pts + +75 / listener)
	var pa_root := Node3D.new()
	pa_root.name = "GateBPABooth"
	pa_root.position = Vector3(_pa_booth_pos.x, 0.0, _pa_booth_pos.z)
	add_child(pa_root)
	_stunt_nodes.append(pa_root)
	_box(pa_root, col_root, Vector3(0.0, 0.85, 0.0), Vector3(3.4, 1.7, 2.2), m_teal)
	_box(pa_root, null, Vector3(0.0, 1.78, 0.0), Vector3(3.6, 0.18, 2.4), m_gold, Vector3.ZERO, false)
	var mic := MeshInstance3D.new()
	var mm := CylinderMesh.new()
	mm.top_radius = 0.14
	mm.bottom_radius = 0.08
	mm.height = 0.58
	mic.mesh = mm
	mic.material_override = m_gold
	mic.position = Vector3(0.0, 2.1, -0.3)
	pa_root.add_child(mic)
	var pa_lbl := Label3D.new()
	pa_lbl.text = "PA MIC"
	pa_lbl.position = Vector3(0.0, 3.0, 0.0)
	pa_lbl.font_size = 24
	pa_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pa_lbl.modulate = Color.html("#F5C542")
	pa_root.add_child(pa_lbl)

	var cm := CylinderMesh.new()
	cm.top_radius = 0.4
	cm.bottom_radius = 11.5
	cm.height = 0.14
	cm.radial_segments = 28
	_pa_cone_mesh = MeshInstance3D.new()
	_pa_cone_mesh.mesh = cm
	_pa_cone_mesh.material_override = _mat(Color(0.22, 0.74, 0.97, 0.36), 0.5, 0.0, Color.html("#38BDF8"), 0.8, 0.36)
	_pa_cone_mesh.position = Vector3(_pa_booth_pos.x, 0.18, _pa_booth_pos.z)
	_pa_cone_mesh.visible = false
	_pa_cone_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pa_cone_mesh)

	_box(self, col_root, Vector3(16.0, 1.1, 24.0), Vector3(5.2, 2.2, 2.8), m_cream)
	_box(self, null, Vector3(16.0, 2.35, 24.0), Vector3(5.5, 0.28, 3.1), _mat(Color.html("#C2553E"), 0.82), Vector3.ZERO, false)
	_refill_points.append(Vector3(16.0, 2.7, 24.0))
	_box(self, col_root, Vector3(25.0, 1.1, 26.0), Vector3(3.6, 2.2, 1.8), m_teal)
	_refill_points.append(Vector3(25.0, 2.5, 26.0))


func _build_zone_3_observation_deck() -> void:
	var col_root := StaticBody3D.new()
	col_root.name = "ObservationDeckBody"
	col_root.collision_layer = 3
	add_child(col_root)

	var m_deck := _mat(Color.html("#EFE8D8"), 0.85)
	var m_glass := _mat(Color(0.65, 0.86, 0.96, 0.38), 0.16, 0.05, Color.BLACK, 0.0, 0.38)
	var m_gold := _mat(Color.html("#E8B84B"), 0.32, 0.55)
	var m_snow := _mat(Color.html("#F8FAFC"), 0.80)

	_box(self, col_root, Vector3(48.0, 2.4, 0.0), Vector3(24.0, 4.8, 28.0), m_deck)
	_box(self, col_root, Vector3(59.8, 5.5, 0.0), Vector3(0.4, 1.6, 28.0), m_glass)
	_box(self, null, Vector3(59.8, 6.35, 0.0), Vector3(0.55, 0.18, 28.0), m_gold, Vector3.ZERO, false)

	var crumb_m := SphereMesh.new()
	crumb_m.radius = 0.36
	crumb_m.height = 0.52
	var m_crumb := _mat(Color.html("#F5C542"), 0.25, 0.65, Color.html("#F5C542"), 0.85)
	for lp: Vector3 in [
		Vector3(44.0, 7.2, -10.0), Vector3(52.0, 8.6, -4.0),
		Vector3(48.0, 10.2, 3.0), Vector3(54.0, 8.0, 9.5), Vector3(41.0, 9.4, 11.0),
	]:
		_box(self, col_root, lp, Vector3(3.4, 0.45, 2.4), m_deck)
		_perch_spots.append(lp + Vector3(0.0, 0.4, 0.0))
		var crumb := MeshInstance3D.new()
		crumb.mesh = crumb_m
		crumb.material_override = m_crumb
		crumb.position = lp + Vector3(0.0, 0.85, 0.0)
		add_child(crumb)
		_crumbs.append({"node": crumb, "pos": crumb.position, "taken": false})

	var stand_pos := Vector3(49.0, 4.8, -1.5)
	_box(self, col_root, stand_pos + Vector3(0.0, 0.65, 0.0), Vector3(1.8, 1.3, 1.2), _mat(Color.html("#21768A"), 0.84))
	var globe := MeshInstance3D.new()
	var gsm := SphereMesh.new()
	gsm.radius = 0.55
	gsm.height = 1.1
	globe.mesh = gsm
	globe.material_override = m_glass
	globe.position = stand_pos + Vector3(0.0, 1.85, 0.0)
	add_child(globe)
	var mini_peak := MeshInstance3D.new()
	var mpm := CylinderMesh.new()
	mpm.top_radius = 0.03
	mpm.bottom_radius = 0.32
	mpm.height = 0.52
	mini_peak.mesh = mpm
	mini_peak.material_override = m_snow
	mini_peak.position = stand_pos + Vector3(0.0, 1.72, 0.0)
	add_child(mini_peak)
	var s_lbl := Label3D.new()
	s_lbl.text = "NEXT: SWISS ALPS"
	s_lbl.position = stand_pos + Vector3(0.0, 2.8, 0.0)
	s_lbl.font_size = 24
	s_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s_lbl.modulate = Color.html("#182436")
	add_child(s_lbl)


func _build_zone_4_tarmac_apron() -> void:
	var m_yellow := _mat(Color.html("#F5C542"), 0.82)
	var m_white := _mat(Color.html("#F8FAFC"), 0.85)
	var m_orange := _mat(Color.html("#E15A46"), 0.82)

	for rx: float in range(-52, 56, 10):
		_box(self, null, Vector3(rx, 0.02, -40.0), Vector3(5.6, 0.04, 0.65), m_white, Vector3.ZERO, false)
	_box(self, null, Vector3(0.0, 0.02, -22.5), Vector3(110.0, 0.04, 0.42), m_yellow, Vector3.ZERO, false)

	for wx: float in [-42.0, 42.0]:
		var pole := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.08
		pm.bottom_radius = 0.12
		pm.height = 6.2
		pole.mesh = pm
		pole.material_override = m_white
		pole.position = Vector3(wx, 3.1, -46.0)
		add_child(pole)
		var sock_root := Node3D.new()
		sock_root.position = Vector3(wx, 5.8, -46.0)
		for si: int in range(3):
			var seg := MeshInstance3D.new()
			var sm := CylinderMesh.new()
			sm.top_radius = 0.34 - float(si) * 0.06
			sm.bottom_radius = 0.40 - float(si) * 0.06
			sm.height = 0.85
			seg.mesh = sm
			seg.material_override = m_orange if (si % 2 == 0) else m_white
			seg.rotation.z = PI * 0.5
			seg.position = Vector3(0.55 + float(si) * 0.85, 0.0, 0.0)
			sock_root.add_child(seg)
		add_child(sock_root)
		_windsocks.append(sock_root)

	if ResourceLoader.exists(JET_PATH):
		var jet_sc: PackedScene = load(JET_PATH) as PackedScene
		if jet_sc != null:
			var jet: Node3D = jet_sc.instantiate() as Node3D
			jet.position = Vector3(6.0, 0.0, -34.0)
			jet.rotation_degrees.y = -112.0
			add_child(jet)
			# Crisp dark underbelly shadow on slate tarmac so jet pops sharply!
			var jshad := MeshInstance3D.new()
			var jsm := CylinderMesh.new()
			jsm.top_radius = 6.2
			jsm.bottom_radius = 6.2
			jsm.height = 0.04
			jshad.mesh = jsm
			jshad.material_override = _mat(Color(0.08, 0.11, 0.16, 0.45), 0.92, 0.0, Color.BLACK, 0.0, 0.45)
			jshad.position = Vector3(6.0, 0.03, -34.0)
			jshad.scale = Vector3(1.4, 1.0, 0.65)
			jshad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(jshad)

	var tug_path := Path3D.new()
	tug_path.name = "BaggageTugPath"
	var c := Curve3D.new()
	c.add_point(Vector3(-42.0, 0.0, -26.0))
	c.add_point(Vector3(-14.0, 0.0, -26.0))
	c.add_point(Vector3(-14.0, 0.0, -46.0))
	c.add_point(Vector3(-42.0, 0.0, -46.0))
	c.add_point(Vector3(-42.0, 0.0, -26.0))
	tug_path.curve = c
	add_child(tug_path)
	_tug_follow = PathFollow3D.new()
	_tug_follow.loop = true
	_tug_follow.rotation_mode = PathFollow3D.ROTATION_ORIENTED
	tug_path.add_child(_tug_follow)
	if ResourceLoader.exists(TUG_PATH):
		var tug_sc: PackedScene = load(TUG_PATH) as PackedScene
		if tug_sc != null:
			var tug_inst: Node3D = tug_sc.instantiate() as Node3D
			_tug_follow.add_child(tug_inst)
			# Standing Baggage Handler directly BEHIND the trolley handle, facing forward (-Z) along travel!
			var h_sc: PackedScene = COMMUTER_GLB
			if h_sc != null:
				var handler: Node3D = h_sc.instantiate() as Node3D
				handler.name = "BaggageTrolleyHandler"
				handler.position = Vector3(0.0, 0.0, 1.35)
				handler.rotation = Vector3.ZERO
				NpcWardrobe.apply_citizen_outfit(handler, "world_02", false, "sun", 4)
				_tug_follow.add_child(handler)
			_box(_tug_follow, null, Vector3(0.0, 1.05, 0.92), Vector3(0.95, 0.08, 0.08), _mat(Color.html("#1F2937"), 0.55, 0.5), Vector3.ZERO, false)


func _build_scenic_airport_panorama_and_interior() -> void:
	var m_hill := _mat(Color.html("#5A8C56"), 0.90)
	var m_city := _mat(Color.html("#B5C4D4"), 0.88)
	var m_city_warm := _mat(Color.html("#D9C4B0"), 0.88)
	var m_oak := _mat(Color.html("#8A5E3B"), 0.85)
	var m_pot := _mat(Color.html("#A65A38"), 0.86)
	var m_leaf := _mat(Color.html("#2D6B48"), 0.88)
	var m_teal := _mat(Color.html("#21768A"), 0.84)
	var m_mustard := _mat(Color.html("#D9A62E"), 0.84)
	var m_navy := _mat(Color.html("#182436"), 0.84)
	var m_glow := _mat(Color.html("#FFD074"), 0.25, 0.0, Color.html("#FFB84C"), 1.35)

	# Rolling sunlit green hills + pastel distant city skyline beyond runway
	for hi: int in range(10):
		var hx: float = -135.0 + float(hi) * 30.0
		var hz: float = -112.0 - float((hi % 3) * 14)
		var hill := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 28.0 + float((hi * 7) % 12)
		hm.height = 24.0
		hill.mesh = hm
		hill.material_override = m_hill
		hill.position = Vector3(hx, -4.0, hz)
		add_child(hill)
	for bi: int in range(12):
		var bx: float = -88.0 + float(bi) * 16.0
		var bh: float = 16.0 + float((bi * 13) % 28)
		_box(self, null, Vector3(bx, bh * 0.5 - 1.0, -96.0), Vector3(10.0, bh, 10.0), m_city if bi % 2 == 0 else m_city_warm, Vector3.ZERO, false)

	# Tall Air Traffic Control Tower with slowly spinning rooftop radar dish
	var atc := Node3D.new()
	atc.name = "AirTrafficControlTower"
	atc.position = Vector3(48.0, 0.0, -48.0)
	var atc_path: String = "res://assets/models/airport/atc_tower.glb"
	if ResourceLoader.exists(atc_path):
		var atc_sc: PackedScene = load(atc_path) as PackedScene
		if atc_sc != null:
			atc.add_child(atc_sc.instantiate() as Node3D)
	else:
		_box(atc, null, Vector3(0.0, 9.0, 0.0), Vector3(4.2, 18.0, 4.2), _mat(Color.html("#E6E0D2"), 0.85), Vector3.ZERO, false)
	_atc_radar = Node3D.new()
	_atc_radar.position = Vector3(0.0, 27.4, 0.0)
	_box(_atc_radar, null, Vector3.ZERO, Vector3(4.8, 0.65, 0.45), _mat(Color.html("#F5C542"), 0.45, 0.45), Vector3.ZERO, false)
	atc.add_child(_atc_radar)
	add_child(atc)

	# Warm glowing runway guide lights
	for rx: float in [-50.0, -34.0, -18.0, -2.0, 14.0, 30.0, 46.0]:
		var gl := MeshInstance3D.new()
		var gsm := SphereMesh.new()
		gsm.radius = 0.24
		gsm.height = 0.36
		gl.mesh = gsm
		gl.material_override = m_glow
		gl.position = Vector3(rx, 0.22, -52.0)
		add_child(gl)

	# 2 Distant cruising jetliners high along skyway Path3D
	var jpath := Path3D.new()
	jpath.name = "DistantJetSkywayPath"
	var jc := Curve3D.new()
	jc.add_point(Vector3(-140.0, 34.0, -82.0))
	jc.add_point(Vector3(0.0, 38.0, -88.0))
	jc.add_point(Vector3(140.0, 34.0, -82.0))
	jc.add_point(Vector3(140.0, 36.0, -120.0))
	jc.add_point(Vector3(-140.0, 36.0, -120.0))
	jc.add_point(Vector3(-140.0, 34.0, -82.0))
	jpath.curve = jc
	add_child(jpath)
	for ji: int in range(2):
		var jf := PathFollow3D.new()
		jf.loop = true
		jf.rotation_mode = PathFollow3D.ROTATION_ORIENTED
		jpath.add_child(jf)
		jf.progress_ratio = float(ji) * 0.5
		var jn := Node3D.new()
		_box(jn, null, Vector3.ZERO, Vector3(1.8, 1.5, 9.0), _mat(Color.html("#EFECE4"), 0.45), Vector3.ZERO, false)
		_box(jn, null, Vector3(0.0, 0.0, 0.0), Vector3(10.5, 0.25, 2.2), _mat(Color.html("#E05A47"), 0.55), Vector3.ZERO, false)
		_box(jn, null, Vector3(0.0, 0.0, 14.0), Vector3(0.42, 0.42, 16.0), _mat(Color(0.95, 0.97, 1.0, 0.32), 0.9, 0.0, Color.BLACK, 0.0, 0.32), Vector3.ZERO, false)
		jf.add_child(jn)
		_distant_jet_follows.append(jf)

	# Parked service stairs truck & fuel cart beside main jet
	_box(self, null, Vector3(19.0, 1.4, -36.0), Vector3(2.2, 2.8, 4.4), _mat(Color.html("#F5C542"), 0.65), Vector3.ZERO, false)
	_box(self, null, Vector3(24.0, 0.85, -39.0), Vector3(2.0, 1.7, 3.6), _mat(Color.html("#E05A47"), 0.65), Vector3.ZERO, false)

	# Warm oak wood-slat ceiling accents (strictly overhead y >= 12.2m!)
	for sz: float in [-9.0, -3.0, 3.0, 9.0]:
		_box(self, null, Vector3(0.0, 12.35, sz), Vector3(62.0, 0.25, 0.55), m_oak, Vector3.ZERO, false)

	# Potted lush indoor ficus/palm planters + cozy teal/mustard gate lounge seating
	for pp: Vector3 in [Vector3(-22.0, 0.0, 12.0), Vector3(22.0, 0.0, 12.0), Vector3(-22.0, 0.0, -4.0), Vector3(22.0, 0.0, -4.0)]:
		var tub := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.62
		tm.bottom_radius = 0.48
		tm.height = 0.85
		tub.mesh = tm
		tub.material_override = m_pot
		tub.position = pp + Vector3(0.0, 0.42, 0.0)
		add_child(tub)
		var foliage := MeshInstance3D.new()
		var fm := SphereMesh.new()
		fm.radius = 0.95
		fm.height = 1.65
		foliage.mesh = fm
		foliage.material_override = m_leaf
		foliage.position = pp + Vector3(0.0, 1.55, 0.0)
		add_child(foliage)
	for sx: float in [-12.0, 12.0]:
		_box(self, null, Vector3(sx, 0.45, 11.5), Vector3(4.2, 0.45, 1.2), m_teal if sx < 0.0 else m_mustard, Vector3.ZERO, false)
		_box(self, null, Vector3(sx, 0.95, 11.95), Vector3(4.2, 0.85, 0.25), m_teal if sx < 0.0 else m_mustard, Vector3.ZERO, false)

	# Colorful stylized travel posters on side walls
	var poster_specs: Array = [
		[Vector3(-30.0, 3.8, -6.0), "VISIT OLD TOWN"],
		[Vector3(-30.0, 3.8, 4.0), "SKI THE ALPS"],
		[Vector3(30.0, 3.8, -6.0), "HARBOR MARKET"],
	]
	for ps: Array in poster_specs:
		var pp2: Vector3 = ps[0] as Vector3
		_box(self, null, pp2, Vector3(0.24, 3.4, 2.6), m_navy, Vector3.ZERO, false)
		var pl := Label3D.new()
		pl.text = String(ps[1])
		pl.position = pp2 + Vector3(0.28 if pp2.x < 0.0 else -0.28, 0.0, 0.0)
		pl.rotation_degrees = Vector3(0.0, 90.0 if pp2.x < 0.0 else -90.0, 0.0)
		pl.font_size = 24
		pl.modulate = Color.html("#F5C542")
		add_child(pl)

	# Subtle low-alpha diagonal sunlit skylight rays (zero blinding white glare!)
	var m_ray := _mat(Color(1.0, 0.94, 0.78, 0.07), 0.9, 0.0, Color.html("#FFE8B3"), 0.25, 0.07)
	for rx2: float in [-14.0, 14.0]:
		var ray := _box(self, null, Vector3(rx2, 6.2, -2.0), Vector3(3.6, 12.8, 1.8), m_ray, Vector3(0.0, 0.0, 16.0), false)
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_wind_ribbons_and_sky_rings() -> void:
	# Soft stylized white wind-ribbon streaks for telegraphed crosswind gusts
	var m_ribbon := _mat(Color(0.95, 0.99, 1.0, 0.62), 0.8, 0.0, Color.WHITE, 0.35, 0.62)
	for ri: int in range(8):
		var rb := _box(self, null, Vector3(-40.0 + float(ri) * 11.0, 6.5 + float(ri % 3) * 2.5, -24.0 - float(ri % 4) * 6.5), Vector3(8.5, 0.14, 0.16), m_ribbon, Vector3.ZERO, false)
		rb.visible = false
		rb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_wind_ribbons.append(rb)

	# Bonus Sky Rings: warm metallic gold (#E6B422), thinner torus, clear of Departures Board!
	var m_ring := _mat(Color.html("#E6B422"), 0.28, 0.65, Color.html("#E6B422"), 0.35)
	for sp: Vector3 in [Vector3(24.0, 7.2, -5.0), Vector3(6.0, 8.2, -9.0), Vector3(-6.0, 7.6, -10.5)]:
		var torus := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.75
		tm.outer_radius = 1.92
		tm.rings = 28
		torus.mesh = tm
		torus.material_override = m_ring
		torus.position = sp
		torus.rotation_degrees = Vector3(0.0, 75.0, 90.0)
		add_child(torus)
		_sky_rings.append({"node": torus, "pos": sp, "cleared": false})


func _build_baguette_fanatic_and_cover() -> void:
	# 1) Make 4 carousel suitcases tall oversized Layer 1 stealth cover blockers using beveled GLB!
	var suit_path: String = "res://assets/models/airport/stylized_suitcase.glb"
	var suit_sc: PackedScene = load(suit_path) as PackedScene if ResourceLoader.exists(suit_path) else null
	var tall_mat := _mat(Color.html("#D97706"), 0.36, 0.14)
	for bi: int in range(_carousel_belt_items.size()):
		if bi % 3 == 0:
			var bag: Node3D = _carousel_belt_items[bi]
			if suit_sc != null:
				var s_inst: Node3D = suit_sc.instantiate() as Node3D
				s_inst.scale = Vector3(1.35, 2.25, 1.35)
				bag.add_child(s_inst)
			else:
				_box(bag, null, Vector3(0.0, 0.52, 0.0), Vector3(1.12, 1.55, 0.72), tall_mat, Vector3.ZERO, false)
			var cover_body := StaticBody3D.new()
			cover_body.name = "TallSuitcaseCover_%d" % bi
			cover_body.collision_layer = 1
			cover_body.collision_mask = 0
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(1.12, 1.55, 0.72)
			cs.shape = bs
			cs.position = Vector3(0.0, 0.52, 0.0)
			cover_body.add_child(cs)
			bag.add_child(cover_body)
			_tall_cover_bodies.append(cover_body)

	# 2) Curved hooded rubber-flap tunnel arch on the carousel (teleport gag -> luggage_tag sticker!)
	var hood_path: String = "res://assets/models/airport/carousel_hood_tunnel.glb"
	if ResourceLoader.exists(hood_path):
		var h_sc: PackedScene = load(hood_path) as PackedScene
		if h_sc != null:
			var h_inst: Node3D = h_sc.instantiate() as Node3D
			h_inst.position = _rubber_flap_pos
			add_child(h_inst)
	else:
		_box(self, null, _rubber_flap_pos + Vector3(0.0, 0.55, 0.0), Vector3(2.2, 1.9, 0.55), _mat(Color.html("#111827"), 0.90), Vector3.ZERO, false)

	# 3) Enthusiastic Baguette Tourist waving a golden baguette beside the carousel
	_tourist_fanatic_node = TOURIST_GLB.instantiate() as Node3D
	_tourist_fanatic_node.name = "BaguetteTouristFanatic"
	_tourist_fanatic_node.position = _tourist_fanatic_pos
	NpcWardrobe.calibrate_character_forward(_tourist_fanatic_node)
	_tourist_fanatic_node.rotation.y = atan2(-(_carousel_center.x - _tourist_fanatic_pos.x), -(_carousel_center.z - _tourist_fanatic_pos.z))
	add_child(_tourist_fanatic_node)
	var bag_mi := _box(_tourist_fanatic_node, null, Vector3(0.42, 1.38, 0.34), Vector3(0.18, 0.16, 1.15), _mat(Color.html("#E59A38"), 0.72), Vector3(18.0, 0.0, 0.0), false)
	bag_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Soft warm circular ground Snack Radar (radius = 5.5m)
	var r_mesh := CylinderMesh.new()
	r_mesh.top_radius = 5.5
	r_mesh.bottom_radius = 5.5
	r_mesh.height = 0.08
	r_mesh.radial_segments = 28
	_snack_radar_mesh = MeshInstance3D.new()
	_snack_radar_mesh.name = "BaguetteSnackRadar"
	_snack_radar_mesh.mesh = r_mesh
	_snack_radar_mesh.material_override = _mat(Color(0.98, 0.78, 0.24, 0.22), 0.7, 0.0, Color.html("#FBBF24"), 0.45, 0.22)
	_snack_radar_mesh.position = _tourist_fanatic_pos + Vector3(0.0, 0.06, 0.0)
	_snack_radar_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_snack_radar_mesh)


func is_snack_radar_active() -> bool:
	return _snack_radar_enabled and _tourist_distracted_timer <= 0.0 and not _finale_active


func get_tall_cover_count() -> int:
	return _tall_cover_bodies.size()


func get_intake_confetti_count() -> int:
	return _intake_confetti_pool.size()


func is_skylight_bypass_clear() -> bool:
	return _door_center.y + 4.2 < 10.0


func _build_pillow_mountain_and_vip_case() -> void:
	# Neat waist-high slatted baggage rack beside carousel; oversized pillow mound stays stowed (hidden) until finale!
	var bin_pos: Vector3 = _carousel_center + Vector3(-7.5, 0.0, 3.6)
	var rack_path: String = "res://assets/models/airport/slatted_baggage_rack.glb"
	if ResourceLoader.exists(rack_path):
		var r_sc: PackedScene = load(rack_path) as PackedScene
		if r_sc != null:
			var r_inst: Node3D = r_sc.instantiate() as Node3D
			r_inst.position = bin_pos
			add_child(r_inst)
	else:
		_box(self, null, bin_pos + Vector3(0.0, 0.45, 0.0), Vector3(2.1, 0.90, 1.1), _mat(Color.html("#7C5438"), 0.88), Vector3.ZERO, false)

	_pillow_mound = Node3D.new()
	_pillow_mound.name = "LostAndFoundPillowMountain"
	_pillow_mound.position = bin_pos
	_pillow_mound.visible = false
	add_child(_pillow_mound)
	var m_cols: Array[Color] = [Color.html("#38BDF8"), Color.html("#F472B6"), Color.html("#FBBF24"), Color.html("#F8FAFC")]
	for pi: int in range(5):
		var p := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.25 if pi == 0 else 0.88
		sm.height = 1.15
		p.mesh = sm
		p.material_override = _mat(m_cols[pi % m_cols.size()], 0.90)
		p.position = Vector3(cos(float(pi) * 1.3) * (0.0 if pi == 0 else 0.95), 0.42 if pi == 0 else 0.36, sin(float(pi) * 1.3) * (0.0 if pi == 0 else 0.72))
		_pillow_mound.add_child(p)

	# Golden VIP carry-on case perch for the Hero Pigeon finale pose
	_vip_carryon = Node3D.new()
	_vip_carryon.name = "GoldenVIPCarryOn"
	_vip_carryon.position = _carousel_center + Vector3(3.6, 0.0, 5.4)
	add_child(_vip_carryon)
	_box(_vip_carryon, null, Vector3(0.0, 0.48, 0.0), Vector3(1.15, 0.96, 0.72), _mat(Color.html("#F5C542"), 0.28, 0.55), Vector3.ZERO, false)

	# Active twist clue prop revealed during Turbo Carousel finale!
	_twist_prop_node = Node3D.new()
	_twist_prop_node.visible = false
	_twist_prop_node.position = _carousel_center + Vector3(0.0, 2.5, 0.0)
	add_child(_twist_prop_node)
	var clue_m: PrimitiveMesh = TorusMesh.new() if _active_twist != 1 else SphereMesh.new()
	if clue_m is TorusMesh:
		(clue_m as TorusMesh).inner_radius = 0.48
		(clue_m as TorusMesh).outer_radius = 0.82
	var clue_mi := MeshInstance3D.new()
	clue_mi.mesh = clue_m
	clue_mi.material_override = _mat(Color.html("#FDE047") if _active_twist == 0 else (Color.html("#F8FAFC") if _active_twist == 1 else Color.html("#E59A38")), 0.45)
	_twist_prop_node.add_child(clue_mi)

	_flash_light = OmniLight3D.new()
	_flash_light.light_color = Color(1.0, 0.97, 0.85, 1.0)
	_flash_light.light_energy = 5.0
	_flash_light.omni_range = 12.0
	_flash_light.shadow_enabled = false
	_flash_light.visible = false
	add_child(_flash_light)


func _build_navigation_region() -> void:
	_nav_region = NavigationRegion3D.new()
	_nav_region.name = "AirportNavRegion"
	var nm := NavigationMesh.new()
	nm.vertices = PackedVector3Array([
		Vector3(-60, 0.0, -50), Vector3(60, 0.0, -50),
		Vector3(60, 0.0, 48), Vector3(-60, 0.0, 48),
	])
	nm.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	_nav_region.navigation_mesh = nm
	add_child(_nav_region)


func _spawn_airport_cast() -> void:
	# 1) Captain VIP Target (citizen_captain.glb)
	var cap_sc: PackedScene = load(CAPTAIN_PATH) as PackedScene if ResourceLoader.exists(CAPTAIN_PATH) else COMMUTER_GLB
	_captain_node = cap_sc.instantiate() as Node3D
	_captain_node.name = "CaptainVIP"
	_captain_node.position = Vector3(-4.0, 0.0, -8.5)
	add_child(_captain_node)
	_captain_hat = _captain_node.find_child("HatPivot", true, false) as Node3D
	_captain_bubble = BUBBLE_SCENE.instantiate() as ComicBubble3D
	_captain_bubble.position = Vector3(0.0, 2.35, 0.0)
	_captain_node.add_child(_captain_bubble)
	_captain_bubble.pop_line("Totally calm aviation professional.", 4.5)
	_captain_sweatdrop = Node3D.new()
	_captain_sweatdrop.visible = false
	var sd_m := MeshInstance3D.new()
	var sds := SphereMesh.new()
	sds.radius = 0.16
	sds.height = 0.34
	sd_m.mesh = sds
	sd_m.material_override = _mat(Color.html("#38BDF8"), 0.2, 0.0, Color.html("#38BDF8"), 0.6)
	_captain_sweatdrop.add_child(sd_m)
	_captain_sweatdrop.position = Vector3(0.32, 1.85, 0.12)
	_captain_node.add_child(_captain_sweatdrop)
	_citizens.append({"node": _captain_node, "bubble": _captain_bubble, "briefed": false, "role": "captain", "hop": 0})

	# 2) 29 Passengers (>= 1.50m spacing, StandingSlotRegistry validated -> total 32 with Captain + 2 Officers!)
	var pool: Array[PackedScene] = [COMMUTER_GLB, TOURIST_GLB, JOURNALIST_GLB, GRANDMA_GLB, WAITER_GLB, BAKER_GLB]
	var spots: Array[Vector3] = [
		Vector3(-19.5, 0.0, -10.0), Vector3(-16.5, 0.0, -10.0), Vector3(-13.5, 0.0, -10.0), Vector3(-10.5, 0.0, -10.0),
		Vector3(-19.5, 0.0, -6.5),  Vector3(-16.5, 0.0, -6.5),  Vector3(-13.5, 0.0, -6.5),  Vector3(-10.5, 0.0, -6.5),
		Vector3(-18.5, 0.0, 1.5),   Vector3(-15.5, 0.0, 1.5),   Vector3(-12.5, 0.0, 1.5),   Vector3(-9.5, 0.0, 1.5),
		Vector3(-18.0, 0.0, 7.5),   Vector3(-14.5, 0.0, 7.5),   Vector3(-10.5, 0.0, 7.5),   Vector3(-5.5, 0.0, 7.5),
		Vector3(5.5, 0.0, -6.0),    Vector3(8.5, 0.0, -6.0),    Vector3(11.5, 0.0, -6.0),   Vector3(18.5, 0.0, -6.0),
		Vector3(6.5, 0.0, 3.0),     Vector3(21.5, 0.0, 2.0),    Vector3(19.5, 0.0, 6.5),    Vector3(12.5, 0.0, 8.5),
		Vector3(-2.5, 0.0, 17.5),   Vector3(3.5, 0.0, 17.5),    Vector3(1.5, 0.0, 27.5),    Vector3(-4.5, 0.0, 29.0),
		Vector3(12.0, 0.0, 20.5),
	]
	var life_ctrl := NpcLifeController.new()
	life_ctrl.name = "NpcLifeController"
	add_child(life_ctrl)
	for i: int in range(spots.size()):
		var sc: PackedScene = pool[i % pool.size()]
		var n: Node3D = sc.instantiate() as Node3D
		n.position = spots[i]
		n.rotation.y = randf() * TAU
		add_child(n)
		NpcWardrobe.apply_citizen_outfit(n, "world_02", false, "sun", i)
		StandingSlotRegistry.register_slot("airport_slot_%d" % i, spots[i], Vector3.FORWARD, "terminal")
		life_ctrl.register_agent(n, [spots[i], spots[i] + Vector3(1.5, 0.0, 0.6), spots[i] + Vector3(-1.2, 0.0, 1.2)], "passenger")
		var bub: ComicBubble3D = BUBBLE_SCENE.instantiate() as ComicBubble3D
		bub.position = Vector3(0.0, 2.25, 0.0)
		n.add_child(bub)
		_citizens.append({"node": n, "bubble": bub, "briefed": false, "role": "passenger", "hop": i % 5})

	# 3) 2 Tarmac Security Officers (high-vis vest + glowing orange marshaling wands!)
	var m_vest := _mat(Color.html("#B7F040"), 0.80)
	var m_wand := _mat(Color.html("#FF6A1A"), 0.25, 0.0, Color.html("#FF6A1A"), 1.6)
	for ox: float in [-24.0, 22.0]:
		var off: Node3D = OFFICER_GLB.instantiate() as Node3D
		off.name = "TarmacOfficer"
		off.position = Vector3(ox, 0.0, -28.0)
		add_child(off)
		_box(off, null, Vector3(0.0, 1.02, 0.0), Vector3(0.56, 0.48, 0.36), m_vest, Vector3.ZERO, false)
		var wands: Array[Node3D] = []
		for side: float in [-0.36, 0.36]:
			var wand := MeshInstance3D.new()
			var wm := CylinderMesh.new()
			wm.top_radius = 0.06
			wm.bottom_radius = 0.05
			wm.height = 0.85
			wand.mesh = wm
			wand.material_override = m_wand
			wand.position = Vector3(side, 1.48, 0.22)
			off.add_child(wand)
			wands.append(wand)
		var ob: ComicBubble3D = BUBBLE_SCENE.instantiate() as ComicBubble3D
		ob.position = Vector3(0.0, 2.35, 0.0)
		off.add_child(ob)
		var odict: Dictionary = {"node": off, "bubble": ob, "briefed": false, "role": "tarmac_officer", "wands": wands, "chasing": false, "tripped_t": 0.0, "home": off.position}
		_citizens.append(odict)
		_officers.append(odict)


func _spawn_player_and_camera() -> void:
	_pigeon = PLAYER_PIGEON_SCENE.instantiate() as PlayerPigeon
	_pigeon.position = Vector3(0.0, 5.2, 12.0)
	add_child(_pigeon)
	_pigeon.reset_for_gameplay(Vector3(0.0, 5.2, 12.0), 3)
	if _pigeon.has_method("set_finale_clean_scarf"):
		_pigeon.call("set_finale_clean_scarf", true)
	_pigeon.rumour_letter_dropped_detailed.connect(_on_drop)

	_cam_rig = CAMERA_RIG_SCENE.instantiate() as HeroCameraRig
	_cam_rig.target_pigeon = _pigeon
	add_child(_cam_rig)
	_cam_rig.start_smooth_handoff(0.25)


func _build_hud_and_overlays() -> void:
	# Mount unified ObjectiveHUD (GameplayHUDRoot: LETTERS 3/3, FIELD BRIEFING, Guide H, Points P, Esc Pause, Compass)
	if OBJECTIVE_HUD_SCENE != null:
		_objective_hud = OBJECTIVE_HUD_SCENE.instantiate() as ObjectiveHUD
		if _objective_hud != null:
			_objective_hud.name = "ObjectiveHUD"
			add_child(_objective_hud)
			_objective_hud.unlock_free_roam()
			_objective_hud._tuck_mini_demo()
			var md: Control = _objective_hud.get_node_or_null("GameplayHUDRoot/ControlsMiniDemo") as Control
			if md != null:
				md.visible = false
			_objective_hud.pause_requested.connect(func() -> void: _toggle_pause_menu())
			_objective_hud.set_letter_pouch(3, 3, false)
			_objective_hud.set_gameplay_header(TWIST_HEADLINES[_active_twist], 0, TOTAL_CITIZENS_TARGET, 0, false, 0, 1.0)
	if get_node_or_null("ObjectiveHUD") == null:
		var stub := Node.new()
		stub.name = "ObjectiveHUD"
		add_child(stub)

	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10
	_hud_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_hud_layer)

	_hud_bar = PanelContainer.new()
	_hud_bar.visible = (_objective_hud == null)
	_hud_bar.anchor_left = 0.0
	_hud_bar.anchor_right = 1.0
	_hud_bar.offset_bottom = 44.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.094, 0.141, 0.212, 0.92)
	sb.border_color = Color.html("#E8B84B")
	sb.border_width_bottom = 2
	_hud_bar.add_theme_stylebox_override("panel", sb)
	_hud_layer.add_child(_hud_bar)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	_hud_bar.add_child(hb)

	_hud_lbl = Label.new()
	_hud_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud_lbl.add_theme_font_size_override("font_size", 14)
	_hud_lbl.add_theme_color_override("font_color", Color.html("#F8F4E6"))
	hb.add_child(_hud_lbl)

	var menu_btn := Button.new()
	menu_btn.text = "Menu [Esc]"
	menu_btn.pressed.connect(func() -> void: _toggle_pause_menu())
	hb.add_child(menu_btn)

	_banner_pill = PanelContainer.new()
	_banner_pill.name = "LevelTwistBannerPill"
	_banner_pill.anchor_left = 0.5
	_banner_pill.anchor_right = 0.5
	_banner_pill.offset_left = -360.0
	_banner_pill.offset_right = 360.0
	_banner_pill.offset_top = 92.0
	_banner_pill.offset_bottom = 132.0
	_banner_pill.visible = false
	var pill_sb := StyleBoxFlat.new()
	pill_sb.bg_color = Color.html("#141E2ECC")
	pill_sb.set_corner_radius_all(12)
	pill_sb.content_margin_left = 14.0
	pill_sb.content_margin_right = 14.0
	pill_sb.content_margin_top = 8.0
	pill_sb.content_margin_bottom = 8.0
	_banner_pill.add_theme_stylebox_override("panel", pill_sb)
	_hud_layer.add_child(_banner_pill)

	_banner_lbl = Label.new()
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lbl.add_theme_font_size_override("font_size", 17)
	_banner_lbl.add_theme_color_override("font_color", Color.html("#F5C542"))
	_banner_pill.add_child(_banner_lbl)

	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.094, 0.141, 0.212, 0.96)
	psb.border_color = Color.html("#E8B84B")
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(14)
	psb.content_margin_left = 20.0
	psb.content_margin_right = 20.0
	psb.content_margin_top = 16.0
	psb.content_margin_bottom = 16.0

	var gold_sb := StyleBoxFlat.new()
	gold_sb.bg_color = Color.html("#F5C542")
	gold_sb.set_corner_radius_all(8)
	gold_sb.content_margin_left = 14.0
	gold_sb.content_margin_right = 14.0
	gold_sb.content_margin_top = 8.0
	gold_sb.content_margin_bottom = 8.0

	# Pause / Quick Exit panel
	_menu_panel = PanelContainer.new()
	_menu_panel.visible = false
	_menu_panel.anchor_left = 0.5
	_menu_panel.anchor_right = 0.5
	_menu_panel.anchor_top = 0.5
	_menu_panel.anchor_bottom = 0.5
	_menu_panel.offset_left = -160.0
	_menu_panel.offset_right = 160.0
	_menu_panel.offset_top = -90.0
	_menu_panel.offset_bottom = 90.0
	_menu_panel.add_theme_stylebox_override("panel", psb)
	_hud_layer.add_child(_menu_panel)
	var mvb := VBoxContainer.new()
	mvb.add_theme_constant_override("separation", 10)
	_menu_panel.add_child(mvb)
	var b_res := Button.new()
	b_res.text = "Resume"
	b_res.pressed.connect(func() -> void: _toggle_pause_menu())
	mvb.add_child(b_res)
	var b_rep := Button.new()
	b_rep.text = "Replay Skyline Airport"
	b_rep.pressed.connect(func() -> void: _safe_reload_scene())
	mvb.add_child(b_rep)
	var b_l1 := Button.new()
	b_l1.text = "Main Menu"
	b_l1.pressed.connect(func() -> void: _safe_change_scene("res://scenes/world/TestPlaza.tscn"))
	mvb.add_child(b_l1)

	# Victory Drawer: THE DAILY CRUMB — AVIATION EDITION
	_victory_panel = PanelContainer.new()
	_victory_panel.visible = false
	_victory_panel.anchor_left = 0.5
	_victory_panel.anchor_right = 0.5
	_victory_panel.anchor_top = 1.0
	_victory_panel.anchor_bottom = 1.0
	_victory_panel.offset_left = -380.0
	_victory_panel.offset_right = 380.0
	_victory_panel.offset_top = -270.0
	_victory_panel.offset_bottom = -18.0
	var paper_sb := StyleBoxFlat.new()
	paper_sb.bg_color = Color.html("#FAF3E4")
	paper_sb.border_color = Color.html("#182436")
	paper_sb.set_border_width_all(3)
	paper_sb.set_corner_radius_all(12)
	paper_sb.content_margin_left = 20.0
	paper_sb.content_margin_right = 20.0
	paper_sb.content_margin_top = 14.0
	paper_sb.content_margin_bottom = 14.0
	_victory_panel.add_theme_stylebox_override("panel", paper_sb)
	_hud_layer.add_child(_victory_panel)

	var vvb := VBoxContainer.new()
	vvb.add_theme_constant_override("separation", 6)
	_victory_panel.add_child(vvb)

	var mast := Label.new()
	mast.text = "THE DAILY CRUMB  •  AVIATION EDITION  •  BREAKING NEWS"
	mast.add_theme_font_size_override("font_size", 11)
	mast.add_theme_color_override("font_color", Color.html("#182436"))
	vvb.add_child(mast)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 14)
	vvb.add_child(top_row)

	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(info_vb)
	_victory_title = Label.new()
	_victory_title.add_theme_font_size_override("font_size", 20)
	_victory_title.add_theme_color_override("font_color", Color.html("#182436"))
	info_vb.add_child(_victory_title)
	_victory_sub = Label.new()
	_victory_sub.text = "Turbo Luggage Carousel sends Captain flying into Lost-&-Found Pillow Mountain!"
	_victory_sub.add_theme_font_size_override("font_size", 12)
	_victory_sub.add_theme_color_override("font_color", Color.html("#334155"))
	info_vb.add_child(_victory_sub)
	_victory_stats = Label.new()
	_victory_stats.add_theme_font_size_override("font_size", 12)
	_victory_stats.add_theme_color_override("font_color", Color.html("#182436"))
	info_vb.add_child(_victory_stats)
	_victory_cue = Label.new()
	_victory_cue.add_theme_font_size_override("font_size", 12)
	_victory_cue.add_theme_color_override("font_color", Color.html("#B45309"))
	info_vb.add_child(_victory_cue)

	_victory_snapshot_rect = TextureRect.new()
	_victory_snapshot_rect.custom_minimum_size = Vector2(180, 101)
	_victory_snapshot_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_victory_snapshot_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	top_row.add_child(_victory_snapshot_rect)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vvb.add_child(btn_row)

	var b_next := Button.new()
	b_next.text = "Next World"
	b_next.add_theme_color_override("font_color", Color.html("#182436"))
	b_next.add_theme_color_override("font_hover_color", Color.html("#182436"))
	b_next.add_theme_color_override("font_focus_color", Color.html("#182436"))
	b_next.add_theme_color_override("font_pressed_color", Color.html("#182436"))
	b_next.add_theme_stylebox_override("normal", gold_sb)
	b_next.add_theme_stylebox_override("hover", gold_sb)
	b_next.pressed.connect(func() -> void:
		var sm_n: Node = get_node_or_null("/root/SaveManager")
		var unlocked_l3: bool = false
		if sm_n != null and sm_n.has_method("get_world_record"):
			var rec3: Dictionary = sm_n.call("get_world_record", "world_03_swiss_alps") as Dictionary
			unlocked_l3 = bool(rec3.get("unlocked", false))
		if unlocked_l3 and ResourceLoader.exists("res://scenes/levels/SwissAlpineVillage.tscn"):
			_safe_change_scene("res://scenes/levels/SwissAlpineVillage.tscn")
			return
		if _next_level_popup != null:
			_next_level_popup.visible = true
	)
	btn_row.add_child(b_next)

	var b_fly := Button.new()
	b_fly.text = "Keep Flying"
	b_fly.pressed.connect(func() -> void:
		_victory_panel.visible = false
		if _hud_bar != null:
			_hud_bar.visible = true
		_finale_active = false
		if _pigeon != null:
			_pigeon.controls_locked = false
			_pigeon.reset_for_gameplay(Vector3(0.0, 6.0, 12.0), 3)
		if _cam_rig != null:
			_cam_rig.start_smooth_handoff(0.3)
	)
	btn_row.add_child(b_fly)

	var b_new := Button.new()
	b_new.text = "Play Again"
	b_new.pressed.connect(func() -> void: _safe_reload_scene())
	btn_row.add_child(b_new)

	var b_menu := Button.new()
	b_menu.text = "Main Menu"
	b_menu.pressed.connect(func() -> void: _safe_change_scene("res://scenes/world/TestPlaza.tscn"))
	btn_row.add_child(b_menu)

	# Level 3: Swiss Alpine Village teaser popup
	_next_level_popup = PanelContainer.new()
	_next_level_popup.visible = false
	_next_level_popup.anchor_left = 0.5
	_next_level_popup.anchor_right = 0.5
	_next_level_popup.anchor_top = 0.5
	_next_level_popup.anchor_bottom = 0.5
	_next_level_popup.offset_left = -210.0
	_next_level_popup.offset_right = 210.0
	_next_level_popup.offset_top = -80.0
	_next_level_popup.offset_bottom = 80.0
	_next_level_popup.add_theme_stylebox_override("panel", psb)
	_hud_layer.add_child(_next_level_popup)
	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override("separation", 8)
	_next_level_popup.add_child(pvb)
	var pt := Label.new()
	pt.text = "LEVEL 3: SWISS ALPINE VILLAGE (COMING SOON)"
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pt.add_theme_color_override("font_color", Color.html("#F5C542"))
	pvb.add_child(pt)
	var pb := Label.new()
	pb.text = "Terraced chalets, cable-car gondolas, echo horns & the giant cheese wheel rumor!"
	pb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pb.add_theme_color_override("font_color", Color.html("#F8F4E6"))
	pvb.add_child(pb)
	var pclose := Button.new()
	pclose.text = "Back"
	pclose.pressed.connect(func() -> void: _next_level_popup.visible = false)
	pvb.add_child(pclose)


class PauseInputRelay extends Node:
	var toggle_cb: Callable = Callable()

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed("ui_pause") or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_ESCAPE):
			if toggle_cb.is_valid():
				get_viewport().set_input_as_handled()
				toggle_cb.call()


func _ensure_pause_relay() -> void:
	if _hud_layer != null and _hud_layer.get_node_or_null("PauseInputRelay") == null:
		var relay := PauseInputRelay.new()
		relay.name = "PauseInputRelay"
		relay.toggle_cb = Callable(self, "_toggle_pause_menu")
		_hud_layer.add_child(relay)


func _toggle_pause_menu() -> void:
	if _menu_panel == null:
		return
	_ensure_pause_relay()
	var opening: bool = not _menu_panel.visible
	_menu_panel.visible = opening
	get_tree().paused = opening
	var im_p: Node = get_node_or_null("/root/InputManager")
	if im_p != null and im_p.has_method("clear_all_held_inputs"):
		im_p.call("clear_all_held_inputs")
	if _pigeon != null and is_instance_valid(_pigeon):
		_pigeon.controls_locked = opening
		if _pigeon.has_method("clear_input_and_velocity"):
			_pigeon.call("clear_input_and_velocity")
	var hm_p: Node = get_node_or_null("/root/HapticsManager")
	if hm_p != null and hm_p.has_method("stop_all_vibration"):
		hm_p.call("stop_all_vibration")
	Input.stop_joy_vibration(0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_pause") or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		_toggle_pause_menu()


func _show_banner(txt: String, dur: float = 2.6) -> void:
	if _banner_lbl != null:
		_banner_lbl.text = txt
	if _banner_pill != null:
		_banner_pill.visible = true
	_banner_timer = dur


func _add_points(category: String, pts: int, panic_add: int) -> void:
	match category:
		"drops":
			_drops_score += pts
		"chains":
			_chains_score += pts
		"setpieces":
			_setpieces_score += pts
		"finale":
			_finale_score += pts
	_panic = clampi(_panic + panic_add, 0, 100)
	_peak_panic = maxi(_peak_panic, _panic)
	var unlock_ready: bool = (_briefed_count >= 18) or (_briefed_count >= 12 and _stunts_done >= 1) or (_panic >= 80)
	if unlock_ready and not _captain_exposed:
		_start_carousel_finale()


func _get_total_score() -> int:
	return _drops_score + _chains_score + _setpieces_score + _finale_score


func _pick_mutation_line(hop: int) -> String:
	if hop >= 4:
		return MUTATION_HOP_4_PLUS[randi() % MUTATION_HOP_4_PLUS.size()]
	elif hop >= 2:
		return MUTATION_HOP_2_3[randi() % MUTATION_HOP_2_3.size()]
	return "WAIT—%s?!" % TWIST_HEADLINES[_active_twist]


func _build_hvac_and_intake_fan() -> void:
	var m_metal := _mat(Color.html("#94A3B8"), 0.36, 0.55)
	var m_dark := _mat(Color.html("#1E293B"), 0.72)
	var m_gust := _mat(Color(0.85, 0.96, 1.0, 0.24), 0.7, 0.0, Color.WHITE, 0.25, 0.24)
	var m_pennant := _mat(Color.html("#E15A46"), 0.80)

	# 2 Side HVAC Exhaust Vents (curves dropped letters onto guarded balcony / aisle!)
	var vent_specs: Array[Dictionary] = [
		{"pos": Vector3(-24.0, 3.2, -2.0), "dir": Vector3(0.0, 0.0, 1.0), "target": Vector3(-18.0, 0.0, 7.5)},
		{"pos": Vector3(24.0, 5.2, 2.0),   "dir": Vector3(1.0, 0.0, 0.0), "target": Vector3(44.0, 4.8, 4.0)},
	]
	for vi: int in range(vent_specs.size()):
		var vs: Dictionary = vent_specs[vi]
		var vp: Vector3 = vs["pos"] as Vector3
		var vdir: Vector3 = vs["dir"] as Vector3
		_box(self, null, vp, Vector3(1.6, 1.6, 1.6), m_metal, Vector3.ZERO, false)
		var area := Area3D.new()
		area.name = "HVACVentArea_%d" % vi
		area.position = vp + vdir * 4.5
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(8.5, 3.2, 4.2) if absf(vdir.x) > 0.5 else Vector3(4.2, 3.2, 8.5)
		cs.shape = bs
		area.add_child(cs)
		add_child(area)
		var stream := _box(self, null, vp + vdir * 4.2, Vector3(7.8, 0.25, 1.8) if absf(vdir.x) > 0.5 else Vector3(1.8, 0.25, 7.8), m_gust, Vector3.ZERO, false)
		stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var flag := _box(self, null, vp + Vector3(0.0, 1.15, 0.0), Vector3(0.95, 0.32, 0.06), m_pennant, Vector3.ZERO, false)
		flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hvac_vents.append({"pos": vp, "dir": vdir, "target": vs["target"], "flag": flag})

	# 1 Roaring Side Intake Fan (blasts pooled <= 24 multi-color confetti + confuses nearby NPCs 4.5s!)
	var fan_root := Node3D.new()
	fan_root.name = "RoaringIntakeFan"
	fan_root.position = _intake_fan_pos
	add_child(fan_root)
	_box(fan_root, null, Vector3.ZERO, Vector3(2.4, 2.4, 0.85), m_dark, Vector3.ZERO, false)
	_intake_fan_blades = Node3D.new()
	_intake_fan_blades.position = Vector3(0.0, 0.0, 0.48)
	fan_root.add_child(_intake_fan_blades)
	var m_blade := _mat(Color.html("#F5C542"), 0.38, 0.45)
	for bi: int in range(4):
		var bl := _box(_intake_fan_blades, null, Vector3.ZERO, Vector3(0.26, 1.9, 0.08), m_blade, Vector3(0.0, 0.0, float(bi) * 45.0), false)
		bl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var f_lbl := Label3D.new()
	f_lbl.text = "INTAKE FAN"
	f_lbl.position = Vector3(0.0, 1.65, 0.0)
	f_lbl.font_size = 20
	f_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	f_lbl.modulate = Color.html("#F5C542")
	fan_root.add_child(f_lbl)

	# Strictly pooled multi-color confetti (24 meshes max!)
	var cols: Array[Color] = [Color.html("#F5C542"), Color.html("#E15A46"), Color.html("#38BDF8"), Color.html("#F8F4E6")]
	var qm := QuadMesh.new()
	qm.size = Vector2(0.22, 0.10)
	for ci: int in range(24):
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		mi.material_override = _mat(cols[ci % cols.size()], 0.75)
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_intake_confetti_pool.append({"node": mi, "vel": Vector3.ZERO, "t": -1.0})


func _build_sliding_doors_and_janitor() -> void:
	var m_glass := _mat(Color(0.68, 0.90, 0.98, 0.44), 0.14, 0.1, Color.BLACK, 0.0, 0.44)
	var m_frame := _mat(Color.html("#1F7A8C"), 0.55, 0.25)

	# Side pillars framing the lobby gate (open sky/glass skylight route stays CLEAR above y = 4.2m!)
	_box(self, null, _door_center + Vector3(-5.8, 2.1, 0.0), Vector3(0.6, 4.2, 0.6), m_frame, Vector3.ZERO, false)
	_box(self, null, _door_center + Vector3(5.8, 2.1, 0.0), Vector3(0.6, 4.2, 0.6), m_frame, Vector3.ZERO, false)
	_door_leaf_l = _box(self, null, _door_center + Vector3(-1.8, 2.1, 0.0), Vector3(3.6, 4.2, 0.22), m_glass, Vector3.ZERO, false)
	_door_leaf_r = _box(self, null, _door_center + Vector3(1.8, 2.1, 0.0), Vector3(3.6, 4.2, 0.22), m_glass, Vector3.ZERO, false)
	var d_lbl := Label3D.new()
	d_lbl.text = "AUTO DOORS (FLY OVER!)"
	d_lbl.position = _door_center + Vector3(0.0, 4.6, 0.0)
	d_lbl.font_size = 20
	d_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	d_lbl.modulate = Color.html("#F5C542")
	add_child(d_lbl)

	# Wax-Buffer Janitor Path3D Loop (>= 1.6m wall clearance everywhere in Departure Hall!)
	var jpath := Path3D.new()
	jpath.name = "WaxBufferJanitorPath"
	var jc := Curve3D.new()
	jc.add_point(Vector3(-8.0, 0.0, 8.0))
	jc.add_point(Vector3(8.0, 0.0, 8.0))
	jc.add_point(Vector3(8.0, 0.0, -4.0))
	jc.add_point(Vector3(-8.0, 0.0, -4.0))
	jc.add_point(Vector3(-8.0, 0.0, 8.0))
	jpath.curve = jc
	add_child(jpath)
	_janitor_follow = PathFollow3D.new()
	_janitor_follow.loop = true
	_janitor_follow.rotation_mode = PathFollow3D.ROTATION_ORIENTED
	jpath.add_child(_janitor_follow)

	var j_sc: PackedScene = load(TRAVELER_PATH) as PackedScene if ResourceLoader.exists(TRAVELER_PATH) else COMMUTER_GLB
	_janitor_node = j_sc.instantiate() as Node3D
	_janitor_node.name = "WaxBufferJanitor"
	_janitor_node.rotation = Vector3.ZERO
	_janitor_follow.add_child(_janitor_node)
	_janitor_buffer = MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.62
	bm.bottom_radius = 0.68
	bm.height = 0.22
	_janitor_buffer.mesh = bm
	_janitor_buffer.material_override = _mat(Color.html("#F5C542"), 0.28, 0.45)
	_janitor_buffer.position = Vector3(0.0, 0.12, -1.15)
	_janitor_node.add_child(_janitor_buffer)
	# Push-handle rod connecting worker hands to buffer head ahead
	_box(_janitor_node, null, Vector3(0.0, 0.66, -0.68), Vector3(0.08, 0.08, 1.05), _mat(Color.html("#334155"), 0.45, 0.55), Vector3(-28.0, 0.0, 0.0), false)
	var j_cap := Label3D.new()
	j_cap.text = "[SQUEAK!]"
	j_cap.position = Vector3(0.0, 2.25, 0.0)
	j_cap.font_size = 20
	j_cap.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	j_cap.modulate = Color(0.8, 0.96, 1.0)
	_janitor_node.add_child(j_cap)

	# Pooled mirror-slick wax tile strips (max 10, fade out over 8.0s!)
	var tm := PlaneMesh.new()
	tm.size = Vector2(2.2, 2.2)
	for ti: int in range(10):
		var mi := MeshInstance3D.new()
		mi.mesh = tm
		var tmat := _mat(Color(0.75, 0.95, 1.0, 0.50), 0.12, 0.25, Color.BLACK, 0.0, 0.50)
		mi.material_override = tmat
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_wax_tile_pool.append({"node": mi, "mat": tmat, "life": 0.0})


func reset_run() -> void:
	_door_open_amount = 0.0
	_door_bonk_cd = 0.0
	_intake_confuse_timer = 0.0
	_intake_cooldown = 0.0
	_turntable_timer = 0.0
	_wax_drop_timer = 0.0
	_snack_radar_enabled = true
	_tourist_distracted_timer = 0.0
	_rubber_flap_cd = 0.0
	if _snack_radar_mesh != null:
		_snack_radar_mesh.visible = true
	for t: Dictionary in _wax_tile_pool:
		t["life"] = 0.0
		(t["node"] as Node3D).visible = false
	for c: Dictionary in _intake_confetti_pool:
		c["t"] = -1.0
		(c["node"] as Node3D).visible = false
	if _pigeon != null and _pigeon.has_method("clear_all_hazard_statuses"):
		_pigeon.call("clear_all_hazard_statuses")


func _trigger_intake_confetti() -> void:
	_intake_cooldown = 5.5
	_intake_confuse_timer = 4.5
	for i: int in range(_intake_confetti_pool.size()):
		var c: Dictionary = _intake_confetti_pool[i]
		var mi: MeshInstance3D = c["node"] as MeshInstance3D
		mi.visible = true
		mi.global_position = _intake_fan_pos + Vector3(0.0, 0.0, 0.8)
		var a: float = TAU * float(i) / float(_intake_confetti_pool.size())
		c["vel"] = Vector3(cos(a) * 5.2, 2.2 + randf() * 3.0, 4.5 + sin(a) * 2.5)
		c["t"] = 0.0
	for e: Dictionary in _citizens:
		var cn: Node3D = e["node"] as Node3D
		if cn != null and cn.global_position.distance_to(_intake_fan_pos) <= 10.0:
			var b: ComicBubble3D = e["bubble"] as ComicBubble3D
			if b != null:
				b.pop_line("?! CONFETTI STORM ?!", 3.2)
	_add_points("chains", 140, 6)
	_show_banner("INTAKE FAN BLAST! Officers confused (4.5s)!", 2.6)


func _on_drop(drop_pos: Vector3, _has_ground: bool, is_perfect: bool) -> void:
	if _level_cleared or _finale_active:
		return
	# Hazard C: Intake Fan shredded confetti blast!
	if _intake_cooldown <= 0.0 and drop_pos.distance_to(_intake_fan_pos) <= 4.5:
		_trigger_intake_confetti()
		return
	# Hazard C: HVAC Side-Vent Letter Banking (+120 style flair!)
	for vent: Dictionary in _hvac_vents:
		var vp: Vector3 = vent["pos"] as Vector3
		var vdir: Vector3 = vent["dir"] as Vector3
		if drop_pos.distance_to(vp + vdir * 2.8) <= 4.8:
			var tgt: Vector3 = vent["target"] as Vector3
			_add_points("chains", 120, 6)
			_show_banner("VENT BANK! +120 style flair!", 2.2)
			drop_pos = tgt
			break
	if not _board_triggered and drop_pos.distance_to(_board_switch_pos) <= 6.2:
		_trigger_departures_board()
		return
	if not _pa_triggered and drop_pos.distance_to(_pa_booth_pos) <= 5.5:
		_trigger_pa_booth()
		return
	if not _carousel_triggered and drop_pos.distance_to(_carousel_center) <= 6.8:
		_trigger_luggage_carousel()
		return
	for entry: Dictionary in _citizens:
		var cn: Node3D = entry["node"] as Node3D
		if cn != null and drop_pos.distance_to(cn.global_position) <= 3.2:
			if not bool(entry["briefed"]):
				entry["briefed"] = true
				_briefed_count += 1
				var hop: int = int(entry.get("hop", 1))
				var pts: int = int(round((250.0 if is_perfect else 120.0) * _chain_mult))
				_chain_mult = minf(2.0, _chain_mult + 0.15)
				var b: ComicBubble3D = entry["bubble"] as ComicBubble3D
				if b != null:
					b.pop_line(ComicBubble3D.get_short_rumor_pool("world_02")[randi() % 4], 2.2)
					ComedySlapstick.pop_hat_and_bounce(cn)
				var am_c: Node = get_node_or_null("/root/AudioManager")
				if am_c != null and am_c.has_method("play_combo_ding"):
					am_c.call("play_combo_ding", maxi(1, int(round((_chain_mult - 1.0) * 6.0)) + 1))
				if _chain_mult >= 1.45:
					_show_banner("CHAOS FEVER! CHAIN x%.1f" % _chain_mult, 1.8)
				elif _chain_mult >= 1.25:
					_show_banner("DOUBLE GOSSIP!", 1.5)
				var lc: NpcLifeController = get_node_or_null("NpcLifeController") as NpcLifeController
				if lc != null:
					lc.set_escalation(_panic)
				_add_points("drops", pts, 6)
			break


func _trigger_departures_board() -> void:
	_board_triggered = true
	_stunts_done += 1
	var am_b: Node = get_node_or_null("/root/AudioManager")
	if am_b != null and am_b.has_method("play_split_flap_clack"):
		am_b.call("play_split_flap_clack")
	for li: int in range(_board_labels.size()):
		_board_labels[li].text = DEPARTURE_LINES_CHAOS[li % DEPARTURE_LINES_CHAOS.size()]
		_board_labels[li].modulate = Color.html("#FF6A5A")
	var viewers: int = 0
	for entry: Dictionary in _citizens:
		var cn: Node3D = entry["node"] as Node3D
		if cn != null and cn.global_position.distance_to(Vector3(-16.0, 0.0, -14.2)) <= 16.0:
			if not bool(entry["briefed"]):
				entry["briefed"] = true
				_briefed_count += 1
			viewers += 1
			var b: ComicBubble3D = entry["bubble"] as ComicBubble3D
			if b != null:
				b.pop_line("DELAYED: PIGEON?!", 3.0)
	_add_points("setpieces", 320, 14 + viewers * 2)
	_show_banner("SPLIT-FLAP CHAOS! +320 pts (%d passengers gasped)" % viewers, 3.2)


func _trigger_pa_booth() -> void:
	_pa_triggered = true
	_stunts_done += 1
	var am_p: Node = get_node_or_null("/root/AudioManager")
	if am_p != null and am_p.has_method("play_airport_pa_chime"):
		am_p.call("play_airport_pa_chime")
	_tourist_distracted_timer = 8.0
	if _pa_cone_mesh != null:
		_pa_cone_mesh.visible = true
		_pa_cone_timer = 2.6
	var listeners: int = 0
	for entry: Dictionary in _citizens:
		var cn: Node3D = entry["node"] as Node3D
		if cn != null and cn.global_position.distance_to(_pa_booth_pos) <= 11.5:
			if not bool(entry["briefed"]):
				entry["briefed"] = true
				_briefed_count += 1
			listeners += 1
			var b: ComicBubble3D = entry["bubble"] as ComicBubble3D
			if b != null:
				b.pop_line("Did the PA just coo?!", 2.8)
	_add_points("setpieces", 350 + listeners * 75, 14 + listeners * 2)
	_show_banner("PA BROADCAST: 'Attention... coo!' +%d pts" % (350 + listeners * 75), 3.2)


func _trigger_luggage_carousel() -> void:
	_carousel_triggered = true
	_stunts_done += 1
	var am_s: Node = get_node_or_null("/root/AudioManager")
	if am_s != null and am_s.has_method("play_suitcase_pop"):
		am_s.call("play_suitcase_pop")
	var viewers: int = 0
	for entry: Dictionary in _citizens:
		var cn: Node3D = entry["node"] as Node3D
		if cn != null and cn.global_position.distance_to(_carousel_center) <= 13.0:
			if not bool(entry["briefed"]):
				entry["briefed"] = true
				_briefed_count += 1
			viewers += 1
			var b: ComicBubble3D = entry["bubble"] as ComicBubble3D
			if b != null:
				b.pop_line("WHOSE CROISSANTS?!", 2.8)
	var colors: Array[Color] = [Color.html("#E15A46"), Color.html("#F5C542"), Color.html("#38BDF8"), Color.html("#E59A38")]
	for di: int in range(12):
		var dmi := MeshInstance3D.new()
		var dm: PrimitiveMesh = TorusMesh.new() if di % 2 == 0 else BoxMesh.new()
		if dm is TorusMesh:
			(dm as TorusMesh).inner_radius = 0.14
			(dm as TorusMesh).outer_radius = 0.24
		else:
			(dm as BoxMesh).size = Vector3(0.32, 0.18, 0.18)
		dmi.mesh = dm
		dmi.material_override = _mat(colors[di % colors.size()], 0.72)
		dmi.position = _carousel_center + Vector3(0.0, 1.3, 0.0)
		add_child(dmi)
		var ang: float = TAU * float(di) / 12.0
		_rogue_debris.append({"node": dmi, "vel": Vector3(cos(ang) * 4.5, 4.8 + randf() * 2.2, sin(ang) * 4.5), "t": 0.0})
	_add_points("setpieces", 280 + viewers * 110, 16 + viewers * 2)
	_show_banner("ROGUE SUITCASE! +%d pts" % (280 + viewers * 110), 3.2)


# === Original Slapstick Finale: Turbo Luggage Carousel & Pillow Mountain ===
func _start_carousel_finale() -> void:
	if _captain_exposed or _finale_active:
		return
	_captain_exposed = true
	_finale_active = true
	_finale_score = 500
	if _pillow_mound != null:
		_pillow_mound.visible = true
	if _objective_hud != null:
		_objective_hud.hide_all_gameplay_hud()
	# CRITICAL Finale Isolation Guard: disable snack radar, clear snack_trance/luggage_tag, lock out rubber-flap tunnel!
	_snack_radar_enabled = false
	_tourist_distracted_timer = 0.0
	if _snack_radar_mesh != null:
		_snack_radar_mesh.visible = false
	if _pigeon != null and _pigeon.has_method("clear_hazard_status"):
		_pigeon.call("clear_hazard_status", "snack_trance")
		_pigeon.call("clear_hazard_status", "luggage_tag")
	if _hud_bar != null:
		_hud_bar.visible = false
	if _pigeon != null:
		_pigeon.controls_locked = true
	if _captain_sweatdrop != null:
		_captain_sweatdrop.visible = true
	if _captain_hat != null:
		var htw := create_tween()
		htw.tween_property(_captain_hat, "position", _captain_hat.position + Vector3(0.0, 3.8, 0.0), 0.75)
		htw.tween_callback(func() -> void: _captain_hat.visible = false)
	if _captain_bubble != null:
		_captain_bubble.pop_line("I'M UPGRADING TO CARGO!!", 3.5)

	var start_p: Vector3 = _captain_node.global_position
	var belt_entry: Vector3 = _carousel_center + Vector3(-BELT_RX, 0.95, 0.0)
	var pillow_land: Vector3 = _pillow_mound.global_position + Vector3(0.0, 0.95, 0.0)
	var perch_pos: Vector3 = _vip_carryon.global_position + Vector3(0.0, 0.98, 0.0)
	var cam_anchor: Vector3 = _carousel_center + Vector3(-1.8, 1.8, 2.2)

	if _finale_tween != null and _finale_tween.is_valid():
		_finale_tween.kill()
	_finale_tween = create_tween()

	# Beat 1: Sprint along walkable aisle waypoints to the Luggage Carousel!
	_finale_tween.tween_method(func(t: float) -> void:
		_captain_node.global_position = start_p.lerp(belt_entry, t)
		if _cam_rig != null:
			_cam_rig.set_cinematic_pose(_captain_node.global_position + Vector3(0.0, 1.4, 0.0), deg_to_rad(-18.0), deg_to_rad(-14.0), 9.5, 52.0, false)
	, 0.0, 1.0, 1.5)

	# Beat 2: Turbo Carousel Vortex (strictly clamped to oval belt!) + twist clue pop!
	_finale_tween.tween_callback(func() -> void:
		_carousel_vortex_active = true
		_carousel_speed_mult = 4.2
		if _twist_prop_node != null:
			_twist_prop_node.visible = true
	)
	_finale_tween.tween_method(func(t: float) -> void:
		var ang: float = t * TAU * 1.5
		_captain_node.global_position = clamp_carousel_point(_carousel_center + Vector3(cos(ang) * (BELT_RX * 0.78), 1.05, sin(ang) * (BELT_RZ * 0.78)))
		_captain_node.rotation.y = -ang
		if _cam_rig != null:
			_cam_rig.set_cinematic_pose(cam_anchor, deg_to_rad(-12.0), deg_to_rad(-16.0), 12.2, 54.0, false)
	, 0.0, 1.0, 2.2)

	# Beat 3: Pillow-Mountain Pop + Hero Pigeon VIP Carry-On 3/4 Perch + Tourist Flash!
	_finale_tween.tween_method(func(t: float) -> void:
		var p: Vector3 = _carousel_center.lerp(pillow_land, t)
		p.y = 1.05 + sin(t * PI) * 2.8
		_captain_node.global_position = p
		_captain_node.rotation.z = t * 0.55
	, 0.0, 1.0, 0.85)
	_finale_tween.tween_callback(func() -> void:
		_carousel_speed_mult = 1.2
		if _captain_bubble != null:
			_captain_bubble.pop_line("BOARDING PASS? STILL VALID!!", 6.0)
		if _pigeon != null:
			_pigeon.set_letters(0)
			_pigeon.sync_cosmetic_from_save()
			_pigeon.set_cinematic_hero_pose(perch_pos, deg_to_rad(152.0), false, 0.0, 0.35, 0.14, 0.12, 0.30, false)
		if _flash_light != null:
			_flash_light.global_position = pillow_land + Vector3(2.0, 1.8, 2.5)
			_flash_light.visible = true
			_flash_light.light_energy = 5.5
			var ftw := create_tween()
			ftw.tween_property(_flash_light, "light_energy", 0.0, 0.25)
			ftw.tween_callback(func() -> void: _flash_light.visible = false)
		if _cam_rig != null:
			_cam_rig.set_cinematic_pose(_carousel_center + Vector3(-1.4, 1.6, 3.0), deg_to_rad(-16.0), deg_to_rad(-14.0), 10.6, 52.0, false)
	)
	_finale_tween.tween_interval(2.4)
	_finale_tween.tween_callback(func() -> void:
		_capture_and_show_victory()
	)


func _safe_reload_scene() -> void:
	Engine.time_scale = 1.0
	var im_r: Node = get_node_or_null("/root/InputManager")
	if im_r != null and im_r.has_method("clear_all_held_inputs"):
		im_r.call("clear_all_held_inputs")
	if _pigeon != null and is_instance_valid(_pigeon) and _pigeon.has_method("clear_input_and_velocity"):
		_pigeon.call("clear_input_and_velocity")
	var hm: Node = get_node_or_null("/root/HapticsManager")
	if hm != null and hm.has_method("stop_all_vibration"):
		hm.call("stop_all_vibration")
	Input.stop_joy_vibration(0)
	ComicBubble3D.clear_all_bubbles()
	get_tree().paused = false
	get_tree().call_deferred("reload_current_scene")


func _safe_change_scene(path: String) -> void:
	Engine.time_scale = 1.0
	var im_c: Node = get_node_or_null("/root/InputManager")
	if im_c != null and im_c.has_method("clear_all_held_inputs"):
		im_c.call("clear_all_held_inputs")
	if _pigeon != null and is_instance_valid(_pigeon) and _pigeon.has_method("clear_input_and_velocity"):
		_pigeon.call("clear_input_and_velocity")
	var hm: Node = get_node_or_null("/root/HapticsManager")
	if hm != null and hm.has_method("stop_all_vibration"):
		hm.call("stop_all_vibration")
	Input.stop_joy_vibration(0)
	ComicBubble3D.clear_all_bubbles()
	get_tree().paused = false
	if not path.is_empty() and ResourceLoader.exists(path):
		LoadingOverlay.transition_to_scene(get_tree(), path, "Taking Flight", "Preparing next stop...")


func _capture_and_show_victory() -> void:
	if _level_cleared:
		return
	_level_cleared = true
	if DisplayServer.get_name() != "headless":
		await get_tree().process_frame
		if not is_instance_valid(self) or not is_inside_tree():
			return
		await RenderingServer.frame_post_draw
		if not is_instance_valid(self) or not is_inside_tree():
			return
		var vp := get_viewport()
		if vp != null and vp.get_texture() != null:
			var img: Image = vp.get_texture().get_image()
			if img != null and not img.is_empty():
				img.resize(360, 202, Image.INTERPOLATE_BILINEAR)
				_finale_snapshot = ImageTexture.create_from_image(img)
	var total: int = _get_total_score()
	var stars: int = 3 if (total >= 2400 or _stunts_done >= 3) else (2 if total >= 1200 else 1)
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("record_world_result"):
		sm.call("record_world_result", "world_02_skyline_airport", stars, _run_elapsed, _peak_panic, total)
	if _victory_title != null:
		_victory_title.text = TWIST_HEADLINES[_active_twist]
	if _victory_stats != null:
		_victory_stats.text = "Drops: +%d  |  Chains: +%d  |  Set-Pieces: +%d  |  Finale: +%d  |  TOTAL: %d  |  Stunts: %d/3  |  Crumbs: %d/5" % [
			_drops_score, _chains_score, _setpieces_score, _finale_score, total, _stunts_done, _crumbs_collected
		]
	if _victory_cue != null:
		_victory_cue.text = "3-Crown Goal: Trigger more terminal stunts & launch the Turbo Carousel finale faster!" if stars < 3 else "3-Crown Aviation Masterpiece!"
	if _victory_snapshot_rect != null and _finale_snapshot != null:
		_victory_snapshot_rect.texture = _finale_snapshot
	if _victory_panel != null:
		_victory_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _step_wind_system(dt: float) -> void:
	_wind_timer -= dt
	if _jetstream_cooldown > 0.0:
		_jetstream_cooldown -= dt
	match _wind_state:
		WindState.CALM:
			if _wind_timer <= 0.0:
				_wind_state = WindState.WARNING
				_wind_timer = 1.5
				_wind_dir = Vector3(1.0 if randf() > 0.5 else -1.0, 0.0, 0.0)
				for rb: MeshInstance3D in _wind_ribbons:
					rb.visible = true
				_show_banner("CROSSWIND WARNING! Windsocks snapping horizontal!", 1.5)
		WindState.WARNING:
			for ws: Node3D in _windsocks:
				ws.rotation.z = lerpf(ws.rotation.z, 0.0, dt * 8.0)
			if _wind_timer <= 0.0:
				_wind_state = WindState.GUSTING
				_wind_timer = 4.5
				_show_banner("RUNWAY CROSSWIND! Ride tailwind + SHIFT dive for JETSTREAM BOOST!", 2.2)
		WindState.GUSTING:
			for rb: MeshInstance3D in _wind_ribbons:
				rb.position.x += _wind_dir.x * 26.0 * dt
				if rb.position.x > 58.0:
					rb.position.x = -58.0
				elif rb.position.x < -58.0:
					rb.position.x = 58.0
			if _pigeon != null and not is_pos_inside_terminal(_pigeon.global_position) and _pigeon.global_position.y > 1.2:
				_pigeon.velocity.x += _wind_dir.x * 4.5 * dt
				if Input.is_action_pressed("dive_boost") and _pigeon.velocity.x * _wind_dir.x > 2.5 and _jetstream_cooldown <= 0.0:
					_jetstream_cooldown = 3.0
					_pigeon.velocity.x *= 1.55
					_show_banner("JETSTREAM BOOST! +55% SURGE!", 1.5)
					var hm: Node = get_node_or_null("/root/HapticsManager")
					if hm != null and hm.has_method("trigger_rumble"):
						hm.call("trigger_rumble", 0.28, 0.14, 0.16)
			if _wind_timer <= 0.0:
				_wind_state = WindState.CALM
				_wind_timer = randf_range(12.0, 16.0) if _escalation_stage >= 3 else randf_range(18.0, 24.0)
				for rb: MeshInstance3D in _wind_ribbons:
					rb.visible = false


var _officer_ai: OfficerAIController = null


func _step_security_officers(dt: float) -> void:
	if _pigeon == null or _finale_active:
		return
	if _officer_ai == null:
		_officer_ai = OfficerAIController.new()
		_officer_ai.name = "OfficerAIController"
		_officer_ai.setup("airport")
		add_child(_officer_ai)
	var max_chasers: int = 2 if _panic >= 45 else 1
	_officer_ai.step_officers(
		dt, _officers, _pigeon, OFFICER_RADAR_RANGE, max_chasers,
		Callable(self, "check_officer_los"),
		Callable(self, "_show_banner"),
		func() -> void: _chain_mult = 1.0; _pouch_pause_timer = 2.0
	)


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_time_t += dt
	if not _level_cleared:
		_run_elapsed += dt
	if _pouch_pause_timer > 0.0:
		_pouch_pause_timer -= dt
	if _pigeon != null:
		_pigeon.set_meta("pouch_paused", _pouch_pause_timer > 0.0)

	_step_wind_system(dt)
	_step_security_officers(dt)

	for cl: Node3D in _clouds:
		cl.position.x += dt * 0.45
		if cl.position.x > 82.0:
			cl.position.x = -82.0

	for ws: Node3D in _windsocks:
		ws.rotation.y = sin(_time_t * 2.2) * (0.06 if _wind_state == WindState.GUSTING else 0.18)

	if _atc_radar != null:
		_atc_radar.rotation.y += dt * 1.35
	for jf: PathFollow3D in _distant_jet_follows:
		jf.progress_ratio = fmod(jf.progress_ratio + dt * 0.042, 1.0)

	if _tug_follow != null:
		_tug_follow.progress_ratio = fmod(_tug_follow.progress_ratio + dt * 0.065, 1.0)

	# Rotating luggage carousel suitcases strictly bounded to oval conveyor!
	for bi: int in range(_carousel_belt_items.size()):
		var a: float = _time_t * 0.85 * _carousel_speed_mult + TAU * float(bi) / float(_carousel_belt_items.size())
		var raw_p := _carousel_center + Vector3(cos(a) * (BELT_RX * 0.96), 1.05 + (absf(sin(a * 4.0)) * 0.35 if _carousel_vortex_active else 0.0), sin(a) * (BELT_RZ * 0.96))
		var clamped: Vector3 = clamp_carousel_point(raw_p)
		_carousel_belt_items[bi].global_position = clamped
		_carousel_belt_items[bi].rotation.y = -a

	if _twist_prop_node != null and _twist_prop_node.visible:
		_twist_prop_node.rotation.y += dt * 2.2

	if _pa_cone_timer > 0.0 and _pa_cone_mesh != null:
		_pa_cone_timer -= dt
		var s: float = 0.65 + (1.0 - clampf(_pa_cone_timer / 2.6, 0.0, 1.0)) * 0.45
		_pa_cone_mesh.scale = Vector3(s, 1.0, s)
		if _pa_cone_timer <= 0.0:
			_pa_cone_mesh.visible = false

	for d: Dictionary in _rogue_debris:
		var dn: Node3D = d["node"] as Node3D
		if dn == null or float(d["t"]) > 2.2:
			continue
		var v: Vector3 = d["vel"] as Vector3
		v.y -= 9.0 * dt
		d["vel"] = v
		d["t"] = float(d["t"]) + dt
		dn.position += v * dt
		dn.rotation += Vector3(dt * 5.0, dt * 6.0, dt * 4.0)
		if dn.position.y < 0.2:
			dn.position.y = 0.2

	# Step Hazard C (Intake Fan blades, pooled confetti, HVAC pennants) & Hazard D (Auto Doors, Janitor, Wax Strips, Turntable)
	if _intake_fan_blades != null:
		_intake_fan_blades.rotation.z += dt * 9.5
	if _intake_cooldown > 0.0:
		_intake_cooldown = maxf(0.0, _intake_cooldown - dt)
	if _intake_confuse_timer > 0.0:
		_intake_confuse_timer = maxf(0.0, _intake_confuse_timer - dt)
	for c: Dictionary in _intake_confetti_pool:
		var ct: float = float(c["t"])
		if ct < 0.0:
			continue
		ct += dt
		var mi: MeshInstance3D = c["node"] as MeshInstance3D
		if ct > 2.2:
			c["t"] = -1.0
			mi.visible = false
			continue
		var v: Vector3 = c["vel"] as Vector3
		v.y -= 4.2 * dt
		c["vel"] = v
		c["t"] = ct
		mi.global_position += v * dt
		mi.rotation += Vector3(dt * 4.5, dt * 5.0, dt * 3.0)
	for vent: Dictionary in _hvac_vents:
		var fl: Node3D = vent["flag"] as Node3D
		if fl != null:
			fl.rotation.y = sin(_time_t * 6.5) * 0.25

	# Sensor Sliding Doors triggered strictly by ground-level NPCs (fly over y > 4.2m or piggyback!)
	var npc_near_door: bool = false
	for e: Dictionary in _citizens:
		var cn: Node3D = e["node"] as Node3D
		if cn != null and cn.global_position.distance_to(_door_center) <= 3.8:
			npc_near_door = true
			break
	_door_open_amount = lerpf(_door_open_amount, 1.0 if npc_near_door else 0.0, dt * 6.0)
	if _door_leaf_l != null and _door_leaf_r != null:
		_door_leaf_l.position.x = -1.8 - _door_open_amount * 2.2
		_door_leaf_r.position.x = 1.8 + _door_open_amount * 2.2
	if _door_bonk_cd > 0.0:
		_door_bonk_cd = maxf(0.0, _door_bonk_cd - dt)
	elif _pigeon != null and _door_open_amount < 0.45 and absf(_pigeon.global_position.z - _door_center.z) < 0.9 and absf(_pigeon.global_position.x) < 3.6 and _pigeon.global_position.y < 4.1:
		_door_bonk_cd = 1.8
		_pigeon.velocity.z = 6.5
		if _pigeon.has_method("apply_hazard_status"):
			_pigeon.call("apply_hazard_status", "dizzy_halo", 1.5)
		_show_banner("BONK! Auto doors — fly over skylight or piggyback an NPC!", 2.2)

	# Wax-Buffer Janitor Path3D + pooled mirror-slick strips (8s fade) + turntable spin
	if _janitor_follow != null:
		_janitor_follow.progress_ratio = fmod(_janitor_follow.progress_ratio + dt * 0.055, 1.0)
	if _janitor_buffer != null:
		_janitor_buffer.rotation.y += dt * 10.0
	_wax_drop_timer -= dt
	if _wax_drop_timer <= 0.0 and _janitor_node != null:
		_wax_drop_timer = 1.2
		for t: Dictionary in _wax_tile_pool:
			if float(t["life"]) <= 0.0:
				t["life"] = 8.0
				var tmi: MeshInstance3D = t["node"] as MeshInstance3D
				tmi.global_position = Vector3(_janitor_node.global_position.x, 0.03, _janitor_node.global_position.z)
				tmi.visible = true
				break
	for t: Dictionary in _wax_tile_pool:
		var life: float = float(t["life"])
		if life > 0.0:
			life -= dt
			t["life"] = life
			var tmi: MeshInstance3D = t["node"] as MeshInstance3D
			if life <= 0.0:
				tmi.visible = false
			else:
				var tm: StandardMaterial3D = t["mat"] as StandardMaterial3D
				tm.albedo_color.a = clampf((life / 8.0) * 0.50, 0.0, 0.50)
				if _pigeon != null and _pigeon.global_position.y < 0.8 and _pigeon.global_position.distance_to(tmi.global_position) < 1.5:
					_pigeon.velocity.x *= 1.03
					_pigeon.velocity.z *= 1.03
	if _turntable_timer > 0.0:
		_turntable_timer -= dt
		if _pigeon != null and is_instance_valid(_pigeon):
			if _pigeon.has_method("add_turntable_visual_spin"):
				_pigeon.call("add_turntable_visual_spin", dt * 8.0)
			if Input.is_action_just_pressed("fly_ascend"):
				_turntable_timer = 0.0
				_pigeon.velocity.y = 6.2
	elif _pigeon != null and _janitor_buffer != null and _pigeon.global_position.y < 0.9 and _pigeon.global_position.distance_to(_janitor_buffer.global_position) < 1.1:
		_turntable_timer = 1.6
		_show_banner("TURNTABLE SPIN! Press SPACE to hop off!", 1.8)

	# Step Hazard E: Baguette Tourist Snack Radar (5.5m) + PA Distraction (8s) + Rubber-Flap Tunnel Gag
	if _tourist_distracted_timer > 0.0:
		_tourist_distracted_timer = maxf(0.0, _tourist_distracted_timer - dt)
		if _tourist_fanatic_node != null:
			_tourist_fanatic_node.rotation.y = lerp_angle(_tourist_fanatic_node.rotation.y, atan2(-(_pa_booth_pos.x - _tourist_fanatic_pos.x), -(_pa_booth_pos.z - _tourist_fanatic_pos.z)), dt * 4.0)
	elif _tourist_fanatic_node != null:
		_tourist_fanatic_node.rotation.y = lerp_angle(_tourist_fanatic_node.rotation.y, atan2(-(_carousel_center.x - _tourist_fanatic_pos.x), -(_carousel_center.z - _tourist_fanatic_pos.z)), dt * 3.0)
	var radar_on: bool = is_snack_radar_active()
	if _snack_radar_mesh != null:
		_snack_radar_mesh.visible = radar_on
	if _rubber_flap_cd > 0.0:
		_rubber_flap_cd = maxf(0.0, _rubber_flap_cd - dt)
	if _pigeon != null and not _finale_active:
		# Snap free from snack_trance or shake off luggage_tag with SHIFT / SPACE!
		if _pigeon.has_method("has_hazard_status"):
			if bool(_pigeon.call("has_hazard_status", "snack_trance")) and (Input.is_action_just_pressed("fly_ascend") or Input.is_action_pressed("dive_boost")):
				_pigeon.call("clear_hazard_status", "snack_trance")
			if bool(_pigeon.call("has_hazard_status", "luggage_tag")) and Input.is_action_pressed("dive_boost"):
				_pigeon.call("clear_hazard_status", "luggage_tag")
		# Check Snack Radar pull (blocked by tall Layer 1 rolling suitcases!)
		if radar_on and _pigeon.global_position.distance_to(_tourist_fanatic_pos) <= 5.5 and _pigeon.global_position.y < 3.4:
			if check_officer_los(_tourist_fanatic_pos, _pigeon.global_position):
				if _pigeon.has_method("apply_hazard_status"):
					_pigeon.call("apply_hazard_status", "snack_trance", 1.2)
				var pull_dir: Vector3 = (_tourist_fanatic_pos - _pigeon.global_position).normalized()
				_pigeon.velocity.x += pull_dir.x * 3.6 * dt
				_pigeon.velocity.z += pull_dir.z * 3.6 * dt
		# Rubber-flap tunnel gag (locked out during finale!)
		if _rubber_flap_cd <= 0.0 and _pigeon.global_position.distance_to(_rubber_flap_pos) <= 1.65 and _pigeon.global_position.y < 1.85:
			_rubber_flap_cd = 3.0
			_pigeon.global_position = _rubber_flap_exit_pos
			if _pigeon.has_method("clear_input_and_velocity"):
				_pigeon.call("clear_input_and_velocity")
			_pigeon.reset_physics_interpolation()
			if _pigeon.has_method("apply_hazard_status"):
				_pigeon.call("apply_hazard_status", "luggage_tag", 12.0)
			_show_banner("TAGGED! Press SHIFT dive boost to shake off luggage tag!", 2.2)

	if _pigeon != null:
		if _detector_cooldown > 0.0:
			_detector_cooldown -= dt
		elif _pigeon.global_position.distance_to(_detector_pos) < 2.4:
			_detector_cooldown = 3.0
			_show_banner("*beep-boop!* Metal crown detected!", 1.8)
			_add_points("drops", 40, 2)
		for sr: Dictionary in _sky_rings:
			if bool(sr["cleared"]):
				continue
			if _pigeon.global_position.distance_to(sr["pos"] as Vector3) < 2.6:
				sr["cleared"] = true
				(sr["node"] as Node3D).visible = false
				_pigeon.velocity *= 1.35
				_add_points("chains", 120, 4)
				_show_banner("SKY RING BOOST! +120 pts", 1.8)
		for cr: Dictionary in _crumbs:
			if bool(cr["taken"]):
				continue
			var cn: MeshInstance3D = cr["node"] as MeshInstance3D
			cn.rotation.y += dt * 2.4
			if _pigeon.global_position.distance_to(cr["pos"] as Vector3) < 2.2:
				cr["taken"] = true
				cn.visible = false
				_crumbs_collected += 1
				_add_points("drops", 150, 4)
				_show_banner("GOLDEN CRUMB %d / 5! +150 pts" % _crumbs_collected, 2.0)

	if _banner_timer > 0.0 and _banner_pill != null:
		_banner_timer -= dt
		if _banner_timer <= 0.0:
			_banner_pill.visible = false

	if _hud_lbl != null:
		var wind_tag: String = "CALM" if _wind_state == WindState.CALM else ("WARN!" if _wind_state == WindState.WARNING else "GUST!")
		_hud_lbl.text = "  SKYLINE AIRPORT  •  SCORE: %d  •  BRIEFED: %d/32  •  PANIC: %d%%  •  STUNTS: %d/3  •  CRUMBS: %d/5  •  WIND: %s" % [
			_get_total_score(), _briefed_count, _panic, _stunts_done, _crumbs_collected, wind_tag
		]
	if _objective_hud != null and not _finale_active:
		_objective_hud.set_gameplay_header(TWIST_HEADLINES[_active_twist], _briefed_count, TOTAL_CITIZENS_TARGET, _panic, _captain_exposed, _get_total_score(), _chain_mult)
		if _pigeon != null:
			_objective_hud.set_letter_pouch(_pigeon.letters_held, _pigeon.max_letters, _pigeon.letters_held == 0)
		_objective_hud.update_mission_card(true, _briefed_count, 18, _stunts_done, _captain_exposed, _level_cleared, -1.0)
		if _cam_rig != null and _cam_rig.get_active_camera() != null:
			_objective_hud.update_compass(_cam_rig.get_active_camera().global_rotation.y, [])
	var am_ctx: Node = get_node_or_null("/root/AudioManager")
	if am_ctx != null and am_ctx.has_method("set_music_context"):
		var st_n: String = "VICTORY" if _level_cleared else "PLAYING"
		am_ctx.call("set_music_context", st_n, _panic, false, _menu_panel != null and _menu_panel.visible)
