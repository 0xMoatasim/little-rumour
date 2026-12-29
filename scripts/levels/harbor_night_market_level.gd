class_name HarborNightMarketLevel
extends Node3D

# Level 4 Cartridge: Harbor Night Market (Scenic Coastal Rebuild, ~150m x 120m playable)
# Implements LevelContract:
#   get_refill_points(), get_stunt_nodes(), get_perch_spots(), get_finale_anchor(), apply_escalation_stage(stage)
# Keeps <= 6 real-time warm amber OmniLight3D nodes, 40 unique harbor citizens, NpcLifeController,
# 3 steaming food carts (steam_fog), Harbor Patrol AI, and strictly bounded Duck-Raft finale.

const PLAYER_PIGEON_SCENE: PackedScene = preload("res://scenes/player/PlayerPigeon.tscn")
const CAMERA_RIG_SCENE: PackedScene = preload("res://scenes/player/HeroCameraRig.tscn")
const BUBBLE_SCENE: PackedScene = preload("res://scenes/world/ComicBubble3D.tscn")
const OBJECTIVE_HUD_SCENE: PackedScene = preload("res://scenes/ui/ObjectiveHUD.tscn")
const WATER_SHADER: Shader = preload("res://shaders/harbor_water.gdshader")

const ADMIRAL_PATH: String = "res://assets/models/characters/harbor_admiral.glb"
const CHEF_PATH: String = "res://assets/models/characters/harbor_noodle_chef.glb"
const FISHERMAN_PATH: String = "res://assets/models/characters/harbor_fisherman.glb"
const DOCKWORKER_PATH: String = "res://assets/models/characters/harbor_dockworker.glb"
const VENDOR_PATH: String = "res://assets/models/characters/harbor_lantern_vendor.glb"
const SHOPPER_PATH: String = "res://assets/models/characters/harbor_night_shopper.glb"
const PATROL_PATH: String = "res://assets/models/characters/harbor_patrol.glb"
const LIGHTHOUSE_PATH: String = "res://assets/models/harbor/harbor_lighthouse.glb"
const SAMPAN_PATH: String = "res://assets/models/harbor/harbor_sampan.glb"
const TUGBOAT_PATH: String = "res://assets/models/harbor/harbor_tugboat.glb"
const CRANE_PATH: String = "res://assets/models/harbor/harbor_crane.glb"
const ARCH_PATH: String = "res://assets/models/harbor/lantern_archway.glb"

const COMMUTER_GLB: PackedScene = preload("res://assets/models/characters/citizen_commuter.glb")
const TOURIST_GLB: PackedScene = preload("res://assets/models/characters/citizen_tourist.glb")
const JOURNALIST_GLB: PackedScene = preload("res://assets/models/characters/citizen_journalist.glb")
const GRANDMA_GLB: PackedScene = preload("res://assets/models/characters/citizen_grandma.glb")
const WAITER_GLB: PackedScene = preload("res://assets/models/characters/citizen_waiter.glb")
const BAKER_GLB: PackedScene = preload("res://assets/models/characters/citizen_baker.glb")
const OFFICER_GLB: PackedScene = preload("res://assets/models/characters/citizen_officer.glb")

const TOTAL_CITIZENS_TARGET: int = 40
const MAX_OMNI_LIGHTS: int = 6
const EXPOSE_BRIEF_THRESHOLD: int = 22
const EXPOSE_ALT_BRIEF_THRESHOLD: int = 15
const BASIN_RADIUS: float = 11.5
const OFFICER_CONE_DIST: float = 12.5
const OFFICER_WHISTLE_COOLDOWN_SEC: float = 5.5

const TWIST_HEADLINES: Array[String] = [
	"THE CAPTAIN'S PARROT WAS ELECTED ADMIRAL",
	"THE HARBOR CRANE ONLY LIFTS NOODLES",
	"THE TUGBOAT IS ACTUALLY A GIANT RUBBER DUCK",
]

const MUTATIONS_HOP_2_3: Array[String] = [
	"PARROT IS BOSS?!",
	"FAKE PEARL?!",
]

const MUTATIONS_HOP_4_PLUS: Array[String] = [
	"ACHOO!!",
	"GRAB THE HAT!",
]

enum FinalePhase { NONE, PIER_SPRINT, DUCK_SPLASH, LOOPING_AFTERMATH }

var _pigeon: PlayerPigeon = null
var _cam_rig: HeroCameraRig = null
var _moon_light: DirectionalLight3D = null
var _objective_hud: ObjectiveHUD = null
var _nav_region: NavigationRegion3D = null

var _refill_points: Array[Vector3] = []
var _perch_spots: Array[Vector3] = []
var _stunt_nodes: Array[Node3D] = []
var _crumbs: Array[Dictionary] = []
var _citizens: Array[Dictionary] = []
var _officers: Array[Dictionary] = []
var _omni_count: int = 0
var _paper_boats: Array[Node3D] = []
var _moored_ships: Array[Dictionary] = []
var _seagulls: Array[Dictionary] = []
var _victory_drawer_shown: bool = false
var _fireflies: Array[Dictionary] = []
var _dusk_clouds: Array[Node3D] = []
var _ferry_follow: PathFollow3D = null
var _lighthouse_beam_pivot: Node3D = null
var _tug_steam_puffs: Array[MeshInstance3D] = []

# Harbor Slapstick Hazard: 3 Steaming Dumpling & Noodle Carts (2.5s on / 3.5s off)
var _steam_carts: Array[Dictionary] = []

var _admiral_node: Node3D = null
var _admiral_bubble: ComicBubble3D = null
var _admiral_sweatdrop: Node3D = null
var _admiral_hanky: Node3D = null

var _tugboat_node: Node3D = null
var _tugboat_pos: Vector3 = Vector3(-28.0, 0.0, -24.0)
var _foghorn_wave: MeshInstance3D = null
var _foghorn_wave_timer: float = 0.0
var _foghorn_triggered: bool = false

var _crane_node: Node3D = null
var _crane_pos: Vector3 = Vector3(28.0, 0.0, -14.0)
var _crane_swinging: bool = false
var _crane_triggered: bool = false
var _crane_angle: float = 0.0

var _arch_pos: Vector3 = Vector3(0.0, 0.0, 6.0)
var _arch_triggered: bool = false
var _arch_glow_timer: float = 0.0
var _arch_ribbons: Array[MeshInstance3D] = []

# Harbor Basin Finale: Giant Inflatable Duck Raft Regatta
var _basin_center: Vector3 = Vector3(0.0, -0.35, -34.0)
var _duck_slip_pos: Vector3 = Vector3(-16.0, -0.25, -42.0)
var _hero_bollard_perch: Vector3 = Vector3(12.2, 1.35, -18.0)
var _duck_raft: Node3D = null
var _finale_parrot: Node3D = null
var _finale_twist_prop: Node3D = null
var _finale_splash_ring: MeshInstance3D = null
var _finale_phase: int = FinalePhase.NONE
var _finale_timer: float = 0.0
var _finale_cam_node: Camera3D = null

var _active_twist: int = 0
var _score_drops: int = 0
var _score_chains: int = 0
var _score_stunts: int = 0
var _score_finale: int = 0
var _score: int = 0
var _panic: int = 0
var _briefed_count: int = 0
var _stunts_done: int = 0
var _crumbs_collected: int = 0
var _expose_unlocked: bool = false
var _escalation_stage: int = 0
var _time_t: float = 0.0
var _run_elapsed_sec: float = 0.0
var _whistle_cd_timer: float = 0.0

var _hud_layer: CanvasLayer = null
var _banner_pill: PanelContainer = null
var _banner_lbl: Label = null
var _banner_timer: float = 0.0
var _menu_panel: PanelContainer = null

# Victory Drawer: THE DAILY CRUMB — HARBOR EDITION
var _victory_panel: PanelContainer = null
var _victory_title: Label = null
var _victory_sub: Label = null
var _victory_stats: Label = null
var _victory_cue: Label = null
var _victory_snapshot_rect: TextureRect = null
var _victory_next_btn: Button = null
var _preview_modal: PanelContainer = null


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	StandingSlotRegistry.ensure_initialized()
	StandingSlotRegistry.release_all()

	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("pick_next_story_twist"):
		_active_twist = clampi(int(sm.call("pick_next_story_twist")), 0, TWIST_HEADLINES.size() - 1)
	var score_mgr: Node = get_node_or_null("/root/ScoreManager")
	if score_mgr != null and score_mgr.has_method("reset_run"):
		score_mgr.call("reset_run")

	_moon_light = get_node_or_null("MoonLight") as DirectionalLight3D
	if _moon_light != null:
		_moon_light.light_energy = minf(0.62, _moon_light.light_energy)

	_build_scenic_twilight_backdrop()
	_build_harbor_water_and_piers()
	_build_zone_1_lantern_promenade()
	_build_zone_2_timber_cargo_quay()
	if DisplayServer.get_name() != "headless":
		await get_tree().process_frame
		if not is_instance_valid(self) or not is_inside_tree():
			return
	_build_zone_3_moored_tugboat_pier()
	_build_zone_4_lantern_harbor_basin()
	_build_nearby_ships_and_ferry()
	_build_seagulls_and_fireflies()
	_build_navigation_region()
	if DisplayServer.get_name() != "headless":
		await get_tree().process_frame
		if not is_instance_valid(self) or not is_inside_tree():
			return
	_spawn_harbor_cast()
	_setup_atmosphere_curiosity_and_wardrobe()
	_spawn_player_and_camera()
	var wind := WindSystem.new()
	wind.name = "WindSystem"
	add_child(wind)
	wind.setup("world_04", _pigeon)
	var mail_guide := PigeonMailGuide.new()
	mail_guide.name = "PigeonMailGuide"
	add_child(mail_guide)
	mail_guide.setup("world_04", _pigeon, _refill_points)
	_build_hud_and_aliases()
	ShaderPrewarm.run(self)
	ShaderPrewarm.apply_distance_culling(self, 115.0)
	var audio_mgr: Node = get_node_or_null("/root/AudioManager")
	if audio_mgr != null and audio_mgr.has_method("set_ambient_level"):
		audio_mgr.call("set_ambient_level", "world_04")
	LoadingOverlay.hide_status(get_tree())
	_show_banner("HARBOR NIGHT MARKET • %s" % TWIST_HEADLINES[_active_twist], 4.2)


