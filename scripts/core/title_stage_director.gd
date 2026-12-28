class_name TitleStageDirector
extends Node3D

# 10-Second Rotating Miniature Comedy Theater ("The Mischief Reel"):
# - 4-quadrant sculpted Toy Planetoid (Q1 Old Town, Q2 Airport, Q3 Alpine, Q4 Harbor)
# - 6 x 10.0s choreographed skits driven by TitleReelDirector (zero async await coroutines)
# - Compatibility / OpenGL 3.3 safe (: source_color shaders, matte ~0.85 terrain, <= 3 lights, key <= 0.85)
# - Interactive click-to-poke Hero Pigeon, rubber-bounce Planetoid, orbiting planes, & 6-dot reel bar

const IRIS_DUR: float = 0.72
const PLANET_POS: Vector3 = Vector3(1.62, -0.45, 0.0)
const PLANET_RADIUS: float = 1.65
const HERO_SCALE: float = 1.48
const HERO_WORLD_POS: Vector3 = Vector3(1.62, PLANET_POS.y + PLANET_RADIUS, 0.0)
const HERO_FACE_YAW_DEG: float = 144.0

const CAM_BASE_POS: Vector3 = Vector3(-0.35, 1.35, 7.65)
const CAM_LOOK_BASE: Vector3 = Vector3(0.45, 0.55, 0.0)
const CLICK_COOLDOWN_SEC: float = 0.35

const BUBBLE_SCENE: PackedScene = preload("res://scenes/world/ComicBubble3D.tscn")
const SKY_SHADER: Shader = preload("res://shaders/title_sky_backdrop.gdshader")
const TOON_OUTLINE: Shader = preload("res://shaders/toon_outline.gdshader")

const PLANET_SURFACE_SHADER_CODE: String = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 ocean_deep : source_color = vec3(0.082, 0.420, 0.541);    // #156B8A
uniform vec3 ocean_shallow : source_color = vec3(0.184, 0.635, 0.757); // #2FA2C1
uniform vec3 coast_cream : source_color = vec3(0.949, 0.898, 0.788);   // #F2E5C9

uniform vec3 q1_meadow : source_color = vec3(0.404, 0.620, 0.349);     // Q1 Old Town rich Tuscan green
uniform vec3 q1_stone : source_color = vec3(0.843, 0.776, 0.643);      // Q1 cobble pad
uniform vec3 q2_tarmac : source_color = vec3(0.294, 0.333, 0.388);     // Q2 Airport slate tarmac
uniform vec3 q2_apron : source_color = vec3(0.784, 0.749, 0.659);      // Q2 Airport terminal apron
uniform vec3 q3_snow : source_color = vec3(0.745, 0.831, 0.922);       // Q3 Alpine glare-free snow
uniform vec3 q3_rock : source_color = vec3(0.549, 0.510, 0.459);       // Q3 Alpine stone strip
uniform vec3 q4_harbor : source_color = vec3(0.094, 0.294, 0.388);     // Q4 Harbor deep cove
uniform vec3 q4_pier : source_color = vec3(0.482, 0.392, 0.314);       // Q4 Harbor cedar boards

varying float v_elev;
varying vec3 v_local_n;

float lobe(vec3 p, vec3 c, float r) {
	float d = dot(p, normalize(c));
	return smoothstep(1.0 - r, 1.0 - r * 0.42, d);
}

void vertex() {
	vec3 n = normalize(VERTEX);
	v_local_n = n;
	float wob = 0.025 * sin(n.x * 8.0 + n.z * 5.0) + 0.020 * cos(n.y * 7.5 - n.x * 5.5);
	// Keep North Pole cleanly ocean so Hero Pigeon + shadow stay crisp with zero clipping
	float pole_clear = smoothstep(0.86, 0.70, n.y);

	float m1 = lobe(n, vec3(0.0, 0.36, 0.93), 0.36);
	float m2 = lobe(n, vec3(0.93, 0.36, 0.0), 0.36);
	float m3 = lobe(n, vec3(0.0, 0.36, -0.93), 0.36);
	float m4 = lobe(n, vec3(-0.93, 0.36, 0.0), 0.36);
	float m_south = lobe(n, vec3(0.25, -0.78, 0.55), 0.30);

	float raw_h = max(max(m1, m2), max(max(m3, m4), m_south));
	float elev = clamp((raw_h + wob) * pole_clear, 0.0, 1.0);
	v_elev = elev;

	float coast_step = smoothstep(0.25, 0.42, elev);
	float land_step = smoothstep(0.46, 0.68, elev);
	VERTEX += n * (coast_step * 0.022 + land_step * 0.036);
}

void fragment() {
	vec3 n = normalize(v_local_n);
	float shallow_mask = smoothstep(0.10, 0.32, v_elev);
	float coast_mask = smoothstep(0.25, 0.42, v_elev);
	float land_mask = smoothstep(0.46, 0.64, v_elev);

	// Smoothly determine quadrant weights in XZ plane (+Z=Q1, +X=Q2, -Z=Q3, -X=Q4)
	float w1 = smoothstep(0.15, 0.65, n.z);
	float w2 = smoothstep(0.15, 0.65, n.x);
	float w3 = smoothstep(0.15, 0.65, -n.z);
	float w4 = smoothstep(0.15, 0.65, -n.x);
	float w_sum = max(0.001, w1 + w2 + w3 + w4);

	float q1_c = smoothstep(0.76, 0.90, dot(n, normalize(vec3(-0.08, 0.30, 0.95))));
	vec3 c1 = mix(q1_meadow, q1_stone, q1_c * 0.85);

	float q2_c = smoothstep(0.58, 0.82, dot(n, normalize(vec3(0.92, 0.34, 0.12))));
	vec3 c2 = mix(q2_apron, q2_tarmac, q2_c);

	float q3_c = smoothstep(0.62, 0.85, dot(n, normalize(vec3(0.08, 0.36, -0.92))));
	vec3 c3 = mix(q3_snow, q3_rock, q3_c * 0.55);

	float q4_c = smoothstep(0.58, 0.80, dot(n, normalize(vec3(-0.92, 0.34, -0.05))));
	vec3 c4 = mix(q4_harbor, q4_pier, q4_c * 0.90);

	vec3 q_col = (c1 * w1 + c2 * w2 + c3 * w3 + c4 * w4) / w_sum;
	float is_harbor_water = (w4 / w_sum) * (1.0 - q4_c);

	vec3 ocean_col = mix(ocean_deep, ocean_shallow, shallow_mask * 0.82);
	ocean_col = mix(ocean_col, q4_harbor, is_harbor_water * 0.55);

	vec3 coast_col = mix(coast_cream, q4_pier, is_harbor_water * 0.65);
	vec3 col = mix(ocean_col, coast_col, coast_mask);
	col = mix(col, q_col, land_mask);

	ALBEDO = col;
	float land_rough = mix(0.86, 0.32, is_harbor_water * land_mask);
	ROUGHNESS = mix(0.28, land_rough, coast_mask);
	SPECULAR = mix(0.52, mix(0.14, 0.45, is_harbor_water), coast_mask);
}
"""

const CONTACT_SHADOW_SHADER_CODE: String = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform vec3 shadow_color : source_color = vec3(0.039, 0.145, 0.220);

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float d = length(p);
	float a = (1.0 - smoothstep(0.22, 0.96, d)) * 0.54;
	ALBEDO = shadow_color;
	ALPHA = a;
}
"""

const CLOUD_SHADER_CODE: String = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 top_color : source_color = vec3(1.0, 0.973, 0.933);
uniform vec3 bottom_color : source_color = vec3(0.714, 0.780, 0.910);

