class_name PlazaDecor
extends Node3D

# Builds the 5-district ~120x120 explorable European city around the Central Fountain Square
# using modular handcrafted prefabs, MultiMesh micro-foliage, canal bridges, vehicles & ambient street pigeons.

const SURFACE_SHADER: Shader = preload("res://shaders/stylized_surface.gdshader")
const PROP_OUTLINE_MAT: Material = preload("res://resources/mat_prop_outline.tres")
const WALNUT_WOOD_MAT: Material = preload("res://resources/mat_walnut_wood.tres")
const STONE_CURB_MAT: Material = preload("res://resources/mat_stone_trim.tres")
const FOUNTAIN_WATER_MAT: Material = preload("res://resources/mat_fountain_water.tres")
const POND_WATER_SHADER: Shader = preload("res://shaders/pond_water_depth.gdshader")

const SHOP_SCENE: PackedScene = preload("res://scenes/world/buildings/ShopTownhouse.tscn")
const TOWN_HALL_SCENE: PackedScene = preload("res://scenes/world/buildings/TownHall.tscn")
const CLOCK_TOWER_SCENE: PackedScene = preload("res://scenes/world/buildings/ClockTower.tscn")
const CHALET_SCENE: PackedScene = preload("res://scenes/world/buildings/SwissChalet.tscn")
const STREET_PIGEON_SCENE: PackedScene = preload("res://assets/models/characters/street_pigeon.glb")
const NEWSSTAND_SCRIPT: Script = preload("res://scripts/world/newsstand_bomb.gd")
const KOI_SCENE: PackedScene = preload("res://assets/models/props/pond_koi_fish.glb")
const GOLDFISH_SCENE: PackedScene = preload("res://assets/models/props/pond_goldfish.glb")
const SIGNPOST_SCENE: PackedScene = preload("res://assets/models/props/crooked_town_signpost.glb")
const WANTED_BOARD_SCENE: PackedScene = preload("res://assets/models/props/pigeon_wanted_poster_board.glb")
const BIRDHOUSE_SCENE: PackedScene = preload("res://assets/models/props/wobbly_birdhouse.glb")
const SPILLED_POT_SCENE: PackedScene = preload("res://assets/models/props/spilled_flowerpot.glb")
const WEATHERVANE_SCENE: PackedScene = preload("res://assets/models/props/rooster_weathervane.glb")
const DELIVERY_CART_SCENE: PackedScene = preload("res://assets/models/props/delivery_cart_props.glb")

signal bonus_sky_ring_cleared(ring_pos: Vector3)
signal slalom_gust_triggered(pos: Vector3)
signal pond_splash_triggered(pos: Vector3)
signal hazard_triggered(hazard_id: String, pos: Vector3)

# Slapstick Environment Hazards (non-violent, temporary manpu statuses)
var _sprinklers: Array[Dictionary] = []
var _sprinkler_shutoff_timer: float = 0.0
var _sprinkler_clip_cd: float = 0.0
var _bakery_steam_pos: Vector3 = Vector3(-35.5, 2.8, -8.5)
var _skylight_beam_pos: Vector3 = Vector3(0.0, 4.0, -1.0)
var _glint_pivot: Node3D = null
var _glint_beam_mesh: MeshInstance3D = null
var _glint_origin: Vector3 = Vector3(-8.4, 0.95, -5.8)
var _glint_clip_cd: float = 0.0
var _wedding_balloon: Node3D = null
var _wedding_balloon_home: Vector3 = Vector3(-7.0, 1.85, -4.1)
var _balloon_blocking_timer: float = 0.0

var _clouds: Array[Node3D] = []
var _cloud_speeds: PackedFloat32Array = PackedFloat32Array()
var _boats: Array[Node3D] = []
var _ambient_pigeons: Array[Node3D] = []
var _ambient_phases: PackedFloat32Array = PackedFloat32Array()
var _ambient_origins: PackedVector3Array = PackedVector3Array()
var _ambient_heads: Array[Node3D] = []
var _ambient_wings_l: Array[Node3D] = []
var _ambient_wings_r: Array[Node3D] = []
var _player_pigeon: Node3D = null
var _laundry_items: Array[MeshInstance3D] = []
var _anim_time: float = 0.0
var _mat_cache: Dictionary = {}

# Living Koi Pond & Goldfish + Hurdles + Delivery Cart + Story Gags
var _koi_school: KoiSchoolController = null
var _pond_center: Vector3 = Vector3(-23.5, 0.40, 23.8)
var _slippery_zone_center: Vector3 = Vector3(-19.5, 0.22, 23.8)
var _fountain_center: Vector3 = Vector3(0.0, 0.54, -1.0)
var _splash_cooldown_pond: float = 0.0
var _splash_cooldown_fountain: float = 0.0
var _updraft_columns: Array[Dictionary] = []
var _updraft_cooldown: float = 0.0
var _slalom_centers: Array[Vector3] = []
var _slalom_cooldown: float = 0.0
var _cart_holder: Node3D = null
var _cart_dir: float = 1.0
var _cart_bubble: Label3D = null
var _cart_gag_cooldown: float = 0.0
var _weathervanes: Array[Node3D] = []
var _bonus_ring: Node3D = null
var _bonus_ring_timer: float = 0.0
var _bonus_ring_spawn_cd: float = 18.0
var _bonus_ring_idx: int = 0

# Main Menu Title Diorama Stage (active ONLY during GameState.TITLE)
var _title_diorama_root: Node3D = null
var _title_mayor_node: Node3D = null
var _title_mayor_home: Vector3 = Vector3(-19.5, 0.20, 20.6)
var _title_mayor_sparkle: MeshInstance3D = null
var _title_officer_node: Node3D = null
var _title_baker_node: Node3D = null
var _title_env_letter: Node3D = null
var _title_street_pigeons: Array[Node3D] = []
var _title_petals: Array[MeshInstance3D] = []
var _title_secret_timer: float = 0.0
var _title_sparkle: Node3D = null
var _title_feather_sheet: MeshInstance3D = null
var _title_koi_props: Array[Node3D] = []
var _title_rim_light: OmniLight3D = null

var _clock_tower: ClockTower = null
var _newsstand: NewsstandBomb = null
var _town_hall_spotlight: MeshInstance3D = null
var _escape_car_holder: Node3D = null
var _escape_car_col: StaticBody3D = null
var _town_car: TownCar = null
var _escape_car_exhaust: GPUParticles3D = null
var _escape_car_home_pos: Vector3 = Vector3(-10.8, 0.24, -33.2)
var _escape_car_home_yaw_rad: float = deg_to_rad(-22.0)
var _human_sign: Label3D = null

const CHASE_LOOP_POINTS: Array[Vector3] = [
	Vector3(-11.0, 0.24, -35.0),
	Vector3(0.0, 0.24, -22.5),
	Vector3(16.5, 0.24, -18.0),
	Vector3(16.5, 0.24, 6.5),
	Vector3(-12.5, 0.24, 6.5),
	Vector3(-15.0, 0.24, -20.5),
]


func _ready() -> void:
	ObstacleRegistry.clear()
	ObstacleRegistry.register_circle(Vector3(0.0, 0.0, -1.0), 4.4, "fountain")
	_build_zone_a_plaza_arches_and_cafe()
	_build_zone_b_market_and_houses()
	_build_zone_c_canal_bridges_and_east_bank()
	_build_zone_d_town_hall_courtyard()
	_build_zone_e_hillside_park()
	_build_street_furniture_and_lamps()
	_build_flower_beds_multimesh()
	_build_overhead_bunting_and_laundry()
	_build_ambient_street_pigeons()
	_build_koi_pond_and_fish()
	_build_aerial_hurdles_and_story_props()
	_build_slapstick_hazards()
	_build_drifting_clouds()
	_build_title_diorama_stage()
	if get_parent() != null:
		_player_pigeon = get_parent().get_node_or_null("PlayerPigeon") as Node3D
		if get_parent().get_node_or_null("CityPathfinding") == null:
			var pf := CityPathfinding.new()
			pf.name = "CityPathfinding"
			get_parent().call_deferred("add_child", pf)


func _process(delta: float) -> void:
	_anim_time += delta

	for i: int in range(_clouds.size()):
		var cloud: Node3D = _clouds[i]
		cloud.position.x += _cloud_speeds[i] * delta
		if cloud.position.x > 110.0:
			cloud.position.x = -110.0

	for i: int in range(_boats.size()):
		var boat: Node3D = _boats[i]
		boat.position.y = 0.24 + sin(_anim_time * 1.8 + float(i) * 2.1) * 0.05
		boat.rotation.z = sin(_anim_time * 1.4 + float(i)) * 0.035

	for i: int in range(_laundry_items.size()):
		var gust: bool = _player_pigeon != null and _player_pigeon.global_position.distance_squared_to(_laundry_items[i].global_position) < 28.0
		var l_spd: float = 9.2 if gust else 2.8
		var l_amp: float = 0.48 if gust else 0.14
		_laundry_items[i].rotation.x = sin(_anim_time * l_spd + float(i) * 0.9) * l_amp

	_process_living_pond_and_hurdles(delta)

	for i: int in range(_ambient_pigeons.size()):
		var ap: Node3D = _ambient_pigeons[i]
		var ph: float = _anim_time * 4.5 + _ambient_phases[i]
		var startled: bool = false
		if _player_pigeon != null:
			var dist_sq: float = _player_pigeon.global_position.distance_squared_to(ap.global_position)
			startled = dist_sq < 9.5
		if startled:
			ap.position.y = _ambient_origins[i].y + absf(sin(ph * 3.2)) * 0.28
			var away: Vector3 = ap.global_position - _player_pigeon.global_position
			away.y = 0.0
			if away.length_squared() > 0.01:
				away = away.normalized()
				var tgt_p: Vector3 = _ambient_origins[i] + away * 1.1
				ap.position.x = lerpf(ap.position.x, tgt_p.x, minf(1.0, delta * 4.5))
				ap.position.z = lerpf(ap.position.z, tgt_p.z, minf(1.0, delta * 4.5))
			if _ambient_heads[i] != null:
				_ambient_heads[i].rotation.x = -0.25
			if _ambient_wings_l[i] != null:
				_ambient_wings_l[i].rotation.z = -0.45 - absf(sin(ph * 3.8)) * 0.55
			if _ambient_wings_r[i] != null:
				_ambient_wings_r[i].rotation.z = 0.45 + absf(sin(ph * 3.8)) * 0.55
		else:
			ap.position.x = lerpf(ap.position.x, _ambient_origins[i].x, minf(1.0, delta * 1.5))
			ap.position.z = lerpf(ap.position.z, _ambient_origins[i].z, minf(1.0, delta * 1.5))
			ap.position.y = _ambient_origins[i].y + absf(sin(ph)) * 0.02
			if _ambient_heads[i] != null:
				_ambient_heads[i].rotation.x = maxf(0.0, sin(ph * 0.55)) * 0.42
			if _ambient_wings_l[i] != null:
				_ambient_wings_l[i].rotation.z = 1.05
			if _ambient_wings_r[i] != null:
				_ambient_wings_r[i].rotation.z = -1.05

func _surf_mat(key: String, mode: int, base: Color, accent: Color, scale: Vector2, rough: float = 0.90, strength: float = 0.34, with_outline: bool = false) -> ShaderMaterial:
	if _mat_cache.has(key):
		return _mat_cache[key] as ShaderMaterial
	var m := ShaderMaterial.new()
	m.shader = SURFACE_SHADER
	m.set_shader_parameter("pattern_mode", mode)
	m.set_shader_parameter("base_color", base)
	m.set_shader_parameter("accent_color", accent)
	m.set_shader_parameter("detail_scale", scale)
	m.set_shader_parameter("roughness_val", rough)
	m.set_shader_parameter("pattern_strength", strength)
	if with_outline:
		m.next_pass = PROP_OUTLINE_MAT
	_mat_cache[key] = m
	return m


func _flat_mat(key: String, col: Color, rough: float = 0.88, emit_col: Color = Color.BLACK, emit_energy: float = 0.0) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = emit_col
		m.emission_energy_multiplier = emit_energy
	_mat_cache[key] = m
	return m


func _add_box(parent: Node3D, col_root: StaticBody3D, pos: Vector3, size: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, with_col: bool = true, cast_shad: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	if not cast_shad:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var t := Transform3D(Basis.from_euler(Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z))), pos)
	mi.transform = t
	parent.add_child(mi)

	if with_col and col_root != null:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		col.transform = t
		col_root.add_child(col)
	return mi


func _spawn_shop(pos: Vector3, yaw_deg: float, size_whd: Vector3, wall_hex: String, roof_hex: String, shop_type: String = "none", sign_lbl: String = "", teal: bool = false, smoke: bool = true) -> void:
	var shop: ShopTownhouse = SHOP_SCENE.instantiate() as ShopTownhouse
	shop.position = pos
	shop.rotation.y = deg_to_rad(yaw_deg)
	shop.building_size = size_whd
	shop.wall_color = Color.html(wall_hex)
	shop.roof_color = Color.html(roof_hex)
	shop.shop_type = shop_type
	shop.sign_text = sign_lbl
	shop.teal_awning = teal
	shop.has_chimney_smoke = smoke
	add_child(shop)