func _setup_atmosphere_curiosity_and_wardrobe() -> void:
	var we: WorldEnvironment = get_node_or_null("WorldEnvironment") as WorldEnvironment
	var atm := DynamicAtmosphereDirector.new()
	atm.name = "DynamicAtmosphereDirector"
	add_child(atm)
	atm.setup("world_04", _moon_light, we)

	var hub := CuriosityHubDirector.new()
	hub.name = "CuriosityHubDirector"
	add_child(hub)
	var kid_loop: Array[Vector3] = [
		Vector3(-15.5, 0.1, 17.5),
		Vector3(-6.0, 0.1, 19.5),
		Vector3(-3.0, 0.1, 14.0),
		Vector3(-11.5, 0.1, 20.5),
	]
	hub.setup("world_04", Vector3(-11.0, 0.1, 12.8), atm.get_mood_kind(), kid_loop)
	for od: Dictionary in _officers:
		var onode: Node3D = od.get("node") as Node3D
		if onode != null:
			NpcWardrobe.apply_officer_uniform(onode, "world_04", atm.get_mood_kind())


# === LevelContract.gd Required Methods ===
func get_refill_points() -> Array[Vector3]:
	return _refill_points.duplicate()


func get_stunt_nodes() -> Array[Node3D]:
	return _stunt_nodes.duplicate()


func get_perch_spots() -> Array[Vector3]:
	return _perch_spots.duplicate()


func get_finale_anchor() -> Vector3:
	return _basin_center + Vector3(0.0, 1.4, 0.0)


func apply_escalation_stage(stage: int) -> void:
	_escalation_stage = clampi(stage, 0, 3)


func get_citizen_count() -> int:
	return _citizens.size()


func get_citizen_positions() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for e: Dictionary in _citizens:
		var n: Node3D = e["node"] as Node3D
		if n != null:
			out.append(n.global_position)
	return out


func get_omni_light_count() -> int:
	return _omni_count


func check_officer_los(from_pos: Vector3, to_pos: Vector3) -> bool:
	if from_pos.distance_to(to_pos) > OFFICER_CONE_DIST:
		return false
	var space := get_world_3d().direct_space_state
	if space == null:
		return true
	var q := PhysicsRayQueryParameters3D.create(from_pos + Vector3(0.0, 1.3, 0.0), to_pos + Vector3(0.0, 0.8, 0.0), 1)
	return space.intersect_ray(q).is_empty()


func clamp_basin_point(p: Vector3) -> Vector3:
	var dx: float = p.x - _basin_center.x
	var dz: float = p.z - _basin_center.z
	var d: float = sqrt(dx * dx + dz * dz)
	if d > BASIN_RADIUS:
		var s: float = BASIN_RADIUS / maxf(d, 0.001)
		dx *= s
		dz *= s
	return Vector3(_basin_center.x + dx, clampf(p.y, -0.5, 4.5), _basin_center.z + dz)


func is_finale_active() -> bool:
	return _finale_phase != FinalePhase.NONE


func get_steam_cart_count() -> int:
	return _steam_carts.size()


func test_steam_fog_and_dive_clear() -> bool:
	if _pigeon == null:
		return false
	_pigeon.apply_hazard_status("steam_fog", 1.6)
	var applied: bool = _pigeon.has_hazard_status("steam_fog")
	_pigeon.clear_hazard_status("steam_fog")
	return applied and not _pigeon.has_hazard_status("steam_fog")


func trigger_finale_for_test() -> void:
	_start_duck_raft_finale()


func _add_hub_omni(pos: Vector3, col_hex: String = "#FFB85C") -> void:
	if _omni_count >= MAX_OMNI_LIGHTS:
		return
	var ol := OmniLight3D.new()
	ol.position = pos
	ol.light_color = Color.html(col_hex)
	ol.light_energy = 1.15
	ol.omni_range = 15.0
	ol.shadow_enabled = false
	add_child(ol)
	_omni_count += 1


func _mat(col: Color, rough: float = 0.86, metal: float = 0.0, emit: Color = Color.BLACK, emit_e: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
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


func _cyl(parent: Node3D, pos: Vector3, top_r: float, bot_r: float, h: float, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _build_scenic_twilight_backdrop() -> void:
	# Crescent moon glowing softly high over the northern bay
	var moon := MeshInstance3D.new()
	var mm := SphereMesh.new()
	mm.radius = 9.0
	mm.height = 18.0
	moon.mesh = mm
	moon.material_override = _mat(Color.html("#FFF5D6"), 0.2, 0.0, Color.html("#FFE9A8"), 1.5)
	moon.position = Vector3(-56.0, 68.0, -185.0)
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(moon)

	# Twinkling distant stars (emissive tiny spheres, zero OmniLights)
	var m_star := _mat(Color.html("#FFF8E0"), 0.2, 0.0, Color.html("#FFF4C8"), 1.4)
	var stm := SphereMesh.new()
	stm.radius = 0.45
	stm.height = 0.90
	var smm := MultiMesh.new()
	smm.transform_format = MultiMesh.TRANSFORM_3D
	smm.instance_count = 36
	smm.mesh = stm
	for i: int in range(36):
		var ang: float = float(i) * 0.48 - 2.4
		var sy: float = 42.0 + float((i * 19) % 48)
		var sx: float = sin(ang) * 195.0
		var sz: float = -cos(ang) * 195.0
		smm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(sx, sy, sz)))
	var stars := MultiMeshInstance3D.new()
	stars.multimesh = smm
	stars.material_override = m_star
	stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stars)

	# 8 Puffy coral-bellied / violet-topped dusk clouds
	var m_c_top := _mat(Color.html("#524A7A"), 0.92, 0.0, Color.html("#3E3860"), 0.25)
	var m_c_bot := _mat(Color.html("#E89B74"), 0.92, 0.0, Color.html("#D9825C"), 0.35)
	for ci: int in range(8):
		var cl := Node3D.new()
		var cx: float = -150.0 + float(ci) * 44.0
		var cy: float = 34.0 + float((ci * 7) % 14)
		var cz: float = -140.0 - float((ci % 3) * 18)
		cl.position = Vector3(cx, cy, cz)
		for k: int in range(4):
			var puff := MeshInstance3D.new()
			var pm := SphereMesh.new()
			pm.radius = 8.5 + (3.0 if k == 1 else 0.0)
			pm.height = pm.radius * 0.95
			puff.mesh = pm
			puff.material_override = m_c_bot if k == 0 else m_c_top
			puff.position = Vector3(float(k - 1) * 9.0, (2.2 if k == 1 else -1.5 if k == 0 else 0.0), 0.0)
			puff.scale = Vector3(1.15, 0.95, 0.95)
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cl.add_child(puff)
		add_child(cl)
		_dusk_clouds.append(cl)

	# 14 Sculpted layered coastal headlands & rocky harbor islands (using Blender harbor_headland.glb!)
	var headland_path: String = "res://assets/models/harbor/harbor_headland.glb"
	var headland_sc: PackedScene = load(headland_path) as PackedScene if ResourceLoader.exists(headland_path) else null
	var m_mtn_far := _mat(Color.html("#1F2E4C"), 0.92)
	var m_win := _mat(Color.html("#FFD074"), 0.2, 0.0, Color.html("#FFB84C"), 1.8)
	var wm := BoxMesh.new()
	wm.size = Vector3(1.2, 0.9, 1.2)
	for mi: int in range(14):
		var a: float = PI * 0.12 + float(mi) * (PI * 1.76 / 13.0)
		var r: float = 175.0 + float((mi * 17) % 36)
		var mx: float = cos(a) * r
		var mz: float = -sin(a) * r - 18.0
		if headland_sc != null:
			var hl: Node3D = headland_sc.instantiate() as Node3D
			var sc_f: float = 1.0 + float((mi * 19) % 45) / 100.0
			hl.position = Vector3(mx, -2.0, mz)
			hl.rotation.y = a + float(mi) * 0.5
			hl.scale = Vector3(sc_f, sc_f, sc_f)
			add_child(hl)
		else:
			_cyl(self, Vector3(mx, 10.0, mz), 8.0, 26.0, 24.0, m_mtn_far, Vector3.ZERO, 9)
		# Tiny twinkling hillside village lights facing harbor
		for li: int in range(4):
			var ldot := MeshInstance3D.new()
			ldot.mesh = wm
			ldot.material_override = m_win
			ldot.position = Vector3(mx * 0.88 + float(li - 2) * 3.8, 3.0 + float(li % 2) * 3.2, mz * 0.88)
			ldot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(ldot)


