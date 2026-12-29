class_name SwissAlpineLevel
extends Node3D

# Level 3 Cartridge: Swiss Alpine Village (Complete, ~145m x 115m, 4 Clear Sightline Zones)
# Implements LevelContract:
#   get_refill_points(), get_stunt_nodes(), get_perch_spots(), get_finale_anchor(), apply_escalation_stage(stage)
# Anti-glare alpine palette: snow #CEDEEF / #A9C2DE (ZERO #FFFFFF!), cobble #8C8275, walnut #7B5438,
# cream plaster #E6DAC6, roofs #A84A3A / #4E5D6C, spruce pines #2F5E45 (MultiMeshInstance3D).

const PLAYER_PIGEON_SCENE: PackedScene = preload("res://scenes/player/PlayerPigeon.tscn")
const CAMERA_RIG_SCENE: PackedScene = preload("res://scenes/player/HeroCameraRig.tscn")
const BUBBLE_SCENE: PackedScene = preload("res://scenes/world/ComicBubble3D.tscn")
const OBJECTIVE_HUD_SCENE: PackedScene = preload("res://scenes/ui/ObjectiveHUD.tscn")

const VIP_PATH: String = "res://assets/models/characters/citizen_alpine_vip.glb"
const SKIER_PATH: String = "res://assets/models/characters/citizen_skier.glb"
const GONDOLA_PATH: String = "res://assets/models/alpine/cable_car_gondola.glb"
const HORN_PATH: String = "res://assets/models/alpine/alpine_echo_horn.glb"
const CHEESE_PATH: String = "res://assets/models/alpine/cheese_wheel.glb"

const COMMUTER_GLB: PackedScene = preload("res://assets/models/characters/citizen_commuter.glb")
const TOURIST_GLB: PackedScene = preload("res://assets/models/characters/citizen_tourist.glb")
const JOURNALIST_GLB: PackedScene = preload("res://assets/models/characters/citizen_journalist.glb")
const GRANDMA_GLB: PackedScene = preload("res://assets/models/characters/citizen_grandma.glb")
const WAITER_GLB: PackedScene = preload("res://assets/models/characters/citizen_waiter.glb")
const BAKER_GLB: PackedScene = preload("res://assets/models/characters/citizen_baker.glb")
const OFFICER_GLB: PackedScene = preload("res://assets/models/characters/citizen_officer.glb")

const TOTAL_CITIZENS_TARGET: int = 36
const EXPOSE_BRIEF_THRESHOLD: int = 20
const EXPOSE_ALT_BRIEF_THRESHOLD: int = 14
const HOT_SPRING_RADIUS: float = 5.6
const OFFICER_CONE_DIST: float = 12.0
const OFFICER_WHISTLE_COOLDOWN_SEC: float = 5.5

const TWIST_HEADLINES: Array[String] = [
	"THE YETI STOLE THE GIANT CHEESE WHEEL",
	"THE CABLE CAR IS POWERED BY FONDUE",
	"THE MAYOR SECRETLY HATES SNOW",
]

const MUTATIONS_HOP_2_3: Array[String] = [
	"YETI ATE CHEESE?!",
	"FONDUE LIFT?!",
]

const MUTATIONS_HOP_4_PLUS: Array[String] = [
	"TOO SLIPPERY!",
	"MY SKIS!!",
]

enum FinalePhase { NONE, PANIC_ROLL, STEAM_PLUNGE, LOOPING_AFTERMATH }

var _pigeon: PlayerPigeon = null
var _cam_rig: HeroCameraRig = null
var _sun_light: DirectionalLight3D = null
var _objective_hud: ObjectiveHUD = null
var _nav_region: NavigationRegion3D = null

var _refill_points: Array[Vector3] = []
var _perch_spots: Array[Vector3] = []
var _stunt_nodes: Array[Node3D] = []
var _crumbs: Array[Dictionary] = []
var _citizens: Array[Dictionary] = []
var _officers: Array[Dictionary] = []
var _steam_puffs: Array[MeshInstance3D] = []

# Alpine Slapstick Hazards (Chimney Thermals + Rooftop Snow-Puff Drifts)
var _chimney_positions: Array[Vector3] = []
var _chimney_steam_puffs: Array[Dictionary] = []
var _snow_drifts: Array[Dictionary] = []
var _thermal_sound_cd: float = 0.0

var _victory_drawer_shown: bool = false
var _vip_node: Node3D = null
var _vip_bubble: ComicBubble3D = null
var _vip_sweatdrop: Node3D = null
var _vip_hat_node: Node3D = null
var _vip_ladle: Node3D = null

# 3 Interactive Set-Pieces
var _horn_pos: Vector3 = Vector3(14.0, 4.4, -2.0)
var _horn_wave: MeshInstance3D = null
var _horn_wave_timer: float = 0.0
var _horn_triggered: bool = false

var _gondola_follow: PathFollow3D = null
var _gondola_switch_pos: Vector3 = Vector3(0.0, 8.2, -32.0)
var _gondola_triggered: bool = false
var _gondola_boost_timer: float = 0.0

var _cheese_stand_pos: Vector3 = Vector3(-18.0, 0.0, 12.0)
var _cheese_follow: PathFollow3D = null
var _cheese_wheel_node: Node3D = null
var _cheese_rolling: bool = false
var _cheese_triggered: bool = false

# Hot-Spring Spa Finale
var _hot_spring_center: Vector3 = Vector3(-34.0, 0.0, -24.0)
var _snowball_path: Path3D = null
var _snowball_follow: PathFollow3D = null
var _snowball_mesh: MeshInstance3D = null
var _finale_phase: int = FinalePhase.NONE
var _finale_timer: float = 0.0
var _finale_steam_burst: Array[MeshInstance3D] = []
var _finale_floating_hat: Node3D = null
var _finale_twist_clue: Node3D = null
var _spa_rail_perch: Vector3 = Vector3(-27.8, 1.55, -20.0)
var _finale_cam_active: bool = false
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
var _alpine_eagles: Array[Dictionary] = []
var _alpine_snowflakes: Array[Dictionary] = []
var _alpine_clouds: Array[Node3D] = []
var _paraglider_node: Node3D = null

var _hud_layer: CanvasLayer = null
var _banner_pill: PanelContainer = null
var _banner_lbl: Label = null
var _banner_timer: float = 0.0
var _menu_panel: PanelContainer = null

# Victory Drawer: THE DAILY CRUMB — ALPINE EDITION
var _victory_panel: PanelContainer = null
var _victory_title: Label = null
var _victory_sub: Label = null
var _victory_stats: Label = null
var _victory_cue: Label = null
var _victory_snapshot_rect: TextureRect = null
var _victory_next_btn: Button = null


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

	_sun_light = get_node_or_null("SunLight") as DirectionalLight3D
	if _sun_light != null:
		_sun_light.light_energy = minf(0.90, _sun_light.light_energy)

	_build_terrain_and_spruce_pines()
	_build_zone_1_lower_chalet_square()
	_build_zone_2_mid_slope_promenade()
	if DisplayServer.get_name() != "headless":
		await get_tree().process_frame
		if not is_instance_valid(self) or not is_inside_tree():
			return
	_build_zone_3_upper_cable_car_station()
	_build_zone_4_hot_spring_spa()
	_build_scenic_alpine_amphitheater()
	_build_navigation_region()
	if DisplayServer.get_name() != "headless":
		await get_tree().process_frame
		if not is_instance_valid(self) or not is_inside_tree():
			return
	_spawn_alpine_cast()
	_setup_atmosphere_curiosity_and_wardrobe()
	_spawn_player_and_camera()
	var wind := WindSystem.new()
	wind.name = "WindSystem"
	add_child(wind)
	wind.setup("world_03", _pigeon)
	var mail_guide := PigeonMailGuide.new()
	mail_guide.name = "PigeonMailGuide"
	add_child(mail_guide)
	mail_guide.setup("world_03", _pigeon, _refill_points)
	_build_hud_and_aliases()
	ShaderPrewarm.run(self)
	ShaderPrewarm.apply_distance_culling(self, 115.0)
	var audio_mgr: Node = get_node_or_null("/root/AudioManager")
	if audio_mgr != null and audio_mgr.has_method("set_ambient_level"):
		audio_mgr.call("set_ambient_level", "world_03")
	LoadingOverlay.hide_status(get_tree())
	_show_banner("SWISS ALPINE VILLAGE • %s" % TWIST_HEADLINES[_active_twist], 4.2)