func _build_zone_a_plaza_arches_and_cafe() -> void:
	# Keep central starting balcony, fountain & starter NPC area completely clear!
	var col_root := StaticBody3D.new()
	col_root.name = "PlazaArchesBody"
	col_root.collision_layer = 3
	add_child(col_root)

	var deco_col := StaticBody3D.new()
	deco_col.name = "PlazaAwningsBody"
	deco_col.collision_layer = 33
	add_child(deco_col)

	# Striped café awning & flower boxes flanking StartingBalcony (same coords preserved)
	_build_striped_slab_awning(self, deco_col, Vector3(0.0, 5.7, 13.15), 7.8, 1.9, false)
	var m_flower_coral := _flat_mat("fl_coral", Color.html("#D95E52"), 0.80)
	var m_flower_gold := _flat_mat("fl_marigold", Color.html("#E3B746"), 0.80)
	var m_leaf := _surf_mat("leaf_a", 3, Color.html("#4B8442"), Color.html("#305D2C"), Vector2(5.0, 5.0), 0.88, 0.45)

	for side_x: float in [-2.75, 2.75]:
		_add_box(self, null, Vector3(side_x, 3.96, 9.02), Vector3(1.15, 0.24, 0.34), m_leaf, Vector3.ZERO, false)
		_add_box(self, null, Vector3(side_x - 0.26, 4.12, 9.02), Vector3(0.24, 0.16, 0.24), m_flower_coral, Vector3.ZERO, false, false)
		_add_box(self, null, Vector3(side_x + 0.26, 4.12, 9.02), Vector3(0.24, 0.16, 0.24), m_flower_gold, Vector3.ZERO, false, false)

	# Welcoming Stone Entrance Piers & Low Framing Curbs at the 4 open Plaza Avenues (leaving wide 12m roads!)
	var pier_pairs: Array = [
		[Vector3(-7.2, 0.0, -18.5), Vector3(7.2, 0.0, -18.5), 0.0],     # North Boulevard to Town Hall
		[Vector3(-18.5, 0.0, -8.5), Vector3(-18.5, 0.0, 6.5), 90.0],    # West Avenue to Market Street
		[Vector3(18.5, 0.0, -8.5), Vector3(18.5, 0.0, 6.5), 90.0],      # East Promenade to Canal Bridge
		[Vector3(-10.5, 0.0, 18.5), Vector3(10.5, 0.0, 18.5), 0.0],     # South exits to Hillside Park / Harbor
	]
	for pair: Array in pier_pairs:
		for p: Vector3 in [pair[0], pair[1]]:
			_add_box(self, col_root, p + Vector3(0.0, 1.35, 0.0), Vector3(1.15, 2.7, 1.15), STONE_CURB_MAT)
			_add_box(self, col_root, p + Vector3(0.0, 2.82, 0.0), Vector3(1.42, 0.28, 1.42), STONE_CURB_MAT)

	# Crosswalk stone stripes marking the 4 open avenues cleanly
	var m_stripe := _flat_mat("crosswalk_stone", Color.html("#CFC6B4"), 0.90)
	for cx: float in [-4.5, -2.25, 0.0, 2.25, 4.5]:
		_add_box(self, null, Vector3(cx, 0.015, -18.5), Vector3(1.1, 0.03, 2.2), m_stripe, Vector3.ZERO, false, false)
	for cz: float in [-5.5, -3.25, -1.0, 1.25, 3.5]:
		_add_box(self, null, Vector3(-18.5, 0.015, cz), Vector3(2.2, 0.03, 1.1), m_stripe, Vector3.ZERO, false, false)
		_add_box(self, null, Vector3(18.5, 0.015, cz), Vector3(2.2, 0.03, 1.1), m_stripe, Vector3.ZERO, false, false)

	# Wide open corner buildings framing Zone A while keeping >= 11m avenues in all directions
	_spawn_shop(Vector3(-16.5, 0.0, -18.5), 0.0, Vector3(8.8, 8.2, 6.0), "#DFC8A2", "#B55035", "none", "", false, true)
	_spawn_shop(Vector3(15.5, 0.0, -18.5), 0.0, Vector3(8.6, 8.6, 6.0), "#A5B8A2", "#993E27", "cafe", "BISTRO", true, false)
	_spawn_shop(Vector3(-16.5, 0.0, 20.5), 180.0, Vector3(8.6, 8.0, 5.8), "#D6A57E", "#B55035", "none", "", true, true)
	_spawn_shop(Vector3(15.5, 0.0, 20.5), 180.0, Vector3(8.8, 8.4, 5.8), "#C7B69E", "#993E27", "none", "", false, false)


func _build_zone_b_market_and_houses() -> void:
	# West Market & Café Street (x = -20..-52, narrow lane along z = -2)
	# North row facing +Z toward Market Lane
	_spawn_shop(Vector3(-25.5, 0.0, -12.0), 0.0, Vector3(8.6, 8.6, 6.2), "#D6A57E", "#B55035", "bookshop", "BOOKS", false, true)
	_spawn_shop(Vector3(-35.5, 0.0, -12.0), 0.0, Vector3(8.8, 8.0, 6.2), "#DFC8A2", "#993E27", "bakery", "BAKERY", false, true)
	_spawn_shop(Vector3(-46.0, 0.0, -11.5), 15.0, Vector3(8.8, 9.2, 6.2), "#A5B8A2", "#B55035", "none", "", true, false)

	# South row facing -Z toward Market Lane (Post Office right off Central Square!)
	_spawn_shop(Vector3(-22.8, 0.0, 7.8), 180.0, Vector3(8.6, 8.2, 6.2), "#C7B69E", "#993E27", "post_office", "POST", true, false)
	_spawn_shop(Vector3(-33.0, 0.0, 7.8), 180.0, Vector3(8.8, 8.8, 6.2), "#DFC8A2", "#B55035", "cafe", "CAFÉ", false, true)
	_spawn_shop(Vector3(-43.5, 0.0, 7.8), 180.0, Vector3(8.6, 7.8, 6.2), "#D6A57E", "#993E27", "florist", "FLORA", true, false)

	# Far-west end-cap townhouses framing the end of Market Street cleanly
	_spawn_shop(Vector3(-52.5, 0.0, -1.8), 90.0, Vector3(9.4, 9.0, 6.2), "#DFC8A2", "#B55035", "none", "", false, true)


func _build_zone_c_canal_bridges_and_east_bank() -> void:
	var col_root := StaticBody3D.new()
	col_root.name = "CanalAndBridgesBody"
	col_root.collision_layer = 67
	add_child(col_root)

	# East Side Cerulean Canal running north-south (x = 25.5..33.5, z = -56..+56)
	var canal_deep_bed := _flat_mat("canal_deep_bed", Color.html("#113E52"), 0.95)
	_add_box(self, null, Vector3(29.5, 0.02, 0.0), Vector3(8.6, 0.06, 114.0), canal_deep_bed, Vector3.ZERO, false, false)
	var canal_water := _add_box(self, col_root, Vector3(29.5, 0.14, 0.0), Vector3(8.4, 0.12, 114.0), FOUNTAIN_WATER_MAT, Vector3.ZERO, true, false)
	canal_water.name = "CanalWater"
	# Stone canal seawalls framing both banks with molded coping caps + wrought-iron harbor bollards & flower planters
	var m_quay_iron := _flat_mat("canal_quay_iron", Color.html("#273342"), 0.62)
	var m_quay_glow := _flat_mat("canal_quay_glow", Color.html("#FFE8B6"), 0.30, Color.html("#F5C542"), 0.65)
	var m_quay_leaf := _flat_mat("canal_quay_leaf", Color.html("#3E7C41"), 0.86)
	var m_quay_bloom := _flat_mat("canal_quay_bloom", Color.html("#E46858"), 0.82)
	for side_x: float in [25.1, 33.9]:
		_add_box(self, col_root, Vector3(side_x, 0.34, 0.0), Vector3(0.86, 0.68, 114.0), STONE_CURB_MAT)
		_add_box(self, null, Vector3(side_x, 0.72, 0.0), Vector3(1.04, 0.14, 114.0), STONE_CURB_MAT, Vector3.ZERO, false, false)
		for bz_p: float in [-32.0, -16.0, -8.0, 6.0, 14.0, 24.0]:
			_add_box(self, null, Vector3(side_x, 1.15, bz_p), Vector3(0.24, 0.85, 0.24), m_quay_iron, Vector3.ZERO, false, false)
			_add_box(self, null, Vector3(side_x, 1.62, bz_p), Vector3(0.32, 0.12, 0.32), m_quay_iron, Vector3.ZERO, false, false)
			if absf(bz_p) == 16.0 or absf(bz_p) == 8.0 or bz_p == 6.0:
				_add_box(self, null, Vector3(side_x, 0.92, bz_p + 2.2), Vector3(0.62, 0.34, 0.95), WALNUT_WOOD_MAT, Vector3.ZERO, false, false)
				_add_box(self, null, Vector3(side_x, 1.14, bz_p + 2.2), Vector3(0.56, 0.22, 0.86), m_quay_leaf, Vector3.ZERO, false, false)
				_add_box(self, null, Vector3(side_x, 1.28, bz_p + 2.02), Vector3(0.20, 0.14, 0.20), m_quay_bloom, Vector3.ZERO, false, false)
				_add_box(self, null, Vector3(side_x, 1.28, bz_p + 2.38), Vector3(0.20, 0.14, 0.20), m_quay_glow, Vector3.ZERO, false, false)
		# Harbor lanterns flanking the canal approaches
		for lz: float in [-21.0, -4.5, 2.5, 18.0]:
			_add_box(self, null, Vector3(side_x, 2.15, lz), Vector3(0.14, 2.8, 0.14), m_quay_iron, Vector3.ZERO, false, false)
			_add_box(self, null, Vector3(side_x, 3.65, lz), Vector3(0.34, 0.42, 0.34), m_quay_glow, Vector3.ZERO, false, false)
			_add_box(self, null, Vector3(side_x, 3.92, lz), Vector3(0.46, 0.10, 0.46), m_quay_iron, Vector3.ZERO, false, false)

	# 2 Arched Cobblestone Footbridges crossing the canal at z = -1.0 and z = -24.0
	for bz: float in [-1.0, -24.0]:
		_build_arched_bridge(col_root, Vector3(29.5, 0.0, bz))

	# 2 Docked Wooden Rowboats gently bobbing inside the canal
	for b_spec: Array in [[Vector3(27.5, 0.24, 12.5), 8.0], [Vector3(31.4, 0.24, -14.0), -12.0]]:
		var boat := _build_rowboat(b_spec[0], float(b_spec[1]))
		_boats.append(boat)
		# Wooden mooring piling post beside each boat
		_add_box(self, col_root, b_spec[0] + Vector3(-1.35, 0.55, 0.0), Vector3(0.24, 1.4, 0.24), WALNUT_WOOD_MAT)

	# East Harbor Bank pastel townhouses facing -X across the sparkling canal
	_spawn_shop(Vector3(44.5, 0.0, -32.0), -90.0, Vector3(9.4, 8.8, 6.2), "#D6A57E", "#B55035", "none", "", true, true)
	_spawn_shop(Vector3(44.5, 0.0, -13.0), -90.0, Vector3(9.2, 9.4, 6.2), "#DFC8A2", "#993E27", "cafe", "QUAY", false, true)
	_spawn_shop(Vector3(44.5, 0.0, 6.5), -90.0, Vector3(9.4, 8.2, 6.2), "#A5B8A2", "#B55035", "bakery", "PAIN", true, false)
	_spawn_shop(Vector3(44.5, 0.0, 26.0), -90.0, Vector3(9.6, 8.6, 6.2), "#C7B69E", "#993E27", "none", "", false, true)
	_spawn_shop(Vector3(39.0, 0.0, 44.0), 180.0, Vector3(9.4, 8.2, 6.2), "#D6A57E", "#B55035", "none", "", true, false)


func _build_arched_bridge(col_root: StaticBody3D, center: Vector3) -> void:
	var deck_mat := _surf_mat("bridge_deck", 4, Color.html("#A69D8E"), Color.html("#595248"), Vector2(5.5, 5.5), 0.90, 0.36)
	# Sloped approach ramps + flat arch crown + stone railings (11m span from x=23.8 to 35.2)
	_add_box(self, col_root, center + Vector3(-4.1, 0.62, 0.0), Vector3(3.8, 0.34, 4.2), deck_mat, Vector3(0.0, 0.0, 16.0))
	_add_box(self, col_root, center + Vector3(0.0, 1.15, 0.0), Vector3(4.8, 0.38, 4.2), deck_mat)
	_add_box(self, col_root, center + Vector3(4.1, 0.62, 0.0), Vector3(3.8, 0.34, 4.2), deck_mat, Vector3(0.0, 0.0, -16.0))

	# Stone bridge parapet rails + corner stone bollards
	for rz: float in [-1.95, 1.95]:
		_add_box(self, col_root, center + Vector3(0.0, 1.72, rz), Vector3(5.0, 0.72, 0.24), STONE_CURB_MAT)
		_add_box(self, null, center + Vector3(0.0, 2.12, rz), Vector3(5.15, 0.12, 0.36), STONE_CURB_MAT, Vector3.ZERO, false, false)
		_add_box(self, col_root, center + Vector3(-4.1, 1.18, rz), Vector3(3.8, 0.72, 0.24), STONE_CURB_MAT, Vector3(0.0, 0.0, 16.0))
		_add_box(self, col_root, center + Vector3(4.1, 1.18, rz), Vector3(3.8, 0.72, 0.24), STONE_CURB_MAT, Vector3(0.0, 0.0, -16.0))
		for bx: float in [-5.8, -2.4, 2.4, 5.8]:
			var by: float = 0.92 if absf(bx) > 4.0 else 1.88
			_add_box(self, null, center + Vector3(bx, by, rz), Vector3(0.42, 0.98, 0.42), STONE_CURB_MAT, Vector3.ZERO, false, false)
			_add_box(self, null, center + Vector3(bx, by + 0.54, rz), Vector3(0.50, 0.14, 0.50), STONE_CURB_MAT, Vector3.ZERO, false, false)