func _build_harbor_water_and_piers() -> void:
	var col_root := StaticBody3D.new()
	col_root.name = "HarborPierBody"
	col_root.collision_layer = 3
	add_child(col_root)

	# Expansive living stylized harbor water stretching to distant islands
	var water_mi := MeshInstance3D.new()
	var wpm := PlaneMesh.new()
	wpm.size = Vector2(460.0, 460.0)
	wpm.subdivide_width = 48
	wpm.subdivide_depth = 48
	water_mi.mesh = wpm
	var wmat := ShaderMaterial.new()
	wmat.shader = WATER_SHADER
	water_mi.material_override = wmat
	water_mi.position = Vector3(0.0, -0.45, -30.0)
	add_child(water_mi)
	_box(self, col_root, Vector3(0.0, -0.95, 0.0), Vector3(160.0, 0.5, 130.0), _mat(Color.html("#13374B"), 0.9))

	var m_plank := _mat(Color.html("#7B5E47"), 0.88)
	var m_plank_seam := _mat(Color.html("#523C2B"), 0.90)
	var m_slate := _mat(Color.html("#58616E"), 0.88)
	var m_curb := _mat(Color.html("#433124"), 0.86)
	var m_iron := _mat(Color.html("#222A35"), 0.55, 0.52)
	var m_foam := _mat(Color(0.86, 0.94, 0.98, 0.48), 0.72, 0.0, Color.BLACK, 0.0, 0.48)

	# Main Promenade Boardwalk Deck + dark timber plank strips
	_box(self, col_root, Vector3(0.0, -0.15, 22.0), Vector3(88.0, 0.5, 48.0), m_slate)
	_box(self, null, Vector3(0.0, 0.11, 14.0), Vector3(84.0, 0.04, 24.0), m_plank, Vector3.ZERO, false)
	for gz: float in range(4, 26, 3):
		_box(self, null, Vector3(0.0, 0.14, gz), Vector3(84.0, 0.02, 0.12), m_plank_seam, Vector3.ZERO, false)
	# Promenade edge curbing & foam strip
	_box(self, col_root, Vector3(0.0, 0.35, -1.9), Vector3(88.0, 0.65, 0.65), m_curb)
	_box(self, null, Vector3(0.0, -0.36, -2.8), Vector3(89.0, 0.06, 1.4), m_foam, Vector3.ZERO, false)

	# Timber Cargo Quay (East) + pilings + curbing + foam + bollards + crates
	_box(self, col_root, Vector3(30.0, -0.15, -14.0), Vector3(28.0, 0.5, 36.0), m_plank)
	for gz2: float in range(-30, 4, 4):
		_box(self, null, Vector3(30.0, 0.12, gz2), Vector3(27.6, 0.02, 0.14), m_plank_seam, Vector3.ZERO, false)
	for px: float in [18.0, 30.0, 42.0]:
		for pz: float in [-30.0, -14.0, 2.0]:
			_cyl(self, Vector3(px, -1.5, pz), 0.52, 0.56, 3.0, m_curb)
			_cyl(self, Vector3(px, -0.36, pz), 0.92, 0.98, 0.06, m_foam)
	_box(self, null, Vector3(16.2, 0.25, -14.0), Vector3(0.55, 0.35, 36.0), m_curb, Vector3.ZERO, false)
	# Painted cargo crates & barrels on East quay
	var m_cr1 := _mat(Color.html("#B45309"), 0.85)
	var m_cr2 := _mat(Color.html("#1D6E7A"), 0.85)
	var m_cr3 := _mat(Color.html("#9E2F2B"), 0.85)
	_box(self, col_root, Vector3(38.0, 1.0, -24.0), Vector3(2.4, 2.0, 2.4), m_cr1)
	_box(self, col_root, Vector3(40.6, 0.85, -23.5), Vector3(1.8, 1.7, 1.8), m_cr2)
	_box(self, col_root, Vector3(38.2, 2.6, -24.0), Vector3(1.6, 1.4, 1.6), m_cr3)
	for bz: float in [-6.0, -4.4]:
		_cyl(self, Vector3(37.5, 0.65, bz), 0.52, 0.48, 1.25, m_cr1)

	# Moored Tugboat Pier (West) + pilings + curbing + foam + iron bollards
	_box(self, col_root, Vector3(-30.0, -0.15, -14.0), Vector3(26.0, 0.5, 36.0), m_plank)
	for gz3: float in range(-30, 4, 4):
		_box(self, null, Vector3(-30.0, 0.12, gz3), Vector3(25.6, 0.02, 0.14), m_plank_seam, Vector3.ZERO, false)
	for px2: float in [-41.0, -30.0, -19.0]:
		for pz2: float in [-30.0, -14.0, 2.0]:
			_cyl(self, Vector3(px2, -1.5, pz2), 0.52, 0.56, 3.0, m_curb)
			_cyl(self, Vector3(px2, -0.36, pz2), 0.92, 0.98, 0.06, m_foam)
	_box(self, null, Vector3(-17.2, 0.25, -14.0), Vector3(0.55, 0.35, 36.0), m_curb, Vector3.ZERO, false)
	for bol_p: Vector3 in [Vector3(-19.0, 0.55, -24.0), Vector3(-19.0, 0.55, -8.0), Vector3(18.0, 0.55, -22.0), Vector3(18.0, 0.55, -6.0)]:
		_cyl(self, bol_p, 0.28, 0.34, 0.85, m_iron)
		_cyl(self, bol_p + Vector3(0.0, 0.45, 0.0), 0.36, 0.30, 0.14, m_iron)


func _build_stall(pos: Vector3, canopy_hex: String, add_steam_cart: bool = false, phase_offset: float = 0.0) -> void:
	var m_wood := _mat(Color.html("#6A4B35"), 0.87)
	var m_dark := _mat(Color.html("#3E2B1E"), 0.86)
	var m_canopy := _mat(Color.html(canopy_hex), 0.84)
	var m_menu := _mat(Color.html("#FFE4A8"), 0.45, 0.0, Color.html("#FFB84C"), 0.95)
	var m_bamboo := _mat(Color.html("#D9B675"), 0.84)
	var m_lantern := _mat(Color.html("#F5C542"), 0.3, 0.0, Color.html("#FFB84C"), 1.6)

	# Counter + corner wooden posts + pitched fabric canopy
	_box(self, null, pos + Vector3(0.0, 0.85, 0.0), Vector3(4.8, 1.7, 2.6), m_wood, Vector3.ZERO, false)
	for sx: float in [-2.2, 2.2]:
		for sz: float in [-1.1, 1.1]:
			_box(self, null, pos + Vector3(sx, 1.95, sz), Vector3(0.22, 2.6, 0.22), m_dark, Vector3.ZERO, false)
	_box(self, null, pos + Vector3(0.0, 3.25, 0.0), Vector3(5.5, 0.42, 3.6), m_canopy, Vector3(9.0, 0.0, 0.0), false)
	# Warm backlit menu sign + bamboo steamer on counter + wooden stool
	_box(self, null, pos + Vector3(0.0, 2.75, 1.15), Vector3(2.8, 0.65, 0.14), m_menu, Vector3.ZERO, false)
	_cyl(self, pos + Vector3(-1.1, 1.85, 0.4), 0.36, 0.36, 0.34, m_bamboo)
	_cyl(self, pos + Vector3(0.8, 0.36, 1.85), 0.32, 0.28, 0.68, m_dark)

	# Hanging warm paper lanterns under canopy eaves (NOT on floor!)
	for lx: float in [-1.8, 1.8]:
		var lan := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.24
		sm.height = 0.38
		lan.mesh = sm
		lan.material_override = m_lantern
		lan.position = pos + Vector3(lx, 2.58, 1.48)
		lan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lan)
	_perch_spots.append(pos + Vector3(0.0, 3.65, 0.0))

	if add_steam_cart:
		# Subtle rising steam wisps directly above bamboo steamer (no giant pink oval!)
		var steam_p := MeshInstance3D.new()
		var spm := SphereMesh.new()
		spm.radius = 0.48
		spm.height = 0.62
		steam_p.mesh = spm
		steam_p.material_override = _mat(Color(0.94, 0.96, 0.98, 0.36), 0.92, 0.0, Color.BLACK, 0.0, 0.36)
		steam_p.position = pos + Vector3(-1.1, 2.25, 0.4)
		steam_p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(steam_p)
		_steam_carts.append({"pos": pos + Vector3(-1.1, 2.25, 0.4), "node": steam_p, "phase": phase_offset, "active": false})


func _build_zone_1_lantern_promenade() -> void:
	# 8 Cozy Detailed Market Stalls lining both sides of the bustling promenade
	_build_stall(Vector3(-19.0, 0.1, 14.0), "#C94A38", true, 0.0)
	_build_stall(Vector3(-19.0, 0.1, 23.0), "#E0A42A", true, 2.0)
	_build_stall(Vector3(-19.0, 0.1, 32.0), "#1F7A82", false, 0.0)
	_build_stall(Vector3(-11.0, 0.1, 38.0), "#B83B3A", false, 0.0)
	_build_stall(Vector3(19.0, 0.1, 14.0), "#1F7A82", true, 4.0)
	_build_stall(Vector3(19.0, 0.1, 23.0), "#C94A38", false, 0.0)
	_build_stall(Vector3(19.0, 0.1, 32.0), "#E0A42A", false, 0.0)
	_build_stall(Vector3(11.0, 0.1, 38.0), "#2E6B7E", false, 0.0)

	# Grounded wooden lantern poles + real curving dark cords + glowing paper lantern canopies!
	var m_post := _mat(Color.html("#3E2B1E"), 0.86)
	var m_cord := _mat(Color.html("#1F1B18"), 0.88)
	var lan_colors: Array[String] = ["#F5C542", "#E85D4A", "#FFA94D"]
	var sm := SphereMesh.new()
	sm.radius = 0.34
	sm.height = 0.50
	for lz: float in [12.0, 21.0, 30.0]:
		_cyl(self, Vector3(-14.0, 3.25, lz), 0.18, 0.22, 6.5, m_post)
		_cyl(self, Vector3(14.0, 3.25, lz), 0.18, 0.22, 6.5, m_post)
		# Curved cord segments across the alley
		for s: int in range(8):
			var t0: float = float(s) / 8.0
			var t1: float = float(s + 1) / 8.0
			var xm: float = lerpf(-14.0, 14.0, (t0 + t1) * 0.5)
			var ym: float = 6.3 - sin((t0 + t1) * 0.5 * PI) * 1.15
			_box(self, null, Vector3(xm, ym, lz), Vector3(3.6, 0.07, 0.07), m_cord, Vector3.ZERO, false)
		for i: int in range(9):
			var frac: float = float(i + 1) / 10.0
			var lx: float = lerpf(-13.5, 13.5, frac)
			var ly: float = 5.9 - sin(frac * PI) * 1.15
			var lmi := MeshInstance3D.new()
			lmi.mesh = sm
			var hc: String = lan_colors[i % lan_colors.size()]
			lmi.material_override = _mat(Color.html(hc), 0.32, 0.0, Color.html(hc), 1.65)
			lmi.position = Vector3(lx, ly, lz)
			lmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(lmi)

	# 4 key hub warm amber OmniLight3Ds (<= 6 total cap!)
	_add_hub_omni(Vector3(0.0, 5.5, 22.0))
	_add_hub_omni(Vector3(-18.0, 4.8, 22.0))
	_add_hub_omni(Vector3(18.0, 4.8, 22.0))
	_add_hub_omni(Vector3(0.0, 6.5, 6.0), "#FFAE42")

	# Potted coastal shrubs framing corners
	var m_pot := _mat(Color.html("#8C5230"), 0.86)
	var m_leaf := _mat(Color.html("#2D6146"), 0.88)
	for sh_p: Vector3 in [Vector3(-10.0, 0.1, 4.0), Vector3(10.0, 0.1, 4.0), Vector3(-13.0, 0.1, 35.0), Vector3(13.0, 0.1, 35.0)]:
		_cyl(self, sh_p + Vector3(0.0, 0.4, 0.0), 0.55, 0.42, 0.8, m_pot)
		var bush := MeshInstance3D.new()
		var bsm := SphereMesh.new()
		bsm.radius = 0.85
		bsm.height = 1.4
		bush.mesh = bsm
		bush.material_override = m_leaf
		bush.position = sh_p + Vector3(0.0, 1.15, 0.0)
		add_child(bush)

	# Low wooden harbor bollard tucked cleanly beside pier edge (no tall pillar under spawn!)
	_cyl(self, Vector3(6.8, 0.42, 22.0), 0.28, 0.34, 0.84, _mat(Color.html("#593A27"), 0.86))
	_cyl(self, Vector3(6.8, 0.88, 22.0), 0.34, 0.34, 0.12, _mat(Color.html("#D9A83B"), 0.36, 0.62))
	_refill_points.append(Vector3(6.8, 1.4, 22.0))
	_refill_points.append(Vector3(-24.0, 2.4, -10.0))

	# Grand Paper-Lantern Archway
	var arch_root := Node3D.new()
	arch_root.name = "GrandPaperLanternArchway"
	arch_root.position = _arch_pos
	add_child(arch_root)
	_stunt_nodes.append(arch_root)
	if ResourceLoader.exists(ARCH_PATH):
		var asc: PackedScene = load(ARCH_PATH) as PackedScene
		if asc != null:
			arch_root.add_child(asc.instantiate() as Node3D)
	var m_rib := _mat(Color.html("#F5C542"), 0.3, 0.0, Color.html("#F5C542"), 1.3)
	for ri: int in range(6):
		var rib := _box(arch_root, null, Vector3(-3.0 + float(ri) * 1.2, 5.4, 0.0), Vector3(0.28, 1.4, 0.12), m_rib, Vector3.ZERO, false)
		rib.visible = false
		_arch_ribbons.append(rib)