func _setup_atmosphere_curiosity_and_wardrobe() -> void:
	var we: WorldEnvironment = get_node_or_null("WorldEnvironment") as WorldEnvironment
	var atm := DynamicAtmosphereDirector.new()
	atm.name = "DynamicAtmosphereDirector"
	add_child(atm)
	atm.setup("world_03", _sun_light, we)

	var hub := CuriosityHubDirector.new()
	hub.name = "CuriosityHubDirector"
	add_child(hub)
	var kid_loop: Array[Vector3] = [
		Vector3(6.0, 0.0, 17.5),
		Vector3(14.5, 0.0, 20.5),
		Vector3(18.5, 0.0, 14.5),
		Vector3(10.5, 0.0, 21.0),
	]
	hub.setup("world_03", Vector3(11.0, 0.0, 13.5), atm.get_mood_kind(), kid_loop)
	for od: Dictionary in _officers:
		var onode: Node3D = od.get("node") as Node3D
		if onode != null:
			NpcWardrobe.apply_officer_uniform(onode, "world_03", atm.get_mood_kind())


# === LevelContract.gd Required Methods ===
func get_refill_points() -> Array[Vector3]:
	return _refill_points.duplicate()


func get_stunt_nodes() -> Array[Node3D]:
	return _stunt_nodes.duplicate()


func get_perch_spots() -> Array[Vector3]:
	return _perch_spots.duplicate()


func get_finale_anchor() -> Vector3:
	return _hot_spring_center + Vector3(0.0, 1.2, 0.0)


func apply_escalation_stage(stage: int) -> void:
	_escalation_stage = clampi(stage, 0, 3)
	if _sun_light != null:
		_sun_light.light_energy = minf(0.90, 0.82 + float(_escalation_stage) * 0.015)


func get_citizen_count() -> int:
	return _citizens.size()


func get_citizen_positions() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for e: Dictionary in _citizens:
		var n: Node3D = e["node"] as Node3D
		if n != null:
			out.append(n.global_position)
	return out


func check_officer_los(from_pos: Vector3, to_pos: Vector3) -> bool:
	if from_pos.distance_to(to_pos) > OFFICER_CONE_DIST:
		return false
	var space := get_world_3d().direct_space_state
	if space == null:
		return true
	var q := PhysicsRayQueryParameters3D.create(from_pos + Vector3(0.0, 1.3, 0.0), to_pos + Vector3(0.0, 0.8, 0.0), 1)
	return space.intersect_ray(q).is_empty()


func clamp_hot_spring_point(p: Vector3) -> Vector3:
	var dx: float = p.x - _hot_spring_center.x
	var dz: float = p.z - _hot_spring_center.z
	var d: float = sqrt(dx * dx + dz * dz)
	if d > HOT_SPRING_RADIUS:
		var s: float = HOT_SPRING_RADIUS / maxf(d, 0.001)
		dx *= s
		dz *= s
	return Vector3(_hot_spring_center.x + dx, clampf(p.y, 0.2, 4.8), _hot_spring_center.z + dz)


func clamp_cheese_wheel_point(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, -20.0, 16.0), clampf(p.y, 0.4, 3.0), clampf(p.z, 10.0, 18.0))


func is_finale_active() -> bool:
	return _finale_phase != FinalePhase.NONE


func get_snowball_path_bounded() -> bool:
	if _snowball_path == null or _snowball_path.curve == null:
		return false
	var pts: int = _snowball_path.curve.point_count
	if pts < 2:
		return false
	var last_p: Vector3 = _snowball_path.curve.get_point_position(pts - 1)
	return Vector2(last_p.x - _hot_spring_center.x, last_p.z - _hot_spring_center.z).length() <= HOT_SPRING_RADIUS


func get_chimney_count() -> int:
	return _chimney_positions.size()


func test_apply_snow_puff_and_chimney_melt() -> bool:
	if _pigeon == null or _chimney_positions.is_empty():
		return false
	_pigeon.apply_hazard_status("snow_puff", 3.0)
	var applied: bool = _pigeon.has_hazard_status("snow_puff")
	_pigeon.global_position = _chimney_positions[0] + Vector3(0.0, 2.0, 0.0)
	_step_alpine_hazards(0.05)
	return applied and not _pigeon.has_hazard_status("snow_puff")


func trigger_finale_for_test() -> void:
	_start_hot_spring_finale()


func _mat(col: Color, rough: float = 0.87, metal: float = 0.0, emit: Color = Color.BLACK, emit_e: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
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


func _build_terrain_and_spruce_pines() -> void:
	var col_root := StaticBody3D.new()
	col_root.name = "AlpineTerrainBody"
	col_root.collision_layer = 3
	add_child(col_root)

	# Soft cool-blue snow (#CBDDF0) — ZERO pure #FFFFFF glare, ZERO giant Minecraft blue boxes!
	var m_snow := _mat(Color.html("#C2D6EA"), 0.90)
	var m_stone := _mat(Color.html("#6E737B"), 0.88)
	var m_cobble := _mat(Color.html("#8C8275"), 0.88)

	_box(self, col_root, Vector3(0.0, -0.3, 0.0), Vector3(145.0, 0.6, 115.0), m_snow)
	_box(self, null, Vector3(-4.0, 0.02, 16.0), Vector3(52.0, 0.05, 36.0), m_cobble, Vector3.ZERO, false)
	# Gentle sloped snow hillsides & winding cobblestone ramps (zero flat vertical cube walls!)
	_box(self, col_root, Vector3(12.0, 1.2, -6.0), Vector3(46.0, 2.4, 24.0), m_snow, Vector3(10.0, 0.0, 0.0))
	_box(self, null, Vector3(12.0, 1.55, 2.5), Vector3(14.0, 0.14, 16.0), m_cobble, Vector3(10.0, 0.0, 0.0), false)
	_box(self, col_root, Vector3(0.0, 2.6, -34.0), Vector3(56.0, 5.2, 24.0), m_snow, Vector3(12.0, 0.0, 0.0))
	_box(self, null, Vector3(0.0, 4.9, -34.0), Vector3(44.0, 0.18, 14.0), m_cobble, Vector3.ZERO, false)
	_box(self, null, Vector3(12.0, 0.55, 5.8), Vector3(46.0, 1.1, 1.2), m_stone, Vector3.ZERO, false)
	# Cobblestone ramp strip guiding Mayor toward Hot-Spring Spa Terrace
	_box(self, null, Vector3(-20.0, 0.02, -6.0), Vector3(10.0, 0.05, 30.0), m_cobble, Vector3(0.0, 32.0, 0.0), false)

	var pine_spots: Array[Vector3] = []
	for ix: int in range(-64, 68, 12):
		for iz: int in [-50, 46]:
			pine_spots.append(Vector3(float(ix), 0.0, float(iz)))
	for iz2: int in range(-36, 40, 14):
		pine_spots.append(Vector3(-62.0, 0.0, float(iz2)))
		pine_spots.append(Vector3(62.0, 0.0, float(iz2)))

	var cone_m := CylinderMesh.new()
	cone_m.top_radius = 0.25
	cone_m.bottom_radius = 2.6
	cone_m.height = 6.2
	cone_m.radial_segments = 8
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = pine_spots.size()
	mm.mesh = cone_m
	for i: int in range(pine_spots.size()):
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, pine_spots[i] + Vector3(0.0, 4.2, 0.0)))
	var pines := MultiMeshInstance3D.new()
	pines.name = "AlpineSprucePines"
	pines.multimesh = mm
	pines.material_override = _mat(Color.html("#2F5E45"), 0.88)
	pines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pines)


func _build_chalet(pos: Vector3, sz: Vector3, roof_hex: String) -> void:
	var col_root := StaticBody3D.new()
	col_root.collision_layer = 3
	add_child(col_root)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(sz.x, sz.y, sz.z)
	cs.shape = bs
	cs.position = pos + Vector3(0.0, sz.y * 0.5, 0.0)
	col_root.add_child(cs)

	var chalet_path: String = "res://assets/models/alpine/alpine_chalet.glb"
	if ResourceLoader.exists(chalet_path):
		var csc: PackedScene = load(chalet_path) as PackedScene
		if csc != null:
			var inst: Node3D = csc.instantiate() as Node3D
			inst.position = pos
			inst.scale = Vector3(sz.x / 9.2, sz.y / 7.2, sz.z / 7.6)
			add_child(inst)
	else:
		_box(self, null, pos + Vector3(0.0, sz.y * 0.5, 0.0), sz, _mat(Color.html(roof_hex), 0.85), Vector3.ZERO, false)
	_perch_spots.append(pos + Vector3(0.0, sz.y + 1.4, 0.0))

	# HAZARD: Soft overhanging rooftop snow-puff drift (applies snow_puff 3.0s)
	var drift_pos: Vector3 = pos + Vector3(0.0, sz.y + 1.1, sz.z * 0.52)
	_snow_drifts.append({"pos": drift_pos, "radius": maxf(2.4, sz.x * 0.48)})

	# HAZARD: Chimney Thermal Updraft (+6.5 m/s vertical lift + insta-melt cure!) — cap at 3 active thermals
	if _chimney_positions.size() < 3:
		var chim_pos: Vector3 = pos + Vector3(sz.x * 0.26, sz.y + 1.4, -sz.z * 0.18)
		_chimney_positions.append(chim_pos + Vector3(0.0, 0.9, 0.0))
		var m_steam := _mat(Color(0.92, 0.95, 1.0, 0.36), 0.92, 0.0, Color.BLACK, 0.0, 0.36)
		for pi: int in range(4):
			var smi := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.65
			sm.height = 0.85
			smi.mesh = sm
			smi.material_override = m_steam
			smi.position = chim_pos + Vector3(0.0, 1.2 + float(pi) * 1.8, 0.0)
			smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(smi)
			_chimney_steam_puffs.append({"node": smi, "base": chim_pos + Vector3(0.0, 1.1, 0.0), "phase": float(pi) * 0.25})