func _build_rowboat(pos: Vector3, yaw_deg: float) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = deg_to_rad(yaw_deg)
	add_child(holder)

	var m_hull := _surf_mat("boat_wood", 2, Color.html("#7A5235"), Color.html("#4F321E"), Vector2(7, 7), 0.88, 0.42, true)
	var m_trim := _flat_mat("boat_trim", Color.html("#457D76"), 0.82)
	_add_box(holder, null, Vector3(0.0, 0.08, 0.0), Vector3(1.25, 0.32, 3.1), m_hull, Vector3.ZERO, false)
	_add_box(holder, null, Vector3(0.0, 0.26, 0.0), Vector3(1.15, 0.08, 0.36), m_trim, Vector3.ZERO, false)
	_add_box(holder, null, Vector3(0.0, 0.26, -0.75), Vector3(1.0, 0.08, 0.34), m_trim, Vector3.ZERO, false)
	return holder


func _build_zone_d_town_hall_courtyard() -> void:
	var col_root := StaticBody3D.new()
	col_root.name = "TownHallCourtyardBody"
	col_root.collision_layer = 3
	add_child(col_root)

	# Stepped stone civic courtyard north plaza (x = -19..19, z = -53..-26)
	var m_marble := _surf_mat("courtyard_stone", 4, Color.html("#C7BEB0"), Color.html("#9E9587"), Vector2(3.5, 3.5), 0.90, 0.32)
	_add_box(self, col_root, Vector3(0.0, 0.12, -39.5), Vector3(38.0, 0.24, 27.0), m_marble)

	# Grand Town Hall + Iconic Clock Tower prefabs seated cleanly atop terrace (y = 0.24)
	var town_hall: Node3D = TOWN_HALL_SCENE.instantiate() as Node3D
	town_hall.position = Vector3(0.0, 0.24, -48.0)
	add_child(town_hall)

	var clock_tower: ClockTower = CLOCK_TOWER_SCENE.instantiate() as ClockTower
	clock_tower.position = Vector3(14.5, 0.24, -43.5)
	add_child(clock_tower)
	_clock_tower = clock_tower

	# Town Hall Mayor Spotlight Pillar (illuminates once >= 10 citizens panic!)
	var beam_mat := ShaderMaterial.new()
	beam_mat.shader = preload("res://shaders/sunbeam_hotspot.gdshader")
	beam_mat.set_shader_parameter("beam_color", Color(1.0, 0.86, 0.38, 1.0))
	beam_mat.set_shader_parameter("beam_alpha", 0.26)
	beam_mat.set_shader_parameter("fade_alpha", 1.0)
	var bm := CylinderMesh.new()
	bm.top_radius = 1.25
	bm.bottom_radius = 2.65
	bm.height = 14.0
	bm.radial_segments = 24
	bm.cap_top = false
	bm.cap_bottom = false
	bm.material = beam_mat
	_town_hall_spotlight = MeshInstance3D.new()
	_town_hall_spotlight.mesh = bm
	_town_hall_spotlight.position = Vector3(0.0, 7.2, -34.2)
	_town_hall_spotlight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_town_hall_spotlight.visible = false
	add_child(_town_hall_spotlight)

	# Newsstand "Headline Bomb" Set-Piece along open Central Square / Market Edge
	_newsstand = NewsstandBomb.new()
	_newsstand.position = Vector3(-13.8, 0.0, 2.2)
	_newsstand.rotation.y = deg_to_rad(90.0)
	add_child(_newsstand)

	# Flanking courtyard townhouses
	_spawn_shop(Vector3(-18.5, 0.0, -37.0), 90.0, Vector3(9.4, 8.6, 6.0), "#DFC8A2", "#993E27", "none", "", false, true)
	_spawn_shop(Vector3(18.5, 0.0, -29.0), -90.0, Vector3(9.2, 8.4, 6.0), "#C7B69E", "#B55035", "none", "", true, false)

	# Wooden Mayor's Podium (at (0, 0.24, -36.0))
	var m_podium := _surf_mat("podium_wood", 2, Color.html("#6E482E"), Color.html("#4A2E1B"), Vector2(6.5, 6.5), 0.88, 0.42, true)
	var m_cloth := _flat_mat("podium_cloth", Color.html("#B54434"), 0.86)
	_add_box(self, col_root, Vector3(0.0, 0.34, -36.0), Vector3(3.4, 0.22, 2.6), STONE_CURB_MAT)
	_add_box(self, col_root, Vector3(0.0, 0.96, -35.2), Vector3(1.15, 1.05, 0.72), m_podium)
	_add_box(self, null, Vector3(0.0, 1.48, -35.2), Vector3(1.25, 0.12, 0.82), m_podium, Vector3(12.0, 0.0, 0.0), false)
	_add_box(self, null, Vector3(0.0, 1.04, -34.82), Vector3(0.56, 0.75, 0.06), m_cloth, Vector3.ZERO, false)

	# Parked Vintage Town Car (CharacterBody3D on Roadway Path3D at (-10.8, 0.24, -33.2))
	_build_vintage_town_car(col_root, Vector3(-10.8, 0.24, -33.2), -22.0)


func _build_vintage_town_car(_col_root: StaticBody3D, pos: Vector3, yaw_deg: float) -> void:
	_escape_car_home_pos = pos
	_escape_car_home_yaw_rad = deg_to_rad(yaw_deg)

	var car_body := TownCar.new()
	car_body.name = "TownCar"
	car_body.position = pos
	car_body.rotation.y = _escape_car_home_yaw_rad
	car_body.collision_layer = 3
	car_body.collision_mask = 1
	add_child(car_body)
	_town_car = car_body

	var col_shape := CollisionShape3D.new()
	var box_sh := BoxShape3D.new()
	box_sh.size = Vector3(1.95, 1.4, 3.85)
	col_shape.shape = box_sh
	col_shape.position = Vector3(0.0, 0.75, 0.0)
	car_body.add_child(col_shape)

	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = _escape_car_home_yaw_rad
	add_child(holder)
	_escape_car_holder = holder
	_escape_car_col = null

	var m_car := _flat_mat("car_navy", Color.html("#2C486E"), 0.48)
	m_car.next_pass = PROP_OUTLINE_MAT
	var m_top := _flat_mat("car_cream", Color.html("#EDE1CD"), 0.55)
	var m_tire := _flat_mat("car_tire", Color.html("#1D222B"), 0.88)
	var m_chrome := _flat_mat("car_chrome", Color.html("#BFC6CF"), 0.32)
	var m_glass := _flat_mat("car_glass", Color.html("#7299B5"), 0.25)

	_add_box(holder, null, Vector3(0.0, 0.62, 0.0), Vector3(1.95, 0.72, 3.85), m_car, Vector3.ZERO, false)
	_add_box(holder, null, Vector3(0.0, 1.24, -0.25), Vector3(1.62, 0.62, 2.05), m_top, Vector3.ZERO, false)
	_add_box(holder, null, Vector3(0.0, 1.22, -0.25), Vector3(1.66, 0.42, 1.85), m_glass, Vector3.ZERO, false)
	_add_box(holder, null, Vector3(0.0, 0.36, 1.96), Vector3(1.98, 0.16, 0.14), m_chrome, Vector3.ZERO, false)
	_add_box(holder, null, Vector3(0.0, 0.36, -1.96), Vector3(1.98, 0.16, 0.14), m_chrome, Vector3.ZERO, false)

	var w_mesh := CylinderMesh.new()
	w_mesh.top_radius = 0.36
	w_mesh.bottom_radius = 0.36
	w_mesh.height = 0.22
	w_mesh.radial_segments = 14
	for wp: Vector3 in [Vector3(-0.95, 0.36, 1.18), Vector3(0.95, 0.36, 1.18), Vector3(-0.95, 0.36, -1.18), Vector3(0.95, 0.36, -1.18)]:
		var w := MeshInstance3D.new()
		w.mesh = w_mesh
		w.material_override = m_tire
		w.position = wp
		w.rotation.z = PI * 0.5
		holder.add_child(w)

	# Cartoon white exhaust puffs for Mayor getaway finale
	var ex := GPUParticles3D.new()
	ex.position = Vector3(0.58, 0.34, 2.05)
	ex.emitting = false
	ex.amount = 18
	ex.lifetime = 0.85
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 0.4, 1.0)
	pm.spread = 28.0
	pm.initial_velocity_min = 2.5
	pm.initial_velocity_max = 4.2
	pm.gravity = Vector3(0.0, 1.8, 0.0)
	pm.scale_min = 0.7
	pm.scale_max = 1.6
	ex.process_material = pm
	var spm := SphereMesh.new()
	spm.radius = 0.18
	spm.height = 0.36
	spm.radial_segments = 8
	spm.rings = 4
	var pmat := StandardMaterial3D.new()
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.albedo_color = Color(0.95, 0.96, 0.98, 0.78)
	pmat.roughness = 0.95
	spm.material = pmat
	ex.draw_pass_1 = spm
	holder.add_child(ex)
	_escape_car_exhaust = ex

	# Floppy cardboard trunk sign: "TOTALLY HUMAN!"
	_add_box(holder, null, Vector3(0.0, 1.05, 1.98), Vector3(1.45, 0.42, 0.06), m_top, Vector3(8.0, 0.0, 0.0), false)
	_human_sign = Label3D.new()
	_human_sign.position = Vector3(0.0, 1.06, 2.04)
	_human_sign.text = "TOTALLY HUMAN!"
	_human_sign.font_size = 36
	_human_sign.outline_size = 8
	_human_sign.modulate = Color(0.95, 0.22, 0.18, 1.0)
	_human_sign.outline_modulate = Color(0.094, 0.141, 0.212, 1.0)
	_human_sign.visible = false
	holder.add_child(_human_sign)

	if _town_car != null:
		_town_car.setup_roadway(self, holder, ex, _human_sign)


func get_clock_tower() -> ClockTower:
	return _clock_tower


func get_newsstand() -> NewsstandBomb:
	return _newsstand


func set_town_hall_spotlight_active(active: bool) -> void:
	if _town_hall_spotlight != null:
		_town_hall_spotlight.visible = active


func get_escape_car_world_pos() -> Vector3:
	if _town_car != null:
		return _town_car.global_position
	if _escape_car_holder != null:
		return _escape_car_holder.global_position
	return _escape_car_home_pos


func is_escape_car_driving() -> bool:
	return _town_car != null and _town_car.is_driving


func drive_escape_car_away() -> void:
	if _town_car != null:
		_town_car.start_chase_loop()


func trigger_car_bonk_spinout() -> void:
	if _town_car != null:
		_town_car.trigger_bonk_spinout()


func park_car_for_finale(pos: Vector3, yaw_deg: float) -> void:
	if _town_car != null:
		_town_car.is_driving = false
		_town_car.global_position = pos
		_town_car.rotation.y = deg_to_rad(yaw_deg)
	if _escape_car_holder != null:
		_escape_car_holder.position = pos
		_escape_car_holder.rotation.y = deg_to_rad(yaw_deg)
	if _escape_car_exhaust != null:
		_escape_car_exhaust.emitting = true
	if _human_sign != null:
		_human_sign.visible = true


func reset_decor_for_run() -> void:
	if _town_car != null:
		_town_car.reset_car()
	if _koi_school != null:
		_koi_school.reset_school()
	if _town_hall_spotlight != null:
		_town_hall_spotlight.visible = false
	if _newsstand != null:
		_newsstand.reset_set_piece()
	if _clock_tower != null:
		_clock_tower.reset_set_piece()


func _build_zone_e_hillside_park() -> void:
	var col_root := StaticBody3D.new()
	col_root.name = "HillsideParkBody"
	col_root.collision_layer = 3
	add_child(col_root)

	var m_lawn := _surf_mat("park_lawn", 3, Color.html("#649449"), Color.html("#467032"), Vector2(5.5, 5.5), 0.90, 0.42)
	var m_lawn_upper := _surf_mat("park_lawn_up", 3, Color.html("#598B41"), Color.html("#3E662C"), Vector2(5.5, 5.5), 0.90, 0.42)
	var m_path := _surf_mat("park_cobble_path", 4, Color.html("#A69D8E"), Color.html("#635B4F"), Vector2(6.0, 6.0), 0.90, 0.36)

	# Lower Park Terrace Lawn (y = 0.20, x = -54..-18, z = 19..54) — trim lawn visual clear of SW townhouse corner so no green mat sticks out!
	_add_box(self, col_root, Vector3(-36.0, 0.10, 36.5), Vector3(36.0, 0.20, 35.0), STONE_CURB_MAT)
	_add_box(self, null, Vector3(-37.4, 0.19, 36.5), Vector3(33.2, 0.06, 33.8), m_lawn, Vector3.ZERO, false, false)

	# Upper Hillside Overlook Terrace (y = 1.45, x = -52..-29, z = 27..52)
	_add_box(self, col_root, Vector3(-40.5, 0.725, 39.5), Vector3(23.0, 1.45, 25.0), STONE_CURB_MAT)
	_add_box(self, null, Vector3(-40.5, 1.44, 39.5), Vector3(21.8, 0.06, 23.8), m_lawn_upper, Vector3.ZERO, false, false)

	# Stone stairway connecting Lower Lawn up onto Overlook Terrace (east side at x = -28)
	for st: int in range(5):
		_add_box(self, col_root, Vector3(-28.4 + float(st) * 0.55, 1.25 - float(st) * 0.24, 34.0), Vector3(0.65, 0.26, 4.4), STONE_CURB_MAT)

	# Curved cobblestone park footpaths linking Central Plaza -> Lower Lawn -> Staircase -> Alpine Café Cottage
	var path_pts: Array[Vector3] = [
		Vector3(-12.5, 0.22, 13.5),
		Vector3(-17.0, 0.22, 22.0),
		Vector3(-22.5, 0.23, 30.0),
		Vector3(-26.2, 0.23, 34.0),
	]
	for pi: int in range(path_pts.size() - 1):
		var a: Vector3 = path_pts[pi]
		var b: Vector3 = path_pts[pi + 1]
		var mid: Vector3 = (a + b) * 0.5
		var seg_len: float = a.distance_to(b) + 0.6
		var yaw: float = rad_to_deg(atan2(b.x - a.x, b.z - a.z))
		_add_box(self, null, mid, Vector3(2.8, 0.05, seg_len), m_path, Vector3(0.0, yaw, 0.0), false, false)

	# Upper stone path leading across Overlook to the Alpine Café Cottage
	_add_box(self, null, Vector3(-34.0, 1.48, 35.5), Vector3(11.0, 0.05, 3.0), m_path, Vector3(0.0, -18.0, 0.0), false, false)

	# Grounded Swiss Hillside Cottage & Café replacing the old hollow pavilion
	var cottage: SwissChalet = CHALET_SCENE.instantiate() as SwissChalet
	cottage.chalet_scale = 1.05
	cottage.foundation_depth = 1.8
	cottage.enable_collisions = true
	cottage.add_cafe_patio = true
	cottage.position = Vector3(-42.5, 1.45, 40.5)
	cottage.rotation.y = deg_to_rad(132.0)
	add_child(cottage)