func _build_zone_2_timber_cargo_quay() -> void:
	# Truss-framed rotating harbor crane on bolted circular turntable
	_crane_node = Node3D.new()
	_crane_node.name = "RotatingHarborCrane"
	_crane_node.position = _crane_pos
	var m_turntable := _mat(Color.html("#1F2937"), 0.62, 0.48)
	var m_saffron := _mat(Color.html("#E6B422"), 0.42, 0.35)
	_cyl(self, _crane_pos + Vector3(0.0, 0.32, 0.0), 2.8, 3.1, 0.65, m_turntable)
	add_child(_crane_node)
	_stunt_nodes.append(_crane_node)
	# Diagonal truss struts & counterweight cabin
	_box(_crane_node, null, Vector3(0.0, 1.9, 1.4), Vector3(2.4, 2.2, 2.8), m_turntable, Vector3.ZERO, false)
	_box(_crane_node, null, Vector3(-0.7, 5.8, -0.4), Vector3(0.32, 8.2, 0.32), m_saffron, Vector3(0.0, 0.0, -4.0), false)
	_box(_crane_node, null, Vector3(0.7, 5.8, -0.4), Vector3(0.32, 8.2, 0.32), m_saffron, Vector3(0.0, 0.0, 4.0), false)
	for sy: float in [2.6, 5.0, 7.4]:
		_box(_crane_node, null, Vector3(0.0, sy, -0.4), Vector3(1.8, 0.22, 0.22), m_saffron, Vector3(0.0, 0.0, 28.0), false)
	_box(_crane_node, null, Vector3(0.0, 9.8, -4.2), Vector3(0.85, 0.85, 9.6), m_saffron, Vector3.ZERO, false)
	_cyl(_crane_node, Vector3(0.0, 7.2, -8.2), 0.07, 0.07, 4.8, m_turntable)
	_box(_crane_node, null, Vector3(0.0, 4.4, -8.2), Vector3(1.9, 1.5, 1.9), _mat(Color.html("#1F7A82"), 0.82), Vector3.ZERO, false)
	var clbl := Label3D.new()
	clbl.text = "HARBOR CRANE"
	clbl.position = Vector3(0.0, 11.4, 0.0)
	clbl.font_size = 24
	clbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	clbl.modulate = Color.html("#F5C542")
	_crane_node.add_child(clbl)
	_add_hub_omni(_crane_pos + Vector3(0.0, 6.2, 0.0))

	# 5 Hidden Golden Crumbs placed high on real perches (ZERO yellow balls on floor!)
	var crumb_m := SphereMesh.new()
	crumb_m.radius = 0.36
	crumb_m.height = 0.52
	var m_crumb := _mat(Color.html("#F5C542"), 0.25, 0.65, Color.html("#F5C542"), 1.0)
	var perch_pts: Array[Vector3] = [
		Vector3(28.0, 10.6, -14.0), Vector3(38.0, 4.1, -24.0),
		Vector3(-19.0, 3.9, 14.0), Vector3(19.0, 3.9, 14.0), Vector3(0.0, 8.8, 6.0),
	]
	for pp: Vector3 in perch_pts:
		_perch_spots.append(pp)
		var cmi := MeshInstance3D.new()
		cmi.mesh = crumb_m
		cmi.material_override = m_crumb
		cmi.position = pp + Vector3(0.0, 0.7, 0.0)
		add_child(cmi)
		_crumbs.append({"node": cmi, "pos": cmi.position, "taken": false})

	var post_pos := Vector3(38.0, 0.2, -4.0)
	_box(self, null, post_pos + Vector3(0.0, 1.4, 0.0), Vector3(2.2, 2.6, 0.3), _mat(Color.html("#182436"), 0.80), Vector3.ZERO, false)
	var p_lbl := Label3D.new()
	p_lbl.text = "NEXT: GRAND SKY STATION"
	p_lbl.position = post_pos + Vector3(0.0, 3.1, 0.0)
	p_lbl.font_size = 22
	p_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	p_lbl.modulate = Color.html("#F5C542")
	add_child(p_lbl)


func _build_zone_3_moored_tugboat_pier() -> void:
	# Upgraded red-and-cream tugboat with life ring, rubber tires & tiny smokestack puffs
	_tugboat_node = Node3D.new()
	_tugboat_node.name = "MooredTugboat"
	_tugboat_node.position = _tugboat_pos
	add_child(_tugboat_node)
	_stunt_nodes.append(_tugboat_node)
	if ResourceLoader.exists(TUGBOAT_PATH):
		var tsc: PackedScene = load(TUGBOAT_PATH) as PackedScene
		if tsc != null:
			_tugboat_node.add_child(tsc.instantiate() as Node3D)
	# Rubber hull tires + life preserver ring
	var m_tire := _mat(Color.html("#1B2028"), 0.90)
	for tz: float in [-2.2, 0.0, 2.2]:
		_cyl(_tugboat_node, Vector3(2.2, 0.95, tz), 0.42, 0.42, 0.22, m_tire, Vector3(0.0, 0.0, 90.0))
	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.28
	rm.outer_radius = 0.42
	ring.mesh = rm
	ring.material_override = _mat(Color.html("#E85D4A"), 0.65)
	ring.position = Vector3(1.3, 2.5, 0.2)
	ring.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	_tugboat_node.add_child(ring)
	# Smokestack steam rings
	var m_ts := _mat(Color(0.94, 0.96, 1.0, 0.34), 0.9, 0.0, Color.BLACK, 0.0, 0.34)
	for si: int in range(3):
		var tp := MeshInstance3D.new()
		var tsm := SphereMesh.new()
		tsm.radius = 0.42
		tsm.height = 0.52
		tp.mesh = tsm
		tp.material_override = m_ts
		tp.position = Vector3(0.0, 4.8 + float(si) * 1.1, -2.6)
		tp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_tugboat_node.add_child(tp)
		_tug_steam_puffs.append(tp)

	var tlbl := Label3D.new()
	tlbl.text = "TUGBOAT FOGHORN"
	tlbl.position = Vector3(0.0, 5.6, 0.0)
	tlbl.font_size = 24
	tlbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tlbl.modulate = Color.html("#F5C542")
	_tugboat_node.add_child(tlbl)
	_add_hub_omni(_tugboat_pos + Vector3(2.0, 5.2, 2.0))

	var wm := TorusMesh.new()
	wm.inner_radius = 1.6
	wm.outer_radius = 2.0
	_foghorn_wave = MeshInstance3D.new()
	_foghorn_wave.mesh = wm
	_foghorn_wave.material_override = _mat(Color(0.96, 0.77, 0.26, 0.55), 0.3, 0.0, Color.html("#F5C542"), 1.0, 0.55)
	_foghorn_wave.position = _tugboat_pos + Vector3(0.0, 4.4, 0.0)
	_foghorn_wave.visible = false
	_foghorn_wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_foghorn_wave)