void fragment() {
	float h = clamp(NORMAL.y * 0.5 + 0.5, 0.0, 1.0);
	ALBEDO = mix(bottom_color, top_color, smoothstep(0.12, 0.85, h));
	ROUGHNESS = 0.90;
	SPECULAR = 0.08;
}
"""

var _cam: Camera3D = null
var _iris_rect: ColorRect = null
var _iris_mat: ShaderMaterial = null
var _sky_mat: ShaderMaterial = null
var _warm_key: DirectionalLight3D = null
var _cool_fill: DirectionalLight3D = null
var _golden_rim: SpotLight3D = null
var _reel: TitleReelDirector = null
var _title_overlay: TitleOverlay = null

var _planet_root: Node3D = null
var _pigeon: PlayerPigeon = null
var _pigeon_crown: Node3D = null
var _crown_base_rot: Vector3 = Vector3.ZERO
var _foot_l: Node3D = null
var _foot_r: Node3D = null
var _foot_l_base: Vector3 = Vector3.ZERO
var _foot_r_base: Vector3 = Vector3.ZERO
var _wing_l: Node3D = null
var _wing_l_base_rot: Vector3 = Vector3.ZERO
var _wing_r: Node3D = null
var _wing_r_base_rot: Vector3 = Vector3.ZERO
var _scarf_tail_root: Node3D = null
var _scarf_tail_seg2: Node3D = null

var _clouds_near: Array[Node3D] = []
var _clouds_far: Array[Node3D] = []
var _wind_ribbons: Array[MeshInstance3D] = []
var _orbit_follows: Array[PathFollow3D] = []
var _orbit_speeds: PackedFloat32Array = PackedFloat32Array([0.15, -0.11])
var _orbit_planes: Array[Node3D] = []

# Quadrant animated diorama parts
var _q1_windmill_blades: Node3D = null
var _q2_radar_dish: Node3D = null
var _q3_gondola: Node3D = null
var _q3_wire_start: Vector3 = Vector3.ZERO
var _q3_wire_end: Vector3 = Vector3.ZERO
var _q4_ship: Node3D = null
var _q4_ship_base_pos: Vector3 = Vector3.ZERO
var _q4_pearl_gleam: Node3D = null

# Night celestials (moon + twinkling stars)
var _moon_node: Node3D = null
var _moon_mat: StandardMaterial3D = null
var _star_mats: Array[StandardMaterial3D] = []
var _star_nodes: Array[MeshInstance3D] = []
var _night_alpha: float = 0.0

# Skit 0..5 animated props (no awaits — purely _process + killable Tweens!)
var _skit0_group: Node3D = null
var _skit0_letter: Node3D = null
var _skit0_officer: Node3D = null
var _skit0_baker: Node3D = null
var _skit0_whistle_ring: MeshInstance3D = null
var _skit1_group: Node3D = null
var _skit1_jet: Node3D = null
var _skit1_contrails: Array[MeshInstance3D] = []
var _skit1_suitcase: Node3D = null
var _skit2_group: Node3D = null
var _skit2_cheese: Node3D = null
var _skit2_villagers: Array[Node3D] = []
var _skit2_snowflakes: Array[MeshInstance3D] = []
var _skit3_group: Node3D = null
var _skit3_parrot: Node3D = null
var _skit3_eye_glint: Node3D = null
var _skit4_group: Node3D = null
var _skit4_papers: Array[Node3D] = []
var _flash_rect: ColorRect = null
var _flash_alpha: float = 0.0
var _skit5_group: Node3D = null
var _skit5_helpers: Array[Node3D] = []
var _skit5_drop_env: Node3D = null

# Shared VFX & interactive poke props
var _sweatdrop: Node3D = null
var _star_pop: Node3D = null
var _sparkle_dots: Array[MeshInstance3D] = []
var _poke_letter: Node3D = null
var _poke_letter_t: float = -1.0
var _click_bubble: ComicBubble3D = null

var _spin_tween: Tween = null
var _sky_tween: Tween = null
var _active_tweens: Array[Tween] = []

var _time_t: float = 0.0
var _iris_t: float = 0.0
var _iris_active: bool = true
var _parallax_cur: Vector2 = Vector2.ZERO
var _planet_turbo_boost: float = 0.0
var _planet_bounce_scale: float = 1.0
var _hover_react_t: float = 0.0
var _dest_glance_t: float = 0.0
var _hovered_id: String = ""
var _last_click_msec: int = -1000
var _manual_wardrobe_preview_t: float = 0.0

# Skit-driven pigeon channels
var _planet_target_yaw: float = deg_to_rad(-12.0)
var _cam_roll_rad: float = 0.0
var _cam_zoom: float = 0.0
var _anim_trot_gain: float = 1.0
var _anim_hop_y: float = 0.0
var _anim_body_yaw: float = HERO_FACE_YAW_DEG
var _anim_head_yaw: float = 0.0
var _anim_head_tilt: float = 0.0
var _anim_brow_sq: float = 0.22
var _anim_crown_z: float = 0.0
var _anim_crown_spin: float = 0.0
var _anim_wing_wave_r: float = 0.0
var _anim_wing_wave_l: float = 0.0
var _scarf_wind_gain: float = 1.0
var _cur_skit_idx: int = 0
var _cur_skit_t: float = 0.0
var _s5_bonked: bool = false
var _s4_last_flash_slot: int = -1


func _ready() -> void:
	_cam = get_node_or_null("TitleStageCamera") as Camera3D
	_iris_rect = get_node_or_null("IrisLayer/IrisRect") as ColorRect
	_warm_key = get_node_or_null("WarmKeyLight") as DirectionalLight3D
	_cool_fill = get_node_or_null("CoolFillLight") as DirectionalLight3D
	_golden_rim = get_node_or_null("GoldenRimLight") as SpotLight3D
	_reel = get_node_or_null("TitleReelDirector") as TitleReelDirector
	if _iris_rect != null and _iris_rect.material is ShaderMaterial:
		_iris_mat = _iris_rect.material as ShaderMaterial

	_build_sky_dome_and_clouds()
	_build_moon_and_stars()
	_build_wind_ribbons()
	_build_toy_planetoid()
	_build_orbital_trails_and_planes()
	_build_skit_props_and_fx()
	_spawn_clean_hero_pigeon()

	if _cam != null:
		_cam.fov = 40.0
		_cam.current = true
		_cam.position = CAM_BASE_POS
		_cam.look_at(CAM_LOOK_BASE, Vector3.UP)
		_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	start_iris_sweep(false)
	_connect_reel_and_overlay()


func _connect_reel_and_overlay() -> void:
	if _title_overlay == null and get_parent() != null:
		_title_overlay = get_parent().get_node_or_null("TitleOverlay") as TitleOverlay
	if _title_overlay != null and _title_overlay.has_signal("reel_dot_selected"):
		if not _title_overlay.reel_dot_selected.is_connected(_on_reel_dot_selected):
			_title_overlay.reel_dot_selected.connect(_on_reel_dot_selected)
	if _reel != null:
		if not _reel.skit_changed.is_connected(_on_reel_skit_changed):
			_reel.skit_changed.connect(_on_reel_skit_changed)
		if not _reel.skit_progress.is_connected(_on_reel_progress):
			_reel.skit_progress.connect(_on_reel_progress)
		_on_reel_skit_changed(_reel.get_current_skit_index(), _reel.get_current_skit(), true)


func bind_title_overlay(overlay: TitleOverlay) -> void:
	_title_overlay = overlay
	if _title_overlay != null and _title_overlay.has_signal("reel_dot_selected"):
		if not _title_overlay.reel_dot_selected.is_connected(_on_reel_dot_selected):
			_title_overlay.reel_dot_selected.connect(_on_reel_dot_selected)
	if _reel != null and _title_overlay != null:
		var sk: Dictionary = _reel.get_current_skit()
		_title_overlay.set_reel_tagline(String(sk.get("tagline", "")), true)
		_title_overlay.set_reel_mood_label(String(sk.get("mood", "Golden Morning")))
		_title_overlay.update_reel_progress(_reel.get_current_skit_index(), 0.0)


func _on_reel_dot_selected(skit_idx: int) -> void:
	if _reel != null:
		_reel.jump_to_skit(skit_idx, false)


func get_reel_director() -> TitleReelDirector:
	return _reel


func preview_saved_wardrobe() -> void:
	_manual_wardrobe_preview_t = 6.0
	if _pigeon != null:
		_pigeon.sync_cosmetic_from_save()


func apply_mood_palette(twilight_on: bool) -> void:
	# Clicking Mood cycles cleanly to next cinematic mood or adjusts brightness gently
	if _reel != null:
		var next_idx: int = (_reel.get_current_skit_index() + (1 if not twilight_on else 3)) % _reel.get_skit_count()
		_reel.jump_to_skit(next_idx, false)


func start_iris_sweep(_play_audio: bool = false) -> void:
	_iris_t = 0.0
	_iris_active = true
	if _iris_rect != null:
		_iris_rect.visible = true
	_update_iris_shader(0.0)


func trigger_play_hover_react() -> void:
	_hover_react_t = 0.65
	if _pigeon != null:
		_pigeon.trigger_cinematic_blink()


func trigger_destinations_glance() -> void:
	_dest_glance_t = 0.85


func trigger_secret_gag() -> void:
	_trigger_crown_boop_pop()


func _mat(col: Color, rough: float = 0.85, metal: float = 0.0, outline: bool = false, emit: Color = Color.BLACK, emit_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	if outline and TOON_OUTLINE != null:
		var om := ShaderMaterial.new()
		om.shader = TOON_OUTLINE
		m.next_pass = om
	return m


func _track_tween(tw: Tween) -> Tween:
	_active_tweens.append(tw)
	return tw


func _kill_all_tweens() -> void:
	if _spin_tween != null and _spin_tween.is_valid():
		_spin_tween.kill()
	_spin_tween = null
	if _sky_tween != null and _sky_tween.is_valid():
		_sky_tween.kill()
	_sky_tween = null
	for tw: Tween in _active_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_active_tweens.clear()


func _build_sky_dome_and_clouds() -> void:
	var dome := MeshInstance3D.new()
	dome.name = "SunlitSkyDome"
	var sm := SphereMesh.new()
	sm.radius = 60.0
	sm.height = 120.0
	sm.radial_segments = 36
	sm.rings = 18
	dome.mesh = sm
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = SKY_SHADER
	dome.material_override = _sky_mat
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dome)

	var cloud_sh := Shader.new()
	cloud_sh.code = CLOUD_SHADER_CODE
	var cloud_mat := ShaderMaterial.new()
	cloud_mat.shader = cloud_sh

	var near_spots: Array[Vector3] = [
		Vector3(-4.6, -1.8, -6.2),
		Vector3(-0.2, -2.5, -5.8),
		Vector3(4.8, -1.9, -6.0),
		Vector3(2.4, -2.8, -4.8),
	]
	for i: int in range(near_spots.size()):
		var cl := _make_puffy_cloud(cloud_mat, 0.90 + float(i % 2) * 0.16, i)
		cl.position = near_spots[i]
		add_child(cl)
		_clouds_near.append(cl)

	var far_spots: Array[Vector3] = [
		Vector3(-8.2, 1.4, -14.5),
		Vector3(-2.8, -1.2, -16.0),
		Vector3(4.6, 1.8, -15.2),
		Vector3(9.4, -1.4, -13.8),
	]
	for j: int in range(far_spots.size()):
		var cl2 := _make_puffy_cloud(cloud_mat, 1.35 + float(j % 2) * 0.22, j + 10)
		cl2.position = far_spots[j]
		add_child(cl2)
		_clouds_far.append(cl2)


func _make_puffy_cloud(mat: Material, sc: float, seed_idx: int) -> Node3D:
	var cl := Node3D.new()
	var puff_layout: Array = [
		[Vector3(0.0, 0.26, 0.0), Vector3(0.68, 0.56, 0.54)],
		[Vector3(-0.56, 0.06, 0.08), Vector3(0.54, 0.44, 0.46)],
		[Vector3(0.58, 0.08, -0.06), Vector3(0.56, 0.46, 0.48)],
		[Vector3(-0.98, -0.10, -0.04), Vector3(0.38, 0.30, 0.36)],
		[Vector3(1.02, -0.08, 0.05), Vector3(0.40, 0.32, 0.36)],
		[Vector3(0.18, -0.12, 0.22), Vector3(0.52, 0.34, 0.42)],
	]
	for k: int in range(puff_layout.size()):
		var entry: Array = puff_layout[k]
		var pm := SphereMesh.new()
		pm.radius = 1.0
		pm.height = 2.0
		pm.radial_segments = 14
		pm.rings = 8
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = mat
		mi.position = (entry[0] as Vector3) * sc + Vector3(0.0, sin(float(seed_idx + k) * 1.7) * 0.05 * sc, 0.0)
		mi.scale = (entry[1] as Vector3) * sc
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cl.add_child(mi)
	return cl


func _build_moon_and_stars() -> void:
	_moon_node = Node3D.new()
	_moon_node.name = "CrescentMoon"
	_moon_node.position = Vector3(5.6, 3.6, -18.0)
	_moon_mat = StandardMaterial3D.new()
	_moon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_moon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_moon_mat.albedo_color = Color(1.0, 0.96, 0.80, 0.0)
	# Stylized crescent silhouette formed cleanly from two overlapping discs facing camera
	var arc_pts := 8
	for i: int in range(arc_pts):
		var a: float = lerpf(-0.9, 2.2, float(i) / float(arc_pts - 1))
		var orb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.26 * (1.0 - absf(float(i) - 3.5) / 4.4) + 0.07
		sm.height = sm.radius * 2.0
		orb.mesh = sm
		orb.material_override = _moon_mat
		orb.position = Vector3(cos(a) * 0.56, sin(a) * 0.56, 0.0)
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_moon_node.add_child(orb)
	_moon_node.visible = false
	add_child(_moon_node)

	var star_positions: Array[Vector3] = [
		Vector3(-4.2, 3.8, -20.0), Vector3(-1.4, 4.1, -21.0), Vector3(0.6, 3.4, -19.5),
		Vector3(2.8, 4.0, -21.5), Vector3(4.2, 2.9, -20.0), Vector3(6.8, 2.2, -19.0),
		Vector3(7.4, 4.1, -20.5), Vector3(-2.6, 2.6, -19.0), Vector3(1.8, 2.5, -20.0),
		Vector3(3.4, 1.8, -19.0), Vector3(6.2, 1.1, -18.5), Vector3(-5.8, 2.9, -20.0),
	]
	for si: int in range(star_positions.size()):
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.albedo_color = Color(1.0, 0.97, 0.86, 0.0)
		var st := MeshInstance3D.new()
		var qm := BoxMesh.new()
		qm.size = Vector3(0.11, 0.11, 0.02)
		st.mesh = qm
		st.material_override = smat
		st.position = star_positions[si]
		st.rotation_degrees = Vector3(0.0, 0.0, 45.0)
		st.visible = false
		st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(st)
		_star_nodes.append(st)
		_star_mats.append(smat)


func _build_wind_ribbons() -> void:
	var wmat := StandardMaterial3D.new()
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.albedo_color = Color(1.0, 0.98, 0.92, 0.34)
	for wi: int in range(3):
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.45 + float(wi) * 0.35, 0.026, 0.02)
		mi.mesh = bm
		mi.material_override = wmat
		mi.position = Vector3(-5.0 + float(wi) * 4.2, 1.45 + float(wi) * 0.65, -2.5 - float(wi) * 1.4)
		mi.rotation_degrees = Vector3(0.0, 0.0, -3.5)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_wind_ribbons.append(mi)


func _align_to_normal(n: Vector3) -> Basis:
	var up: Vector3 = n.normalized()
	var ref: Vector3 = Vector3.RIGHT if absf(up.y) > 0.92 else Vector3.UP
	var right: Vector3 = ref.cross(up).normalized()
	var fwd: Vector3 = up.cross(right).normalized()
	return Basis(right, up, fwd)


func _sphere_dir(lat_deg: float, lon_deg: float) -> Vector3:
	var lat: float = deg_to_rad(lat_deg)
	var lon: float = deg_to_rad(lon_deg)
	return Vector3(cos(lat) * sin(lon), sin(lat), cos(lat) * cos(lon)).normalized()


func _plant_on_planet(node: Node3D, lat_deg: float, lon_deg: float, radial_off: float = 0.036, extra_yaw_deg: float = 0.0) -> void:
	var n: Vector3 = _sphere_dir(lat_deg, lon_deg)
	var b: Basis = _align_to_normal(n).rotated(n, deg_to_rad(extra_yaw_deg))
	node.transform = Transform3D(b, n * (PLANET_RADIUS + radial_off))
	_planet_root.add_child(node)


func _build_toy_planetoid() -> void:
	_planet_root = Node3D.new()
	_planet_root.name = "PlanetRoot"
	_planet_root.position = PLANET_POS
	add_child(_planet_root)

	var planet_sh := Shader.new()
	planet_sh.code = PLANET_SURFACE_SHADER_CODE
	var planet_mat := ShaderMaterial.new()
	planet_mat.shader = planet_sh
	var ocean_mi := MeshInstance3D.new()
	ocean_mi.name = "OceanCore"
	var osm := SphereMesh.new()
	osm.radius = PLANET_RADIUS
	osm.height = PLANET_RADIUS * 2.0
	osm.radial_segments = 72
	osm.rings = 48
	ocean_mi.mesh = osm
	ocean_mi.material_override = planet_mat
	_planet_root.add_child(ocean_mi)

	# Contact shadow beneath Hero Pigeon's yellow feet on north pole
	var sh_shader := Shader.new()
	sh_shader.code = CONTACT_SHADOW_SHADER_CODE
	var sh_mat := ShaderMaterial.new()
	sh_mat.shader = sh_shader
	var shadow_disc := MeshInstance3D.new()
	shadow_disc.name = "PoleContactShadow"
	var sdm := PlaneMesh.new()
	sdm.size = Vector2(0.98, 0.98)
	shadow_disc.mesh = sdm
	shadow_disc.material_override = sh_mat
	shadow_disc.position = Vector3(PLANET_POS.x, PLANET_POS.y + PLANET_RADIUS + 0.012, PLANET_POS.z)
	shadow_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow_disc)

	_build_q1_old_town()
	_build_q2_airport()
	_build_q3_alpine()
	_build_q4_harbor()


func _make_mini_house(wall_col: Color, roof_col: Color, w: float, h: float, d: float) -> Node3D:
	var root := Node3D.new()
	var m_wall := _mat(wall_col, 0.85, 0.0, true)
	var m_roof := _mat(roof_col, 0.82, 0.0, true)
	var m_win := _mat(Color.html("#1F2B3D"), 0.45)
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, h, d)
	body.mesh = bm
	body.material_override = m_wall
	body.position = Vector3(0.0, h * 0.5, 0.0)
	root.add_child(body)
	var roof := MeshInstance3D.new()
	var rm := PrismMesh.new()
	rm.size = Vector3(w * 1.14, h * 0.68, d * 1.12)
	roof.mesh = rm
	roof.material_override = m_roof
	roof.position = Vector3(0.0, h + h * 0.34, 0.0)
	root.add_child(roof)
	for wx: float in [-w * 0.24, w * 0.24]:
		var win := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(w * 0.20, h * 0.28, 0.02)
		win.mesh = wm
		win.material_override = m_win
		win.position = Vector3(wx, h * 0.56, d * 0.5 + 0.008)
		root.add_child(win)
	return root


func _build_q1_old_town() -> void:
	# 3 terracotta-roofed houses + spinning hilltop windmill + blue fountain + festival bunting
	_plant_on_planet(_make_mini_house(Color.html("#F7EEDB"), Color.html("#CA5A42"), 0.22, 0.17, 0.18), 26.0, -14.0, 0.038, 18.0)
	_plant_on_planet(_make_mini_house(Color.html("#F2DFC2"), Color.html("#B94832"), 0.20, 0.20, 0.18), 18.0, 14.0, 0.038, -22.0)
	_plant_on_planet(_make_mini_house(Color.html("#E6ECE6"), Color.html("#D06848"), 0.18, 0.15, 0.16), 30.0, 8.0, 0.038, 5.0)

	# Spinning tiny hilltop windmill
	var wm_root := Node3D.new()
	var m_stone := _mat(Color.html("#E6DFD1"), 0.86, 0.0, true)
	var m_cap := _mat(Color.html("#C2553E"), 0.82, 0.0, true)
	var m_sail := _mat(Color.html("#FFF8E8"), 0.82)
	var tower := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.075
	tm.bottom_radius = 0.115
	tm.height = 0.34
	tm.radial_segments = 10
	tower.mesh = tm
	tower.material_override = m_stone
	tower.position = Vector3(0.0, 0.17, 0.0)
	wm_root.add_child(tower)
	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.01
	cm.bottom_radius = 0.095
	cm.height = 0.12
	cm.radial_segments = 10
	cap.mesh = cm
	cap.material_override = m_cap
	cap.position = Vector3(0.0, 0.40, 0.0)
	wm_root.add_child(cap)
	_q1_windmill_blades = Node3D.new()
	_q1_windmill_blades.position = Vector3(0.0, 0.28, 0.095)
	for bi: int in range(4):
		var blade := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.045, 0.24, 0.012)
		blade.mesh = bm
		blade.material_override = m_sail
		blade.rotation.z = float(bi) * PI * 0.5
		var off: Vector3 = Vector3(0.0, 0.13, 0.0).rotated(Vector3.BACK, float(bi) * PI * 0.5)
		blade.position = off
		_q1_windmill_blades.add_child(blade)
	wm_root.add_child(_q1_windmill_blades)
	_plant_on_planet(wm_root, 34.0, -24.0, 0.04, 24.0)

	# Mini blue fountain
	var f_root := Node3D.new()
	var f_rim := MeshInstance3D.new()
	var frm := CylinderMesh.new()
	frm.top_radius = 0.16
	frm.bottom_radius = 0.17
	frm.height = 0.055
	frm.radial_segments = 12
	f_rim.mesh = frm
	f_rim.material_override = _mat(Color.html("#D6CBB8"), 0.85, 0.0, true)
	f_rim.position = Vector3(0.0, 0.025, 0.0)
	f_root.add_child(f_rim)
	var f_water := MeshInstance3D.new()
	var fwm := CylinderMesh.new()
	fwm.top_radius = 0.135
	fwm.bottom_radius = 0.135
	fwm.height = 0.062
	f_water.mesh = fwm
	f_water.material_override = _mat(Color.html("#3BB3DE"), 0.16)
	f_water.position = Vector3(0.0, 0.028, 0.0)
	f_root.add_child(f_water)
	var f_spire := MeshInstance3D.new()
	var fsm := CylinderMesh.new()
	fsm.top_radius = 0.012
	fsm.bottom_radius = 0.032
	fsm.height = 0.12
	f_spire.mesh = fsm
	f_spire.material_override = _mat(Color.html("#F5C542"), 0.35, 0.45)
	f_spire.position = Vector3(0.0, 0.08, 0.0)
	f_root.add_child(f_spire)
	_plant_on_planet(f_root, 12.0, -4.0, 0.04)

	# Festival bunting strand between 2 tiny poles
	var bun_root := Node3D.new()
	var pole_m := _mat(Color.html("#5C402E"), 0.88)
	for px: float in [-0.18, 0.18]:
		var p := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.012
		pm.bottom_radius = 0.015
		pm.height = 0.22
		p.mesh = pm
		p.material_override = pole_m
		p.position = Vector3(px, 0.11, 0.0)
		bun_root.add_child(p)
	var b_cols: Array[Color] = [Color.html("#E05A47"), Color.html("#F5C542"), Color.html("#38BDF8"), Color.html("#4ADE80"), Color.html("#E05A47")]
	for bi: int in range(b_cols.size()):
		var t: float = float(bi) / float(b_cols.size() - 1)
		var flag := MeshInstance3D.new()
		var fm := PrismMesh.new()
		fm.size = Vector3(0.045, 0.05, 0.01)
		flag.mesh = fm
		flag.rotation_degrees = Vector3(180.0, 0.0, 0.0)
		flag.material_override = _mat(b_cols[bi], 0.82)
		flag.position = Vector3(lerpf(-0.13, 0.13, t), 0.18 - sin(t * PI) * 0.04, 0.0)
		bun_root.add_child(flag)
	_plant_on_planet(bun_root, 20.0, -1.0, 0.042, 8.0)


func _build_q2_airport() -> void:
	# Curved glass terminal + spinning ATC radar tower + miniature runway strip (lon ~ 90°)
	var term := Node3D.new()
	var m_hall := _mat(Color.html("#F4EDE0"), 0.85, 0.0, true)
	var m_glass := _mat(Color(0.26, 0.72, 0.88, 0.78), 0.14, 0.18)
	m_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.38, 0.12, 0.22)
	base.mesh = bm
	base.material_override = m_hall
	base.position = Vector3(0.0, 0.06, 0.0)
	term.add_child(base)
	var arch := MeshInstance3D.new()
	var am := CylinderMesh.new()
	am.top_radius = 0.11
	am.bottom_radius = 0.11
	am.height = 0.36
	arch.mesh = am
	arch.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	arch.scale = Vector3(0.85, 1.0, 1.1)
	arch.material_override = m_glass
	arch.position = Vector3(0.0, 0.14, 0.0)
	term.add_child(arch)
	_plant_on_planet(term, 24.0, 76.0, 0.04, 15.0)

	# ATC Radar Tower
	var atc := Node3D.new()
	var stem := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.048
	sm.bottom_radius = 0.072
	sm.height = 0.36
	stem.mesh = sm
	stem.material_override = m_hall
	stem.position = Vector3(0.0, 0.18, 0.0)
	atc.add_child(stem)
	var cab := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.095
	cm.bottom_radius = 0.068
	cm.height = 0.11
	cab.mesh = cm
	cab.material_override = _mat(Color.html("#3BA7D6"), 0.18)
	cab.position = Vector3(0.0, 0.39, 0.0)
	atc.add_child(cab)
	_q2_radar_dish = Node3D.new()
	_q2_radar_dish.position = Vector3(0.0, 0.48, 0.0)
	var bar := MeshInstance3D.new()
	var rbm := BoxMesh.new()
	rbm.size = Vector3(0.14, 0.045, 0.02)
	bar.mesh = rbm
	bar.material_override = _mat(Color.html("#E05A47"), 0.72)
	_q2_radar_dish.add_child(bar)
	atc.add_child(_q2_radar_dish)
	_plant_on_planet(atc, 32.0, 102.0, 0.04)

	# Miniature Runway Strip with crisp painted dashes hugging the globe surface
	var rwy := Node3D.new()
	var slab := MeshInstance3D.new()
	var rsm := BoxMesh.new()
	rsm.size = Vector3(0.56, 0.02, 0.18)
	slab.mesh = rsm
	slab.material_override = _mat(Color.html("#434C59"), 0.88)
	slab.position = Vector3(0.0, 0.01, 0.0)
	rwy.add_child(slab)
	var dash_m := _mat(Color.html("#FACC15"), 0.65)
	for di: int in range(4):
		var dash := MeshInstance3D.new()
		var dm := BoxMesh.new()
		dm.size = Vector3(0.075, 0.008, 0.022)
		dash.mesh = dm
		dash.material_override = dash_m
		dash.position = Vector3(-0.18 + float(di) * 0.12, 0.022, 0.0)
		rwy.add_child(dash)
	_plant_on_planet(rwy, 14.0, 92.0, 0.036, 12.0)


func _build_q3_alpine() -> void:
	# Snow-draped peaks + glowing chalets + working ski-lift wire with moving red gondola (lon ~ 180°)
	var m_rock := _mat(Color.html("#7A8694"), 0.88, 0.0, true)
	var m_snow := _mat(Color.html("#DCEAF8"), 0.84)
	for idx: int in range(2):
		var pk := Node3D.new()
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.03
		cm.bottom_radius = 0.24 if idx == 0 else 0.19
		cm.height = 0.44 if idx == 0 else 0.34
		cm.radial_segments = 7
		cone.mesh = cm
		cone.material_override = m_rock
		cone.position = Vector3(0.0, cm.height * 0.5, 0.0)
		pk.add_child(cone)
		var cap := MeshInstance3D.new()
		var capm := CylinderMesh.new()
		capm.top_radius = 0.01
		capm.bottom_radius = cm.bottom_radius * 0.46
		capm.height = cm.height * 0.44
		capm.radial_segments = 7
		cap.mesh = capm
		cap.material_override = m_snow
		cap.position = Vector3(0.0, cm.height * 0.78, 0.0)
		pk.add_child(cap)
		_plant_on_planet(pk, 32.0 - float(idx) * 8.0, 166.0 + float(idx) * 28.0, 0.038)

	# Glowing-window timber chalets
	for ci: int in range(2):
		var ch := _make_mini_house(Color.html("#7B5438"), Color.html("#CFDFF0"), 0.20, 0.15, 0.17)
		var glow_win := MeshInstance3D.new()
		var gwm := BoxMesh.new()
		gwm.size = Vector3(0.09, 0.055, 0.015)
		glow_win.mesh = gwm
		glow_win.material_override = _mat(Color.html("#FFE28A"), 0.2, 0.0, false, Color.html("#FFCC66"), 1.6)
		glow_win.position = Vector3(0.0, 0.085, 0.092)
		ch.add_child(glow_win)
		_plant_on_planet(ch, 16.0 + float(ci) * 8.0, 174.0 + float(ci) * 22.0, 0.04, -15.0 + float(ci) * 28.0)

	# Mini Working Ski-Lift Cable + Red Gondola cleanly mounted between 2 pylons
	var lift := Node3D.new()
	var m_steel := _mat(Color.html("#3A4656"), 0.65)
	_q3_wire_start = Vector3(-0.24, 0.24, 0.0)
	_q3_wire_end = Vector3(0.24, 0.36, 0.0)
	for pos_p: Vector3 in [Vector3(-0.24, 0.12, 0.0), Vector3(0.24, 0.18, 0.0)]:
		var pyl := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.016
		pm.bottom_radius = 0.024
		pm.height = pos_p.y * 2.0
		pyl.mesh = pm
		pyl.material_override = m_steel
		pyl.position = pos_p
		lift.add_child(pyl)
	var wire := MeshInstance3D.new()
	var wlen: float = _q3_wire_start.distance_to(_q3_wire_end)
	var wm := BoxMesh.new()
	wm.size = Vector3(wlen, 0.012, 0.012)
	wire.mesh = wm
	wire.material_override = m_steel
	wire.position = (_q3_wire_start + _q3_wire_end) * 0.5
	wire.rotation.z = atan2(_q3_wire_end.y - _q3_wire_start.y, _q3_wire_end.x - _q3_wire_start.x)
	lift.add_child(wire)

	_q3_gondola = Node3D.new()
	var arm := MeshInstance3D.new()
	var arm_m := BoxMesh.new()
	arm_m.size = Vector3(0.014, 0.06, 0.014)
	arm.mesh = arm_m
	arm.material_override = m_steel
	arm.position = Vector3(0.0, -0.03, 0.0)
	_q3_gondola.add_child(arm)
	var cab_g := MeshInstance3D.new()
	var cgm := BoxMesh.new()
	cgm.size = Vector3(0.09, 0.075, 0.065)
	cab_g.mesh = cgm
	cab_g.material_override = _mat(Color.html("#D93B34"), 0.72, 0.0, true)
	cab_g.position = Vector3(0.0, -0.09, 0.0)
	_q3_gondola.add_child(cab_g)
	_q3_gondola.position = _q3_wire_start.lerp(_q3_wire_end, 0.5)
	lift.add_child(_q3_gondola)
	_plant_on_planet(lift, 26.0, 182.0, 0.04, 10.0)


func _build_q4_harbor() -> void:
	# Red-gold Torii gate + warm lantern arc + moored wooden ship + Open Pearl Store clamshell (lon ~ -90° / 270°)
	var pier := Node3D.new()
	var deck := MeshInstance3D.new()
	var dkm := BoxMesh.new()
	dkm.size = Vector3(0.46, 0.035, 0.28)
	deck.mesh = dkm
	deck.material_override = _mat(Color.html("#7B6450"), 0.88)
	deck.position = Vector3(0.0, 0.018, 0.0)
	pier.add_child(deck)
	_plant_on_planet(pier, 22.0, -90.0, 0.036, 8.0)

	# Red-gold Torii Gate + lantern arc
	var gate := Node3D.new()
	var m_torii := _mat(Color.html("#D1342F"), 0.76, 0.0, true)
	var m_gold := _mat(Color.html("#F5C542"), 0.35, 0.45)
	for gx: float in [-0.13, 0.13]:
		var col := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.018
		cm.bottom_radius = 0.022
		cm.height = 0.26
		col.mesh = cm
		col.material_override = m_torii
		col.position = Vector3(gx, 0.13, 0.0)
		gate.add_child(col)
	var lintel := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.36, 0.032, 0.045)
	lintel.mesh = lm
	lintel.material_override = m_torii
	lintel.position = Vector3(0.0, 0.26, 0.0)
	gate.add_child(lintel)
	var plaque := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.06, 0.055, 0.052)
	plaque.mesh = pm
	plaque.material_override = m_gold
	plaque.position = Vector3(0.0, 0.23, 0.0)
	gate.add_child(plaque)
	# Warm glowing mini paper-lantern arc
	var m_lan := _mat(Color.html("#FF944D"), 0.2, 0.0, false, Color.html("#FFB56B"), 1.8)
	for li: int in range(5):
		var lt := MeshInstance3D.new()
		var ltm := SphereMesh.new()
		ltm.radius = 0.026
		ltm.height = 0.052
		lt.mesh = ltm
		lt.material_override = m_lan
		var u: float = float(li) / 4.0
		lt.position = Vector3(lerpf(-0.18, 0.18, u), 0.19 - sin(u * PI) * 0.04, 0.16)
		gate.add_child(lt)
	_plant_on_planet(gate, 26.0, -96.0, 0.052, 12.0)

	# Open Pearl Store Clamshell with Shiny Mini Pearl
	var stall := Node3D.new()
	var ped := MeshInstance3D.new()
	var pdm := CylinderMesh.new()
	pdm.top_radius = 0.085
	pdm.bottom_radius = 0.10
	pdm.height = 0.08
	ped.mesh = pdm
	ped.material_override = _mat(Color.html("#2C5269"), 0.82)
	ped.position = Vector3(0.0, 0.04, 0.0)
	stall.add_child(ped)
	var shell_m := _mat(Color.html("#EFE2F5"), 0.72, 0.0, true)
	var b_shell := MeshInstance3D.new()
	var bsm := SphereMesh.new()
	bsm.radius = 0.105
	bsm.height = 0.10
	b_shell.mesh = bsm
	b_shell.scale = Vector3(1.15, 0.45, 0.95)
	b_shell.material_override = shell_m
	b_shell.position = Vector3(0.0, 0.09, 0.0)
	stall.add_child(b_shell)
	var t_shell := MeshInstance3D.new()
	t_shell.mesh = bsm
	t_shell.scale = Vector3(1.15, 0.45, 0.95)
	t_shell.material_override = shell_m
	t_shell.position = Vector3(0.0, 0.165, -0.075)
	t_shell.rotation_degrees = Vector3(-62.0, 0.0, 0.0)
	stall.add_child(t_shell)
	var pearl := MeshInstance3D.new()
	var prm := SphereMesh.new()
	prm.radius = 0.056
	prm.height = 0.112
	pearl.mesh = prm
	pearl.material_override = _mat(Color.html("#FFF8FD"), 0.08, 0.25, false, Color.html("#FFEBF7"), 0.85)
	pearl.position = Vector3(0.0, 0.13, 0.01)
	stall.add_child(pearl)
	_q4_pearl_gleam = Node3D.new()
	_q4_pearl_gleam.position = Vector3(0.05, 0.20, 0.06)
	var gm := BoxMesh.new()
	gm.size = Vector3(0.08, 0.015, 0.015)
	var g1 := MeshInstance3D.new()
	g1.mesh = gm
	g1.material_override = m_gold
	var g2 := MeshInstance3D.new()
	g2.mesh = gm
	g2.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	g2.material_override = m_gold
	_q4_pearl_gleam.add_child(g1)
	_q4_pearl_gleam.add_child(g2)
	stall.add_child(_q4_pearl_gleam)
	_plant_on_planet(stall, 18.0, -78.0, 0.052, -16.0)

	# Moored miniature wooden ship floating gently in cove water
	_q4_ship = Node3D.new()
	var hull := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.14, 0.07, 0.28)
	hull.mesh = hm
	hull.material_override = _mat(Color.html("#6E472B"), 0.85, 0.0, true)
	hull.position = Vector3(0.0, 0.035, 0.0)
	_q4_ship.add_child(hull)
	var mast := MeshInstance3D.new()
	var mm := CylinderMesh.new()
	mm.top_radius = 0.010
	mm.bottom_radius = 0.013
	mm.height = 0.24
	mast.mesh = mm
	mast.material_override = _mat(Color.html("#52341F"), 0.88)
	mast.position = Vector3(0.0, 0.16, 0.0)
	_q4_ship.add_child(mast)
	var sail := MeshInstance3D.new()
	var sm2 := BoxMesh.new()
	sm2.size = Vector3(0.15, 0.14, 0.016)
	sail.mesh = sm2
	sail.material_override = _mat(Color.html("#FFF6E6"), 0.84)
	sail.position = Vector3(0.0, 0.17, 0.015)
	_q4_ship.add_child(sail)
	_plant_on_planet(_q4_ship, 12.0, -104.0, 0.032, 32.0)
	_q4_ship_base_pos = _q4_ship.position


func _make_paper_plane_with_envelope() -> Node3D:
	var node := Node3D.new()
	var m_paper := _mat(Color.html("#FFFBF2"), 0.80)
	var m_accent := _mat(Color.html("#E15A46"), 0.72)
	var m_gold := _mat(Color.html("#F5C542"), 0.40, 0.35, false, Color.html("#F5C542"), 0.35)
	var m_wax := _mat(Color.html("#DF2B2B"), 0.25)

	var body := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.28, 0.46, 0.06)
	body.mesh = pm
	body.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	body.material_override = m_paper
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(body)

	var stripe := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.045, 0.015, 0.34)
	stripe.mesh = bm
	stripe.position = Vector3(0.0, 0.025, 0.03)
	stripe.material_override = m_accent
	stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(stripe)

	var env := MeshInstance3D.new()
	var em := BoxMesh.new()
	em.size = Vector3(0.18, 0.02, 0.13)
	env.mesh = em
	env.position = Vector3(0.0, -0.01, 0.24)
	env.rotation_degrees = Vector3(4.0, 0.0, 8.0)
	env.material_override = m_gold
	env.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(env)
	var wax := MeshInstance3D.new()
	var wm := CylinderMesh.new()
	wm.top_radius = 0.026
	wm.bottom_radius = 0.026
	wm.height = 0.016
	wax.mesh = wm
	wax.position = Vector3(0.0, 0.005, 0.24)
	wax.material_override = m_wax
	node.add_child(wax)
	return node


func _build_orbital_trails_and_planes() -> void:
	var m_ring := _mat(Color(1.0, 0.95, 0.78, 0.45), 0.35, 0.0, false, Color(1.0, 0.91, 0.62), 0.35)
	m_ring.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var configs: Array = [
		[2.28, Vector3(18.0, 14.0, 22.0), 0.0],
		[2.54, Vector3(-22.0, -18.0, -16.0), 0.52],
	]
	for idx: int in range(configs.size()):
		var cfg: Array = configs[idx]
		var r: float = float(cfg[0])
		var tilt: Vector3 = cfg[1] as Vector3
		var holder := Node3D.new()
		holder.name = "OrbitRing_%d" % idx
		holder.position = PLANET_POS
		holder.rotation_degrees = tilt
		add_child(holder)

		var torus_mi := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r - 0.009
		tm.outer_radius = r + 0.009
		tm.rings = 64
		tm.ring_segments = 6
		torus_mi.mesh = tm
		torus_mi.material_override = m_ring
		torus_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(torus_mi)

		var path := Path3D.new()
		var curve := Curve3D.new()
		var segs: int = 32
		for si: int in range(segs + 1):
			var sa: float = TAU * float(si) / float(segs)
			curve.add_point(Vector3(cos(sa) * r, 0.0, sin(sa) * r))
		path.curve = curve
		holder.add_child(path)

		var follow := PathFollow3D.new()
		follow.loop = true
		follow.rotation_mode = PathFollow3D.ROTATION_ORIENTED
		path.add_child(follow)
		follow.progress_ratio = float(cfg[2])

		var plane := _make_paper_plane_with_envelope()
		follow.add_child(plane)
		_orbit_follows.append(follow)
		_orbit_planes.append(plane)


func _make_mini_figure(coat_col: Color, hat_type: String) -> Node3D:
	var fig := Node3D.new()
	var body := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.055
	bm.bottom_radius = 0.075
	bm.height = 0.16
	body.mesh = bm
	body.material_override = _mat(coat_col, 0.85, 0.0, true)
	body.position = Vector3(0.0, 0.08, 0.0)
	fig.add_child(body)
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.068
	hm.height = 0.136
	head.mesh = hm
	head.material_override = _mat(Color.html("#FAD5B8"), 0.84, 0.0, true)
	head.position = Vector3(0.0, 0.21, 0.0)
	fig.add_child(head)
	if hat_type == "police":
		var cap := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.065
		cm.bottom_radius = 0.072
		cm.height = 0.055
		cap.mesh = cm
		cap.material_override = _mat(Color.html("#1F3F6B"), 0.82)
		cap.position = Vector3(0.0, 0.27, 0.0)
		fig.add_child(cap)
	elif hat_type == "baker":
		var toque := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.07
		tm.bottom_radius = 0.055
		tm.height = 0.10
		toque.mesh = tm
		toque.material_override = _mat(Color.html("#FFFFFF"), 0.86)
		toque.position = Vector3(0.0, 0.29, 0.0)
		fig.add_child(toque)
	elif hat_type == "beanie":
		var bn := MeshInstance3D.new()
		var bnm := SphereMesh.new()
		bnm.radius = 0.062
		bnm.height = 0.09
		bn.mesh = bnm
		bn.material_override = _mat(Color.html("#D94A38"), 0.86)
		bn.position = Vector3(0.0, 0.26, 0.0)
		fig.add_child(bn)
	return fig


func _build_skit_props_and_fx() -> void:
	# Skit 0: Morning Scoop (dropped golden letter + mini Policeman w/ whistle ring + angry Baker w/ baguette)
	_skit0_group = Node3D.new()
	_skit0_group.name = "Skit0_MorningScoop"
	add_child(_skit0_group)

	_skit0_letter = MeshInstance3D.new()
	var lem := BoxMesh.new()
	lem.size = Vector3(0.22, 0.03, 0.15)
	(_skit0_letter as MeshInstance3D).mesh = lem
	(_skit0_letter as MeshInstance3D).material_override = _mat(Color.html("#F5C542"), 0.38, 0.30, false, Color.html("#FFE47A"), 0.5)
	_skit0_letter.visible = false
	_skit0_group.add_child(_skit0_letter)

	_skit0_officer = _make_mini_figure(Color.html("#21477A"), "police")
	var whistle := MeshInstance3D.new()
	var whm := CylinderMesh.new()
	whm.top_radius = 0.014
	whm.bottom_radius = 0.014
	whm.height = 0.055
	whistle.mesh = whm
	whistle.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	whistle.position = Vector3(0.0, 0.20, 0.08)
	whistle.material_override = _mat(Color.html("#F5C542"), 0.25, 0.65)
	_skit0_officer.add_child(whistle)
	_skit0_whistle_ring = MeshInstance3D.new()
	var wrm := TorusMesh.new()
	wrm.inner_radius = 0.08
	wrm.outer_radius = 0.11
	_skit0_whistle_ring.mesh = wrm
	var wrmat := _mat(Color(1.0, 0.92, 0.55, 0.8), 0.3, 0.0, false, Color.html("#FFE57F"), 1.0)
	wrmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_skit0_whistle_ring.material_override = wrmat
	_skit0_whistle_ring.position = Vector3(0.0, 0.22, 0.14)
	_skit0_whistle_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_skit0_officer.add_child(_skit0_whistle_ring)
	_skit0_officer.scale = Vector3.ONE * 1.45
	_skit0_officer.visible = false
	_skit0_group.add_child(_skit0_officer)

	_skit0_baker = _make_mini_figure(Color.html("#FAF6EE"), "baker")
	var bag := MeshInstance3D.new()
	var bgm := CapsuleMesh.new()
	bgm.radius = 0.022
	bgm.height = 0.16
	bag.mesh = bgm
	bag.position = Vector3(0.08, 0.16, 0.05)
	bag.rotation_degrees = Vector3(25.0, 0.0, -35.0)
	bag.material_override = _mat(Color.html("#D99B4E"), 0.84)
	_skit0_baker.add_child(bag)
	_skit0_baker.scale = Vector3.ONE * 1.38
	_skit0_baker.visible = false
	_skit0_group.add_child(_skit0_baker)

	# Skit 1: No Flight Plan (orbiting mini jetliner + white contrail puffs + tumbling suitcase)
	_skit1_group = Node3D.new()
	_skit1_group.name = "Skit1_NoFlightPlan"
	add_child(_skit1_group)

	_skit1_jet = Node3D.new()
	var fuse := MeshInstance3D.new()
	var fzm := CapsuleMesh.new()
	fzm.radius = 0.095
	fzm.height = 0.56
	fuse.mesh = fzm
	fuse.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	fuse.material_override = _mat(Color.html("#EFECE4"), 0.50, 0.15, true)
	_skit1_jet.add_child(fuse)
	var wing := MeshInstance3D.new()
	var wgm := BoxMesh.new()
	wgm.size = Vector3(0.62, 0.022, 0.15)
	wing.mesh = wgm
	wing.material_override = _mat(Color.html("#E05A47"), 0.65)
	_skit1_jet.add_child(wing)
	var tail := MeshInstance3D.new()
	var tlm := BoxMesh.new()
	tlm.size = Vector3(0.028, 0.16, 0.11)
	tail.mesh = tlm
	tail.position = Vector3(0.0, 0.11, 0.21)
	tail.material_override = _mat(Color.html("#E05A47"), 0.65)
	_skit1_jet.add_child(tail)
	_skit1_jet.visible = false
	_skit1_group.add_child(_skit1_jet)

	var cmat := _mat(Color(1.0, 1.0, 1.0, 0.65), 0.90)
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for _ci: int in range(6):
		var cp := MeshInstance3D.new()
		var cpm := SphereMesh.new()
		cpm.radius = 0.07
		cpm.height = 0.14
		cp.mesh = cpm
		cp.material_override = cmat
		cp.visible = false
		cp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_skit1_group.add_child(cp)
		_skit1_contrails.append(cp)

	_skit1_suitcase = Node3D.new()
	var sc_box := MeshInstance3D.new()
	var scm := BoxMesh.new()
	scm.size = Vector3(0.22, 0.16, 0.11)
	sc_box.mesh = scm
	sc_box.material_override = _mat(Color.html("#9C633B"), 0.72, 0.0, true)
	_skit1_suitcase.add_child(sc_box)
	var sc_tag := MeshInstance3D.new()
	var stm := BoxMesh.new()
	stm.size = Vector3(0.08, 0.06, 0.12)
	sc_tag.mesh = stm
	sc_tag.position = Vector3(0.04, 0.02, 0.0)
	sc_tag.material_override = _mat(Color.html("#F5C542"), 0.75)
	_skit1_suitcase.add_child(sc_tag)
	_skit1_suitcase.visible = false
	_skit1_group.add_child(_skit1_suitcase)

	# Skit 2: The Cheese Incident (rolling giant cheese wheel + 2 panicked villagers + gentle snowflakes)
	_skit2_group = Node3D.new()
	_skit2_group.name = "Skit2_CheeseIncident"
	add_child(_skit2_group)

	_skit2_cheese = Node3D.new()
	var wheel := MeshInstance3D.new()
	var whm2 := CylinderMesh.new()
	whm2.top_radius = 0.30
	whm2.bottom_radius = 0.30
	whm2.height = 0.15
	whm2.radial_segments = 16
	wheel.mesh = whm2
	wheel.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	wheel.material_override = _mat(Color.html("#F5C542"), 0.80, 0.0, true)
	_skit2_cheese.add_child(wheel)
	_skit2_cheese.visible = false
	_skit2_group.add_child(_skit2_cheese)

	for vi: int in range(2):
		var v := _make_mini_figure(Color.html("#C94A38") if vi == 0 else Color.html("#3A6E8C"), "beanie")
		v.scale = Vector3.ONE * 1.25
		v.visible = false
		_skit2_group.add_child(v)
		_skit2_villagers.append(v)

	var sf_m := _mat(Color(0.95, 0.98, 1.0, 0.85), 0.90)
	sf_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for sfi: int in range(14):
		var sf := MeshInstance3D.new()
		var sfm := SphereMesh.new()
		sfm.radius = 0.035
		sfm.height = 0.07
		sf.mesh = sfm
		sf.material_override = sf_m
		sf.position = Vector3(lerpf(-2.8, 5.2, float(sfi) / 13.0), fmod(float(sfi) * 0.7, 4.2) - 1.5, lerpf(-1.5, 2.2, fmod(float(sfi) * 0.37, 1.0)))
		sf.visible = false
		sf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_skit2_group.add_child(sf)
		_skit2_snowflakes.append(sf)

	# Skit 3: Shiny Object (Parrot stealing Admiral's bicorne hat + eye sparkle gleam)
	_skit3_group = Node3D.new()
	_skit3_group.name = "Skit3_ShinyObject"
	add_child(_skit3_group)

	_skit3_parrot = Node3D.new()
	var pb := MeshInstance3D.new()
	var pbm := SphereMesh.new()
	pbm.radius = 0.095
	pbm.height = 0.22
	pb.mesh = pbm
	pb.rotation_degrees = Vector3(75.0, 0.0, 0.0)
	pb.material_override = _mat(Color.html("#2EBE6B"), 0.75, 0.0, true)
	_skit3_parrot.add_child(pb)
	for side_x: float in [-0.11, 0.11]:
		var pw := MeshInstance3D.new()
		var pwm := BoxMesh.new()
		pwm.size = Vector3(0.18, 0.02, 0.09)
		pw.mesh = pwm
		pw.position = Vector3(side_x, 0.02, 0.0)
		pw.material_override = _mat(Color.html("#E54D3E"), 0.75)
		_skit3_parrot.add_child(pw)
	# Admiral's bicorne hat gripped in Parrot's beak!
	var bic := MeshInstance3D.new()
	var bicm := PrismMesh.new()
	bicm.size = Vector3(0.24, 0.12, 0.12)
	bic.mesh = bicm
	bic.position = Vector3(0.0, -0.02, -0.15)
	bic.material_override = _mat(Color.html("#1B2A47"), 0.80, 0.0, true)
	_skit3_parrot.add_child(bic)
	_skit3_parrot.visible = false
	_skit3_group.add_child(_skit3_parrot)

	_skit3_eye_glint = Node3D.new()
	_skit3_eye_glint.visible = false
	var glm := BoxMesh.new()
	glm.size = Vector3(0.18, 0.028, 0.02)
	var gmat := _mat(Color.html("#FFF7B2"), 0.2, 0.0, false, Color.html("#FFF7B2"), 2.0)
	for ang: float in [0.0, 90.0]:
		var g_bar := MeshInstance3D.new()
		g_bar.mesh = glm
		g_bar.rotation_degrees = Vector3(0.0, 0.0, ang)
		g_bar.material_override = gmat
		_skit3_eye_glint.add_child(g_bar)
	_skit3_group.add_child(_skit3_eye_glint)

	# Skit 4: Front-Page Menace (fluttering Daily Crumb pages + soft camera flash overlay)
	_skit4_group = Node3D.new()
	_skit4_group.name = "Skit4_FrontPageMenace"
	add_child(_skit4_group)
	var paper_m := _mat(Color.html("#F9F2DF"), 0.84)
	for pi: int in range(5):
		var pg := MeshInstance3D.new()
		var pgm := BoxMesh.new()
		pgm.size = Vector3(0.28, 0.014, 0.20)
		pg.mesh = pgm
		pg.material_override = paper_m
		pg.visible = false
		pg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_skit4_group.add_child(pg)
		_skit4_papers.append(pg)

	var iris_layer := get_node_or_null("IrisLayer")
	if iris_layer != null:
		_flash_rect = ColorRect.new()
		_flash_rect.name = "PaparazziFlashRect"
		_flash_rect.anchors_preset = Control.PRESET_FULL_RECT
		_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flash_rect.color = Color(1.0, 0.98, 0.92, 0.0)
		_flash_rect.visible = false
		iris_layer.add_child(_flash_rect)

	# Skit 5: The Courier Parade (3 V-formation mini helper pigeons + envelope drop onto crown)
	_skit5_group = Node3D.new()
	_skit5_group.name = "Skit5_CourierParade"
	add_child(_skit5_group)
	var helper_body_m := _mat(Color.html("#F2F4F8"), 0.84, 0.0, true)
	var helper_wing_m := _mat(Color.html("#4A78B8"), 0.82)
	for _hi: int in range(3):
		var hp := Node3D.new()
		var hb := MeshInstance3D.new()
		var hbm := SphereMesh.new()
		hbm.radius = 0.085
		hbm.height = 0.19
		hb.mesh = hbm
		hb.material_override = helper_body_m
		hp.add_child(hb)
		for wx: float in [-0.10, 0.10]:
			var hw := MeshInstance3D.new()
			var hwm := BoxMesh.new()
			hwm.size = Vector3(0.16, 0.018, 0.075)
			hw.mesh = hwm
			hw.position = Vector3(wx, 0.02, 0.0)
			hw.material_override = helper_wing_m
			hp.add_child(hw)
		var carry := MeshInstance3D.new()
		carry.mesh = lem
		carry.scale = Vector3.ONE * 0.65
		carry.position = Vector3(0.0, -0.09, 0.05)
		carry.material_override = _mat(Color.html("#F5C542"), 0.45)
		hp.add_child(carry)
		hp.visible = false
		_skit5_group.add_child(hp)
		_skit5_helpers.append(hp)

	_skit5_drop_env = MeshInstance3D.new()
	(_skit5_drop_env as MeshInstance3D).mesh = lem
	(_skit5_drop_env as MeshInstance3D).material_override = _mat(Color.html("#F5C542"), 0.35, 0.30, false, Color.html("#FFE47A"), 0.6)
	_skit5_drop_env.visible = false
	_skit5_group.add_child(_skit5_drop_env)

	# Sweatdrop manpu + Star Pop
	_sweatdrop = Node3D.new()
	_sweatdrop.visible = false
	var sw_b := MeshInstance3D.new()
	var sb := SphereMesh.new()
	sb.radius = 0.095
	sb.height = 0.22
	sw_b.mesh = sb
	sw_b.material_override = _mat(Color.html("#38BDF8"), 0.18, 0.0, false, Color.html("#38BDF8"), 0.65)
	_sweatdrop.add_child(sw_b)
	_sweatdrop.position = HERO_WORLD_POS + Vector3(0.46, 1.16, 0.26)
	add_child(_sweatdrop)

	_star_pop = Node3D.new()
	_star_pop.visible = false
	var sp_m := _mat(Color.html("#F5C542"), 0.2, 0.0, false, Color.html("#F5C542"), 1.8)
	for ang_s: float in [0.0, 90.0]:
		var bar := MeshInstance3D.new()
		var bhm := BoxMesh.new()
		bhm.size = Vector3(0.38, 0.055, 0.03)
		bar.mesh = bhm
		bar.rotation_degrees = Vector3(0.0, 0.0, ang_s)
		bar.material_override = sp_m
		_star_pop.add_child(bar)
	_star_pop.position = HERO_WORLD_POS + Vector3(-0.08, 1.38, 0.28)
	add_child(_star_pop)

	# Sparkle dots + poke letter
	var d_m := _mat(Color.html("#FFE278"), 0.2, 0.0, false, Color.html("#FFE278"), 1.5)
	var d_mesh := SphereMesh.new()
	d_mesh.radius = 0.065
	d_mesh.height = 0.13
	for _di: int in range(8):
		var dot := MeshInstance3D.new()
		dot.mesh = d_mesh
		dot.material_override = d_m
		dot.visible = false
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dot)
		_sparkle_dots.append(dot)

	_poke_letter = MeshInstance3D.new()
	(_poke_letter as MeshInstance3D).mesh = lem
	(_poke_letter as MeshInstance3D).material_override = _mat(Color.html("#FFF8E6"), 0.72, 0.0, true)
	_poke_letter.visible = false
	add_child(_poke_letter)

	if BUBBLE_SCENE != null:
		_click_bubble = BUBBLE_SCENE.instantiate() as ComicBubble3D
		if _click_bubble != null:
			add_child(_click_bubble)


func _spawn_clean_hero_pigeon() -> void:
	var packed: PackedScene = load("res://scenes/player/PlayerPigeon.tscn") as PackedScene
	if packed == null:
		return
	_pigeon = packed.instantiate() as PlayerPigeon
	if _pigeon == null:
		return
	_pigeon.name = "SpyHeroPigeon"
	_pigeon.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_pigeon.scale = Vector3.ONE * HERO_SCALE
	add_child(_pigeon)
	_pigeon.cinematic_override_active = true
	_pigeon.controls_locked = true
	_pigeon.set_letters(0)
	_pigeon.apply_wardrobe_slots({"head": "press_fedora", "eyes": "", "neck": "default"})

	_hide_unwanted_title_nodes(_pigeon)

	_pigeon.set_cinematic_hero_pose(
		HERO_WORLD_POS, deg_to_rad(HERO_FACE_YAW_DEG), false, 0.0, 1.15, 0.0, 0.0, 0.22, false
	)
	_pigeon_crown = _pigeon.find_child("CrownPivot", true, false) as Node3D
	if _pigeon_crown != null:
		_crown_base_rot = _pigeon_crown.rotation
	_foot_l = _pigeon.find_child("Foot_L", true, false) as Node3D
	_foot_r = _pigeon.find_child("Foot_R", true, false) as Node3D
	if _foot_l != null:
		_foot_l_base = _foot_l.position
	if _foot_r != null:
		_foot_r_base = _foot_r.position
	_wing_l = _pigeon.find_child("Wing_L", true, false) as Node3D
	if _wing_l != null:
		_wing_l_base_rot = _wing_l.rotation
	_wing_r = _pigeon.find_child("Wing_R", true, false) as Node3D
	if _wing_r != null:
		_wing_r_base_rot = _wing_r.rotation

	var m_crimson := _mat(Color.html("#C8282B"), 0.78)
	_scarf_tail_root = Node3D.new()
	_scarf_tail_root.name = "AnimatedScarfTail"
	_scarf_tail_root.position = HERO_WORLD_POS + Vector3(0.24, 0.56, -0.06)
	add_child(_scarf_tail_root)
	var seg1 := MeshInstance3D.new()
	var s1m := BoxMesh.new()
	s1m.size = Vector3(0.42, 0.065, 0.14)
	seg1.mesh = s1m
	seg1.material_override = m_crimson
	seg1.position = Vector3(0.20, 0.0, 0.0)
	seg1.rotation_degrees = Vector3(0.0, -8.0, -6.0)
	seg1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scarf_tail_root.add_child(seg1)
	_scarf_tail_seg2 = Node3D.new()
	_scarf_tail_seg2.position = Vector3(0.38, -0.02, 0.03)
	_scarf_tail_root.add_child(_scarf_tail_seg2)
	var seg2 := MeshInstance3D.new()
	var s2m := BoxMesh.new()
	s2m.size = Vector3(0.32, 0.052, 0.115)
	seg2.mesh = s2m
	seg2.material_override = m_crimson
	seg2.position = Vector3(0.15, 0.0, 0.0)
	seg2.rotation_degrees = Vector3(0.0, -6.0, -10.0)
	seg2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scarf_tail_seg2.add_child(seg2)


func _hide_unwanted_title_nodes(node: Node) -> void:
	var lname: String = node.name.to_lower()
	if node is Node3D:
		if (
			"satchel" in lname
			or "pouch" in lname
			or "tealcollar" in lname
			or "neckband" in lname
			or "violetsheen" in lname
			or "shadowandreticle" in lname
			or "projectedshadow" in lname
			or "dropreticle" in lname
			or "clickcue" in lname
			or "beakletter" in lname
		):
			(node as Node3D).visible = false
	for ch: Node in node.get_children():
		_hide_unwanted_title_nodes(ch)


func _on_reel_skit_changed(skit_idx: int, skit: Dictionary, instant: bool) -> void:
	_cur_skit_idx = skit_idx
	_cur_skit_t = 0.0
	_s5_bonked = false
	_s4_last_flash_slot = -1
	_anim_hop_y = 0.0
	_anim_crown_z = 0.0
	_anim_head_yaw = 0.0
	_anim_head_tilt = 0.0
	_anim_wing_wave_l = 0.0
	_anim_wing_wave_r = 0.0
	_anim_trot_gain = 1.0
	_scarf_wind_gain = 1.0 if skit_idx != 4 else 1.85
	if _sweatdrop != null:
		_sweatdrop.visible = false
	if _star_pop != null:
		_star_pop.visible = false
	if _flash_rect != null:
		_flash_rect.visible = false
		_flash_alpha = 0.0

	if _skit0_group != null:
		_skit0_group.visible = (skit_idx == 0)
	if _skit1_group != null:
		_skit1_group.visible = (skit_idx == 1)
	if _skit2_group != null:
		_skit2_group.visible = (skit_idx == 2)
	if _skit3_group != null:
		_skit3_group.visible = (skit_idx == 3)
	if _skit4_group != null:
		_skit4_group.visible = (skit_idx == 4)
	if _skit5_group != null:
		_skit5_group.visible = (skit_idx == 5)

	if _pigeon != null and _manual_wardrobe_preview_t <= 0.0:
		var wb: Dictionary = skit.get("wardrobe", {}) as Dictionary
		_pigeon.apply_wardrobe_slots(wb)

	if _title_overlay != null:
		_title_overlay.set_reel_tagline(String(skit.get("tagline", "")), instant)
		_title_overlay.set_reel_mood_label(String(skit.get("mood", "Golden Morning")))
		_title_overlay.update_reel_progress(skit_idx, 0.0)

	var target_yaw: float = deg_to_rad(float(skit.get("planet_yaw_deg", -12.0)))
	_planet_target_yaw = target_yaw
	if _spin_tween != null and _spin_tween.is_valid():
		_spin_tween.kill()
		_spin_tween = null
	if _planet_root != null:
		if instant:
			_planet_root.rotation.y = target_yaw
		else:
			_spin_tween = _track_tween(create_tween())
			_spin_tween.tween_property(_planet_root, "rotation:y", target_yaw, 0.85).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	_crossfade_sky_and_lights(skit, instant)


func _on_reel_progress(skit_idx: int, elapsed: float, duration: float) -> void:
	_cur_skit_t = elapsed
	if _title_overlay != null:
		_title_overlay.update_reel_progress(skit_idx, elapsed / maxf(0.1, duration))


func _crossfade_sky_and_lights(skit: Dictionary, instant: bool) -> void:
	var c_z := Color.html(String(skit.get("sky_zenith", "#205694")))
	var c_m := Color.html(String(skit.get("sky_mid", "#4E9AE0")))
	var c_h := Color.html(String(skit.get("sky_horizon", "#FFD699")))
	var c_l := Color.html(String(skit.get("sky_lower", "#3378BA")))
	var s_en: float = minf(0.86, float(skit.get("sun_energy", 0.84)))
	var s_col := Color.html(String(skit.get("sun_color", "#FFEAC4")))
	var f_en: float = float(skit.get("fill_energy", 0.38))
	var r_en: float = float(skit.get("rim_energy", 3.2))
	var n_a: float = float(skit.get("night_alpha", 0.0))
	var c_roll: float = deg_to_rad(float(skit.get("cam_roll_deg", 0.0)))
	var c_zm: float = float(skit.get("cam_zoom", 0.0))

	if _sky_tween != null and _sky_tween.is_valid():
		_sky_tween.kill()
		_sky_tween = null
	if instant:
		if _sky_mat != null:
			_sky_mat.set_shader_parameter("zenith_color", c_z)
			_sky_mat.set_shader_parameter("mid_sky_color", c_m)
			_sky_mat.set_shader_parameter("horizon_glow_color", c_h)
			_sky_mat.set_shader_parameter("lower_sky_color", c_l)
		if _warm_key != null:
			_warm_key.light_energy = s_en
			_warm_key.light_color = s_col
		if _cool_fill != null:
			_cool_fill.light_energy = f_en
		if _golden_rim != null:
			_golden_rim.light_energy = r_en
		_night_alpha = n_a
		_cam_roll_rad = c_roll
		_cam_zoom = c_zm
		return

	_sky_tween = create_tween()
	_sky_tween.set_parallel(true)
	if _sky_mat != null:
		_sky_tween.tween_property(_sky_mat, "shader_parameter/zenith_color", c_z, 1.0)
		_sky_tween.tween_property(_sky_mat, "shader_parameter/mid_sky_color", c_m, 1.0)
		_sky_tween.tween_property(_sky_mat, "shader_parameter/horizon_glow_color", c_h, 1.0)
		_sky_tween.tween_property(_sky_mat, "shader_parameter/lower_sky_color", c_l, 1.0)
	if _warm_key != null:
		_sky_tween.tween_property(_warm_key, "light_energy", s_en, 1.0)
		_sky_tween.tween_property(_warm_key, "light_color", s_col, 1.0)
	if _cool_fill != null:
		_sky_tween.tween_property(_cool_fill, "light_energy", f_en, 1.0)
	if _golden_rim != null:
		_sky_tween.tween_property(_golden_rim, "light_energy", r_en, 1.0)
	_sky_tween.tween_property(self, "_night_alpha", n_a, 1.0)
	_sky_tween.tween_property(self, "_cam_roll_rad", c_roll, 1.0).set_trans(Tween.TRANS_SINE)
	_sky_tween.tween_property(self, "_cam_zoom", c_zm, 1.0).set_trans(Tween.TRANS_SINE)


func _step_active_skit_gags(t: float) -> void:
	match _cur_skit_idx:
		0:
			# Skit 0: The Morning Scoop (drop letter -> Policeman whistle-jog + Baker shaking baguette)
			_anim_trot_gain = 1.0 if t < 2.0 else 0.35
			_anim_head_yaw = sin(t * 1.4) * 0.25 if t < 2.4 else -0.18
			if _skit0_letter != null:
				if t >= 2.0 and t < 4.0:
					var u: float = (t - 2.0) / 2.0
					_skit0_letter.visible = true
					_skit0_letter.position = HERO_WORLD_POS + Vector3(-0.22 - u * 0.25, 0.55 - u * u * 1.45, 0.45 + u * 0.72)
					_skit0_letter.rotation_degrees = Vector3(u * 260.0, u * 180.0, u * 90.0)
				else:
					_skit0_letter.visible = false
			if _skit0_officer != null:
				if t >= 3.5:
					_skit0_officer.visible = true
					var pop: float = minf(1.0, (t - 3.5) / 0.35)
					var dir_o: Vector3 = _sphere_dir(36.0, -26.0)
					_skit0_officer.position = PLANET_POS + dir_o * (PLANET_RADIUS + 0.04 + sin(absf(sin(t * 12.0))) * 0.06 * pop)
					_skit0_officer.basis = _align_to_normal(dir_o) * pop
					if _skit0_whistle_ring != null:
						var ring_u: float = fmod(t * 1.6, 1.0)
						_skit0_whistle_ring.scale = Vector3.ONE * (0.4 + ring_u * 1.8)
						var rm := _skit0_whistle_ring.material_override as StandardMaterial3D
						if rm != null:
							rm.albedo_color.a = (1.0 - ring_u) * 0.85
				else:
					_skit0_officer.visible = false
			if _skit0_baker != null:
				if t >= 4.0:
					_skit0_baker.visible = true
					var dir_b: Vector3 = _sphere_dir(32.0, 20.0)
					_skit0_baker.position = PLANET_POS + dir_b * (PLANET_RADIUS + 0.04 + absf(sin(t * 10.0)) * 0.04)
					_skit0_baker.basis = _align_to_normal(dir_b).rotated(dir_b, sin(t * 14.0) * 0.28)
				else:
					_skit0_baker.visible = false

		1:
			# Skit 1: No Flight Plan (orbiting jet + contrails + flapping pigeon wing + tumbling suitcase)
			_anim_trot_gain = 0.25
			_anim_wing_wave_r = (sin(t * 8.0) * 0.5 + 0.5) * 0.9 if (t > 1.8 and t < 5.0) else 0.0
			_anim_head_yaw = cos(t * 1.8) * 0.32
			if _skit1_jet != null:
				_skit1_jet.visible = true
				var ang: float = t * 1.25
				var orb := Vector3(cos(ang) * 2.38, 0.38 + sin(ang * 2.0) * 0.22, sin(ang) * 2.38)
				var tang := Vector3(-sin(ang), 0.0, cos(ang)).normalized()
				_skit1_jet.position = PLANET_POS + orb
				_skit1_jet.look_at(_skit1_jet.position + tang, Vector3.UP)
				for ci: int in range(_skit1_contrails.size()):
					var a_c: float = ang - float(ci + 1) * 0.16
					var cp: MeshInstance3D = _skit1_contrails[ci]
					cp.visible = true
					cp.position = PLANET_POS + Vector3(cos(a_c) * 2.38, 0.38 + sin(a_c * 2.0) * 0.22, sin(a_c) * 2.38)
					cp.scale = Vector3.ONE * (1.1 - float(ci) * 0.15)
			if _skit1_suitcase != null:
				if t >= 2.2:
					_skit1_suitcase.visible = true
					var ang_s: float = t * 1.25 - 0.55
					_skit1_suitcase.position = PLANET_POS + Vector3(cos(ang_s) * 2.36, 0.32 + cos(ang_s * 3.0) * 0.18, sin(ang_s) * 2.36)
					_skit1_suitcase.rotation_degrees = Vector3(t * 220.0, t * 170.0, t * 130.0)
				else:
					_skit1_suitcase.visible = false

		2:
			# Skit 2: The Cheese Incident (snowflakes + giant rolling cheese wheel + panicked villagers + causal hop over!)
			_anim_trot_gain = 0.45
			for sfi: int in range(_skit2_snowflakes.size()):
				var sf: MeshInstance3D = _skit2_snowflakes[sfi]
				sf.visible = true
				sf.position.y -= 0.014
				sf.position.x += sin(_time_t * 1.5 + float(sfi)) * 0.004
				if sf.position.y < -2.6:
					sf.position.y = 3.2
			# Cheese wheel arcs neatly across the globe shoulder right under our pigeon's hop!
			var cycle_u: float = clampf((t - 1.5) / 6.5, 0.0, 1.0)
			if _skit2_cheese != null:
				if t >= 1.5 and t <= 8.2:
					_skit2_cheese.visible = true
					var arc_a: float = lerpf(-1.15, 1.15, cycle_u)
					var c_pos := Vector3(sin(arc_a) * (PLANET_RADIUS + 0.30), cos(arc_a) * (PLANET_RADIUS + 0.30), 0.15)
					_skit2_cheese.position = PLANET_POS + c_pos
					_skit2_cheese.rotation.z = -arc_a * 4.5
				else:
					_skit2_cheese.visible = false
			for vi: int in range(_skit2_villagers.size()):
				var v: Node3D = _skit2_villagers[vi]
				if t >= 1.2 and t <= 7.8:
					v.visible = true
					var va: float = lerpf(-1.15, 1.15, clampf(cycle_u + 0.16 + float(vi) * 0.08, 0.0, 1.0))
					var vn: Vector3 = Vector3(sin(va), cos(va), 0.22 - float(vi) * 0.12).normalized()
					v.position = PLANET_POS + vn * (PLANET_RADIUS + 0.04 + absf(sin(t * 15.0 + float(vi))) * 0.06)
					v.basis = _align_to_normal(vn)
				else:
					v.visible = false
			# Hero Pigeon casually hops right over the cheese wheel at t ~ 4.3..5.3s!
			if t >= 4.2 and t <= 5.4:
				var hp: float = (t - 4.2) / 1.2
				_anim_hop_y = sin(hp * PI) * 0.62
				_anim_brow_sq = 0.05
			else:
				_anim_hop_y = 0.0
				_anim_brow_sq = 0.28

		3:
			# Skit 3: Shiny Object (pigeon leans toward Pearl Store + eye glint + parrot swooping with Admiral hat)
			_anim_trot_gain = 0.15
			_anim_head_yaw = 0.38
			_anim_head_tilt = -0.22 - absf(sin(t * 2.0)) * 0.08
			if _skit3_eye_glint != null:
				_skit3_eye_glint.visible = fmod(t, 2.2) < 0.65
				_skit3_eye_glint.position = HERO_WORLD_POS + Vector3(0.18, 0.96, 0.34)
				_skit3_eye_glint.rotation.z = t * 4.5
			if _skit3_parrot != null:
				_skit3_parrot.visible = true
				var pu: float = clampf((t - 1.2) / 7.2, 0.0, 1.0)
				var px: float = lerpf(4.2, -3.4, pu)
				var py: float = 0.8 + sin(pu * PI * 2.0) * 0.55
				var pz: float = 2.4 - absf(pu - 0.5) * 2.2
				_skit3_parrot.position = Vector3(px, py, pz)
				_skit3_parrot.look_at(Vector3(px - 0.6, py + cos(pu * PI * 2.0) * 0.2, pz), Vector3.UP)

		4:
			# Skit 4: Front-Page Menace (Dutch-tilt closeup + paparazzi camera flashes + swirling Daily Crumb pages)
			_anim_trot_gain = 0.65
			_anim_brow_sq = 0.55
			_anim_head_tilt = -0.10
			for pi: int in range(_skit4_papers.size()):
				var pg: Node3D = _skit4_papers[pi]
				pg.visible = true
				var pu: float = fmod(t * 0.42 + float(pi) * 0.21, 1.0)
				pg.position = HERO_WORLD_POS + Vector3(lerpf(-2.6, 2.8, pu), -0.4 + sin(pu * TAU + float(pi)) * 0.85, 0.8 + cos(float(pi) * 1.3) * 0.7)
				pg.rotation_degrees = Vector3(t * 140.0 + float(pi) * 40.0, t * 90.0, sin(t * 3.0 + float(pi)) * 45.0)
			var slot: int = int(t / 2.2)
			if slot != _s4_last_flash_slot and slot >= 1:
				_s4_last_flash_slot = slot
				_flash_alpha = 0.34
				if _pigeon != null:
					_pigeon.trigger_cinematic_blink()

		5:
			# Skit 5: The Courier Parade (3 V-formation helpers + pigeon conducting + envelope bonks crown crooked!)
			var helper_ang: float = t * 0.95
			for hi: int in range(_skit5_helpers.size()):
				var hp: Node3D = _skit5_helpers[hi]
				hp.visible = true
				var offset_ang: float = helper_ang - float(hi) * 0.28
				var rad: float = 2.45 + float(hi) * 0.20
				var h_pos := PLANET_POS + Vector3(cos(offset_ang) * rad, 1.55 + float(hi) * 0.14 + sin(t * 3.0 + float(hi)) * 0.08, sin(offset_ang) * rad)
				hp.position = h_pos
				var h_tang := Vector3(-sin(offset_ang), 0.0, cos(offset_ang))
				hp.look_at(h_pos + h_tang, Vector3.UP)
			if t < 6.0:
				_anim_wing_wave_l = absf(sin(t * 4.5)) * 0.95
				_anim_wing_wave_r = absf(cos(t * 4.5)) * 0.95
				_anim_trot_gain = 0.4
			if _skit5_drop_env != null:
				if t >= 5.2 and t <= 6.2:
					_skit5_drop_env.visible = true
					var du: float = (t - 5.2) / 1.0
					_skit5_drop_env.position = HERO_WORLD_POS + Vector3(lerpf(0.85, 0.0, du), lerpf(2.25, 1.25, du * du), lerpf(0.3, 0.05, du))
					_skit5_drop_env.rotation_degrees = Vector3(du * 180.0, du * 90.0, 0.0)
				else:
					_skit5_drop_env.visible = false
			if t >= 6.2 and not _s5_bonked:
				_s5_bonked = true
				_trigger_crown_boop_pop()
			if t >= 6.2 and t < 8.4:
				_anim_wing_wave_l = 0.0
				_anim_wing_wave_r = 0.0
				_anim_trot_gain = 0.0
			elif t >= 8.4:
				_anim_crown_z = maxf(0.0, _anim_crown_z - 0.04)
				if _sweatdrop != null:
					_sweatdrop.visible = false
				if _star_pop != null:
					_star_pop.visible = false
				_anim_trot_gain = 1.0


func _trigger_crown_boop_pop() -> void:
	_anim_crown_z = 0.52
	if _sweatdrop != null:
		_sweatdrop.visible = true
	if _star_pop != null:
		_star_pop.visible = true
		_star_pop.scale = Vector3.ONE
	if _pigeon != null:
		_pigeon.trigger_cinematic_blink()
	var tw := _track_tween(create_tween())
	tw.tween_property(self, "_anim_hop_y", 0.16, 0.10)
	tw.tween_property(self, "_anim_hop_y", 0.0, 0.22).set_trans(Tween.TRANS_BOUNCE)


func _spawn_sparkle_burst(origin: Vector3) -> void:
	for i: int in range(_sparkle_dots.size()):
		var dot: MeshInstance3D = _sparkle_dots[i]
		dot.visible = true
		dot.global_position = origin
		dot.scale = Vector3.ONE
		var a: float = TAU * float(i) / float(_sparkle_dots.size())
		var target := origin + Vector3(cos(a) * 0.65, sin(a) * 0.45 + 0.15, sin(a * 2.0) * 0.25)
		var tw := _track_tween(create_tween())
		tw.set_parallel(true)
		tw.tween_property(dot, "global_position", target, 0.48)
		tw.tween_property(dot, "scale", Vector3(0.05, 0.05, 0.05), 0.48)
		tw.chain().tween_callback(func() -> void:
			if is_instance_valid(dot):
				dot.visible = false
		)


func _show_bubble(world_pos: Vector3, text_str: String) -> void:
	if _click_bubble == null:
		return
	_click_bubble.global_position = world_pos
	_click_bubble.pop_line(text_str, 2.0)


func _is_modal_blocking() -> bool:
	var par := get_parent()
	if par == null:
		return false
	for modal_name: String in ["PauseMenu", "DestinationsOverlay", "ScoringGuideOverlay"]:
		var m := par.get_node_or_null(modal_name) as CanvasLayer
		if m != null and m.visible:
			return true
	return false


func _hit_test(screen_pos: Vector2) -> Dictionary:
	if _cam == null:
		return {}
	var ro: Vector3 = _cam.project_ray_origin(screen_pos)
	var rd: Vector3 = _cam.project_ray_normal(screen_pos)
	var targets: Array = [
		{"id": "pigeon", "pos": HERO_WORLD_POS + Vector3(0.0, 0.62, 0.0), "r": 0.72},
		{"id": "planet", "pos": PLANET_POS, "r": PLANET_RADIUS},
	]
	for pi: int in range(_orbit_planes.size()):
		targets.append({"id": "plane", "pos": _orbit_planes[pi].global_position, "r": 0.46})
	var best: Dictionary = {}
	var best_d: float = 999.0
	for t: Dictionary in targets:
		var c: Vector3 = t["pos"] as Vector3
		var r: float = float(t["r"])
		var oc: Vector3 = ro - c
		var b: float = oc.dot(rd)
		var cc: float = oc.dot(oc) - r * r
		var disc: float = b * b - cc
		if disc >= 0.0:
			var dist: float = -b - sqrt(disc)
			if dist > 0.1 and dist < best_d:
				best_d = dist
				best = t
	return best


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _cam == null or _is_modal_blocking():
		return
	var vp := get_viewport()
	if vp != null and vp.gui_get_hovered_control() != null:
		if _hovered_id != "":
			_hovered_id = ""
			Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		return
	if event is InputEventMouseMotion:
		var hit: Dictionary = _hit_test((event as InputEventMouseMotion).position)
		var hid: String = String(hit.get("id", ""))
		if hid != _hovered_id:
			_hovered_id = hid
			Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if not hid.is_empty() else Input.CURSOR_ARROW)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var now_ms: int = Time.get_ticks_msec()
			if float(now_ms - _last_click_msec) < CLICK_COOLDOWN_SEC * 1000.0:
				return
			var hit_d: Dictionary = _hit_test(mb.position)
			var id_s: String = String(hit_d.get("id", ""))
			if id_s.is_empty():
				return
			_last_click_msec = now_ms
			var am: Node = get_node_or_null("/root/AudioManager")
			match id_s:
				"planet":
					_planet_turbo_boost = 7.2
					_planet_bounce_scale = 1.07
					if am != null and am.has_method("play_bounce_boing"):
						am.call("play_bounce_boing")
					_show_bubble(PLANET_POS + Vector3(0.0, PLANET_RADIUS + 0.5, 0.9), "Spin faster! Dizzy tourists!")
				"pigeon":
					_hover_react_t = 0.65
					_poke_letter_t = 0.0
					if _poke_letter != null:
						_poke_letter.visible = true
					_anim_crown_z = 0.42
					var ctw := _track_tween(create_tween())
					ctw.tween_property(self, "_anim_crown_spin", TAU, 0.42).from(0.0).set_trans(Tween.TRANS_BACK)
					ctw.parallel().tween_property(self, "_anim_crown_z", 0.0, 0.65).set_delay(0.28)
					if am != null and am.has_method("play_pigeon_coo"):
						am.call("play_pigeon_coo")
					if _pigeon != null:
						_pigeon.trigger_cinematic_blink()
					_show_bubble(HERO_WORLD_POS + Vector3(0.0, 1.82, 0.0), "Watch the feathers!")
				"plane":
					var pos_p: Vector3 = hit_d["pos"] as Vector3
					_spawn_sparkle_burst(pos_p)
					if am != null and am.has_method("play_ui_tick"):
						am.call("play_ui_tick")
					_show_bubble(pos_p + Vector3(0.0, 0.55, 0.0), "Urgent gossip en route.")


func _exit_stage() -> void:
	_kill_all_tweens()
	if _reel != null:
		_reel.cleanup()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func _exit_tree() -> void:
	_exit_stage()


func _update_iris_shader(progress: float) -> void:
	if _iris_mat == null:
		return
	var eased: float = 1.0 - pow(1.0 - clampf(progress, 0.0, 1.0), 3.0)
	_iris_mat.set_shader_parameter("iris_open", eased * 1.45)
	var vp := get_viewport()
	if vp != null:
		var sz: Vector2 = vp.get_visible_rect().size
		if sz.y > 1.0:
			_iris_mat.set_shader_parameter("aspect_ratio", sz.x / sz.y)


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_time_t += dt

	if _iris_active:
		_iris_t += dt
		var p: float = clampf(_iris_t / IRIS_DUR, 0.0, 1.0)
		_update_iris_shader(p)
		if p >= 1.0:
			_iris_active = false
			if _iris_rect != null:
				_iris_rect.visible = false

	if _manual_wardrobe_preview_t > 0.0:
		_manual_wardrobe_preview_t -= dt

	# Gentle ±1.5° cursor-parallax + cinematic breathing dolly + Skit 4 Dutch-tilt roll
	if _cam != null:
		var vp := get_viewport()
		var target_par := Vector2.ZERO
		if vp != null and DisplayServer.get_name() != "headless":
			var sz: Vector2 = vp.get_visible_rect().size
			if sz.x > 10.0 and sz.y > 10.0:
				var mp: Vector2 = vp.get_mouse_position()
				target_par = Vector2(clampf((mp.x / sz.x) * 2.0 - 1.0, -1.0, 1.0), clampf((mp.y / sz.y) * 2.0 - 1.0, -1.0, 1.0))
		_parallax_cur = _parallax_cur.lerp(target_par, minf(1.0, dt * 4.0))
		var max_rad: float = deg_to_rad(1.5)
		var yaw_off: float = -_parallax_cur.x * max_rad
		var pitch_off: float = -_parallax_cur.y * (max_rad * 0.6)
		var breath_z: float = sin(_time_t * 0.9) * 0.14
		var base_dir: Vector3 = (CAM_BASE_POS - CAM_LOOK_BASE).normalized()
		var base_dist: float = (CAM_BASE_POS - CAM_LOOK_BASE).length() - _cam_zoom + breath_z
		var offset_v: Vector3 = (base_dir * base_dist).rotated(Vector3.UP, yaw_off).rotated(Vector3.RIGHT, pitch_off)
		_cam.position = CAM_LOOK_BASE + offset_v
		_cam.look_at(CAM_LOOK_BASE + Vector3(0.18 * _cam_zoom, 0.25 * _cam_zoom, 0.0), Vector3.UP)
		_cam.rotate_object_local(Vector3.BACK, _cam_roll_rad)

	# Planet gentle continuous turn + rubber bounce recovery + click turbo
	if _planet_root != null:
		if _spin_tween == null or not _spin_tween.is_valid():
			_planet_root.rotate_y((0.10 + _planet_turbo_boost) * dt)
		_planet_turbo_boost = maxf(0.0, _planet_turbo_boost - dt * 6.5)
		_planet_bounce_scale = lerpf(_planet_bounce_scale, 1.0, minf(1.0, dt * 9.0))
		var sy: float = 1.0 / maxf(0.8, _planet_bounce_scale)
		_planet_root.scale = Vector3(_planet_bounce_scale, sy, _planet_bounce_scale)

	# Animate quadrant details (windmill, ATC dish, ski gondola, harbor ship & pearl gleam)
	if _q1_windmill_blades != null:
		_q1_windmill_blades.rotation.z = -_time_t * 1.9
	if _q2_radar_dish != null:
		_q2_radar_dish.rotation.y = _time_t * 2.4
	if _q3_gondola != null:
		var g_u: float = sin(_time_t * 0.9) * 0.5 + 0.5
		_q3_gondola.position = _q3_wire_start.lerp(_q3_wire_end, g_u)
	if _q4_ship != null:
		_q4_ship.position = _q4_ship_base_pos + Vector3(0.0, sin(_time_t * 2.2) * 0.015, 0.0)
	if _q4_pearl_gleam != null:
		_q4_pearl_gleam.rotation.z = _time_t * 2.8

	# Moon & twinkling stars crossfade
	if _moon_node != null and _moon_mat != null:
		_moon_node.visible = _night_alpha > 0.02
		_moon_mat.albedo_color.a = _night_alpha * 0.92
	for si: int in range(_star_nodes.size()):
		var sn: MeshInstance3D = _star_nodes[si]
		var smat: StandardMaterial3D = _star_mats[si]
		sn.visible = _night_alpha > 0.04
		smat.albedo_color.a = _night_alpha * (0.45 + 0.50 * (sin(_time_t * 2.8 + float(si) * 1.4) * 0.5 + 0.5))

	# Drifting clouds & wind ribbons
	for cl: Node3D in _clouds_near:
		cl.position.x += dt * 0.14
		if cl.position.x > 9.5:
			cl.position.x = -8.5
	for cl2: Node3D in _clouds_far:
		cl2.position.x += dt * 0.07
		if cl2.position.x > 13.5:
			cl2.position.x = -11.5
	for wi: int in range(_wind_ribbons.size()):
		var wr: MeshInstance3D = _wind_ribbons[wi]
		wr.position.x += dt * (1.45 + float(wi) * 0.25) * _scarf_wind_gain
		if wr.position.x > 8.5:
			wr.position.x = -7.5

	# Orbiting paper airplanes
	for oi: int in range(_orbit_follows.size()):
		var f: PathFollow3D = _orbit_follows[oi]
		f.progress_ratio = fmod(f.progress_ratio + _orbit_speeds[oi] * dt + 1.0, 1.0)

	# Step active skit choreography + paparazzi flash fade
	_step_active_skit_gags(_cur_skit_t)
	if _flash_rect != null:
		if _flash_alpha > 0.01:
			_flash_alpha = maxf(0.0, _flash_alpha - dt * 1.8)
			_flash_rect.visible = true
			_flash_rect.color.a = _flash_alpha
		else:
			_flash_rect.visible = false

	# Click-to-poke tossed mini letter arc
	if _poke_letter != null and _poke_letter_t >= 0.0:
		_poke_letter_t += dt * 1.35
		if _poke_letter_t >= 1.0:
			_poke_letter_t = -1.0
			_poke_letter.visible = false
		else:
			_poke_letter.position = HERO_WORLD_POS + Vector3(-0.35 - _poke_letter_t * 1.1, 0.72 + sin(_poke_letter_t * PI) * 0.8 - _poke_letter_t * 1.2, 0.45 + _poke_letter_t * 1.4)
			_poke_letter.rotation_degrees = Vector3(_poke_letter_t * 380.0, _poke_letter_t * 240.0, 0.0)

	if _star_pop != null and _star_pop.visible:
		_star_pop.rotation_degrees.z = _time_t * 140.0

	var hop_extra: float = 0.0
	var head_yaw_extra: float = 0.0
	if _hover_react_t > 0.0:
		_hover_react_t = maxf(0.0, _hover_react_t - dt)
		hop_extra = sin(clampf(1.0 - _hover_react_t / 0.65, 0.0, 1.0) * PI) * 0.14
	if _dest_glance_t > 0.0:
		_dest_glance_t = maxf(0.0, _dest_glance_t - dt)
		head_yaw_extra = -0.36 * sin(clampf(1.0 - _dest_glance_t / 0.85, 0.0, 1.0) * PI)

	var trot_ph: float = _time_t * 9.5
	var trot_bob: float = absf(sin(trot_ph)) * 0.042 * _anim_trot_gain
	var trot_waddle: float = sin(trot_ph) * 0.065 * _anim_trot_gain

	if _pigeon != null:
		_pigeon.set_cinematic_hero_pose(
			HERO_WORLD_POS + Vector3(0.0, _anim_hop_y + hop_extra + trot_bob, 0.0),
			deg_to_rad(_anim_body_yaw),
			false,
			0.0,
			1.18 + _anim_trot_gain * 0.25,
			_anim_head_tilt + trot_waddle,
			_anim_head_yaw + head_yaw_extra,
			_anim_brow_sq,
			false
		)
	if _foot_l != null and _foot_r != null:
		var lift_l: float = maxf(0.0, sin(trot_ph)) * 0.045 * _anim_trot_gain
		var lift_r: float = maxf(0.0, -sin(trot_ph)) * 0.045 * _anim_trot_gain
		_foot_l.position = _foot_l_base + Vector3(0.0, lift_l, sin(trot_ph) * 0.03 * _anim_trot_gain)
		_foot_r.position = _foot_r_base + Vector3(0.0, lift_r, -sin(trot_ph) * 0.03 * _anim_trot_gain)
		_foot_l.rotation.x = sin(trot_ph) * 0.35 * _anim_trot_gain
		_foot_r.rotation.x = -sin(trot_ph) * 0.35 * _anim_trot_gain
	if _pigeon_crown != null:
		_pigeon_crown.rotation = _crown_base_rot + Vector3(0.0, _anim_crown_spin, _anim_crown_z)
	if _wing_l != null:
		_wing_l.rotation = _wing_l_base_rot + Vector3(-0.32 * _anim_wing_wave_l, 0.0, 0.40 + 0.65 * _anim_wing_wave_l)
	if _wing_r != null:
		_wing_r.rotation = _wing_r_base_rot + Vector3(-0.32 * _anim_wing_wave_r, 0.0, -0.40 - 0.65 * _anim_wing_wave_r)
	if _scarf_tail_root != null:
		var breeze: float = _time_t * (5.2 * _scarf_wind_gain)
		_scarf_tail_root.position = HERO_WORLD_POS + Vector3(0.24, 0.56 + _anim_hop_y + hop_extra + trot_bob, -0.06)
		_scarf_tail_root.rotation = Vector3(sin(breeze * 0.7) * 0.08 * _scarf_wind_gain, -0.10 + sin(breeze) * 0.14 * _scarf_wind_gain, sin(breeze * 0.85) * 0.10 * _scarf_wind_gain)
		if _scarf_tail_seg2 != null:
			_scarf_tail_seg2.rotation = Vector3(cos(breeze) * 0.10 * _scarf_wind_gain, sin(breeze - 0.9) * 0.22 * _scarf_wind_gain, cos(breeze * 0.9) * 0.14 * _scarf_wind_gain)