func _build_street_furniture_and_lamps() -> void:
	var col_root := StaticBody3D.new()
	col_root.name = "CityStreetPropsBody"
	col_root.collision_layer = 97
	add_child(col_root)

	var m_trunk := _surf_mat("tree_trunk", 2, Color.html("#6E482E"), Color.html("#472C1A"), Vector2(7.0, 7.0), 0.90, 0.45)
	var m_leaf_a := _surf_mat("leaf_a", 3, Color.html("#4B8442"), Color.html("#305D2C"), Vector2(5.0, 5.0), 0.88, 0.45)
	var m_leaf_b := _surf_mat("leaf_b", 3, Color.html("#578E48"), Color.html("#34632F"), Vector2(5.0, 5.0), 0.88, 0.45)
	var m_bench := _surf_mat("bench_walnut", 2, Color.html("#7A5235"), Color.html("#52351F"), Vector2(7.0, 7.0), 0.88, 0.45, true)
	var m_iron := _flat_mat("iron_dark", Color.html("#2A313A"), 0.62)
	var m_lamp_glow := _flat_mat("lamp_glow", Color.html("#FFEED2"), 0.3, Color.html("#F7D89C"), 0.55)
	var m_hydrant := _flat_mat("hydrant_red", Color.html("#C43E32"), 0.62)
	var m_crate := _surf_mat("crate_wood", 2, Color.html("#A67549"), Color.html("#7A5230"), Vector2(6.5, 6.5), 0.90, 0.42)

	# Stylized Puffy Trees distributed gracefully across all 5 districts
	var tree_spots: Array[Vector3] = [
		Vector3(-15.5, 0.0, -10.5), Vector3(15.5, 0.0, -10.5),
		Vector3(-15.5, 0.0, 6.5), Vector3(15.5, 0.0, 6.5),
		Vector3(21.5, 0.0, -15.0), Vector3(21.5, 0.0, 14.0),
		Vector3(37.5, 0.0, -21.0), Vector3(37.5, 0.0, 17.5),
		Vector3(-13.8, 0.2, 34.5), Vector3(-23.0, 0.2, 46.0),
		Vector3(-48.5, 1.45, 31.0), Vector3(-47.5, 1.45, 48.0),
		Vector3(-13.5, 0.24, -44.0), Vector3(19.5, 0.0, -40.0),
	]
	for i: int in range(tree_spots.size()):
		var p: Vector3 = tree_spots[i]
		var trunk := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.22
		tm.bottom_radius = 0.42
		tm.height = 2.7
		trunk.mesh = tm
		trunk.material_override = m_trunk
		trunk.position = p + Vector3(0.0, 1.35, 0.0)
		add_child(trunk)

		# Root flare & 2 angled upper limbs so canopy feels grounded & organic
		_add_box(self, null, p + Vector3(0.0, 0.14, 0.0), Vector3(0.95, 0.26, 0.95), m_trunk, Vector3(0.0, float(i * 27), 0.0), false)
		_add_box(self, null, p + Vector3(-0.42, 2.35, 0.18), Vector3(0.18, 1.05, 0.18), m_trunk, Vector3(0.0, 0.0, 32.0), false)
		_add_box(self, null, p + Vector3(0.45, 2.42, -0.18), Vector3(0.18, 1.02, 0.18), m_trunk, Vector3(0.0, 0.0, -34.0), false)

		var tcol := CollisionShape3D.new()
		var ts := CylinderShape3D.new()
		ts.radius = 0.36
		ts.height = 2.7
		tcol.shape = ts
		tcol.position = trunk.position
		col_root.add_child(tcol)

		var offsets: Array[Vector3] = [
			Vector3(0.0, 3.65, 0.0),
			Vector3(-0.92, 3.05, 0.42),
			Vector3(0.94, 3.10, -0.38),
			Vector3(0.22, 3.18, 0.88),
			Vector3(-0.30, 3.22, -0.82),
		]
		var rads := PackedFloat32Array([1.38, 1.02, 1.05, 0.96, 0.94])
		for k: int in range(offsets.size()):
			var puff := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = rads[k]
			sm.height = rads[k] * 1.65
			sm.radial_segments = 11
			sm.rings = 6
			puff.mesh = sm
			puff.material_override = m_leaf_a if ((i + k) % 2 == 0) else m_leaf_b
			puff.position = p + offsets[k]
			add_child(puff)

		var ccol := CollisionShape3D.new()
		var cs := SphereShape3D.new()
		cs.radius = 1.42
		ccol.shape = cs
		ccol.position = p + Vector3(0.0, 3.45, 0.0)
		col_root.add_child(ccol)

	# Park, Canal & Courtyard Benches (positioned symmetrically to match bench readers)
	var bench_specs: Array = [
		[Vector3(-7.5, 0.0, -1.0), 90.0],
		[Vector3(7.5, 0.0, -1.0), -90.0],
		[Vector3(-4.8, 0.0, -11.2), 15.0],
		[Vector3(-5.2, 0.0, 6.2), 155.0],
		[Vector3(21.5, 0.0, 4.0), -90.0],       # Canal promenade bench (Reader #1)
		[Vector3(21.5, 0.0, -18.5), -90.0],    # Canal north bench
		[Vector3(9.5, 0.24, -31.5), -35.0],    # Town Hall courtyard bench (Reader #2)
		[Vector3(-23.0, 0.20, 32.0), 90.0],    # Hillside Park lower bench (Reader #3)
		[Vector3(-34.5, 1.45, 31.5), 180.0],   # Hillside Park overlook bench (Reader #4)
	]
	for b: Array in bench_specs:
		var pos: Vector3 = b[0]
		var yaw: float = float(b[1])
		ObstacleRegistry.register_circle(pos, 1.25, "bench")
		var holder := Node3D.new()
		holder.position = pos
		holder.rotation.y = deg_to_rad(yaw)
		add_child(holder)

		var ch := StaticBody3D.new()
		ch.collision_layer = 97
		ch.transform = holder.transform
		add_child(ch)

		_add_box(holder, ch, Vector3(0.0, 0.44, 0.0), Vector3(2.1, 0.12, 0.65), m_bench)
		_add_box(holder, ch, Vector3(0.0, 0.78, -0.26), Vector3(2.1, 0.46, 0.10), m_bench)
		_add_box(holder, ch, Vector3(-0.85, 0.22, 0.0), Vector3(0.12, 0.44, 0.58), m_iron)
		_add_box(holder, ch, Vector3(0.85, 0.22, 0.0), Vector3(0.12, 0.44, 0.58), m_iron)

	# Ornate Streetlamps across all 5 zones
	var lamps: Array[Vector3] = [
		Vector3(-9.0, 0.0, -13.5), Vector3(9.5, 0.0, -13.5),
		Vector3(-9.0, 0.0, 8.2), Vector3(9.0, 0.0, 8.2),
		Vector3(-28.0, 0.0, -6.2), Vector3(-42.0, 0.0, 2.2),
		Vector3(23.5, 0.0, 9.0), Vector3(23.5, 0.0, -11.0), Vector3(36.0, 0.0, -6.5),
		Vector3(-9.0, 0.24, -28.0), Vector3(9.0, 0.24, -28.0),
		Vector3(-31.8, 0.20, 24.4), Vector3(-34.0, 1.45, 45.0),
	]
	for lp: Vector3 in lamps:
		ObstacleRegistry.register_circle(lp, 0.85, "lamp")
		var post := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.08
		pm.bottom_radius = 0.16
		pm.height = 4.2
		post.mesh = pm
		post.material_override = m_iron
		post.position = lp + Vector3(0.0, 2.1, 0.0)
		add_child(post)

		var lcol := CollisionShape3D.new()
		var lsh := CylinderShape3D.new()
		lsh.radius = 0.34
		lsh.height = 4.6
		lcol.shape = lsh
		lcol.position = lp + Vector3(0.0, 2.3, 0.0)
		col_root.add_child(lcol)

		var globe := MeshInstance3D.new()
		var gm := SphereMesh.new()
		gm.radius = 0.26
		gm.height = 0.46
		gm.radial_segments = 10
		gm.rings = 6
		globe.mesh = gm
		globe.material_override = m_lamp_glow
		globe.position = lp + Vector3(0.0, 4.35, 0.0)
		globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(globe)

		_add_box(self, null, lp + Vector3(0.0, 4.62, 0.0), Vector3(0.42, 0.10, 0.42), m_iron, Vector3.ZERO, false, false)

	# Fire Hydrants, Trash Bins, Crates & Parked Bicycles
	for hp: Vector3 in [Vector3(-19.5, 0.0, -5.8), Vector3(22.5, 0.0, 12.5), Vector3(7.8, 0.24, -27.5)]:
		ObstacleRegistry.register_circle(hp, 0.65, "hydrant")
		_add_box(self, col_root, hp + Vector3(0.0, 0.34, 0.0), Vector3(0.32, 0.68, 0.32), m_hydrant)
		_add_box(self, null, hp + Vector3(0.0, 0.64, 0.0), Vector3(0.40, 0.12, 0.40), m_hydrant, Vector3.ZERO, false, false)

	for tp: Vector3 in [Vector3(-31.0, 0.0, 2.8), Vector3(22.8, 0.0, -7.2)]:
		ObstacleRegistry.register_circle(tp, 0.72, "trash")
		_add_box(self, col_root, tp + Vector3(0.0, 0.40, 0.0), Vector3(0.46, 0.80, 0.46), m_iron)

	for cp: Vector3 in [Vector3(-39.5, 0.0, -7.8), Vector3(38.5, 0.0, -3.5)]:
		ObstacleRegistry.register_circle(cp, 0.95, "crate")
		_add_box(self, col_root, cp + Vector3(0.0, 0.34, 0.0), Vector3(0.68, 0.68, 0.68), m_crate)
		_add_box(self, col_root, cp + Vector3(0.65, 0.26, 0.22), Vector3(0.52, 0.52, 0.52), m_crate, Vector3(0, 18, 0))

	_build_bicycle(Vector3(-27.0, 0.0, -7.4), 12.0)
	_build_bicycle(Vector3(36.2, 0.0, -9.2), -75.0)


func _build_bicycle(pos: Vector3, yaw_deg: float) -> void:
	var b := Node3D.new()
	b.position = pos
	b.rotation.y = deg_to_rad(yaw_deg)
	add_child(b)
	var m_frame := _flat_mat("bike_teal", Color.html("#457D76"), 0.55)
	var m_wheel := _flat_mat("car_tire", Color.html("#1D222B"), 0.88)
	var wm := TorusMesh.new()
	wm.inner_radius = 0.24
	wm.outer_radius = 0.30
	wm.rings = 14
	wm.ring_segments = 6
	for wx: float in [-0.46, 0.46]:
		var w := MeshInstance3D.new()
		w.mesh = wm
		w.material_override = m_wheel
		w.position = Vector3(wx, 0.30, 0.0)
		w.rotation.x = PI * 0.5
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(w)
	_add_box(b, null, Vector3(0.0, 0.54, 0.0), Vector3(0.75, 0.08, 0.08), m_frame, Vector3.ZERO, false, false)
	_add_box(b, null, Vector3(0.35, 0.68, 0.0), Vector3(0.08, 0.42, 0.08), m_frame, Vector3(0, 0, -14), false, false)
	_add_box(b, null, Vector3(-0.18, 0.68, 0.0), Vector3(0.20, 0.07, 0.14), m_wheel, Vector3.ZERO, false, false)


func _build_flower_beds_multimesh() -> void:
	# MultiMesh bloom clusters across Hillside Park lawns & Plaza planters (0 shadow cost, 1 draw call per color!)
	var pts: Array[Vector3] = []
	for ix: int in range(-50, -22, 4):
		for iz: int in range(23, 50, 4):
			if absf(float(ix) + 41.0) < 4.5 and absf(float(iz) - 39.0) < 4.5:
				continue
			# Keep Koi Pond lawn & cobblestone border completely clear of stray flower balls!
			var pdx: float = float(ix) + 23.5
			var pdz: float = float(iz) - 23.8
			if (pdx * pdx + pdz * pdz) < (7.8 * 7.8):
				continue
			var y: float = 1.48 if (ix < -29 and iz > 27) else 0.23
			pts.append(Vector3(float(ix) + fmod(absf(float(iz * 3)), 1.4), y + 0.14, float(iz) + fmod(absf(float(ix * 5)), 1.4)))

	var m_coral := _flat_mat("mm_fl_coral", Color.html("#D95E52"), 0.80)
	var m_gold := _flat_mat("mm_fl_gold", Color.html("#E3B746"), 0.80)
	var m_peach := _flat_mat("mm_fl_peach", Color.html("#E69466"), 0.80)
	var mats: Array[Material] = [m_coral, m_gold, m_peach]

	var sm := SphereMesh.new()
	sm.radius = 0.17
	sm.height = 0.26
	sm.radial_segments = 7
	sm.rings = 4

	for bucket: int in range(3):
		var sub_pts: Array[Vector3] = []
		for i: int in range(pts.size()):
			if i % 3 == bucket:
				sub_pts.append(pts[i])
		if sub_pts.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.instance_count = sub_pts.size()
		mm.mesh = sm
		for j: int in range(sub_pts.size()):
			mm.set_instance_transform(j, Transform3D(Basis.IDENTITY, sub_pts[j]))
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.material_override = mats[bucket]
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(inst)