func _build_zone_4_lantern_harbor_basin() -> void:
	# Brass harbor bollard perch for Hero Pigeon finale
	_cyl(self, _hero_bollard_perch - Vector3(0.0, 0.62, 0.0), 0.42, 0.48, 1.25, _mat(Color.html("#D9A83B"), 0.32, 0.68))

	# Grounded Lighthouse atop a layered rocky breakwater islet with soft conical rotating beam!
	var lh_pos := Vector3(-48.0, 0.0, -44.0)
	var m_rock := _mat(Color.html("#3E4752"), 0.90)
	var m_foam := _mat(Color(0.86, 0.94, 0.98, 0.50), 0.7, 0.0, Color.BLACK, 0.0, 0.50)
	for ri: int in range(6):
		var a: float = TAU * float(ri) / 6.0
		_cyl(self, lh_pos + Vector3(cos(a) * 4.4, -0.1, sin(a) * 4.2), 2.2, 3.4, 2.2, m_rock, Vector3.ZERO, 8)
	_cyl(self, lh_pos + Vector3(0.0, 0.4, 0.0), 4.6, 5.8, 1.8, m_rock, Vector3.ZERO, 12)
	_cyl(self, lh_pos + Vector3(0.0, -0.36, 0.0), 7.6, 8.2, 0.08, m_foam, Vector3.ZERO, 18)

	if ResourceLoader.exists(LIGHTHOUSE_PATH):
		var lh_sc: PackedScene = load(LIGHTHOUSE_PATH) as PackedScene
		if lh_sc != null:
			var lh: Node3D = lh_sc.instantiate() as Node3D
			lh.name = "HarborLighthouse"
			lh.position = lh_pos + Vector3(0.0, 0.85, 0.0)
			add_child(lh)
			_lighthouse_beam_pivot = Node3D.new()
			_lighthouse_beam_pivot.position = Vector3(0.0, 11.2, 0.0)
			lh.add_child(_lighthouse_beam_pivot)
			# Soft transparent conical light beam (NOT a hard grey bar!)
			var beam := _cyl(_lighthouse_beam_pivot, Vector3(0.0, 0.0, 11.5), 0.45, 4.2, 23.0, _mat(Color(1.0, 0.92, 0.62, 0.16), 0.2, 0.0, Color.html("#FFD56B"), 1.0, 0.16), Vector3(-90.0, 0.0, 0.0), 18)
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Bobbing lantern boats framing the cove
	var m_boat := _mat(Color.html("#FAF0D7"), 0.85)
	var m_glow := _mat(Color.html("#FFB84C"), 0.25, 0.0, Color.html("#FFB84C"), 1.8)
	for bi: int in range(8):
		var a: float = TAU * float(bi) / 8.0
		var b := Node3D.new()
		b.position = _basin_center + Vector3(cos(a) * 10.5, 0.08, sin(a) * 7.5)
		_box(b, null, Vector3.ZERO, Vector3(0.85, 0.22, 0.50), m_boat, Vector3.ZERO, false)
		var gl := MeshInstance3D.new()
		var gsm := SphereMesh.new()
		gsm.radius = 0.16
		gsm.height = 0.24
		gl.mesh = gsm
		gl.material_override = m_glow
		gl.position = Vector3(0.0, 0.24, 0.0)
		b.add_child(gl)
		add_child(b)
		_paper_boats.append(b)

	# Finale Giant Inflatable Duck Raft tucked subtly in side boat-slip until finale!
	_duck_raft = Node3D.new()
	_duck_raft.name = "InflatableDuckRaft"
	_duck_raft.position = _duck_slip_pos
	_duck_raft.scale = Vector3.ONE * 0.72
	var m_duck := _mat(Color.html("#F5C542"), 0.38)
	var m_beak := _mat(Color.html("#F97316"), 0.42)
	var body := MeshInstance3D.new()
	var dm := TorusMesh.new()
	dm.inner_radius = 1.4
	dm.outer_radius = 2.6
	body.mesh = dm
	body.material_override = m_duck
	_duck_raft.add_child(body)
	var dhead := MeshInstance3D.new()
	var dhm := SphereMesh.new()
	dhm.radius = 0.95
	dhm.height = 1.7
	dhead.mesh = dhm
	dhead.material_override = m_duck
	dhead.position = Vector3(0.0, 1.2, -1.9)
	_duck_raft.add_child(dhead)
	_box(_duck_raft, null, Vector3(0.0, 1.05, -2.95), Vector3(0.65, 0.28, 0.72), m_beak, Vector3.ZERO, false)
	add_child(_duck_raft)

	_finale_parrot = Node3D.new()
	_finale_parrot.visible = false
	var pb := MeshInstance3D.new()
	var pbm := SphereMesh.new()
	pbm.radius = 0.28
	pbm.height = 0.52
	pb.mesh = pbm
	pb.material_override = _mat(Color.html("#1F9D55"), 0.72)
	_finale_parrot.add_child(pb)
	_box(_finale_parrot, null, Vector3(0.0, 0.36, 0.0), Vector3(0.76, 0.26, 0.30), _mat(Color.html("#182436"), 0.85), Vector3.ZERO, false)
	_finale_parrot.position = Vector3(0.0, 2.25, -1.9)
	_duck_raft.add_child(_finale_parrot)

	_finale_twist_prop = Node3D.new()
	_finale_twist_prop.visible = false
	if _active_twist == 1:
		_cyl(_finale_twist_prop, Vector3.ZERO, 0.85, 0.55, 0.52, _mat(Color.html("#C94A38"), 0.55))
	else:
		_box(_finale_twist_prop, null, Vector3.ZERO, Vector3(1.1, 0.45, 1.8), _mat(Color.html("#E85D4A"), 0.52), Vector3.ZERO, false)
		_box(_finale_twist_prop, null, Vector3(0.0, 0.45, 0.0), Vector3(0.65, 0.55, 0.75), _mat(Color.html("#FAF0D7"), 0.75), Vector3.ZERO, false)
	_finale_twist_prop.position = _basin_center + Vector3(-3.8, 0.15, 2.2)
	add_child(_finale_twist_prop)

	var sr := TorusMesh.new()
	sr.inner_radius = 2.6
	sr.outer_radius = 3.0
	_finale_splash_ring = MeshInstance3D.new()
	_finale_splash_ring.mesh = sr
	_finale_splash_ring.material_override = _mat(Color(0.88, 0.96, 1.0, 0.65), 0.25, 0.0, Color.html("#88D4FF"), 0.4, 0.65)
	_finale_splash_ring.position = _basin_center + Vector3(0.0, 0.05, 0.0)
	_finale_splash_ring.visible = false
	add_child(_finale_splash_ring)

	_finale_cam_node = Camera3D.new()
	_finale_cam_node.name = "HarborFinaleCamera"
	_finale_cam_node.fov = 44.0
	_finale_cam_node.current = false
	add_child(_finale_cam_node)


func _build_nearby_ships_and_ferry() -> void:
	var m_wood := _mat(Color.html("#593A27"), 0.86)
	var m_cream := _mat(Color.html("#EFE6D2"), 0.85)
	var m_glow := _mat(Color.html("#FFD074"), 0.25, 0.0, Color.html("#FFB84C"), 1.65)
	var m_sail := _mat(Color.html("#F3EAD6"), 0.88)

	# 1) Grand Illuminated Wooden Tall Ship moored off outer East quay (Blender harbor_tall_ship.glb!)
	var ship := Node3D.new()
	ship.name = "GrandHarborSchooner"
	ship.position = Vector3(54.0, 0.0, -56.0)
	ship.rotation_degrees = Vector3(0.0, -32.0, 0.0)
	var tall_path: String = "res://assets/models/harbor/harbor_tall_ship.glb"
	if ResourceLoader.exists(tall_path):
		var tsc2: PackedScene = load(tall_path) as PackedScene
		if tsc2 != null:
			ship.add_child(tsc2.instantiate() as Node3D)
	else:
		_box(ship, null, Vector3(0.0, 1.4, 0.0), Vector3(7.2, 3.2, 22.0), m_wood, Vector3.ZERO, false)
	add_child(ship)
	_moored_ships.append({"node": ship, "base_y": 0.0, "phase": 0.2})

	# 2) 3 Moored Fishing Trawlers / Sampans with colorful hulls & bow lanterns
	var trawler_specs: Array = [
		[Vector3(16.0, -0.05, -44.0), "#1E3A5F", 22.0],
		[Vector3(-12.0, -0.05, -52.0), "#9E2F2B", -18.0],
		[Vector3(36.0, -0.05, -40.0), "#1F7A82", 14.0],
	]
	for ti: int in range(trawler_specs.size()):
		var sp: Array = trawler_specs[ti]
		var tr := Node3D.new()
		tr.position = sp[0] as Vector3
		tr.rotation_degrees = Vector3(0.0, float(sp[2]), 0.0)
		_box(tr, null, Vector3(0.0, 0.65, 0.0), Vector3(3.4, 1.4, 8.2), _mat(Color.html(String(sp[1])), 0.82), Vector3.ZERO, false)
		_box(tr, null, Vector3(0.0, 1.75, 1.0), Vector3(2.4, 1.6, 3.0), m_cream, Vector3.ZERO, false)
		_cyl(tr, Vector3(0.0, 3.6, -1.6), 0.14, 0.18, 4.8, m_wood)
		var bl := MeshInstance3D.new()
		var bsm := SphereMesh.new()
		bsm.radius = 0.24
		bsm.height = 0.34
		bl.mesh = bsm
		bl.material_override = m_glow
		bl.position = Vector3(0.0, 2.2, -3.6)
		tr.add_child(bl)
		add_child(tr)
		_moored_ships.append({"node": tr, "base_y": -0.05, "phase": float(ti) * 1.3})

	# 3) Distant Scenic Harbor Ferry / Coastal Steamer cruising a wide offshore Path3D!
	var fpath := Path3D.new()
	fpath.name = "DistantHarborFerryPath"
	var fc := Curve3D.new()
	fc.add_point(Vector3(-110.0, 0.0, -86.0))
	fc.add_point(Vector3(0.0, 0.0, -98.0))
	fc.add_point(Vector3(110.0, 0.0, -84.0))
	fc.add_point(Vector3(120.0, 0.0, -116.0))
	fc.add_point(Vector3(-120.0, 0.0, -116.0))
	fc.add_point(Vector3(-110.0, 0.0, -86.0))
	fpath.curve = fc
	add_child(fpath)
	_ferry_follow = PathFollow3D.new()
	_ferry_follow.loop = true
	_ferry_follow.rotation_mode = PathFollow3D.ROTATION_ORIENTED
	fpath.add_child(_ferry_follow)
	var ferry := Node3D.new()
	var ferry_path: String = "res://assets/models/harbor/harbor_ferry.glb"
	if ResourceLoader.exists(ferry_path):
		var fsc: PackedScene = load(ferry_path) as PackedScene
		if fsc != null:
			ferry.add_child(fsc.instantiate() as Node3D)
	else:
		_box(ferry, null, Vector3(0.0, 1.2, 0.0), Vector3(5.6, 2.2, 18.0), _mat(Color.html("#1F3A52"), 0.80), Vector3.ZERO, false)
	# Soft trailing wake foam
	_box(ferry, null, Vector3(0.0, -0.32, 12.0), Vector3(4.6, 0.08, 12.0), _mat(Color(0.92, 0.96, 1.0, 0.35), 0.8, 0.0, Color.BLACK, 0.0, 0.35), Vector3.ZERO, false)
	_ferry_follow.add_child(ferry)


func _build_seagulls_and_fireflies() -> void:
	var m_gull := _mat(Color.html("#F4F1EA"), 0.82)
	for gi: int in range(6):
		var gull := Node3D.new()
		_box(gull, null, Vector3.ZERO, Vector3(0.28, 0.16, 0.65), m_gull, Vector3.ZERO, false)
		var wl := _box(gull, null, Vector3(-0.52, 0.08, 0.0), Vector3(0.95, 0.08, 0.28), m_gull, Vector3(0.0, 0.0, 14.0), false)
		var wr := _box(gull, null, Vector3(0.52, 0.08, 0.0), Vector3(0.95, 0.08, 0.28), m_gull, Vector3.ZERO, false)
		add_child(gull)
		_seagulls.append({"node": gull, "wl": wl, "wr": wr, "radius": 24.0 + float(gi) * 7.5, "height": 18.0 + float(gi % 3) * 4.5, "phase": float(gi) * 1.1, "speed": 0.22 + float(gi % 3) * 0.05})


func _build_navigation_region() -> void:
	_nav_region = NavigationRegion3D.new()
	_nav_region.name = "HarborNavRegion"
	var nm := NavigationMesh.new()
	nm.vertices = PackedVector3Array([
		Vector3(-42, 0.1, -2), Vector3(42, 0.1, -2),
		Vector3(42, 0.1, 44), Vector3(-42, 0.1, 44),
	])
	nm.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	_nav_region.navigation_mesh = nm
	add_child(_nav_region)