func _build_zone_1_lower_chalet_square() -> void:
	_build_chalet(Vector3(-28.0, 0.0, 26.0), Vector3(11.0, 7.2, 8.2), "#A84A3A")
	_build_chalet(Vector3(19.0, 0.0, 26.0), Vector3(10.5, 6.8, 8.2), "#4E5D6C")
	_build_chalet(Vector3(-28.0, 0.0, 6.0), Vector3(9.8, 6.4, 7.6), "#4E5D6C")
	_build_chalet(Vector3(28.0, 0.0, 12.0), Vector3(9.6, 6.4, 7.6), "#A84A3A")
	_build_chalet(Vector3(-34.0, 0.0, -10.0), Vector3(9.4, 6.2, 7.4), "#A84A3A")
	_build_chalet(Vector3(34.0, 2.0, -10.0), Vector3(9.6, 6.4, 7.4), "#4E5D6C")
	_build_chalet(Vector3(-22.0, 4.2, -36.0), Vector3(9.2, 6.2, 7.2), "#4E5D6C")
	_build_chalet(Vector3(22.0, 4.2, -36.0), Vector3(9.2, 6.2, 7.2), "#A84A3A")

	var col_k := StaticBody3D.new()
	col_k.collision_layer = 3
	add_child(col_k)
	_box(self, col_k, Vector3(-4.0, 1.6, 16.0), Vector3(2.8, 3.2, 2.8), _mat(Color.html("#7B5438"), 0.86))
	_box(self, null, Vector3(-4.0, 3.5, 16.0), Vector3(3.4, 0.65, 3.4), _mat(Color.html("#A84A3A"), 0.85), Vector3.ZERO, false)
	_refill_points.append(Vector3(-4.0, 3.8, 16.0))
	_refill_points.append(Vector3(-18.0, 1.4, 12.0))

	# Grounded Cheese-Wheel Stand & solid cobblestone chute flush on slope
	var stand := Node3D.new()
	stand.name = "GiantCheeseWheelStand"
	stand.position = _cheese_stand_pos
	add_child(stand)
	_stunt_nodes.append(stand)
	_box(stand, null, Vector3(0.0, 0.55, 0.0), Vector3(3.2, 1.1, 2.4), _mat(Color.html("#7B5438"), 0.86), Vector3.ZERO, false)
	_box(stand, null, Vector3(16.0, 0.22, 1.5), Vector3(32.0, 0.44, 2.6), _mat(Color.html("#8C8275"), 0.88), Vector3.ZERO, false)

	var cpath := Path3D.new()
	cpath.name = "CheeseWheelRampPath"
	var cc := Curve3D.new()
	cc.add_point(_cheese_stand_pos + Vector3(0.0, 0.9, 0.0))
	cc.add_point(Vector3(-10.0, 0.9, 12.0))
	cc.add_point(Vector3(6.0, 0.9, 13.5))
	cc.add_point(Vector3(14.0, 0.9, 15.0))
	cpath.curve = cc
	add_child(cpath)
	_cheese_follow = PathFollow3D.new()
	_cheese_follow.loop = false
	_cheese_follow.rotation_mode = PathFollow3D.ROTATION_ORIENTED
	cpath.add_child(_cheese_follow)
	if ResourceLoader.exists(CHEESE_PATH):
		var csc: PackedScene = load(CHEESE_PATH) as PackedScene
		if csc != null:
			_cheese_wheel_node = csc.instantiate() as Node3D
			_cheese_follow.add_child(_cheese_wheel_node)


func _build_zone_2_mid_slope_promenade() -> void:
	var col_b := StaticBody3D.new()
	col_b.collision_layer = 3
	add_child(col_b)
	_box(self, col_b, Vector3(12.0, 1.8, 7.5), Vector3(8.5, 0.5, 11.0), _mat(Color.html("#7B5438"), 0.87), Vector3(-18.0, 0.0, 0.0))
	_refill_points.append(Vector3(12.0, 4.2, -4.0))

	var horn_root := Node3D.new()
	horn_root.name = "MountainEchoHorn"
	horn_root.position = _horn_pos
	add_child(horn_root)
	_stunt_nodes.append(horn_root)
	if ResourceLoader.exists(HORN_PATH):
		var hsc: PackedScene = load(HORN_PATH) as PackedScene
		if hsc != null:
			horn_root.add_child(hsc.instantiate() as Node3D)

	var wm := TorusMesh.new()
	wm.inner_radius = 1.6
	wm.outer_radius = 2.0
	_horn_wave = MeshInstance3D.new()
	_horn_wave.mesh = wm
	_horn_wave.material_override = _mat(Color(0.96, 0.77, 0.26, 0.55), 0.3, 0.0, Color.html("#F5C542"), 0.9, 0.55)
	_horn_wave.position = _horn_pos + Vector3(0.0, 1.6, 0.0)
	_horn_wave.visible = false
	_horn_wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_horn_wave)