func _build_overhead_bunting_and_laundry() -> void:
	var flag_mats: Array[Material] = [
		_flat_mat("flag_terra", Color.html("#C24E3B"), 0.85),
		_flat_mat("flag_marigold", Color.html("#E3B746"), 0.85),
		_flat_mat("flag_teal", Color.html("#457D76"), 0.85),
		_flat_mat("flag_cream", Color.html("#EDE1CD"), 0.85),
	]
	var m_rope := _flat_mat("bunting_rope", Color.html("#4F4339"), 0.90)

	# Festive overhead bunting across Central Square, Market Lane & Canal Bridge approach
	var spans: Array = [
		[Vector3(-19.0, 7.2, -11.5), Vector3(19.0, 7.2, -11.5), 1.5],
		[Vector3(-23.0, 6.8, -8.5), Vector3(-23.0, 6.8, 4.5), 1.0],
		[Vector3(-34.0, 6.8, -8.5), Vector3(-34.0, 6.8, 4.5), 1.0],
		[Vector3(24.0, 6.6, -18.0), Vector3(41.0, 6.6, -13.0), 1.2],
	]
	for span: Array in spans:
		var a: Vector3 = span[0]
		var b: Vector3 = span[1]
		var sag: float = float(span[2])
		var count: int = 12
		var dir: Vector3 = (b - a).normalized()
		var yaw: float = atan2(dir.x, dir.z)
		for i: int in range(count):
			var t: float = float(i + 0.5) / float(count)
			var p: Vector3 = a.lerp(b, t)
			p.y -= sin(t * PI) * sag
			_add_box(self, null, p, Vector3(0.04, 0.04, a.distance_to(b) / float(count)), m_rope, Vector3(0, rad_to_deg(yaw), 0), false, false)
			var flag := MeshInstance3D.new()
			var fm := PrismMesh.new()
			fm.size = Vector3(0.44, 0.54, 0.04)
			flag.mesh = fm
			flag.material_override = flag_mats[i % flag_mats.size()]
			flag.position = p + Vector3(0.0, -0.28, 0.0)
			flag.rotation = Vector3(PI, yaw + PI * 0.5, 0.0)
			flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(flag)

	# Fluttering Market Street Laundry Line stretched between upper balconies
	var la := Vector3(-42.0, 6.4, -8.6)
	var lb := Vector3(-42.0, 6.4, 4.6)
	var l_colors: Array[Material] = [
		_flat_mat("l_cream", Color.html("#EDE1CD"), 0.88),
		_flat_mat("l_sky", Color.html("#79A9C7"), 0.88),
		_flat_mat("l_peach", Color.html("#E69466"), 0.88),
	]
	_add_box(self, null, (la + lb) * 0.5 + Vector3(0, -0.35, 0), Vector3(0.04, 0.04, la.distance_to(lb)), m_rope, Vector3.ZERO, false, false)
	for li: int in range(6):
		var lt: float = float(li + 1) / 7.0
		var lp: Vector3 = la.lerp(lb, lt)
		lp.y -= sin(lt * PI) * 0.75
		var cloth := _add_box(self, null, lp + Vector3(0.0, -0.36, 0.0), Vector3(0.05, 0.65, 0.56), l_colors[li % 3], Vector3.ZERO, false, false)
		_laundry_items.append(cloth)


func _build_ambient_street_pigeons() -> void:
	# Ambient mini street pigeons WITHOUT golden crowns or crimson scarves (distinct from player hero!)
	var spots: Array[Vector3] = [
		Vector3(-4.2, 0.0, 2.8), Vector3(-4.7, 0.0, 3.2),
		Vector3(-29.5, 0.0, -1.8), Vector3(-30.2, 0.0, -1.2),
		Vector3(21.5, 0.0, -5.5), Vector3(-3.5, 0.24, -30.5),
	]
	for i: int in range(spots.size()):
		var p := Node3D.new()
		p.position = spots[i]
		p.rotation.y = float(i) * 1.15
		add_child(p)

		var glb_inst: Node3D = STREET_PIGEON_SCENE.instantiate() as Node3D
		if glb_inst != null:
			glb_inst.rotation.y = PI
			p.add_child(glb_inst)
			AssetStyleApplier.apply_style_to_node(glb_inst, "character")
			_ambient_heads.append(glb_inst.find_child("Head", true, false) as Node3D)
			_ambient_wings_l.append(glb_inst.find_child("Wing_L", true, false) as Node3D)
			_ambient_wings_r.append(glb_inst.find_child("Wing_R", true, false) as Node3D)
		else:
			_ambient_heads.append(null)
			_ambient_wings_l.append(null)
			_ambient_wings_r.append(null)

		_ambient_pigeons.append(p)
		_ambient_origins.append(spots[i])
		_ambient_phases.append(float(i) * 1.7)


func _build_striped_slab_awning(holder: Node3D, col_root: StaticBody3D, pos: Vector3, width: float, depth: float, is_teal: bool) -> void:
	var m_cream := _flat_mat("awning_cream_bldg", Color.html("#EDE1CD"), 0.88)
	var m_stripe := _flat_mat("awning_teal_bldg" if is_teal else "awning_terra_bldg",
		Color.html("#457D76") if is_teal else Color.html("#C24E3B"), 0.88)

	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(width, 0.20, depth)
	cs.shape = bs
	cs.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(14.0), 0.0, 0.0)), pos)
	col_root.add_child(cs)

	var stripes: int = 7
	var sw: float = width / float(stripes)
	for i: int in range(stripes):
		var sx: float = -width * 0.5 + sw * (float(i) + 0.5)
		_add_box(holder, null, pos + Vector3(sx, 0.0, 0.0), Vector3(sw * 0.98, 0.14, depth),
			m_stripe if (i % 2 == 0) else m_cream, Vector3(14.0, 0.0, 0.0), false)


func _build_drifting_clouds() -> void:
	var m_cloud := _flat_mat("cloud_white", Color.html("#F2F6FA"), 0.96)
	var cloud_specs: Array = [
		[Vector3(-75.0, 34.0, -68.0), 1.65, 0.65],
		[Vector3(-22.0, 38.0, -82.0), 1.95, 0.48],
		[Vector3(38.0, 35.0, -72.0), 1.60, 0.72],
		[Vector3(-54.0, 36.0, 48.0), 1.75, 0.55],
		[Vector3(28.0, 37.0, 56.0), 1.65, 0.62],
		[Vector3(78.0, 34.0, -18.0), 1.55, 0.50],
	]

	for c: Array in cloud_specs:
		var root := Node3D.new()
		root.position = c[0]
		var sc: float = float(c[1])
		root.scale = Vector3(sc, sc * 0.72, sc)
		add_child(root)

		var puffs: Array[Vector3] = [Vector3(0, 0.25, 0), Vector3(-1.8, -0.1, 0.2), Vector3(1.8, -0.05, -0.2), Vector3(0.5, 0.55, 0.6)]
		var rads := PackedFloat32Array([1.95, 1.45, 1.5, 1.35])
		for i: int in range(puffs.size()):
			var puff := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = rads[i]
			sm.height = rads[i] * 1.75
			sm.radial_segments = 10
			sm.rings = 6
			puff.mesh = sm
			puff.material_override = m_cloud
			puff.position = puffs[i]
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(puff)

		_clouds.append(root)
		_cloud_speeds.append(float(c[2]))


func get_pond_fish_count() -> int:
	return _koi_school.get_pond_fish_count() if _koi_school != null else 0


func get_fountain_fish_count() -> int:
	return _koi_school.get_fountain_fish_count() if _koi_school != null else 0


func get_koi_school() -> KoiSchoolController:
	return _koi_school


func get_pond_center() -> Vector3:
	return _pond_center


func is_near_slippery_pond_edge(pos: Vector3) -> bool:
	return Vector2(pos.x - _slippery_zone_center.x, pos.z - _slippery_zone_center.z).length() <= 2.35


func _build_oval_ring_mesh(rx_in: float, rz_in: float, rx_out: float, rz_out: float, y_bot: float, y_top: float, bevel: float, segs: int = 48) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector2] = []
	for i: int in range(segs):
		var a: float = TAU * float(i) / float(segs)
		pts.append(Vector2(cos(a), sin(a)))
	for i: int in range(segs):
		var j: int = (i + 1) % segs
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[j]
		var u0: float = float(i) / float(segs) * 6.0
		var u1: float = float(i + 1) / float(segs) * 6.0
		var b: float = clampf(bevel, 0.0, minf((rx_out - rx_in) * 0.35, (y_top - y_bot) * 0.45))

		# Profile around cross-section (CCW outward normals):
		# inner_bot -> inner_top_low -> inner_top -> outer_top -> outer_top_low -> outer_bot
		var prof: Array[Vector3] = [
			Vector3(rx_in, y_bot, 0.0),
			Vector3(rx_in, y_top - b, 0.0),
			Vector3(rx_in + b, y_top, 0.0),
			Vector3(rx_out - b, y_top, 0.0),
			Vector3(rx_out, y_top - b, 0.0),
			Vector3(rx_out, y_bot, 0.0),
		]
		var prof_z: Array[float] = [rz_in, rz_in, rz_in + b, rz_out - b, rz_out, rz_out]
		for k: int in range(prof.size() - 1):
			var v00 := Vector3(p0.x * prof[k].x, prof[k].y, p0.y * prof_z[k])
			var v10 := Vector3(p1.x * prof[k].x, prof[k].y, p1.y * prof_z[k])
			var v01 := Vector3(p0.x * prof[k + 1].x, prof[k + 1].y, p0.y * prof_z[k + 1])
			var v11 := Vector3(p1.x * prof[k + 1].x, prof[k + 1].y, p1.y * prof_z[k + 1])
			var tv0: float = float(k) * 0.25
			var tv1: float = float(k + 1) * 0.25
			st.set_uv(Vector2(u0, tv0)); st.add_vertex(v00)
			st.set_uv(Vector2(u1, tv1)); st.add_vertex(v11)
			st.set_uv(Vector2(u1, tv0)); st.add_vertex(v10)
			st.set_uv(Vector2(u0, tv0)); st.add_vertex(v00)
			st.set_uv(Vector2(u0, tv1)); st.add_vertex(v01)
			st.set_uv(Vector2(u1, tv1)); st.add_vertex(v11)
	st.generate_normals()
	return st.commit()