func _spawn_harbor_cast() -> void:
	var adm_sc: PackedScene = load(ADMIRAL_PATH) as PackedScene if ResourceLoader.exists(ADMIRAL_PATH) else COMMUTER_GLB
	_admiral_node = adm_sc.instantiate() as Node3D
	_admiral_node.name = "HarborAdmiralVIP"
	_admiral_node.position = Vector3(0.0, 0.1, 16.0)
	add_child(_admiral_node)
	_admiral_bubble = BUBBLE_SCENE.instantiate() as ComicBubble3D
	_admiral_bubble.position = Vector3(0.0, 2.4, 0.0)
	_admiral_node.add_child(_admiral_bubble)
	_admiral_bubble.pop_line("The parrot files my manifests!", 4.5)

	_admiral_sweatdrop = Node3D.new()
	_admiral_sweatdrop.visible = false
	var sd := MeshInstance3D.new()
	var sds := SphereMesh.new()
	sds.radius = 0.16
	sds.height = 0.34
	sd.mesh = sds
	sd.material_override = _mat(Color.html("#38BDF8"), 0.2, 0.0, Color.html("#38BDF8"), 0.6)
	_admiral_sweatdrop.add_child(sd)
	_admiral_sweatdrop.position = Vector3(0.32, 1.9, 0.12)
	_admiral_node.add_child(_admiral_sweatdrop)

	_admiral_hanky = _box(_admiral_node, null, Vector3(0.36, 1.55, 0.20), Vector3(0.32, 0.28, 0.04), _mat(Color.html("#F8FAFC"), 0.85), Vector3.ZERO, false)
	_admiral_hanky.visible = false
	_citizens.append({"node": _admiral_node, "bubble": _admiral_bubble, "briefed": false, "role": "admiral", "hop": 0})

	var pool: Array[PackedScene] = [COMMUTER_GLB, TOURIST_GLB, JOURNALIST_GLB, GRANDMA_GLB, WAITER_GLB, BAKER_GLB]
	var life_ctrl := NpcLifeController.new()
	life_ctrl.name = "NpcLifeController"
	add_child(life_ctrl)
	var count: int = 0
	for gx: int in range(-14, 18, 4):
		for gz: int in range(10, 42, 4):
			if absf(float(gx)) < 2.6 and absf(float(gz) - 22.0) < 2.6:
				continue
			if absf(float(gx)) < 2.5 and absf(float(gz) - 16.0) < 2.5:
				continue
			if count >= 37:
				break
			var pos := Vector3(float(gx), 0.1, float(gz))
			var sc: PackedScene = pool[count % pool.size()]
			var n: Node3D = sc.instantiate() as Node3D
			n.position = pos
			n.rotation.y = randf() * TAU
			add_child(n)
			NpcWardrobe.apply_citizen_outfit(n, "world_04", false, "moon", count)
			StandingSlotRegistry.register_slot("harbor_slot_%d" % count, pos, Vector3.FORWARD, "harbor")
			life_ctrl.register_agent(n, [pos, pos + Vector3(1.6, 0.0, 0.9), pos + Vector3(-1.5, 0.0, 1.4)], "citizen")
			var bub: ComicBubble3D = BUBBLE_SCENE.instantiate() as ComicBubble3D
			bub.position = Vector3(0.0, 2.25, 0.0)
			n.add_child(bub)
			_citizens.append({"node": n, "bubble": bub, "briefed": false, "role": "citizen", "hop": count % 5})
			count += 1

	var patrol_sc: PackedScene = OFFICER_GLB
	var m_lantern := _mat(Color.html("#FFB84C"), 0.25, 0.0, Color.html("#FFB84C"), 1.6)
	for ox: float in [-26.0, 26.0]:
		var off: Node3D = patrol_sc.instantiate() as Node3D
		off.name = "HarborPatrolOfficer"
		off.position = Vector3(ox, 0.1, -6.0)
		add_child(off)
		_cyl(off, Vector3(0.38, 1.08, 0.18), 0.12, 0.14, 0.28, m_lantern)
		var ob: ComicBubble3D = BUBBLE_SCENE.instantiate() as ComicBubble3D
		ob.position = Vector3(0.0, 2.35, 0.0)
		off.add_child(ob)
		var od: Dictionary = {
			"node": off, "bubble": ob, "briefed": false, "role": "harbor_patrol",
			"chasing": false, "tripped_t": 0.0, "sneeze_t": 0.0, "hop": 0,
		}
		_citizens.append(od)
		_officers.append(od)


func _spawn_player_and_camera() -> void:
	_pigeon = PLAYER_PIGEON_SCENE.instantiate() as PlayerPigeon
	_pigeon.position = Vector3(0.0, 5.2, 26.0)
	add_child(_pigeon)
	_pigeon.reset_for_gameplay(Vector3(0.0, 5.2, 26.0), 3)
	if _pigeon.has_method("set_finale_clean_scarf"):
		_pigeon.call("set_finale_clean_scarf", true)
	_pigeon.rumour_letter_dropped_detailed.connect(_on_drop)

	_cam_rig = CAMERA_RIG_SCENE.instantiate() as HeroCameraRig
	_cam_rig.target_pigeon = _pigeon
	add_child(_cam_rig)
	_cam_rig.start_smooth_handoff(0.25)


func _build_hud_and_aliases() -> void:
	for req: String in ["GameManager", "CityPopulationDirector", "VictoryOverlay"]:
		if get_node_or_null(req) == null:
			var stub := Node.new()
			stub.name = req
			add_child(stub)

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
			_objective_hud.pause_requested.connect(func() -> void: _toggle_menu())
			_objective_hud.set_letter_pouch(3, 3, false)
			_objective_hud.set_gameplay_header(TWIST_HEADLINES[_active_twist], 0, TOTAL_CITIZENS_TARGET, 0, false, 0, 1.0)
	if get_node_or_null("ObjectiveHUD") == null:
		var stub2 := Node.new()
		stub2.name = "ObjectiveHUD"
		add_child(stub2)

	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 12
	_hud_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_hud_layer)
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

	_menu_panel = PanelContainer.new()
	_menu_panel.visible = false
	_menu_panel.anchor_left = 0.5
	_menu_panel.anchor_right = 0.5
	_menu_panel.anchor_top = 0.5
	_menu_panel.anchor_bottom = 0.5
	_menu_panel.offset_left = -160.0
	_menu_panel.offset_right = 160.0
	_menu_panel.offset_top = -80.0
	_menu_panel.offset_bottom = 80.0
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.094, 0.141, 0.212, 0.96)
	psb.border_color = Color.html("#F5C542")
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(12)
	psb.content_margin_left = 18.0
	psb.content_margin_right = 18.0
	psb.content_margin_top = 14.0
	psb.content_margin_bottom = 14.0
	_menu_panel.add_theme_stylebox_override("panel", psb)
	_hud_layer.add_child(_menu_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_menu_panel.add_child(vb)
	var b1 := Button.new()
	b1.text = "Resume"
	b1.pressed.connect(_toggle_menu)
	vb.add_child(b1)
	var b2 := Button.new()
	b2.text = "Replay Harbor Night Market"
	b2.pressed.connect(func() -> void: _safe_reload_scene())
	vb.add_child(b2)
	var b3 := Button.new()
	b3.text = "Main Menu"
	b3.pressed.connect(func() -> void: _safe_change_scene("res://scenes/world/TestPlaza.tscn"))
	vb.add_child(b3)

	_build_victory_drawer()


func _build_victory_drawer() -> void:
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
	mast.text = "THE DAILY CRUMB  •  HARBOR EDITION  •  BREAKING NEWS"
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
	_victory_title.text = TWIST_HEADLINES[_active_twist]
	_victory_title.add_theme_font_size_override("font_size", 18)
	_victory_title.add_theme_color_override("font_color", Color.html("#182436"))
	info_vb.add_child(_victory_title)
	_victory_sub = Label.new()
	_victory_sub.text = "Parrot steals the bicorne hat as the Admiral floats out in a Giant Duck Raft!"
	_victory_sub.add_theme_font_size_override("font_size", 12)
	_victory_sub.add_theme_color_override("font_color", Color.html("#334155"))
	info_vb.add_child(_victory_sub)
	_victory_stats = Label.new()
	_victory_stats.add_theme_font_size_override("font_size", 12)
	_victory_stats.add_theme_color_override("font_color", Color.html("#182436"))
	info_vb.add_child(_victory_stats)
	_victory_cue = Label.new()
	_victory_cue.text = "3-Crown Goal: Trigger more harbor stunts & reach the Harbor Finale faster!"
	_victory_cue.add_theme_font_size_override("font_size", 12)
	_victory_cue.add_theme_color_override("font_color", Color.html("#B45309"))
	info_vb.add_child(_victory_cue)

	_victory_snapshot_rect = TextureRect.new()
	_victory_snapshot_rect.custom_minimum_size = Vector2(180, 101)
	_victory_snapshot_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_victory_snapshot_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top_row.add_child(_victory_snapshot_rect)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 10)
	vvb.add_child(btn_row)

	var gold_sb := StyleBoxFlat.new()
	gold_sb.bg_color = Color.html("#F5C542")
	gold_sb.set_corner_radius_all(8)
	gold_sb.content_margin_left = 14.0
	gold_sb.content_margin_right = 14.0
	gold_sb.content_margin_top = 8.0
	gold_sb.content_margin_bottom = 8.0

	_victory_next_btn = Button.new()
	_victory_next_btn.text = "Next World"
	_victory_next_btn.add_theme_stylebox_override("normal", gold_sb)
	_victory_next_btn.add_theme_stylebox_override("hover", gold_sb)
	_victory_next_btn.add_theme_stylebox_override("focus", gold_sb)
	_victory_next_btn.add_theme_color_override("font_color", Color.html("#182436"))
	_victory_next_btn.add_theme_color_override("font_hover_color", Color.html("#182436"))
	_victory_next_btn.add_theme_color_override("font_focus_color", Color.html("#182436"))
	_victory_next_btn.pressed.connect(func() -> void:
		if _preview_modal != null:
			_preview_modal.visible = true
	)
	btn_row.add_child(_victory_next_btn)

	var b_keep := Button.new()
	b_keep.text = "Keep Flying"
	b_keep.pressed.connect(func() -> void:
		_victory_panel.visible = false
		if _preview_modal != null:
			_preview_modal.visible = false
		if _finale_cam_node != null:
			_finale_cam_node.current = false
		if _pigeon != null:
			_pigeon.controls_locked = false
			_pigeon.cinematic_override_active = false
		if _objective_hud != null:
			var g_root: Control = _objective_hud.get_node_or_null("GameplayHUDRoot") as Control
			if g_root != null:
				g_root.visible = true
	)
	btn_row.add_child(b_keep)

	var b_again := Button.new()
	b_again.text = "Play Again"
	b_again.pressed.connect(func() -> void: _safe_reload_scene())
	btn_row.add_child(b_again)

	var b_main := Button.new()
	b_main.text = "Main Menu"
	b_main.pressed.connect(func() -> void: _safe_change_scene("res://scenes/world/TestPlaza.tscn"))
	btn_row.add_child(b_main)

	_preview_modal = PanelContainer.new()
	_preview_modal.visible = false
	_preview_modal.anchor_left = 0.5
	_preview_modal.anchor_right = 0.5
	_preview_modal.anchor_top = 0.5
	_preview_modal.anchor_bottom = 0.5
	_preview_modal.offset_left = -220.0
	_preview_modal.offset_right = 220.0
	_preview_modal.offset_top = -90.0
	_preview_modal.offset_bottom = 90.0
	var mod_sb := StyleBoxFlat.new()
	mod_sb.bg_color = Color(0.094, 0.141, 0.212, 0.98)
	mod_sb.border_color = Color.html("#F5C542")
	mod_sb.set_border_width_all(2)
	mod_sb.set_corner_radius_all(12)
	mod_sb.content_margin_left = 20.0
	mod_sb.content_margin_right = 20.0
	mod_sb.content_margin_top = 16.0
	mod_sb.content_margin_bottom = 16.0
	_preview_modal.add_theme_stylebox_override("panel", mod_sb)
	_hud_layer.add_child(_preview_modal)
	var mvb := VBoxContainer.new()
	mvb.add_theme_constant_override("separation", 10)
	_preview_modal.add_child(mvb)
	var mlbl := Label.new()
	mlbl.text = "Next Destination: Grand Sky Station — Coming Soon!"
	mlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mlbl.add_theme_font_size_override("font_size", 16)
	mlbl.add_theme_color_override("font_color", Color.html("#F5C542"))
	mvb.add_child(mlbl)
	var msub := Label.new()
	msub.text = "Departure Halls, Whistle Conductors & Runaway Suitcases await."
	msub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msub.add_theme_font_size_override("font_size", 12)
	msub.add_theme_color_override("font_color", Color.html("#E2E8F0"))
	mvb.add_child(msub)
	var mclose := Button.new()
	mclose.text = "Back"
	mclose.pressed.connect(func() -> void: _preview_modal.visible = false)
	mvb.add_child(mclose)