func _build_zone_3_upper_cable_car_station() -> void:
	var sw_root := Node3D.new()
	sw_root.name = "CableCarSwitch"
	sw_root.position = _gondola_switch_pos
	add_child(sw_root)
	_stunt_nodes.append(sw_root)
	_box(sw_root, null, Vector3(0.0, 0.9, 0.0), Vector3(1.6, 1.8, 1.4), _mat(Color.html("#A84A3A"), 0.80), Vector3.ZERO, false)

	var gpath := Path3D.new()
	gpath.name = "GondolaCablePath"
	var gc := Curve3D.new()
	gc.add_point(Vector3(-24.0, 13.5, -34.0))
	gc.add_point(Vector3(24.0, 13.5, -34.0))
	gc.add_point(Vector3(24.0, 13.5, 6.0))
	gc.add_point(Vector3(-24.0, 13.5, 6.0))
	gc.add_point(Vector3(-24.0, 13.5, -34.0))
	gpath.curve = gc
	add_child(gpath)

	# Grounded Lift Stations, Bullwheel Pulleys, Steel Support Towers & Continuous Taut Haul Cable
	var m_stone := _mat(Color.html("#5E646C"), 0.88)
	var m_steel := _mat(Color.html("#2D3748"), 0.48, 0.62)
	var m_cable := _mat(Color.html("#1F2937"), 0.55, 0.50)
	var st_glb_path: String = "res://assets/models/alpine/alpine_lift_station.glb"
	var st_glb: PackedScene = load(st_glb_path) as PackedScene if ResourceLoader.exists(st_glb_path) else null
	for st_x: float in [-24.0, 24.0]:
		if st_glb != null:
			var st_i: Node3D = st_glb.instantiate() as Node3D
			st_i.position = Vector3(st_x, 5.2, -34.0)
			add_child(st_i)
		else:
			_box(self, null, Vector3(st_x, 10.6, -34.0), Vector3(4.6, 6.6, 4.6), m_stone, Vector3.ZERO, false)
		var wheel := MeshInstance3D.new()
		var wm := CylinderMesh.new()
		wm.top_radius = 1.65
		wm.bottom_radius = 1.65
		wm.height = 0.35
		wheel.mesh = wm
		wheel.material_override = m_steel
		wheel.position = Vector3(st_x, 13.5, -34.0)
		add_child(wheel)
	for tw_pos: Vector3 in [Vector3(-24.0, 6.75, 6.0), Vector3(24.0, 6.75, 6.0)]:
		_box(self, null, tw_pos, Vector3(0.95, 13.5, 0.95), m_steel, Vector3.ZERO, false)
		_box(self, null, tw_pos + Vector3(0.0, 6.65, 0.0), Vector3(3.6, 0.45, 0.65), m_steel, Vector3.ZERO, false)
	# Taut overhead steel cables matching Path3D loop
	_box(self, null, Vector3(0.0, 13.5, -34.0), Vector3(48.0, 0.16, 0.16), m_cable, Vector3.ZERO, false)
	_box(self, null, Vector3(0.0, 13.5, 6.0), Vector3(48.0, 0.16, 0.16), m_cable, Vector3.ZERO, false)
	_box(self, null, Vector3(-24.0, 13.5, -14.0), Vector3(0.16, 0.16, 40.0), m_cable, Vector3.ZERO, false)
	_box(self, null, Vector3(24.0, 13.5, -14.0), Vector3(0.16, 0.16, 40.0), m_cable, Vector3.ZERO, false)

	_gondola_follow = PathFollow3D.new()
	_gondola_follow.loop = true
	_gondola_follow.rotation_mode = PathFollow3D.ROTATION_ORIENTED
	gpath.add_child(_gondola_follow)
	# Grip clamp & hanger arm anchoring cabin to cable
	_box(_gondola_follow, null, Vector3(0.0, -0.35, 0.0), Vector3(0.55, 0.55, 0.55), m_steel, Vector3.ZERO, false)
	_box(_gondola_follow, null, Vector3(0.0, -1.6, 0.0), Vector3(0.18, 2.2, 0.18), m_steel, Vector3.ZERO, false)
	if ResourceLoader.exists(GONDOLA_PATH):
		var gsc: PackedScene = load(GONDOLA_PATH) as PackedScene
		if gsc != null:
			var gond: Node3D = gsc.instantiate() as Node3D
			gond.position = Vector3(0.0, -3.2, 0.0)
			_gondola_follow.add_child(gond)

	var crumb_m := SphereMesh.new()
	crumb_m.radius = 0.36
	crumb_m.height = 0.52
	var m_crumb := _mat(Color.html("#F5C542"), 0.25, 0.65, Color.html("#F5C542"), 0.85)
	for lp: Vector3 in [
		Vector3(-28.0, 7.6, 26.0), Vector3(19.0, 7.2, 26.0), Vector3(-28.0, 6.8, 6.0),
		Vector3(28.0, 6.8, 12.0), Vector3(-22.0, 10.8, -36.0),
	]:
		_perch_spots.append(lp)
		var cmi := MeshInstance3D.new()
		cmi.mesh = crumb_m
		cmi.material_override = m_crumb
		cmi.position = lp + Vector3(0.0, 0.85, 0.0)
		add_child(cmi)
		_crumbs.append({"node": cmi, "pos": cmi.position, "taken": false})


func _build_zone_4_hot_spring_spa() -> void:
	var m_slate := _mat(Color.html("#3E4A56"), 0.88)
	var m_wood := _mat(Color.html("#523724"), 0.86)
	var m_water := _mat(Color(0.176, 0.541, 0.600, 0.82), 0.24, 0.12, Color.html("#2D8A99"), 0.18, 0.82)
	var basin := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 6.9
	bm.bottom_radius = 7.4
	bm.height = 0.85
	bm.radial_segments = 24
	basin.mesh = bm
	basin.material_override = m_slate
	basin.position = _hot_spring_center + Vector3(0.0, 0.35, 0.0)
	add_child(basin)
	var water := MeshInstance3D.new()
	var wm := CylinderMesh.new()
	wm.top_radius = 6.1
	wm.bottom_radius = 6.1
	wm.height = 0.16
	wm.radial_segments = 24
	water.mesh = wm
	water.material_override = m_water
	water.position = _hot_spring_center + Vector3(0.0, 0.72, 0.0)
	add_child(water)

	# Dark-timber spa rail where Hero Pigeon perches 3/4 forward in the finale
	_box(self, null, _spa_rail_perch - Vector3(0.0, 0.55, 0.0), Vector3(0.32, 1.1, 3.6), m_wood, Vector3(0.0, 28.0, 0.0), false)

	var m_steam := _mat(Color(0.92, 0.96, 1.0, 0.34), 0.9, 0.0, Color.BLACK, 0.0, 0.34)
	for si: int in range(6):
		var st := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.95
		sm.height = 1.2
		st.mesh = sm
		st.material_override = m_steam
		st.position = _hot_spring_center + Vector3(cos(float(si)) * 2.4, 1.2, sin(float(si)) * 2.4)
		st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(st)
		_steam_puffs.append(st)

	# Strictly bounded Finale Snowball Roll Path3D -> Hot-Spring center
	_snowball_path = Path3D.new()
	_snowball_path.name = "FinaleSnowballPath"
	var sc := Curve3D.new()
	sc.add_point(Vector3(-4.0, 0.9, 10.0))
	sc.add_point(Vector3(-14.0, 0.9, 0.0))
	sc.add_point(Vector3(-24.0, 0.9, -12.0))
	sc.add_point(_hot_spring_center + Vector3(0.0, 0.9, 0.0))
	_snowball_path.curve = sc
	add_child(_snowball_path)
	_snowball_follow = PathFollow3D.new()
	_snowball_follow.loop = false
	_snowball_path.add_child(_snowball_follow)
	_snowball_mesh = MeshInstance3D.new()
	var sbm := SphereMesh.new()
	sbm.radius = 0.85
	sbm.height = 1.7
	_snowball_mesh.mesh = sbm
	_snowball_mesh.material_override = _mat(Color.html("#CEDEEF"), 0.88)
	_snowball_mesh.visible = false
	_snowball_follow.add_child(_snowball_mesh)

	# Finale steam burst cloud (stowed invisible until splash)
	var m_burst := _mat(Color(0.92, 0.97, 1.0, 0.62), 0.9, 0.0, Color.html("#E6F4FF"), 0.25, 0.62)
	for bi: int in range(8):
		var bp := MeshInstance3D.new()
		var bpm := SphereMesh.new()
		bpm.radius = 1.2
		bpm.height = 1.5
		bp.mesh = bpm
		bp.material_override = m_burst
		bp.visible = false
		bp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bp)
		_finale_steam_burst.append(bp)

	# Finale floating feathered hat + twist clue props
	_finale_floating_hat = Node3D.new()
	_finale_floating_hat.visible = false
	var brim := MeshInstance3D.new()
	var hbm := CylinderMesh.new()
	hbm.top_radius = 0.36
	hbm.bottom_radius = 0.38
	hbm.height = 0.08
	brim.mesh = hbm
	brim.material_override = _mat(Color.html("#2F5E45"), 0.86)
	_finale_floating_hat.add_child(brim)
	var feather := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.08, 0.36, 0.04)
	feather.mesh = fm
	feather.material_override = _mat(Color.html("#F5C542"), 0.72)
	feather.position = Vector3(0.24, 0.22, 0.0)
	feather.rotation_degrees = Vector3(0.0, 0.0, -24.0)
	_finale_floating_hat.add_child(feather)
	add_child(_finale_floating_hat)

	_finale_twist_clue = _build_twist_clue_node(_active_twist)
	_finale_twist_clue.visible = false
	add_child(_finale_twist_clue)

	_finale_cam_node = Camera3D.new()
	_finale_cam_node.name = "AlpineFinaleCamera"
	_finale_cam_node.fov = 44.0
	_finale_cam_node.current = false
	add_child(_finale_cam_node)


func _build_twist_clue_node(twist_idx: int) -> Node3D:
	var root := Node3D.new()
	if twist_idx == 0:
		# Tiny plush yeti bobbing on a yellow duck float
		var duck := MeshInstance3D.new()
		var dm := TorusMesh.new()
		dm.inner_radius = 0.28
		dm.outer_radius = 0.44
		duck.mesh = dm
		duck.material_override = _mat(Color.html("#F5C542"), 0.55)
		root.add_child(duck)
		var yeti := MeshInstance3D.new()
		var ym := SphereMesh.new()
		ym.radius = 0.26
		ym.height = 0.48
		yeti.mesh = ym
		yeti.material_override = _mat(Color.html("#D9E8F6"), 0.88)
		yeti.position = Vector3(0.0, 0.22, 0.0)
		root.add_child(yeti)
	elif twist_idx == 1:
		# Floating mini cheese wheel
		var ch := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.42
		cm.bottom_radius = 0.42
		cm.height = 0.24
		ch.mesh = cm
		ch.material_override = _mat(Color.html("#E6B422"), 0.72)
		root.add_child(ch)
	else:
		# Tiny melting snowman
		var sm1 := MeshInstance3D.new()
		var s1m := SphereMesh.new()
		s1m.radius = 0.34
		s1m.height = 0.28
		sm1.mesh = s1m
		sm1.material_override = _mat(Color.html("#CEDEEF"), 0.90)
		root.add_child(sm1)
		var sm2 := MeshInstance3D.new()
		var s2m := SphereMesh.new()
		s2m.radius = 0.20
		s2m.height = 0.30
		sm2.mesh = s2m
		sm2.material_override = _mat(Color.html("#CEDEEF"), 0.90)
		sm2.position = Vector3(0.0, 0.26, 0.0)
		root.add_child(sm2)
	return root