func _build_slapstick_hazards() -> void:
	# HAZARD A: 2 Synced Oscillating Brass Lawn Sprinklers along side lawn edge (never blocking Fountain or main path!)
	var m_brass := _flat_mat("hazard_brass", Color.html("#D9A843"), 0.34)
	var m_water := _flat_mat("hazard_spray", Color(0.55, 0.88, 1.0, 0.48), 0.35)
	m_water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_water.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var sprinkler_spots: Array[Vector3] = [
		Vector3(-29.2, 0.22, 19.6),
		Vector3(-30.5, 0.22, 29.5),
	]
	for si: int in range(sprinkler_spots.size()):
		var root := Node3D.new()
		root.name = "LawnSprinkler_%d" % si
		root.position = sprinkler_spots[si]
		add_child(root)
		var base := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.20
		bm.bottom_radius = 0.28
		bm.height = 0.24
		base.mesh = bm
		base.material_override = m_brass
		base.position = Vector3(0.0, 0.12, 0.0)
		root.add_child(base)

		var pivot := Node3D.new()
		pivot.position = Vector3(0.0, 0.28, 0.0)
		root.add_child(pivot)

		var cone_area := Area3D.new()
		cone_area.name = "SprayConeArea_%d" % si
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.2, 1.8, 3.8)
		cs.shape = box
		cs.position = Vector3(0.0, 0.7, 2.0)
		cone_area.add_child(cs)
		pivot.add_child(cone_area)

		var arc := MeshInstance3D.new()
		var am := CylinderMesh.new()
		am.top_radius = 0.10
		am.bottom_radius = 0.58
		am.height = 3.8
		am.radial_segments = 12
		arc.mesh = am
		arc.material_override = m_water
		arc.position = Vector3(0.0, 0.72, 1.95)
		arc.rotation.x = deg_to_rad(72.0)
		arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(arc)

		var cap := Label3D.new()
		cap.text = "[TSS-TSS!]"
		cap.position = Vector3(0.0, 1.4, 0.0)
		cap.font_size = 22
		cap.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		cap.modulate = Color(0.75, 0.94, 1.0, 0.9)
		root.add_child(cap)
		_sprinklers.append({"root": root, "pivot": pivot, "arc": arc, "caption": cap, "pos": sprinkler_spots[si]})

	# Soft Insta-Fluff visual indicator over Bakery Warm Steam Vent
	var m_steam := _flat_mat("bakery_fluff_steam", Color(1.0, 0.97, 0.92, 0.34), 0.9)
	m_steam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_steam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var st_mesh := SphereMesh.new()
	st_mesh.radius = 0.95
	st_mesh.height = 1.6
	var st_mi := MeshInstance3D.new()
	st_mi.name = "BakeryWarmSteamVent"
	st_mi.mesh = st_mesh
	st_mi.material_override = m_steam
	st_mi.position = _bakery_steam_pos
	st_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(st_mi)

	# HAZARD B: Mini Wedding-Corner Brass Reflection Glint + Floating Party Balloon Counterplay
	var g_stand := Node3D.new()
	g_stand.name = "WeddingGlintStand"
	g_stand.position = Vector3(_glint_origin.x, 0.0, _glint_origin.z)
	add_child(g_stand)
	_add_box(g_stand, null, Vector3(0.0, 0.45, 0.0), Vector3(0.45, 0.90, 0.45), m_brass, Vector3.ZERO, false, false)

	_glint_pivot = Node3D.new()
	_glint_pivot.position = _glint_origin
	add_child(_glint_pivot)
	var m_glint := _flat_mat("wedding_glint_beam", Color(1.0, 0.93, 0.52, 0.14), 0.25, Color.html("#F5C542"), 0.45)
	m_glint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_glint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glint_beam_mesh = MeshInstance3D.new()
	var gm := CylinderMesh.new()
	gm.top_radius = 0.04
	gm.bottom_radius = 0.28
	gm.height = 5.5
	_glint_beam_mesh.mesh = gm
	_glint_beam_mesh.material_override = m_glint
	_glint_beam_mesh.position = Vector3(0.0, 0.25, 2.8)
	_glint_beam_mesh.rotation.x = deg_to_rad(90.0)
	_glint_beam_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glint_pivot.add_child(_glint_beam_mesh)

	_wedding_balloon = Node3D.new()
	_wedding_balloon.name = "WeddingPartyBalloon"
	_wedding_balloon.position = _wedding_balloon_home
	var b_mi := MeshInstance3D.new()
	var bsm := SphereMesh.new()
	bsm.radius = 0.34
	bsm.height = 0.58
	b_mi.mesh = bsm
	b_mi.material_override = _flat_mat("wedding_balloon_pink", Color.html("#F472B6"), 0.32)
	_wedding_balloon.add_child(b_mi)
	var str_mi := MeshInstance3D.new()
	var str_m := CylinderMesh.new()
	str_m.top_radius = 0.015
	str_m.bottom_radius = 0.015
	str_m.height = 1.65
	str_mi.mesh = str_m
	str_mi.material_override = _flat_mat("balloon_string", Color.html("#F5EFE6"), 0.85)
	str_mi.position = Vector3(0.0, -0.95, 0.0)
	_wedding_balloon.add_child(str_mi)
	add_child(_wedding_balloon)


func get_sprinkler_count() -> int:
	return _sprinklers.size()


func are_sprinklers_shut_off() -> bool:
	return _sprinkler_shutoff_timer > 0.0


func shut_off_sprinklers(duration: float = 12.0) -> void:
	_sprinkler_shutoff_timer = maxf(_sprinkler_shutoff_timer, duration)


func is_balloon_blocking_glint() -> bool:
	return _balloon_blocking_timer > 0.0


func nudge_wedding_balloon_into_beam() -> void:
	_balloon_blocking_timer = 10.0
	if _wedding_balloon != null:
		_wedding_balloon.position = _glint_origin + Vector3(0.0, 0.35, 1.45)


func reset_hazards() -> void:
	_sprinkler_shutoff_timer = 0.0
	_sprinkler_clip_cd = 0.0
	_glint_clip_cd = 0.0
	_balloon_blocking_timer = 0.0
	if _wedding_balloon != null:
		_wedding_balloon.position = _wedding_balloon_home


func _step_slapstick_hazards(delta: float) -> void:
	if _sprinkler_clip_cd > 0.0:
		_sprinkler_clip_cd = maxf(0.0, _sprinkler_clip_cd - delta)
	if _glint_clip_cd > 0.0:
		_glint_clip_cd = maxf(0.0, _glint_clip_cd - delta)

	var shut_off: bool = _sprinkler_shutoff_timer > 0.0
	if shut_off:
		_sprinkler_shutoff_timer = maxf(0.0, _sprinkler_shutoff_timer - delta)

	for si: int in range(_sprinklers.size()):
		var sp: Dictionary = _sprinklers[si]
		var pivot: Node3D = sp["pivot"] as Node3D
		var arc: Node3D = sp["arc"] as Node3D
		var cap: Label3D = sp["caption"] as Label3D
		var active: bool = not shut_off
		arc.visible = active
		cap.visible = active and sin(_anim_time * 3.0 + float(si)) > 0.55
		if active:
			pivot.rotation.y = sin(_anim_time * 1.4 + float(si) * PI * 0.5) * 0.95
			if _player_pigeon != null and _sprinkler_clip_cd <= 0.0:
				var ppos: Vector3 = _player_pigeon.global_position
				var spos: Vector3 = sp["pos"] as Vector3
				if ppos.y < spos.y + 2.4 and Vector2(ppos.x - spos.x, ppos.z - spos.z).length() <= 3.6:
					_sprinkler_clip_cd = 3.8
					if _player_pigeon.has_method("apply_hazard_status"):
						_player_pigeon.call("apply_hazard_status", "wet_wing", 3.5)
					hazard_triggered.emit("wet_wing", spos)

	# Insta-Fluff Cure: Bakery warm steam vent or sunny plaza skylight beam dries wet_wing immediately!
	if _player_pigeon != null and _player_pigeon.has_method("has_hazard_status") and bool(_player_pigeon.call("has_hazard_status", "wet_wing")):
		var p_now: Vector3 = _player_pigeon.global_position
		if p_now.distance_to(_bakery_steam_pos) <= 3.2 or p_now.distance_to(_skylight_beam_pos) <= 3.2:
			_player_pigeon.call("clear_hazard_status", "wet_wing")
			var am_c := get_node_or_null("/root/AudioManager")
			if am_c != null and am_c.has_method("play_intro_coo"):
				am_c.call("play_intro_coo")

	# Hazard B: Wedding-Corner Glint + Balloon Shade Counterplay
	if _balloon_blocking_timer > 0.0:
		_balloon_blocking_timer = maxf(0.0, _balloon_blocking_timer - delta)
		if _balloon_blocking_timer <= 0.0 and _wedding_balloon != null:
			_wedding_balloon.position = _wedding_balloon_home
	var blocked: bool = _balloon_blocking_timer > 0.0
	if _glint_beam_mesh != null:
		_glint_beam_mesh.visible = not blocked
	if _glint_pivot != null:
		_glint_pivot.rotation.y = sin(_anim_time * 0.85) * 0.65
		if _player_pigeon != null:
			if not blocked and _wedding_balloon != null and _player_pigeon.global_position.distance_to(_wedding_balloon.global_position) <= 1.8:
				nudge_wedding_balloon_into_beam()
			elif not blocked and _glint_clip_cd <= 0.0:
				var gp: Vector3 = _player_pigeon.global_position
				if gp.y < 2.6 and gp.distance_to(_glint_origin + Vector3(0.0, 0.25, 3.2)) <= 2.4:
					_glint_clip_cd = 2.4
					if _player_pigeon.has_method("apply_hazard_status"):
						_player_pigeon.call("apply_hazard_status", "glare_drift", 1.8)
					hazard_triggered.emit("glare_drift", _glint_origin)


func _build_koi_pond_and_fish() -> void:
	var col_root := StaticBody3D.new()
	col_root.name = "KoiPondBody"
	col_root.collision_layer = 97
	add_child(col_root)

	ObstacleRegistry.register_circle(_pond_center, 4.35, "pond")

	# Single continuous smooth beveled oval stone coping ring (zero overlapping slabs, zero z-fighting!)
	var coping_mesh: ArrayMesh = _build_oval_ring_mesh(3.46, 2.38, 4.18, 3.08, -0.44, 0.26, 0.08, 48)
	var coping_inst := MeshInstance3D.new()
	coping_inst.name = "KoiPondCopingRing"
	coping_inst.mesh = coping_mesh
	coping_inst.material_override = STONE_CURB_MAT
	coping_inst.position = _pond_center
	add_child(coping_inst)

	# Invisible collision ring matching the sculpted oval coping so physics stays crisp
	var col_count: int = 16
	for ci: int in range(col_count):
		var ca: float = (TAU * float(ci)) / float(col_count)
		var cp: Vector3 = _pond_center + Vector3(cos(ca) * 3.82, 0.02, sin(ca) * 2.72)
		var col := CollisionShape3D.new()
		var cshape := BoxShape3D.new()
		cshape.size = Vector3(1.52, 0.50, 0.72)
		col.shape = cshape
		col.transform = Transform3D(Basis.from_euler(Vector3(0.0, -ca + PI * 0.5, 0.0)), cp)
		col_root.add_child(col)

	# Subtle continuous mossy base collar tucked along the outer coping base
	var m_moss := _flat_mat("mossy_rim_stone", Color.html("#4C7543"), 0.90)
	var moss_mesh: ArrayMesh = _build_oval_ring_mesh(4.14, 3.04, 4.30, 3.20, -0.22, -0.10, 0.03, 40)
	var moss_inst := MeshInstance3D.new()
	moss_inst.name = "KoiPondMossCollar"
	moss_inst.mesh = moss_mesh
	moss_inst.material_override = m_moss
	moss_inst.position = _pond_center
	moss_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(moss_inst)

	# Clean cobblestone border apron smoothly joining coping stone to the grass lawn (eliminates right-edge seam)
	var m_apron := _surf_mat("pond_cobble_apron", 4, Color.html("#ABA293"), Color.html("#6A6154"), Vector2(5.5, 5.5), 0.90, 0.34, false)
	var apron_mesh: ArrayMesh = _build_oval_ring_mesh(4.10, 3.00, 5.18, 3.96, -0.42, -0.172, 0.02, 48)
	var apron_inst := MeshInstance3D.new()
	apron_inst.name = "KoiPondCobbleApron"
	apron_inst.mesh = apron_mesh
	apron_inst.material_override = m_apron
	apron_inst.position = _pond_center
	apron_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(apron_inst)

	# Deep sculpted oval dark underwater basin hiding beneath the translucent deceptive-depth water
	var m_deep_basin := _flat_mat("pond_deep_basin", Color.html("#072235"), 0.96)
	var basin_mesh := CylinderMesh.new()
	basin_mesh.top_radius = 1.0
	basin_mesh.bottom_radius = 0.88
	basin_mesh.height = 0.14
	basin_mesh.radial_segments = 40
	var basin := MeshInstance3D.new()
	basin.name = "KoiPondDeepBasin"
	basin.mesh = basin_mesh
	basin.material_override = m_deep_basin
	basin.position = _pond_center + Vector3(0.0, -0.28, 0.0)
	basin.scale = Vector3(3.60, 1.0, 2.50)
	basin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(basin)

	# Compatibility-safe deceptive-depth multi-band water shader (shallow cerulean -> deep teal-indigo + ripples + sparkles)
	var water_mesh := CylinderMesh.new()
	water_mesh.top_radius = 1.0
	water_mesh.bottom_radius = 1.0
	water_mesh.height = 0.04
	water_mesh.radial_segments = 48
	var pond_water_mat := ShaderMaterial.new()
	pond_water_mat.shader = POND_WATER_SHADER
	var water := MeshInstance3D.new()
	water.name = "KoiPondWaterSurface"
	water.mesh = water_mesh
	water.material_override = pond_water_mat
	water.position = _pond_center + Vector3(0.0, 0.04, 0.0)
	water.scale = Vector3(3.56, 1.0, 2.48)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

	# Round Sculpted Lily Pads & Multi-Petal Lotus Blossoms + Cattail Reeds
	var m_pad := _flat_mat("lily_pad", Color.html("#3E7E3D"), 0.84)
	var m_pad_hi := _flat_mat("lily_pad_hi", Color.html("#569B4F"), 0.82)
	var m_lotus := _flat_mat("lotus_pink", Color.html("#F4A4B8"), 0.78)
	var m_lotus_core := _flat_mat("lotus_gold", Color.html("#F5C542"), 0.65)
	var m_reed := _flat_mat("cattail_reed", Color.html("#4C7838"), 0.88)
	var m_cat := _flat_mat("cattail_top", Color.html("#6B4226"), 0.90)
	var pad_mesh := CylinderMesh.new()
	pad_mesh.top_radius = 0.42
	pad_mesh.bottom_radius = 0.40
	pad_mesh.height = 0.035
	pad_mesh.radial_segments = 14
	var petal_mesh := SphereMesh.new()
	petal_mesh.radius = 0.095
	petal_mesh.height = 0.065
	petal_mesh.radial_segments = 8
	petal_mesh.rings = 4
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.065
	core_mesh.height = 0.065
	var pad_idx: int = 0
	for lp_off: Vector3 in [Vector3(-1.85, 0.095, 0.82), Vector3(1.45, 0.095, -0.92), Vector3(-0.4, 0.095, -1.35), Vector3(2.1, 0.095, 0.72)]:
		var pad := MeshInstance3D.new()
		pad.mesh = pad_mesh
		pad.material_override = m_pad if (pad_idx % 2 == 0) else m_pad_hi
		pad.position = _pond_center + lp_off
		pad.rotation.y = float(pad_idx) * 1.15
		pad.scale = Vector3(1.0 + float(pad_idx % 2) * 0.14, 1.0, 0.92)
		pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pad)
		# Multi-petal lotus blossom on 3 of 4 pads
		if pad_idx != 2:
			var lotus_root := Node3D.new()
			lotus_root.position = _pond_center + lp_off + Vector3(0.05, 0.04, 0.0)
			add_child(lotus_root)
			for pi: int in range(6):
				var pa: float = TAU * float(pi) / 6.0
				var petal := MeshInstance3D.new()
				petal.mesh = petal_mesh
				petal.material_override = m_lotus
				petal.position = Vector3(cos(pa) * 0.11, 0.02, sin(pa) * 0.11)
				petal.rotation = Vector3(0.0, -pa, 0.35)
				petal.scale = Vector3(1.25, 0.7, 0.85)
				petal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				lotus_root.add_child(petal)
			var core := MeshInstance3D.new()
			core.mesh = core_mesh
			core.material_override = m_lotus_core
			core.position = Vector3(0.0, 0.045, 0.0)
			core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lotus_root.add_child(core)
		pad_idx += 1
	for cr_off: Vector3 in [Vector3(-3.3, 0.24, -1.1), Vector3(-3.1, 0.28, -0.8), Vector3(3.2, 0.22, 1.2), Vector3(3.0, 0.26, 0.9)]:
		var reed := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 0.018
		rm.bottom_radius = 0.028
		rm.height = 0.92
		reed.mesh = rm
		reed.material_override = m_reed
		reed.position = _pond_center + cr_off
		reed.rotation = Vector3(0.05, 0.0, 0.06)
		add_child(reed)
		var head := MeshInstance3D.new()
		var hm := CapsuleMesh.new()
		hm.radius = 0.048
		hm.height = 0.24
		head.mesh = hm
		head.material_override = m_cat
		head.position = _pond_center + cr_off + Vector3(0.01, 0.32, 0.0)
		add_child(head)

	_koi_school = KoiSchoolController.new()
	_koi_school.name = "KoiSchoolController"
	add_child(_koi_school)
	var p_ref: Node3D = get_parent().get_node_or_null("PlayerPigeon") as Node3D if get_parent() != null else null
	_koi_school.populate(_pond_center, _fountain_center, p_ref)