class HarborPauseRelay extends Node:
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
		var relay := HarborPauseRelay.new()
		relay.name = "PauseInputRelay"
		relay.toggle_cb = Callable(self, "_toggle_menu")
		_hud_layer.add_child(relay)


func _toggle_menu() -> void:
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
		_toggle_menu()


func _show_banner(txt: String, dur: float = 2.6) -> void:
	if _banner_lbl != null:
		_banner_lbl.text = txt
	if _banner_pill != null:
		_banner_pill.visible = true
	_banner_timer = dur


func _add_score_points(kind: String, pts: int) -> void:
	var sm: Node = get_node_or_null("/root/ScoreManager")
	match kind:
		"drop":
			_score_drops += pts
			if sm != null and sm.has_method("record_direct_drop"):
				sm.call("record_direct_drop", pts >= 250)
		"chain":
			_score_chains += pts
		"stunt":
			_score_stunts += pts
		"finale":
			_score_finale += pts
	_score = _score_drops + _score_chains + _score_stunts + _score_finale


func _mutation_line_for_hop(hop: int) -> String:
	if hop >= 4:
		return MUTATIONS_HOP_4_PLUS[hop % MUTATIONS_HOP_4_PLUS.size()]
	if hop >= 2:
		return MUTATIONS_HOP_2_3[hop % MUTATIONS_HOP_2_3.size()]
	return "THE PARROT SAID WHAT?!"


func _check_expose_unlock() -> void:
	if _expose_unlocked:
		return
	if _briefed_count >= EXPOSE_BRIEF_THRESHOLD or (_briefed_count >= EXPOSE_ALT_BRIEF_THRESHOLD and _stunts_done >= 1):
		_expose_unlocked = true
		_show_banner("VIP EXPOSE UNLOCKED! Drop on the Harbor Admiral!", 3.6)


func _on_drop(drop_pos: Vector3, _has_ground: bool, is_perfect: bool) -> void:
	if _finale_phase != FinalePhase.NONE:
		return

	if _expose_unlocked and _admiral_node != null and drop_pos.distance_to(_admiral_node.global_position) <= 4.2:
		_add_score_points("drop", 250 if is_perfect else 150)
		_start_duck_raft_finale()
		return

	if not _foghorn_triggered and drop_pos.distance_to(_tugboat_pos + Vector3(0.0, 2.0, 0.0)) <= 7.0:
		_foghorn_triggered = true
		_stunts_done += 1
		_foghorn_wave.visible = true
		_foghorn_wave_timer = 2.2
		var listeners: int = 0
		for e: Dictionary in _citizens:
			var cn: Node3D = e["node"] as Node3D
			if cn != null and cn.global_position.distance_to(_tugboat_pos) <= 28.0:
				if not bool(e["briefed"]):
					e["briefed"] = true
					_briefed_count += 1
				listeners += 1
				(e["bubble"] as ComicBubble3D).pop_line("BWOOOMP! WHAT WAS THAT?!", 2.6)
		var am_f: Node = get_node_or_null("/root/AudioManager")
		if am_f != null and am_f.has_method("play_harbor_foghorn"):
			am_f.call("play_harbor_foghorn")
		# Whole pier leaps in sync on Foghorn blast!
		for e2: Dictionary in _citizens:
			var cn2: Node3D = e2["node"] as Node3D
			if cn2 != null and cn2.global_position.distance_to(_tugboat_pos) <= 45.0:
				ComedySlapstick.pop_hat_and_bounce(cn2)
		_add_score_points("stunt", 360 + listeners * 85)
		_panic = clampi(_panic + 20, 0, 100)
		_show_banner("TUGBOAT FOGHORN! +%d pts" % (360 + listeners * 85), 3.0)
		_check_expose_unlock()
		return

	if not _crane_triggered and drop_pos.distance_to(_crane_pos + Vector3(0.0, 2.5, 0.0)) <= 6.5:
		_crane_triggered = true
		_crane_swinging = true
		_stunts_done += 1
		_add_score_points("stunt", 340)
		_panic = clampi(_panic + 18, 0, 100)
		_show_banner("HARBOR CRANE SWING! +340 pts", 3.0)
		_check_expose_unlock()
		return

	if not _arch_triggered and drop_pos.distance_to(_arch_pos + Vector3(0.0, 3.0, 0.0)) <= 7.5:
		_arch_triggered = true
		_arch_glow_timer = 5.0
		_stunts_done += 1
		for r: MeshInstance3D in _arch_ribbons:
			r.visible = true
		var viewers: int = 0
		for e: Dictionary in _citizens:
			var cn: Node3D = e["node"] as Node3D
			if cn != null and cn.global_position.distance_to(_arch_pos) <= 18.0:
				if not bool(e["briefed"]):
					e["briefed"] = true
					_briefed_count += 1
				viewers += 1
				(e["bubble"] as ComicBubble3D).pop_line("GOLDEN LANTERNS!", 2.8)
		var am_p: Node = get_node_or_null("/root/AudioManager")
		if am_p != null and am_p.has_method("play_pearl_chime"):
			am_p.call("play_pearl_chime")
		_add_score_points("stunt", 320 + viewers * 100)
		_panic = clampi(_panic + 18, 0, 100)
		_show_banner("GRAND LANTERN ARCHWAY! +%d pts" % (320 + viewers * 100), 3.2)
		_check_expose_unlock()
		return

	for e: Dictionary in _citizens:
		var cn: Node3D = e["node"] as Node3D
		if cn != null and drop_pos.distance_to(cn.global_position) <= 3.2 and not bool(e["briefed"]):
			e["briefed"] = true
			_briefed_count += 1
			var hop: int = int(e.get("hop", 0))
			_add_score_points("drop", 250 if is_perfect else 120)
			if hop >= 2:
				_add_score_points("chain", 80)
			_panic = clampi(_panic + 5, 0, 100)
			(e["bubble"] as ComicBubble3D).pop_line(ComicBubble3D.get_short_rumor_pool("world_04")[randi() % 4], 2.2)
			ComedySlapstick.pop_hat_and_bounce(e["node"] as Node3D)
			var am_c: Node = get_node_or_null("/root/AudioManager")
			if am_c != null and am_c.has_method("play_combo_ding"):
				am_c.call("play_combo_ding", maxi(1, hop + 1))
			var lc: NpcLifeController = get_node_or_null("NpcLifeController") as NpcLifeController
			if lc != null:
				lc.set_escalation(_panic)
			_check_expose_unlock()
			break


func _start_duck_raft_finale() -> void:
	if _finale_phase != FinalePhase.NONE:
		return
	_finale_phase = FinalePhase.PIER_SPRINT
	_finale_timer = 0.0
	_add_score_points("finale", 500)
	if _duck_raft != null:
		_duck_raft.scale = Vector3.ONE
		_duck_raft.position = _basin_center + Vector3(0.0, 0.45, 0.0)
	if _pigeon != null:
		_pigeon.clear_all_hazard_statuses()
		_pigeon.controls_locked = true
	if _admiral_sweatdrop != null:
		_admiral_sweatdrop.visible = true
	if _admiral_bubble != null:
		_admiral_bubble.pop_line("GIVE BACK MY RANK!!", 3.2)
	_show_banner("ADMIRAL EXPOSED! PARROT SNATCHED HIS HAT!", 3.2)


func _enter_duck_raft_aftermath() -> void:
	_finale_phase = FinalePhase.LOOPING_AFTERMATH
	_finale_timer = 0.0
	if _admiral_node != null:
		_admiral_node.position = _basin_center + Vector3(0.0, 0.35, 0.0)
	if _admiral_hanky != null:
		_admiral_hanky.visible = true
	if _finale_parrot != null:
		_finale_parrot.visible = true
	if _finale_twist_prop != null:
		_finale_twist_prop.visible = true
	if _finale_splash_ring != null:
		_finale_splash_ring.visible = false
	if _pigeon != null:
		_pigeon.set_cinematic_hero_pose(_hero_bollard_perch, deg_to_rad(-145.0), false, 0.0, 0.8, 0.05, -0.15)
	if _objective_hud != null:
		var g_root: Control = _objective_hud.get_node_or_null("GameplayHUDRoot") as Control
		if g_root != null:
			g_root.visible = false
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("record_world_clear"):
		sm.call("record_world_clear", "world_04_harbor_night", _score, 3 if _stunts_done >= 2 else 2)
	if _finale_cam_node != null:
		_finale_cam_node.global_position = _basin_center + Vector3(13.0, 5.6, 17.0)
		_finale_cam_node.look_at(_basin_center + Vector3(0.0, 1.0, 0.0), Vector3.UP)
		_finale_cam_node.current = true
	_victory_drawer_shown = false