func _build_scenic_alpine_amphitheater() -> void:
	var m_rock := _mat(Color.html("#525E6B"), 0.90)
	var m_snow_glow := _mat(Color.html("#E8D3DA"), 0.88)
	var m_pine := _mat(Color.html("#2F5E45"), 0.88)
	var m_win := _mat(Color.html("#FFD074"), 0.25, 0.0, Color.html("#FFB84C"), 1.4)
	var m_bunt_r := _mat(Color.html("#C94A38"), 0.84)
	var m_bunt_w := _mat(Color.html("#F3EEE3"), 0.86)
	var m_wood := _mat(Color.html("#6A4B35"), 0.87)
	var m_brass := _mat(Color.html("#D9A83B"), 0.35, 0.62)

	# 16 Faceted rocky Alpine peaks with snow caps (using Blender alpine_peak.glb!)
	var peak_path: String = "res://assets/models/alpine/alpine_peak.glb"
	var peak_sc: PackedScene = load(peak_path) as PackedScene if ResourceLoader.exists(peak_path) else null
	for pi: int in range(16):
		var a: float = TAU * float(pi) / 16.0
		var r: float = 135.0 + float((pi * 17) % 34)
		var px: float = cos(a) * r
		var pz: float = sin(a) * r
		if peak_sc != null:
			var pk: Node3D = peak_sc.instantiate() as Node3D
			var sc_f: float = 1.0 + float((pi * 19) % 45) / 100.0
			pk.position = Vector3(px, -2.0, pz)
			pk.rotation.y = a + float(pi) * 0.6
			pk.scale = Vector3(sc_f, sc_f, sc_f)
			add_child(pk)
		var tree := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.6
		tm.bottom_radius = 4.6
		tm.height = 11.0
		tm.radial_segments = 7
		tree.mesh = tm
		tree.material_override = m_pine
		tree.position = Vector3(px * 0.72, 4.5, pz * 0.72)
		add_child(tree)

	# 8 Rounded puffy volumetric valley clouds below the summits
	var m_cloud := _mat(Color(0.95, 0.93, 0.96, 0.80), 0.92, 0.0, Color.BLACK, 0.0, 0.80)
	for ci: int in range(8):
		var cl := Node3D.new()
		cl.position = Vector3(-110.0 + float(ci) * 32.0, 26.0 + float(ci % 3) * 5.0, -78.0 - float((ci % 2) * 18))
		for k: int in range(5):
			var puff := MeshInstance3D.new()
			var pm := SphereMesh.new()
			pm.radius = 5.5 + (2.0 if k == 2 else 0.0)
			pm.height = pm.radius * 1.45
			puff.mesh = pm
			puff.material_override = m_cloud
			puff.position = Vector3(float(k - 2) * 4.5, (1.8 if k == 2 else 0.0), float(k % 2) * 1.6)
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cl.add_child(puff)
		add_child(cl)
		_alpine_clouds.append(cl)

	# Glowing amber windows + colorful evergreen/berry window planters on chalets
	for cp: Vector3 in [Vector3(-28.0, 4.2, 30.3), Vector3(16.0, 4.0, 30.3), Vector3(-28.0, 3.8, 10.0)]:
		for wx: float in [-2.4, 2.4]:
			_box(self, null, cp + Vector3(wx, 0.0, 0.0), Vector3(1.6, 1.8, 0.22), m_win, Vector3.ZERO, false)
			_box(self, null, cp + Vector3(wx, -1.05, 0.35), Vector3(1.9, 0.45, 0.65), m_wood, Vector3.ZERO, false)
			_box(self, null, cp + Vector3(wx, -0.75, 0.35), Vector3(1.6, 0.35, 0.45), m_bunt_r, Vector3.ZERO, false)
		_box(self, null, cp + Vector3(5.6, -3.5, -2.5), Vector3(2.2, 1.3, 1.4), m_wood, Vector3.ZERO, false)

	# Red-and-white Alpine village bunting strung across cobblestone square + vintage streetlamps
	for bx: float in [-16.0, 8.0]:
		_box(self, null, Vector3(bx, 3.4, 18.0), Vector3(0.26, 6.8, 0.26), m_wood, Vector3.ZERO, false)
		_box(self, null, Vector3(bx, 3.4, 22.0), Vector3(0.26, 6.8, 0.26), m_brass, Vector3.ZERO, false)
		var lbulb := MeshInstance3D.new()
		var lbm := SphereMesh.new()
		lbm.radius = 0.28
		lbm.height = 0.42
		lbulb.mesh = lbm
		lbulb.material_override = m_win
		lbulb.position = Vector3(bx, 6.9, 22.0)
		add_child(lbulb)
	for bi: int in range(9):
		var frac: float = float(bi + 1) / 10.0
		var fx: float = lerpf(-16.0, 8.0, frac)
		var fy: float = 6.2 - sin(frac * PI) * 0.9
		_box(self, null, Vector3(fx, fy, 18.0), Vector3(0.75, 0.55, 0.12), m_bunt_r if bi % 2 == 0 else m_bunt_w, Vector3.ZERO, false)

	# Sparkling mountain brook winding cleanly beneath the timber footbridge
	_box(self, null, Vector3(12.0, 0.05, 7.5), Vector3(44.0, 0.08, 4.4), _mat(Color(0.22, 0.62, 0.78, 0.86), 0.22, 0.14, Color.html("#3AA4C4"), 0.18, 0.86), Vector3(0.0, 8.0, 0.0), false)

	# Mossy boulders & wooden lantern posts framing Hot-Spring Spa Terrace
	var m_moss := _mat(Color.html("#3B6342"), 0.90)
	for ri: int in range(5):
		var a2: float = TAU * float(ri) / 5.0
		var b_p: Vector3 = _hot_spring_center + Vector3(cos(a2) * 7.8, 0.55, sin(a2) * 7.6)
		var rock := MeshInstance3D.new()
		var rsm := SphereMesh.new()
		rsm.radius = 1.15
		rsm.height = 1.3
		rock.mesh = rsm
		rock.material_override = m_moss if ri % 2 == 0 else m_rock
		rock.position = b_p
		add_child(rock)
		if ri < 2:
			_box(self, null, b_p + Vector3(0.0, 1.8, 0.0), Vector3(0.24, 2.8, 0.24), m_wood, Vector3.ZERO, false)
			var lp := MeshInstance3D.new()
			var lpm := SphereMesh.new()
			lpm.radius = 0.26
			lpm.height = 0.36
			lp.mesh = lpm
			lp.material_override = m_win
			lp.position = b_p + Vector3(0.0, 3.3, 0.0)
			add_child(lp)

	# 4 Circling Golden Eagles + 1 Distant Colorful Paraglider + 24 Drifting Snowflakes
	var m_eagle := _mat(Color.html("#6A4B2A"), 0.84)
	for ei: int in range(4):
		var eg := Node3D.new()
		_box(eg, null, Vector3.ZERO, Vector3(0.32, 0.16, 0.75), m_eagle, Vector3.ZERO, false)
		var wl := _box(eg, null, Vector3(-0.68, 0.06, 0.0), Vector3(1.25, 0.08, 0.32), m_eagle, Vector3(0.0, 0.0, 12.0), false)
		var wr := _box(eg, null, Vector3(0.68, 0.06, 0.0), Vector3(1.25, 0.08, 0.32), m_eagle, Vector3(0.0, 0.0, -12.0), false)
		add_child(eg)
		_alpine_eagles.append({"node": eg, "wl": wl, "wr": wr, "radius": 38.0 + float(ei) * 11.0, "height": 26.0 + float(ei % 2) * 7.0, "phase": float(ei) * 1.5, "speed": 0.18 + float(ei % 2) * 0.04})

	_paraglider_node = Node3D.new()
	_box(_paraglider_node, null, Vector3(0.0, 1.4, 0.0), Vector3(4.6, 0.32, 1.8), _mat(Color.html("#E85D4A"), 0.82), Vector3.ZERO, false)
	_box(_paraglider_node, null, Vector3(0.0, 0.0, 0.0), Vector3(0.45, 0.85, 0.45), _mat(Color.html("#1F2937"), 0.85), Vector3.ZERO, false)
	_paraglider_node.position = Vector3(-48.0, 32.0, -56.0)
	add_child(_paraglider_node)

	var m_sf := _mat(Color.html("#E6F0FA"), 0.85, 0.0, Color.html("#DCEAF8"), 0.55)
	var sfm := SphereMesh.new()
	sfm.radius = 0.09
	sfm.height = 0.18
	for si: int in range(24):
		var smi := MeshInstance3D.new()
		smi.mesh = sfm
		smi.material_override = m_sf
		var sp := Vector3(-36.0 + float((si * 13) % 72), 2.0 + float((si * 7) % 18), -26.0 + float((si * 11) % 60))
		smi.position = sp
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(smi)
		_alpine_snowflakes.append({"node": smi, "base": sp, "phase": float(si) * 0.6})