func _build_aerial_hurdles_and_story_props() -> void:
	# Slalom gates along Market & Canal overhead bunting / laundry lines
	_slalom_centers = [
		Vector3(-34.0, 5.8, -2.0),
		Vector3(-42.0, 5.4, -2.0),
		Vector3(32.5, 5.6, -15.5),
	]

	# 3 Subtle Ground-Level Surface Breeze Rings (no milky cylinders covering actors!)
	var m_updraft := _flat_mat("updraft_mist", Color(0.94, 0.98, 1.0, 0.36), 0.90)
	m_updraft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_updraft.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for up_pos: Vector3 in [Vector3(-36.5, 0.2, -6.2), Vector3(0.0, 0.5, -1.0), Vector3(-23.5, 0.3, 23.8)]:
		var ring_holder := Node3D.new()
		ring_holder.position = up_pos + Vector3(0.0, 0.16, 0.0)
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 0.85
		ring_mesh.outer_radius = 0.98
		ring_mesh.rings = 18
		ring_mesh.ring_segments = 6
		ring_mesh.material = m_updraft
		var cm_inst := MeshInstance3D.new()
		cm_inst.mesh = ring_mesh
		cm_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring_holder.add_child(cm_inst)
		add_child(ring_holder)
		_updraft_columns.append({"pos": up_pos, "visual": ring_holder})

	# Moving Bakery Delivery Hand-Cart on wide Market Street lane
	if DELIVERY_CART_SCENE != null:
		_cart_holder = Node3D.new()
		_cart_holder.position = Vector3(-34.0, 0.0, -2.0)
		add_child(_cart_holder)
		var cart_vis: Node3D = DELIVERY_CART_SCENE.instantiate() as Node3D
		if cart_vis != null:
			_cart_holder.add_child(cart_vis)
		_cart_bubble = Label3D.new()
		_cart_bubble.position = Vector3(0.0, 1.85, 0.0)
		_cart_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_cart_bubble.font_size = 34
		_cart_bubble.outline_size = 8
		_cart_bubble.modulate = Color.html("#FDE047")
		_cart_bubble.text = "WATCH THE CROISSANTS!"
		_cart_bubble.visible = false
		_cart_holder.add_child(_cart_bubble)

	# Timed Gold Bonus Sky Ring
	_bonus_ring = Node3D.new()
	_bonus_ring.visible = false
	var rmesh := TorusMesh.new()
	rmesh.inner_radius = 1.55
	rmesh.outer_radius = 1.95
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color.html("#F5C542")
	rmat.emission_enabled = true
	rmat.emission = Color.html("#F5C542")
	rmat.emission_energy_multiplier = 0.75
	rmesh.material = rmat
	var rvis := MeshInstance3D.new()
	rvis.mesh = rmesh
	rvis.rotation.x = PI * 0.5
	_bonus_ring.add_child(rvis)
	add_child(_bonus_ring)

	# Funny Creative Story Props (Crooked Signpost, Wanted Poster Board, Birdhouse, Spilled Pot, Weathervane)
	var prop_specs: Array[Array] = [
		[SIGNPOST_SCENE, Vector3(-12.5, 0.0, -7.8), 24.0, 0.75, "signpost"],
		[WANTED_BOARD_SCENE, Vector3(11.6, 0.0, -6.5), -35.0, 0.90, "wanted_board"],
		[BIRDHOUSE_SCENE, Vector3(-19.2, 0.22, 21.6), 18.0, 0.65, "birdhouse"],
	]
	for ps: Array in prop_specs:
		var sc_res: PackedScene = ps[0] as PackedScene
		if sc_res == null:
			continue
		var inst: Node3D = sc_res.instantiate() as Node3D
		if inst != null:
			inst.position = ps[1] as Vector3
			inst.rotation.y = deg_to_rad(float(ps[2]))
			add_child(inst)
			if float(ps[3]) > 0.0:
				ObstacleRegistry.register_circle(ps[1] as Vector3, float(ps[3]), String(ps[4]))
			if String(ps[4]) == "wanted_board":
				var wl := Label3D.new()
				wl.name = "WantedAlertLabel"
				wl.text = "★ WANTED ★\nSUSPECT: PIGEON"
				wl.font_size = 40
				wl.pixel_size = 0.0085
				wl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				wl.modulate = Color.html("#EF4444")
				wl.outline_modulate = Color.html("#131D2D")
				wl.outline_size = 10
				wl.position = Vector3(0.0, 2.55, 0.0)
				wl.visible = false
				inst.add_child(wl)
				set_meta("wanted_alert_label", wl)

	# Spinning Rooster Weathervanes atop Bakery & Clock Tower roofs
	for wv_pos: Vector3 in [Vector3(-36.0, 9.6, -10.5), Vector3(14.5, 16.2, -43.5)]:
		var wv: Node3D = WEATHERVANE_SCENE.instantiate() as Node3D
		if wv != null:
			wv.position = wv_pos
			add_child(wv)
			var pivot: Node3D = wv.find_child("RoosterVanePivot", true, false) as Node3D
			_weathervanes.append(pivot if pivot != null else wv)


func _spawn_water_ripple(pos: Vector3) -> void:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.22
	tm.outer_radius = 0.28
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.88, 0.96, 1.0, 0.85)
	tm.material = mat
	ring.mesh = tm
	ring.position = pos + Vector3(0.0, 0.08, 0.0)
	add_child(ring)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(3.6, 1.0, 3.6), 0.55)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.55)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(ring):
			ring.queue_free()
	)


func _process_living_pond_and_hurdles(delta: float) -> void:
	if _splash_cooldown_pond > 0.0:
		_splash_cooldown_pond = maxf(0.0, _splash_cooldown_pond - delta)
	if _splash_cooldown_fountain > 0.0:
		_splash_cooldown_fountain = maxf(0.0, _splash_cooldown_fountain - delta)
	if _updraft_cooldown > 0.0:
		_updraft_cooldown = maxf(0.0, _updraft_cooldown - delta)
	if _slalom_cooldown > 0.0:
		_slalom_cooldown = maxf(0.0, _slalom_cooldown - delta)
	if _cart_gag_cooldown > 0.0:
		_cart_gag_cooldown = maxf(0.0, _cart_gag_cooldown - delta)

	# 1) Rooster weathervane wind spin
	for wv: Node3D in _weathervanes:
		if is_instance_valid(wv):
			wv.rotation.y = sin(_anim_time * 0.6) * 0.8 + _anim_time * 0.25

	# 2) Updraft rotation
	for uc: Dictionary in _updraft_columns:
		var vis: Node3D = uc.get("visual") as Node3D
		if vis != null:
			vis.rotation.y += delta * 2.2

	# 3) Moving Bakery Delivery Hand-Cart along Market Street
	if _cart_holder != null:
		_cart_holder.position.x += _cart_dir * 2.4 * delta
		if _cart_holder.position.x > -21.5:
			_cart_dir = -1.0
		elif _cart_holder.position.x < -44.5:
			_cart_dir = 1.0
		_cart_holder.rotation.y = lerp_angle(_cart_holder.rotation.y, PI * 0.5 if _cart_dir < 0.0 else -PI * 0.5, minf(1.0, delta * 8.0))

	_step_slapstick_hazards(delta)
	if _player_pigeon == null:
		return

	var pp: Vector3 = _player_pigeon.global_position
	var is_airborne: bool = _player_pigeon.get("current_state") != null and int(_player_pigeon.get("current_state")) != 0

	# Pond & Fountain Dive/Swoop Splash!
	if _splash_cooldown_pond <= 0.0 and pp.y < _pond_center.y + 2.3 and Vector2(pp.x - _pond_center.x, pp.z - _pond_center.z).length() < 4.3:
		_splash_cooldown_pond = 1.4
		WaterSplashVFX.spawn_splash(self, _pond_center, 1.15, true)
		pond_splash_triggered.emit(_pond_center)
		var am_s := get_node_or_null("/root/AudioManager")
		if am_s != null and am_s.has_method("play_splash_plop"):
			am_s.call("play_splash_plop")
		var hm_pond := get_node_or_null("/root/HapticsManager")
		if hm_pond != null and hm_pond.has_method("on_pond_splash"):
			hm_pond.call("on_pond_splash", true)
		if _koi_school != null:
			_koi_school.trigger_leap("pond", 3)

	if _splash_cooldown_fountain <= 0.0 and pp.y < _fountain_center.y + 2.4 and Vector2(pp.x - _fountain_center.x, pp.z - _fountain_center.z).length() < 3.4:
		_splash_cooldown_fountain = 1.4
		WaterSplashVFX.spawn_splash(self, _fountain_center, 0.95, false)
		pond_splash_triggered.emit(_fountain_center)
		var am_f := get_node_or_null("/root/AudioManager")
		if am_f != null and am_f.has_method("play_splash_plop"):
			am_f.call("play_splash_plop")
		var hm_fnt := get_node_or_null("/root/HapticsManager")
		if hm_fnt != null and hm_fnt.has_method("on_pond_splash"):
			hm_fnt.call("on_pond_splash", false)
		if _koi_school != null:
			_koi_school.trigger_leap("fountain", 2)

	# Updraft Thermal Lift
	if _updraft_cooldown <= 0.0 and is_airborne:
		for uc: Dictionary in _updraft_columns:
			var up_p: Vector3 = uc["pos"] as Vector3
			if pp.y >= up_p.y and pp.y <= up_p.y + 7.5 and Vector2(pp.x - up_p.x, pp.z - up_p.z).length() < 1.85:
				_updraft_cooldown = 0.45
				var cur_v: Vector3 = _player_pigeon.get("velocity") as Vector3
				cur_v.y = maxf(cur_v.y, 13.5)
				_player_pigeon.set("velocity", cur_v)
				break

	# Laundry & Bunting Slalom Gust Boost
	if _slalom_cooldown <= 0.0 and is_airborne:
		for sp: Vector3 in _slalom_centers:
			if Vector2(pp.x - sp.x, pp.z - sp.z).length() < 2.6 and absf(pp.y - sp.y) < 1.8:
				_slalom_cooldown = 3.0
				if _player_pigeon.has_method("trigger_wind_ring_boost"):
					_player_pigeon.call("trigger_wind_ring_boost")
				slalom_gust_triggered.emit(sp)
				break

	# Delivery Cart Gag
	if _cart_holder != null and _cart_gag_cooldown <= 0.0 and pp.distance_squared_to(_cart_holder.global_position) < 9.0:
		_cart_gag_cooldown = 4.5
		if _cart_bubble != null:
			_cart_bubble.visible = true
			var ctw: Tween = create_tween()
			ctw.tween_property(_cart_holder, "scale", Vector3(1.12, 0.86, 1.12), 0.12)
			ctw.tween_property(_cart_holder, "scale", Vector3.ONE, 0.24).set_trans(Tween.TRANS_BOUNCE)
			ctw.tween_interval(1.6)
			ctw.tween_callback(func() -> void:
				if is_instance_valid(_cart_bubble):
					_cart_bubble.visible = false
			)

	# Timed Gold Bonus Sky Ring
	if _bonus_ring != null:
		if _bonus_ring.visible:
			_bonus_ring.rotation.y += delta * 2.4
			_bonus_ring_timer -= delta
			if pp.distance_squared_to(_bonus_ring.global_position) < 5.76:
				_bonus_ring.visible = false
				_bonus_ring_spawn_cd = 20.0
				if _player_pigeon.has_method("trigger_wind_ring_boost"):
					_player_pigeon.call("trigger_wind_ring_boost")
				bonus_sky_ring_cleared.emit(_bonus_ring.global_position)
			elif _bonus_ring_timer <= 0.0:
				_bonus_ring.visible = false
				_bonus_ring_spawn_cd = 16.0
		else:
			_bonus_ring_spawn_cd -= delta
			if _bonus_ring_spawn_cd <= 0.0:
				var ring_spots: Array[Vector3] = [
					Vector3(8.0, 9.5, -24.0),
					Vector3(-14.0, 8.5, 11.0),
					Vector3(16.0, 10.0, -8.0),
				]
				_bonus_ring.global_position = ring_spots[_bonus_ring_idx % ring_spots.size()]
				_bonus_ring_idx += 1
				_bonus_ring_timer = 12.0
				_bonus_ring.visible = true

	if _title_diorama_root != null and _title_diorama_root.visible:
		_animate_title_diorama(delta)