func _populate_and_show_victory_drawer() -> void:
	if _victory_panel == null:
		return
	var mins: int = int(_run_elapsed_sec) / 60
	var secs: int = int(_run_elapsed_sec) % 60
	var stars: int = 3 if (_score >= 2400 and _stunts_done >= 2) else (2 if _score >= 1300 else 1)
	_victory_title.text = TWIST_HEADLINES[_active_twist]
	_victory_sub.text = "Parrot steals the bicorne hat as the Admiral floats out in a Giant Duck Raft!"
	_victory_stats.text = "Drops: +%d  |  Chains: +%d  |  Stunts: +%d  |  Finale: +%d  |  TOTAL: %d  |  %d★  |  %d:%02d" % [
		_score_drops, _score_chains, _score_stunts, _score_finale, _score, stars, mins, secs
	]
	_victory_cue.visible = (stars < 3)
	_victory_cue.text = "3-Crown Goal: Trigger more harbor stunts & reach the Harbor Finale faster!"
	_victory_panel.visible = true
	if _victory_next_btn != null:
		_victory_next_btn.grab_focus()
	if DisplayServer.get_name() != "headless":
		_capture_victory_snapshot()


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


func _capture_victory_snapshot() -> void:
	await RenderingServer.frame_post_draw
	if not is_instance_valid(self) or not is_inside_tree():
		return
	var vp: Viewport = get_viewport()
	if vp != null and vp.get_texture() != null and _victory_snapshot_rect != null:
		var img: Image = vp.get_texture().get_image()
		if img != null and not img.is_empty():
			_victory_snapshot_rect.texture = ImageTexture.create_from_image(img)


func _step_harbor_hazards_and_ai(dt: float) -> void:
	if _whistle_cd_timer > 0.0:
		_whistle_cd_timer -= dt

	for sc: Dictionary in _steam_carts:
		var cyc: float = fmod(_time_t + float(sc["phase"]), 6.0)
		var is_on: bool = (cyc < 2.5)
		sc["active"] = is_on
		var sn: MeshInstance3D = sc["node"] as MeshInstance3D
		sn.visible = is_on
		if is_on:
			var bp: Vector3 = sc["pos"] as Vector3
			sn.position.y = bp.y + (cyc / 2.5) * 2.1
			sn.scale = Vector3.ONE * (0.55 + (cyc / 2.5) * 0.55)
			if _pigeon != null and _finale_phase == FinalePhase.NONE and _pigeon.global_position.distance_to(bp) < 2.4:
				if not _pigeon.has_hazard_status("steam_fog"):
					_pigeon.apply_hazard_status("steam_fog", 1.6)
					_show_banner("STEAM FOG! Press SHIFT/LT to blow clear!", 1.8)
			for od: Dictionary in _officers:
				var onode: Node3D = od["node"] as Node3D
				if onode != null and float(od["sneeze_t"]) <= 0.0 and onode.global_position.distance_to(bp) < 4.2:
					od["sneeze_t"] = 4.0
					od["chasing"] = false
					var am_sn: Node = get_node_or_null("/root/AudioManager")
					if am_sn != null and am_sn.has_method("play_sneeze"):
						am_sn.call("play_sneeze")
					var obub_sn: ComicBubble3D = od.get("bubble") as ComicBubble3D
					if obub_sn != null and is_instance_valid(obub_sn):
						obub_sn.pop_line("ACHOO!!", 2.6)

	if _pigeon == null or _finale_phase != FinalePhase.NONE:
		return
	var off_ai: OfficerAIController = get_node_or_null("OfficerAIController") as OfficerAIController
	if off_ai == null:
		off_ai = OfficerAIController.new()
		off_ai.name = "OfficerAIController"
		off_ai.setup("harbor")
		add_child(off_ai)
	var max_chasers: int = 2 if _panic >= 40 else 1
	off_ai.step_officers(
		dt, _officers, _pigeon, OFFICER_CONE_DIST, max_chasers,
		Callable(self, "check_officer_los"),
		Callable(self, "_show_banner"),
		Callable(),
		Rect2(-34.0, -34.0, 68.0, 74.0)
	)


func _step_finale(dt: float) -> void:
	_finale_timer += dt
	if _finale_phase == FinalePhase.PIER_SPRINT:
		var pr: float = clampf(_finale_timer / 2.2, 0.0, 1.0)
		if _admiral_node != null:
			var target: Vector3 = _basin_center + Vector3(0.0, 0.5, 0.0)
			_admiral_node.position = Vector3(0.0, 0.1, 16.0).lerp(target, pr)
		if pr >= 1.0:
			_finale_phase = FinalePhase.DUCK_SPLASH
			_finale_timer = 0.0
			if _finale_splash_ring != null:
				_finale_splash_ring.visible = true
	elif _finale_phase == FinalePhase.DUCK_SPLASH:
		if _finale_splash_ring != null:
			var s: float = 1.0 + _finale_timer * 2.5
			_finale_splash_ring.scale = Vector3(s, 1.0, s)
		if _finale_timer >= 0.9:
			_enter_duck_raft_aftermath()
	elif _finale_phase == FinalePhase.LOOPING_AFTERMATH:
		if not _victory_drawer_shown and _finale_timer >= 2.4:
			_victory_drawer_shown = true
			_populate_and_show_victory_drawer()
		if _duck_raft != null:
			_duck_raft.position.y = 0.45 + sin(_time_t * 2.0) * 0.12
			_duck_raft.rotation.z = sin(_time_t * 1.4) * 0.05
		if _admiral_node != null:
			_admiral_node.position.y = 0.35 + sin(_time_t * 2.0) * 0.12
		if _admiral_hanky != null:
			_admiral_hanky.rotation.z = sin(_time_t * 6.0) * 0.45


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_time_t += dt
	if _finale_phase == FinalePhase.NONE:
		_run_elapsed_sec += dt

	if _lighthouse_beam_pivot != null:
		_lighthouse_beam_pivot.rotation.y += dt * 0.55

	if _ferry_follow != null:
		_ferry_follow.progress_ratio = fmod(_ferry_follow.progress_ratio + dt * 0.025, 1.0)

	for ms: Dictionary in _moored_ships:
		var sn: Node3D = ms["node"] as Node3D
		var ph: float = float(ms["phase"])
		sn.position.y = float(ms["base_y"]) + sin(_time_t * 1.1 + ph) * 0.14
		sn.rotation.z = sin(_time_t * 0.85 + ph) * 0.025

	for si: int in range(_tug_steam_puffs.size()):
		var st: float = fmod(_time_t * 0.45 + float(si) * 0.33, 1.0)
		_tug_steam_puffs[si].position.y = 4.6 + st * 3.8
		_tug_steam_puffs[si].scale = Vector3.ONE * (0.65 + st * 0.85)

	for gs: Dictionary in _seagulls:
		var gn: Node3D = gs["node"] as Node3D
		var ang: float = _time_t * float(gs["speed"]) + float(gs["phase"])
		var r: float = float(gs["radius"])
		gn.position = Vector3(cos(ang) * r, float(gs["height"]) + sin(ang * 2.0) * 1.1, sin(ang) * r - 28.0)
		gn.rotation.y = -ang
		var flap: float = sin(_time_t * 6.5 + float(gs["phase"])) * 0.35
		(gs["wl"] as Node3D).rotation.z = flap
		(gs["wr"] as Node3D).rotation.z = -flap

	for ff: Dictionary in _fireflies:
		var fn: Node3D = ff["node"] as Node3D
		var bp: Vector3 = ff["base"] as Vector3
		var fp: float = float(ff["phase"])
		fn.position = bp + Vector3(sin(_time_t * 0.9 + fp) * 0.9, sin(_time_t * 1.4 + fp) * 0.45, cos(_time_t * 0.7 + fp) * 0.9)

	for cl: Node3D in _dusk_clouds:
		cl.position.x += dt * 0.65
		if cl.position.x > 180.0:
			cl.position.x = -180.0

	if _tugboat_node != null:
		_tugboat_node.position.y = sin(_time_t * 1.4) * 0.14
		_tugboat_node.rotation.z = sin(_time_t * 1.1) * 0.03

	if _crane_swinging and _crane_node != null:
		_crane_angle = sin(_time_t * 0.85) * 0.65
		_crane_node.rotation.y = _crane_angle

	if _foghorn_wave_timer > 0.0 and _foghorn_wave != null:
		_foghorn_wave_timer -= dt
		var s: float = 1.0 + (1.0 - clampf(_foghorn_wave_timer / 2.2, 0.0, 1.0)) * 7.5
		_foghorn_wave.scale = Vector3(s, s, s)
		if _foghorn_wave_timer <= 0.0:
			_foghorn_wave.visible = false

	if _arch_glow_timer > 0.0:
		_arch_glow_timer -= dt
		for i: int in range(_arch_ribbons.size()):
			_arch_ribbons[i].position.y = 5.4 + sin(_time_t * 3.5 + float(i)) * 0.55

	for bi: int in range(_paper_boats.size()):
		_paper_boats[bi].position.y = 0.08 + sin(_time_t * 1.8 + float(bi)) * 0.06

	_step_harbor_hazards_and_ai(dt)
	if _finale_phase != FinalePhase.NONE:
		_step_finale(dt)

	if _pigeon != null and _finale_phase == FinalePhase.NONE:
		for cr: Dictionary in _crumbs:
			if bool(cr["taken"]):
				continue
			var cn: MeshInstance3D = cr["node"] as MeshInstance3D
			cn.rotation.y += dt * 2.4
			if _pigeon.global_position.distance_to(cr["pos"] as Vector3) < 2.2:
				cr["taken"] = true
				cn.visible = false
				_crumbs_collected += 1
				_add_score_points("drop", 150)
				_show_banner("GOLDEN CRUMB %d / 5! +150 pts" % _crumbs_collected, 2.0)

	if _banner_timer > 0.0 and _banner_pill != null:
		_banner_timer -= dt
		if _banner_timer <= 0.0:
			_banner_pill.visible = false

	if _objective_hud != null and _finale_phase == FinalePhase.NONE:
		_objective_hud.set_gameplay_header(TWIST_HEADLINES[_active_twist], _briefed_count, TOTAL_CITIZENS_TARGET, _panic, _expose_unlocked, _score, 1.0)
		if _pigeon != null:
			_objective_hud.set_letter_pouch(_pigeon.letters_held, _pigeon.max_letters, _pigeon.letters_held == 0)
		_objective_hud.update_mission_card(true, _briefed_count, EXPOSE_BRIEF_THRESHOLD, _stunts_done, _expose_unlocked, false, -1.0)
		if _cam_rig != null and _cam_rig.get_active_camera() != null:
			_objective_hud.update_compass(_cam_rig.get_active_camera().global_rotation.y, [])
	var am_ctx: Node = get_node_or_null("/root/AudioManager")
	if am_ctx != null and am_ctx.has_method("set_music_context"):
		var st_n: String = "VICTORY" if (_finale_phase != FinalePhase.NONE and _victory_panel != null and _victory_panel.visible) else "PLAYING"
		am_ctx.call("set_music_context", st_n, _panic, false, _menu_panel != null and _menu_panel.visible)