func _step_scenic_alpine_life(dt: float) -> void:
	for cl: Node3D in _alpine_clouds:
		cl.position.x += dt * 0.55
		if cl.position.x > 140.0:
			cl.position.x = -140.0
	for eg: Dictionary in _alpine_eagles:
		var gn: Node3D = eg["node"] as Node3D
		var ang: float = _time_t * float(eg["speed"]) + float(eg["phase"])
		var r: float = float(eg["radius"])
		gn.position = Vector3(cos(ang) * r, float(eg["height"]) + sin(ang * 2.0) * 1.2, sin(ang) * r - 12.0)
		gn.rotation.y = -ang
		var flap: float = sin(_time_t * 4.5 + float(eg["phase"])) * 0.25
		(eg["wl"] as Node3D).rotation.z = flap
		(eg["wr"] as Node3D).rotation.z = -flap
	if _paraglider_node != null:
		_paraglider_node.position.x = -52.0 + sin(_time_t * 0.14) * 44.0
		_paraglider_node.position.y = 30.0 + sin(_time_t * 0.35) * 2.0
		_paraglider_node.rotation.z = cos(_time_t * 0.14) * 0.14
	for sf: Dictionary in _alpine_snowflakes:
		var fn: Node3D = sf["node"] as Node3D
		var bp: Vector3 = sf["base"] as Vector3
		var fp: float = float(sf["phase"])
		fn.position.x = bp.x + sin(_time_t * 0.8 + fp) * 1.4
		fn.position.y = fmod(bp.y - _time_t * 1.4 + 200.0, 20.0) + 0.5


func _build_navigation_region() -> void:
	_nav_region = NavigationRegion3D.new()
	_nav_region.name = "AlpineNavRegion"
	var nm := NavigationMesh.new()
	nm.vertices = PackedVector3Array([
		Vector3(-62, 0.0, -52), Vector3(62, 0.0, -52),
		Vector3(62, 0.0, 50), Vector3(-62, 0.0, 50),
	])
	nm.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	_nav_region.navigation_mesh = nm
	add_child(_nav_region)


func _spawn_alpine_cast() -> void:
	var vip_sc: PackedScene = load(VIP_PATH) as PackedScene if ResourceLoader.exists(VIP_PATH) else COMMUTER_GLB
	_vip_node = vip_sc.instantiate() as Node3D
	_vip_node.name = "ResortMayorVIP"
	_vip_node.position = Vector3(-4.0, 0.0, 10.0)
	add_child(_vip_node)
	_vip_bubble = BUBBLE_SCENE.instantiate() as ComicBubble3D
	_vip_bubble.position = Vector3(0.0, 2.35, 0.0)
	_vip_node.add_child(_vip_bubble)
	_vip_bubble.pop_line("The cheese is strictly ornamental!", 4.5)

	_vip_sweatdrop = Node3D.new()
	_vip_sweatdrop.visible = false
	var sd := MeshInstance3D.new()
	var sds := SphereMesh.new()
	sds.radius = 0.16
	sds.height = 0.34
	sd.mesh = sds
	sd.material_override = _mat(Color.html("#38BDF8"), 0.2, 0.0, Color.html("#38BDF8"), 0.6)
	_vip_sweatdrop.add_child(sd)
	_vip_sweatdrop.position = Vector3(0.32, 1.9, 0.12)
	_vip_node.add_child(_vip_sweatdrop)

	# Wooden spa ladle tucked invisible until hot-spring aftermath
	_vip_ladle = Node3D.new()
	_vip_ladle.visible = false
	_box(_vip_ladle, null, Vector3(0.0, 0.0, 0.0), Vector3(0.08, 0.75, 0.08), _mat(Color.html("#7B5438"), 0.85), Vector3.ZERO, false)
	var cup := MeshInstance3D.new()
	var cupm := CylinderMesh.new()
	cupm.top_radius = 0.16
	cupm.bottom_radius = 0.13
	cupm.height = 0.14
	cup.mesh = cupm
	cup.material_override = _mat(Color.html("#9C6B43"), 0.85)
	cup.position = Vector3(0.0, 0.40, 0.0)
	_vip_ladle.add_child(cup)
	_vip_ladle.position = Vector3(0.36, 1.35, 0.18)
	_vip_node.add_child(_vip_ladle)

	_citizens.append({"node": _vip_node, "bubble": _vip_bubble, "briefed": false, "role": "vip", "hop": 0})

	var pool: Array[PackedScene] = [COMMUTER_GLB, TOURIST_GLB, JOURNALIST_GLB, GRANDMA_GLB, WAITER_GLB, BAKER_GLB]
	var life_ctrl := NpcLifeController.new()
	life_ctrl.name = "NpcLifeController"
	add_child(life_ctrl)
	var count: int = 0
	for gx: int in range(-18, 22, 4):
		for gz: int in range(6, 28, 4):
			if absf(float(gx) + 4.0) < 2.8 and absf(float(gz) - 16.0) < 2.8:
				continue
			if absf(float(gx) + 4.0) < 2.5 and absf(float(gz) - 10.0) < 2.5:
				continue
			if count >= 33:
				break
			var pos := Vector3(float(gx), 0.0, float(gz))
			var sc: PackedScene = pool[count % pool.size()]
			var n: Node3D = sc.instantiate() as Node3D
			n.position = pos
			n.rotation.y = randf() * TAU
			add_child(n)
			NpcWardrobe.apply_citizen_outfit(n, "world_03", false, "sun", count)
			StandingSlotRegistry.register_slot("alpine_slot_%d" % count, pos, Vector3.FORWARD, "alpine")
			life_ctrl.register_agent(n, [pos, pos + Vector3(1.8, 0.0, 0.8), pos + Vector3(-1.4, 0.0, 1.5)], "villager")
			var bub: ComicBubble3D = BUBBLE_SCENE.instantiate() as ComicBubble3D
			bub.position = Vector3(0.0, 2.25, 0.0)
			n.add_child(bub)
			_citizens.append({"node": n, "bubble": bub, "briefed": false, "role": "villager", "hop": count % 5})
			count += 1

	var m_patrol := _mat(Color.html("#C23A32"), 0.84)
	var m_pole := _mat(Color.html("#E6DAC6"), 0.78)
	for ox: float in [-14.0, 12.0]:
		var off: Node3D = OFFICER_GLB.instantiate() as Node3D
		off.name = "SkiPatrolOfficer"
		off.position = Vector3(ox, 3.5, -4.0)
		add_child(off)
		_box(off, null, Vector3(0.0, 1.02, 0.0), Vector3(0.56, 0.48, 0.36), m_patrol, Vector3.ZERO, false)
		var pole := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.05
		pm.bottom_radius = 0.05
		pm.height = 1.4
		pole.mesh = pm
		pole.material_override = m_pole
		pole.position = Vector3(0.38, 1.25, 0.15)
		off.add_child(pole)
		var ob: ComicBubble3D = BUBBLE_SCENE.instantiate() as ComicBubble3D
		ob.position = Vector3(0.0, 2.35, 0.0)
		off.add_child(ob)
		var od: Dictionary = {
			"node": off, "bubble": ob, "briefed": false, "role": "ski_patrol",
			"chasing": false, "tripped_t": 0.0, "home": off.position, "hop": 0,
		}
		_citizens.append(od)
		_officers.append(od)