func get_title_perch_pos() -> Vector3:
	return Vector3(1.18, 1.56, 4.95)


func set_title_diorama_active(active: bool) -> void:
	if _title_diorama_root != null:
		_title_diorama_root.visible = active
	if not active:
		_title_secret_timer = 0.0
		if _title_mayor_sparkle != null:
			_title_mayor_sparkle.visible = false
		if _title_sparkle != null:
			_title_sparkle.visible = false
		if _title_feather_sheet != null:
			_title_feather_sheet.visible = false


func trigger_title_secret_reaction() -> void:
	_title_secret_timer = 2.4
	if _title_mayor_sparkle != null:
		_title_mayor_sparkle.visible = true
	if _koi_school != null:
		_koi_school.trigger_leap("fountain", 2)
		WaterSplashVFX.spawn_splash(self, _fountain_center, 0.85, false)


func update_title_diorama_props(loop_t: float, sparkle_on: bool, feather_t: float) -> void:
	if _title_sparkle != null:
		_title_sparkle.visible = sparkle_on
		if sparkle_on:
			_title_sparkle.rotation.z += 0.08
			var sc: float = 0.85 + absf(sin(loop_t * 9.0)) * 0.45
			_title_sparkle.scale = Vector3(sc, sc, sc)
	if _title_feather_sheet != null:
		if feather_t >= 0.0 and feather_t <= 1.0:
			_title_feather_sheet.visible = true
			_title_feather_sheet.position = Vector3(lerpf(3.2, -3.4, feather_t), 2.55 + sin(feather_t * PI * 2.0) * 0.35, 6.2)
			_title_feather_sheet.rotation = Vector3(0.35, feather_t * 4.5, sin(feather_t * TAU * 1.5) * 0.45)
		else:
			_title_feather_sheet.visible = false
	for ki: int in range(_title_koi_props.size()):
		var k: Node3D = _title_koi_props[ki]
		var ph: float = fmod(loop_t * 0.72 + float(ki) * 0.48, 1.0)
		if ph < 0.35:
			var a: float = ph / 0.35
			k.visible = true
			k.position = _fountain_center + Vector3(cos(float(ki) * 2.1 + 0.6) * (1.2 + a * 0.6), 0.12 + sin(a * PI) * 0.95, sin(float(ki) * 2.1 + 0.6) * (1.2 + a * 0.4))
			k.rotation = Vector3(lerpf(-0.9, 0.9, a), float(ki) * 2.1, 0.0)
		else:
			k.visible = false


func _build_title_diorama_stage() -> void:
	_title_diorama_root = Node3D.new()
	_title_diorama_root.name = "TitleDiorama"
	_title_diorama_root.visible = false
	add_child(_title_diorama_root)

	# Sleek lower-right stone ledge (~13% screen height, never a huge 40% slab!)
	# Sits directly under HERO_PERCH_POS (1.18, 1.56, 4.95) on south side looking north at Town Hall & Clock Tower!
	var perch_center := Vector3(1.18, 1.56, 4.95)
	_add_box(_title_diorama_root, null, Vector3(1.18, 0.76, 4.95), Vector3(1.85, 1.44, 0.72), STONE_CURB_MAT, Vector3(0.0, -14.0, 0.0), false)
	_add_box(_title_diorama_root, null, Vector3(1.18, 1.50, 4.95), Vector3(2.05, 0.12, 0.86), STONE_CURB_MAT, Vector3(0.0, -14.0, 0.0), false)

	# Subtle warm rim light scoped strictly to the Hero Pigeon perch (Title-only figure-ground pop!)
	_title_rim_light = OmniLight3D.new()
	_title_rim_light.position = perch_center + Vector3(0.85, 1.25, -1.05)
	_title_rim_light.light_color = Color.html("#FFE8B0")
	_title_rim_light.light_energy = 1.65
	_title_rim_light.omni_range = 4.2
	_title_rim_light.shadow_enabled = false
	_title_diorama_root.add_child(_title_rim_light)

	# Crown glint 4-point sparkle beside hero's golden crown
	var sp_root := Node3D.new()
	sp_root.position = perch_center + Vector3(0.24, 0.88, -0.05)
	sp_root.visible = false
	var m_glint := _flat_mat("title_crown_glint", Color.html("#FFF7B2"), 0.25, Color.html("#FFE26A"), 2.2)
	_add_box(sp_root, null, Vector3.ZERO, Vector3(0.26, 0.05, 0.05), m_glint, Vector3.ZERO, false, false)
	_add_box(sp_root, null, Vector3.ZERO, Vector3(0.05, 0.26, 0.05), m_glint, Vector3.ZERO, false, false)
	_title_diorama_root.add_child(sp_root)
	_title_sparkle = sp_root

	# Foreground drifting golden feather / newspaper sheet for Beat 3 parallax
	var fs_mesh := BoxMesh.new()
	fs_mesh.size = Vector3(0.32, 0.02, 0.22)
	_title_feather_sheet = MeshInstance3D.new()
	_title_feather_sheet.mesh = fs_mesh
	_title_feather_sheet.material_override = _flat_mat("title_paper", Color.html("#FAF0D2"), 0.85)
	_title_feather_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_title_feather_sheet.visible = false
	_title_diorama_root.add_child(_title_feather_sheet)

	# Light edge dressing on the right edge of the sleek ledge: marigold pot, breadcrumbs & tiny magnifying note
	var m_pot := _flat_mat("title_terracotta", Color.html("#C4633E"), 0.86)
	var m_leaf := _surf_mat("leaf_a", 3, Color.html("#4B8442"), Color.html("#305D2C"), Vector2(5.0, 5.0), 0.88, 0.45)
	var m_marigold := _flat_mat("fl_marigold", Color.html("#E8B842"), 0.80)
	_add_box(_title_diorama_root, null, Vector3(1.88, 1.66, 4.92), Vector3(0.28, 0.20, 0.28), m_pot, Vector3(0.0, 12.0, 0.0), false)
	_add_box(_title_diorama_root, null, Vector3(1.88, 1.80, 4.92), Vector3(0.26, 0.12, 0.26), m_leaf, Vector3.ZERO, false, false)
	_add_box(_title_diorama_root, null, Vector3(1.84, 1.89, 4.90), Vector3(0.11, 0.10, 0.11), m_marigold, Vector3.ZERO, false, false)
	_add_box(_title_diorama_root, null, Vector3(1.94, 1.88, 4.96), Vector3(0.09, 0.09, 0.09), m_marigold, Vector3.ZERO, false, false)
	# Small note + breadcrumbs on left edge of ledge
	_add_box(_title_diorama_root, null, Vector3(0.56, 1.57, 4.98), Vector3(0.28, 0.02, 0.20), _flat_mat("title_env", Color.html("#FAF0D6"), 0.85), Vector3(0.0, 18.0, 0.0), false, false)
	_add_box(_title_diorama_root, null, Vector3(0.56, 1.59, 4.98), Vector3(0.06, 0.02, 0.06), _flat_mat("title_wax", Color.html("#C92A32"), 0.65), Vector3.ZERO, false, false)
	var m_crumb := _flat_mat("title_crumb", Color.html("#DE9C4A"), 0.90)
	for cp: Vector3 in [Vector3(0.76, 1.58, 5.02), Vector3(0.84, 1.58, 5.10), Vector3(0.92, 1.58, 4.96)]:
		_add_box(_title_diorama_root, null, cp, Vector3(0.045, 0.035, 0.04), m_crumb, Vector3.ZERO, false, false)

	# 2 leaping orange Japanese Koi in the Central Fountain midground!
	var koi_sc: PackedScene = load("res://assets/models/props/japanese_koi_orange.glb") as PackedScene
	if koi_sc != null:
		for ki: int in range(2):
			var k := koi_sc.instantiate() as Node3D
			k.scale = Vector3(0.82, 0.82, 0.82)
			k.visible = false
			_title_diorama_root.add_child(k)
			_title_koi_props.append(k)

	# Background Comedy Theatre (clean open plaza midground facing camera, ZERO whistles!)
	# 1) Mayor peeking nervously sideways from behind left plaza stone pier patting his cheek/mask!
	_title_mayor_home = Vector3(-5.8, 0.0, -18.5)
	var m_sc: PackedScene = load("res://assets/models/characters/mayor_vip.glb") as PackedScene
	if m_sc != null:
		var m_node := m_sc.instantiate() as Node3D
		m_node.position = _title_mayor_home
		m_node.rotation.y = deg_to_rad(158.0)
		_title_diorama_root.add_child(m_node)
		_title_mayor_node = m_node
		var sp_mesh := SphereMesh.new()
		sp_mesh.radius = 0.24
		sp_mesh.height = 0.48
		var sp_mat := StandardMaterial3D.new()
		sp_mat.albedo_color = Color.html("#72E5A8")
		sp_mat.emission_enabled = true
		sp_mat.emission = Color.html("#5AD496")
		sp_mat.emission_energy_multiplier = 1.6
		var sp := MeshInstance3D.new()
		sp.mesh = sp_mesh
		sp.material_override = sp_mat
		sp.position = Vector3(0.18, 1.52, -0.22)
		sp.visible = false
		m_node.add_child(sp)
		_title_mayor_sparkle = sp

	# 2) Officer standing cleanly in right midground peering through BACKWARD binoculars!
	var off_sc: PackedScene = load("res://assets/models/characters/citizen_officer.glb") as PackedScene
	if off_sc != null:
		var onode := off_sc.instantiate() as Node3D
		onode.position = Vector3(5.4, 0.0, -12.5)
		onode.rotation.y = deg_to_rad(195.0)
		_title_diorama_root.add_child(onode)
		_title_officer_node = onode
		if ResourceLoader.exists("res://assets/models/props/brass_binoculars.glb"):
			var b_sc: PackedScene = load("res://assets/models/props/brass_binoculars.glb") as PackedScene
			if b_sc != null:
				var bin := b_sc.instantiate() as Node3D
				bin.position = Vector3(0.0, 1.52, -0.34)
				bin.rotation.y = PI
				onode.add_child(bin)

	# 3) Baker waving happily in open courtyard midground + 2 street pigeons pecking near fountain rim
	var bk_sc: PackedScene = load("res://assets/models/characters/citizen_baker.glb") as PackedScene
	if bk_sc != null:
		var bnode := bk_sc.instantiate() as Node3D
		bnode.position = Vector3(-6.8, 0.0, -11.5)
		bnode.rotation.y = deg_to_rad(152.0)
		_title_diorama_root.add_child(bnode)
		_title_baker_node = bnode

	for spi: int in range(2):
		var sp_g := STREET_PIGEON_SCENE.instantiate() as Node3D
		if sp_g != null:
			sp_g.position = Vector3(-2.6 + float(spi) * 0.72, 0.02, -4.8 - float(spi) * 0.35)
			sp_g.rotation.y = deg_to_rad(140.0 + float(spi) * 45.0)
			sp_g.scale = Vector3(1.12, 1.12, 1.12)
			_title_diorama_root.add_child(sp_g)
			_title_street_pigeons.append(sp_g)

	# 4) Gently drifting flower petals
	var p_mesh := BoxMesh.new()
	p_mesh.size = Vector3(0.11, 0.02, 0.14)
	var m_petal := _flat_mat("title_petal", Color.html("#F7A9B8"), 0.80)
	for pi: int in range(10):
		var pm := MeshInstance3D.new()
		pm.mesh = p_mesh
		pm.material_override = m_petal
		pm.position = Vector3(-4.0 + float(pi % 5) * 2.2, 2.8 + float(pi) * 0.25, -4.0 - float(pi) * 1.4)
		pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_title_diorama_root.add_child(pm)
		_title_petals.append(pm)


func _animate_title_diorama(delta: float) -> void:
	if _title_secret_timer > 0.0:
		_title_secret_timer = maxf(0.0, _title_secret_timer - delta)
		if _title_secret_timer <= 0.0 and _title_mayor_sparkle != null:
			_title_mayor_sparkle.visible = false
	if _title_mayor_node != null:
		var duck_y: float = -0.55 if _title_secret_timer > 0.0 else 0.0
		_title_mayor_node.position.y = lerpf(_title_mayor_node.position.y, _title_mayor_home.y + duck_y, minf(1.0, delta * 9.0))
		_title_mayor_node.position.x = _title_mayor_home.x + sin(_anim_time * 1.6) * 0.42
		_title_mayor_node.rotation.z = sin(_anim_time * 5.0) * 0.06
	if _title_officer_node != null:
		_title_officer_node.rotation.y = deg_to_rad(195.0) + sin(_anim_time * 1.2) * 0.42
	if _title_baker_node != null:
		_title_baker_node.rotation.z = sin(_anim_time * 2.8) * 0.09
	for i: int in range(_title_street_pigeons.size()):
		var pg: Node3D = _title_street_pigeons[i]
		pg.rotation.x = maxf(0.0, sin(_anim_time * 4.0 + float(i) * 2.1)) * 0.38
	for j: int in range(_title_petals.size()):
		var pt: MeshInstance3D = _title_petals[j]
		pt.position.y -= delta * 0.55
		pt.position.x += sin(_anim_time * 1.4 + float(j)) * delta * 0.45
		pt.rotation.y += delta * 1.8
		if pt.position.y < 0.25:
			pt.position.y = 4.6