func _spawn_player_and_camera() -> void:
	_pigeon = PLAYER_PIGEON_SCENE.instantiate() as PlayerPigeon
	_pigeon.position = Vector3(0.0, 5.2, 18.0)
	add_child(_pigeon)
	_pigeon.reset_for_gameplay(Vector3(0.0, 5.2, 18.0), 3)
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
	b2.text = "Replay Swiss Alpine Village"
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
	mast.text = "THE DAILY CRUMB  •  ALPINE EDITION  •  BREAKING NEWS"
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
	_victory_title.add_theme_font_size_override("font_size", 19)
	_victory_title.add_theme_color_override("font_color", Color.html("#182436"))
	info_vb.add_child(_victory_title)
	_victory_sub = Label.new()
	_victory_sub.text = "Giant snowball plunge melts straight into the Steaming Hot-Spring Spa!"
	_victory_sub.add_theme_font_size_override("font_size", 12)
	_victory_sub.add_theme_color_override("font_color", Color.html("#334155"))
	info_vb.add_child(_victory_sub)
	_victory_stats = Label.new()
	_victory_stats.add_theme_font_size_override("font_size", 12)
	_victory_stats.add_theme_color_override("font_color", Color.html("#182436"))
	info_vb.add_child(_victory_stats)
	_victory_cue = Label.new()
	_victory_cue.text = "3-Crown Goal: Trigger more alpine stunts & reach the Hot-Spring Finale faster!"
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
		if ResourceLoader.exists("res://scenes/levels/HarborNightMarket.tscn"):
			_safe_change_scene("res://scenes/levels/HarborNightMarket.tscn")
			return
		_show_banner("Level 4: Harbor Night Market unlocked in World Registry!", 3.2)
	)
	btn_row.add_child(_victory_next_btn)

	var b_keep := Button.new()
	b_keep.text = "Keep Flying"
	b_keep.pressed.connect(func() -> void:
		_victory_panel.visible = false
		_finale_cam_active = false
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


class AlpinePauseRelay extends Node:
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
		var relay := AlpinePauseRelay.new()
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
	return "WAIT—DID YOU HEAR ABOUT THE CHEESE?!"


func _check_expose_unlock() -> void:
	if _expose_unlocked:
		return
	if _briefed_count >= EXPOSE_BRIEF_THRESHOLD or (_briefed_count >= EXPOSE_ALT_BRIEF_THRESHOLD and _stunts_done >= 1):
		_expose_unlocked = true
		_show_banner("VIP EXPOSE UNLOCKED! Drop on the Resort Mayor!", 3.6)


func _on_drop(drop_pos: Vector3, _has_ground: bool, is_perfect: bool) -> void:
	if _finale_phase != FinalePhase.NONE:
		return

	# Check direct hit on Resort Mayor VIP when unlocked
	if _expose_unlocked and _vip_node != null and drop_pos.distance_to(_vip_node.global_position) <= 4.0:
		_add_score_points("drop", 250 if is_perfect else 150)
		_start_hot_spring_finale()
		return

	if not _horn_triggered and drop_pos.distance_to(_horn_pos) <= 5.5:
		_horn_triggered = true
		_stunts_done += 1
		_horn_wave.visible = true
		_horn_wave_timer = 2.2
		var listeners: int = 0
		for e: Dictionary in _citizens:
			var cn: Node3D = e["node"] as Node3D
			if cn != null and cn.global_position.distance_to(_horn_pos) <= 22.0:
				if not bool(e["briefed"]):
					e["briefed"] = true
					_briefed_count += 1
				listeners += 1
				(e["bubble"] as ComicBubble3D).pop_line("ECHO: *COO-OO-OO!*", 2.6)
		var am_h: Node = get_node_or_null("/root/AudioManager")
		if am_h != null and am_h.has_method("play_alpine_echo_horn"):
			am_h.call("play_alpine_echo_horn")
		_add_score_points("stunt", 340 + listeners * 80)
		_panic = clampi(_panic + 18, 0, 100)
		_show_banner("MOUNTAIN ECHO HORN! +%d pts" % (340 + listeners * 80), 3.0)
		_check_expose_unlock()
		return

	if not _gondola_triggered and drop_pos.distance_to(_gondola_switch_pos) <= 5.5:
		_gondola_triggered = true
		_stunts_done += 1
		_gondola_boost_timer = 6.0
		_add_score_points("stunt", 320)
		_panic = clampi(_panic + 16, 0, 100)
		_show_banner("GONDOLA FLYERS RELEASED! +320 pts", 3.0)
		_check_expose_unlock()
		return

	if not _cheese_triggered and drop_pos.distance_to(_cheese_stand_pos) <= 5.5:
		_cheese_triggered = true
		_cheese_rolling = true
		_stunts_done += 1
		var viewers: int = 0
		for e: Dictionary in _citizens:
			var cn: Node3D = e["node"] as Node3D
			if cn != null and cn.global_position.distance_to(Vector3(-4.0, 0.0, 12.0)) <= 16.0:
				if not bool(e["briefed"]):
					e["briefed"] = true
					_briefed_count += 1
				viewers += 1
				(e["bubble"] as ComicBubble3D).pop_line("THE CHEESE IS LOOSE!!", 2.8)
		var am_ch: Node = get_node_or_null("/root/AudioManager")
		if am_ch != null and am_ch.has_method("play_cheese_rumble"):
			am_ch.call("play_cheese_rumble")
		_add_score_points("stunt", 300 + viewers * 100)
		_panic = clampi(_panic + 20, 0, 100)
		_show_banner("GIANT CHEESE-WHEEL STAMPEDE! +%d pts" % (300 + viewers * 100), 3.2)
		_check_expose_unlock()
		return

	for e: Dictionary in _citizens:
		var cn: Node3D = e["node"] as Node3D
		if cn != null and drop_pos.distance_to(cn.global_position) <= 3.2 and not bool(e["briefed"]):
			e["briefed"] = true
			_briefed_count += 1
			var hop: int = int(e.get("hop", 0))
			var pts: int = 250 if is_perfect else 120
			_add_score_points("drop", pts)
			if hop >= 2:
				_add_score_points("chain", 80)
			_panic = clampi(_panic + 5, 0, 100)
			(e["bubble"] as ComicBubble3D).pop_line(ComicBubble3D.get_short_rumor_pool("world_03")[randi() % 4], 2.2)
			ComedySlapstick.pop_hat_and_bounce(e["node"] as Node3D)
			var am_d: Node = get_node_or_null("/root/AudioManager")
			if am_d != null and am_d.has_method("play_combo_ding"):
				am_d.call("play_combo_ding", maxi(1, hop + 1))
			var lc: NpcLifeController = get_node_or_null("NpcLifeController") as NpcLifeController
			if lc != null:
				lc.set_escalation(_panic)
			_check_expose_unlock()
			break


func _start_hot_spring_finale() -> void:
	if _finale_phase != FinalePhase.NONE:
		return
	_finale_phase = FinalePhase.PANIC_ROLL
	_finale_timer = 0.0
	_add_score_points("finale", 500)
	if _pigeon != null:
		_pigeon.clear_all_hazard_statuses()
		_pigeon.controls_locked = true
	if _vip_sweatdrop != null:
		_vip_sweatdrop.visible = true
	if _vip_bubble != null:
		_vip_bubble.pop_line("TOO COLD! NEED FONDUE!!", 3.4)
	if _snowball_mesh != null:
		_snowball_mesh.visible = true
	if _snowball_follow != null:
		_snowball_follow.progress_ratio = 0.0
	_show_banner("MAYOR EXPOSED! SNOWBALL ROLL TO HOT-SPRING SPA!", 3.2)


func _enter_hot_spring_aftermath() -> void:
	_finale_phase = FinalePhase.LOOPING_AFTERMATH
	_finale_timer = 0.0
	if _snowball_mesh != null:
		_snowball_mesh.visible = false
	for bp: MeshInstance3D in _finale_steam_burst:
		bp.visible = false
	if _vip_node != null:
		_vip_node.position = _hot_spring_center + Vector3(0.0, -0.35, 0.0)
	if _vip_ladle != null:
		_vip_ladle.visible = true
	if _finale_floating_hat != null:
		_finale_floating_hat.visible = true
		_finale_floating_hat.position = _hot_spring_center + Vector3(1.6, 0.85, 0.8)
	if _finale_twist_clue != null:
		_finale_twist_clue.visible = true
		_finale_twist_clue.position = _hot_spring_center + Vector3(-1.8, 0.82, 1.1)
	if _pigeon != null:
		_pigeon.set_cinematic_hero_pose(_spa_rail_perch, deg_to_rad(145.0), false, 0.0, 0.8, 0.05, 0.15)

	# Hide GameplayHUDRoot & unlock Level 4
	if _objective_hud != null:
		var g_root: Control = _objective_hud.get_node_or_null("GameplayHUDRoot") as Control
		if g_root != null:
			g_root.visible = false
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("record_world_clear"):
		sm.call("record_world_clear", "world_03_swiss_alps", _score, 3 if _stunts_done >= 2 else 2)
	if _finale_cam_node != null:
		_finale_cam_node.global_position = _hot_spring_center + Vector3(9.5, 4.4, 11.0)
		_finale_cam_node.look_at(_hot_spring_center + Vector3(-0.4, 1.0, 0.0), Vector3.UP)
		_finale_cam_node.current = true
		_finale_cam_active = true
	_victory_drawer_shown = false


func _populate_and_show_victory_drawer() -> void:
	if _victory_panel == null:
		return
	var mins: int = int(_run_elapsed_sec) / 60
	var secs: int = int(_run_elapsed_sec) % 60
	var stars: int = 3 if (_score >= 2200 and _stunts_done >= 2) else (2 if _score >= 1200 else 1)
	_victory_title.text = TWIST_HEADLINES[_active_twist]
	_victory_sub.text = "Giant snowball plunge melts straight into the Steaming Hot-Spring Spa!"
	_victory_stats.text = "Drops: +%d  |  Chains: +%d  |  Stunts: +%d  |  Finale: +%d  |  TOTAL: %d  |  %d★  |  %d:%02d" % [
		_score_drops, _score_chains, _score_stunts, _score_finale, _score, stars, mins, secs
	]
	_victory_cue.visible = (stars < 3)
	_victory_cue.text = "3-Crown Goal: Trigger more alpine stunts & reach the Hot-Spring Finale faster!"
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


func _step_alpine_hazards(dt: float) -> void:
	if _pigeon == null or _finale_phase != FinalePhase.NONE:
		return
	if _thermal_sound_cd > 0.0:
		_thermal_sound_cd -= dt

	var ppos: Vector3 = _pigeon.global_position

	# 1) Chimney Thermal Updrafts (+6.5 m/s vertical lift + insta-melt snow_puff!)
	for cp: Vector3 in _chimney_positions:
		var horiz_d: float = Vector2(ppos.x - cp.x, ppos.z - cp.z).length()
		if horiz_d <= 2.4 and ppos.y >= cp.y - 0.8 and ppos.y <= cp.y + 11.0:
			_pigeon.velocity.y = maxf(_pigeon.velocity.y, 6.5)
			if _pigeon.has_hazard_status("snow_puff"):
				_pigeon.clear_hazard_status("snow_puff")
				_show_banner("POOF! Chimney steam melted your snow-cap!", 2.2)
			if _thermal_sound_cd <= 0.0:
				_thermal_sound_cd = 1.4
				var am: Node = get_node_or_null("/root/AudioManager")
				if am != null and am.has_method("play_intro_whoosh"):
					am.call("play_intro_whoosh")

	# 2) Hot-Spring steam also insta-melts snow_puff
	var hs_d: float = Vector2(ppos.x - _hot_spring_center.x, ppos.z - _hot_spring_center.z).length()
	if hs_d <= HOT_SPRING_RADIUS + 1.2 and ppos.y <= 5.5 and _pigeon.has_hazard_status("snow_puff"):
		_pigeon.clear_hazard_status("snow_puff")
		_show_banner("POOF! Hot-Spring steam melted your snow-cap!", 2.2)

	# 3) Rooftop Snow-Puff Drifts (applies snow_puff 3.0s)
	for dr: Dictionary in _snow_drifts:
		var dp: Vector3 = dr["pos"] as Vector3
		var r: float = float(dr["radius"])
		if ppos.distance_to(dp) <= r and not _pigeon.has_hazard_status("snow_puff"):
			_pigeon.apply_hazard_status("snow_puff", 3.0)
			_show_banner("SNOW-PUFF CAP! (-18% turn speed • fly into chimney steam!)", 2.2)


var _officer_ai: OfficerAIController = null


func _step_ski_patrol_ai(dt: float) -> void:
	if _pigeon == null or _finale_phase != FinalePhase.NONE:
		return
	if _officer_ai == null:
		_officer_ai = OfficerAIController.new()
		_officer_ai.name = "OfficerAIController"
		_officer_ai.setup("alpine")
		add_child(_officer_ai)
	var max_chasers: int = 2 if _panic >= 45 else 1
	_officer_ai.step_officers(
		dt, _officers, _pigeon, OFFICER_CONE_DIST, max_chasers,
		Callable(self, "check_officer_los"),
		Callable(self, "_show_banner"),
		Callable()
	)


func _step_finale(dt: float) -> void:
	_finale_timer += dt
	if _finale_phase == FinalePhase.PANIC_ROLL:
		var pr: float = clampf(_finale_timer / 2.6, 0.0, 1.0)
		if _snowball_follow != null:
			_snowball_follow.progress_ratio = pr
		if _snowball_mesh != null:
			var sc: float = 0.75 + pr * 1.15
			_snowball_mesh.scale = Vector3.ONE * sc
			_snowball_mesh.rotation.x += dt * 7.0
		if _vip_node != null and _snowball_follow != null:
			_vip_node.global_position = _snowball_follow.global_position + Vector3(0.0, 0.0, 1.6)
		if pr >= 1.0:
			_finale_phase = FinalePhase.STEAM_PLUNGE
			_finale_timer = 0.0
			if _snowball_mesh != null:
				_snowball_mesh.visible = false
			for bi: int in range(_finale_steam_burst.size()):
				var bp: MeshInstance3D = _finale_steam_burst[bi]
				bp.visible = true
				var a: float = TAU * float(bi) / float(_finale_steam_burst.size())
				bp.position = clamp_hot_spring_point(_hot_spring_center + Vector3(cos(a) * 2.2, 1.4, sin(a) * 2.2))
	elif _finale_phase == FinalePhase.STEAM_PLUNGE:
		for bi: int in range(_finale_steam_burst.size()):
			var bp: MeshInstance3D = _finale_steam_burst[bi]
			bp.position.y += dt * 3.4
			bp.scale = Vector3.ONE * (1.0 + _finale_timer * 1.4)
		if _finale_timer >= 1.1:
			_enter_hot_spring_aftermath()
	elif _finale_phase == FinalePhase.LOOPING_AFTERMATH:
		if not _victory_drawer_shown and _finale_timer >= 2.4:
			_victory_drawer_shown = true
			_populate_and_show_victory_drawer()
		if _vip_node != null:
			_vip_node.position.y = -0.35 + sin(_time_t * 3.2) * 0.14
			_vip_node.rotation.z = sin(_time_t * 2.1) * 0.08
		if _finale_floating_hat != null:
			_finale_floating_hat.position.y = 0.85 + sin(_time_t * 2.6) * 0.08
		if _finale_twist_clue != null:
			_finale_twist_clue.position.y = 0.82 + sin(_time_t * 2.9 + 1.0) * 0.09
			_finale_twist_clue.rotation.y += dt * 0.8


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_time_t += dt
	if _finale_phase == FinalePhase.NONE:
		_run_elapsed_sec += dt

	if _gondola_follow != null:
		var gspd: float = 0.14 if _gondola_boost_timer > 0.0 else 0.05
		if _gondola_boost_timer > 0.0:
			_gondola_boost_timer -= dt
		_gondola_follow.progress_ratio = fmod(_gondola_follow.progress_ratio + dt * gspd, 1.0)

	if _cheese_rolling and _cheese_follow != null:
		_cheese_follow.progress_ratio = minf(1.0, _cheese_follow.progress_ratio + dt * 0.35)
		if _cheese_wheel_node != null:
			_cheese_wheel_node.rotation.z -= dt * 6.5

	if _horn_wave_timer > 0.0 and _horn_wave != null:
		_horn_wave_timer -= dt
		var s: float = 1.0 + (1.0 - clampf(_horn_wave_timer / 2.2, 0.0, 1.0)) * 6.0
		_horn_wave.scale = Vector3(s, s, s)
		if _horn_wave_timer <= 0.0:
			_horn_wave.visible = false

	for si: int in range(_steam_puffs.size()):
		var st: float = fmod(_time_t * 0.35 + float(si) * 0.17, 1.0)
		_steam_puffs[si].position.y = 1.0 + st * 4.2
		_steam_puffs[si].scale = Vector3.ONE * (0.7 + st * 0.9)

	for cp: Dictionary in _chimney_steam_puffs:
		var ph: float = fmod(_time_t * 0.42 + float(cp["phase"]), 1.0)
		var base_p: Vector3 = cp["base"] as Vector3
		var node: MeshInstance3D = cp["node"] as MeshInstance3D
		node.position = base_p + Vector3(0.0, ph * 8.5, 0.0)
		node.scale = Vector3.ONE * (0.65 + ph * 0.85)

	_step_alpine_hazards(dt)
	_step_ski_patrol_ai(dt)
	_step_scenic_alpine_life(dt)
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
