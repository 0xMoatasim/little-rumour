class_name TitleStageDirector
extends Node3D

# Spinning Stylized Toy Planetoid Title Stage (ZERO Level 1 assets, ZERO desk/pipe/flat-disc leftovers):
# - Sunlit cerulean-to-apricot sky dome shader (Compatibility / OpenGL 3.3)
# - 8 real volumetric-style multi-sphere 3D cloud clusters drifting at 2 depth layers
# - Glossy teal-cerulean toy planetoid (r=1.65m) on right rule-of-thirds with raised pastel continents
#   & surface-rooted mini props (snow-capped peak, striped lighthouse, clock spire, 2 trees, cottage)
# - 2 tilted dashed golden-white orbital Path3D rings with folded paper airplanes & mini golden envelopes
# - Clean single-crimson-scarf Hero Pigeon perched/trotting atop north pole facing 3/4 forward
# - Seamless 10-second slapstick Tween loop: trot -> toss paper plane loop -> crown-boop + sweatdrop -> wing-flick reset
# - Rate-limited clickable prop gags (>= 0.35s) + gentle ±1.5° cursor parallax (never locks cursor)

const IRIS_DUR: float = 0.72
const PLANET_POS: Vector3 = Vector3(1.62, -0.45, 0.0)
const PLANET_RADIUS: float = 1.65
const HERO_SCALE: float = 1.48
const HERO_WORLD_POS: Vector3 = Vector3(1.62, PLANET_POS.y + PLANET_RADIUS, 0.0)
const HERO_FACE_YAW_DEG: float = 142.0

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
uniform vec3 land_sage : source_color = vec3(0.471, 0.663, 0.447);     // #78A972
uniform vec3 land_meadow : source_color = vec3(0.557, 0.753, 0.498);   // #8EC07F
uniform vec3 land_terra : source_color = vec3(0.812, 0.522, 0.373);    // #CF855F

varying float v_elev;
varying float v_biome;
varying vec3 v_local_n;

float lobe(vec3 p, vec3 c, float r) {
	float d = dot(p, normalize(c));
	return smoothstep(1.0 - r, 1.0 - r * 0.45, d);
}

void vertex() {
	vec3 n = normalize(VERTEX);
	v_local_n = n;
	// Subtle organic coastline wobble
	float wob = 0.032 * sin(n.x * 7.5 + n.z * 5.2) + 0.024 * cos(n.y * 8.1 - n.x * 6.0);
	// Keep North Pole cleanly open as glossy ocean so Hero Pigeon sits centered with zero clipping
	float pole_clear = smoothstep(0.90, 0.74, n.y);

	float m_sage_a = lobe(n, vec3(0.68, 0.56, 0.48), 0.34);
	float m_terra_b = lobe(n, vec3(-0.32, 0.58, 0.75), 0.30);
	float m_meadow_c = lobe(n, vec3(0.20, 0.48, -0.85), 0.36);
	float m_sage_d = lobe(n, vec3(-0.78, 0.44, -0.45), 0.32);
	float m_terra_e = lobe(n, vec3(0.18, -0.52, 0.84), 0.30);
	float m_sage_f = lobe(n, vec3(-0.62, -0.46, 0.64), 0.34);
	float m_meadow_g = lobe(n, vec3(0.76, -0.38, -0.52), 0.36);

	float raw_h = max(max(max(m_sage_a, m_terra_b), max(m_meadow_c, m_sage_d)), max(max(m_terra_e, m_sage_f), m_meadow_g));
	float elev = clamp((raw_h + wob) * pole_clear, 0.0, 1.0);
	v_elev = elev;

	// Biome tint (0 = sage, 0.5 = meadow, 1.0 = terracotta)
	float terra_w = max(m_terra_b, m_terra_e);
	float meadow_w = max(m_meadow_c, m_meadow_g);
	v_biome = clamp(terra_w * 1.1 + meadow_w * 0.45, 0.0, 1.0);

	// Flush radial elevation hugging the globe tightly (zero UFO/saucer overhangs!)
	float coast_step = smoothstep(0.26, 0.42, elev);
	float land_step = smoothstep(0.46, 0.68, elev);
	float disp = coast_step * 0.022 + land_step * 0.036;
	VERTEX += n * disp;
}

void fragment() {
	float shallow_mask = smoothstep(0.10, 0.32, v_elev);
	float coast_mask = smoothstep(0.26, 0.42, v_elev);
	float land_mask = smoothstep(0.46, 0.64, v_elev);

	vec3 ocean_col = mix(ocean_deep, ocean_shallow, shallow_mask * 0.85);
	vec3 land_col = mix(land_sage, land_meadow, smoothstep(0.20, 0.55, v_biome));
	land_col = mix(land_col, land_terra, smoothstep(0.65, 0.95, v_biome));

	vec3 col = mix(ocean_col, coast_cream, coast_mask);
	col = mix(col, land_col, land_mask);

	ALBEDO = col;
	ROUGHNESS = mix(0.28, 0.86, coast_mask);
	SPECULAR = mix(0.55, 0.14, coast_mask);
}
"""

const CONTACT_SHADOW_SHADER_CODE: String = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform vec3 shadow_color : source_color = vec3(0.039, 0.145, 0.220); // #0A2538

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
var _orbit_follows: Array[PathFollow3D] = []
var _orbit_speeds: PackedFloat32Array = PackedFloat32Array([0.16, -0.12])
var _orbit_planes: Array[Node3D] = []

var _boop_path: Path3D = null
var _boop_follow: PathFollow3D = null
var _boop_plane: Node3D = null
var _sweatdrop: Node3D = null
var _star_pop: Node3D = null
var _sparkle_dots: Array[MeshInstance3D] = []
var _click_bubble: ComicBubble3D = null

var _loop_tween: Tween = null
var _boop_active_override: bool = false
var _time_t: float = 0.0
var _iris_t: float = 0.0
var _iris_active: bool = true
var _parallax_cur: Vector2 = Vector2.ZERO
var _planet_turbo_boost: float = 0.0
var _hover_react_t: float = 0.0
var _dest_glance_t: float = 0.0
var _hovered_id: String = ""
var _last_click_msec: int = -1000

# Tween-driven animation channels
var _anim_trot_gain: float = 1.0
var _anim_hop_y: float = 0.0
var _anim_body_yaw: float = HERO_FACE_YAW_DEG
var _anim_head_yaw: float = 0.0
var _anim_head_tilt: float = 0.0
var _anim_brow_sq: float = 0.22
var _anim_crown_z: float = 0.0
var _anim_crown_spin: float = 0.0
var _anim_wing_fix: float = 0.0
var _anim_plane_t: float = -1.0
var _anim_plane_toss: float = 0.0


func _ready() -> void:
	_cam = get_node_or_null("TitleStageCamera") as Camera3D
	_iris_rect = get_node_or_null("IrisLayer/IrisRect") as ColorRect
	_warm_key = get_node_or_null("WarmKeyLight") as DirectionalLight3D
	_cool_fill = get_node_or_null("CoolFillLight") as DirectionalLight3D
	if _iris_rect != null and _iris_rect.material is ShaderMaterial:
		_iris_mat = _iris_rect.material as ShaderMaterial

	_build_sky_dome_and_clouds()
	_build_toy_planetoid()
	_build_orbital_trails_and_planes()
	_build_boop_plane_path_and_fx()
	_spawn_clean_hero_pigeon()

	var sm: Node = get_node_or_null("/root/SaveManager")
	var tw: bool = true
	if sm != null and sm.has_method("get_setting"):
		tw = bool(sm.call("get_setting", "twilight_mode", true))
	apply_mood_palette(tw)

	if _cam != null:
		_cam.fov = 40.0
		_cam.current = true
		_cam.position = CAM_BASE_POS
		_cam.look_at(CAM_LOOK_BASE, Vector3.UP)
		_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	start_iris_sweep(false)
	_start_10s_slapstick_loop()


func apply_mood_palette(twilight_on: bool) -> void:
	if _sky_mat != null:
		if twilight_on:
			_sky_mat.set_shader_parameter("zenith_color", Color.html("#1E508A"))
			_sky_mat.set_shader_parameter("mid_sky_color", Color.html("#4B93D4"))
			_sky_mat.set_shader_parameter("horizon_glow_color", Color.html("#F9D8AE"))
			_sky_mat.set_shader_parameter("lower_sky_color", Color(0.22, 0.467, 0.725))
		else:
			_sky_mat.set_shader_parameter("zenith_color", Color.html("#2460A3"))
			_sky_mat.set_shader_parameter("mid_sky_color", Color.html("#62A8E5"))
			_sky_mat.set_shader_parameter("horizon_glow_color", Color.html("#FFE5BF"))
			_sky_mat.set_shader_parameter("lower_sky_color", Color(0.32, 0.60, 0.85))
	if _warm_key != null:
		_warm_key.light_energy = 0.95 if twilight_on else 1.0
	if _cool_fill != null:
		_cool_fill.light_energy = 0.42 if twilight_on else 0.48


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
	# Clicking `?` pin triggers the crown-boop gag immediately!
	_trigger_immediate_crown_boop()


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

	# Compatibility-safe matte puffy cloud shader (cream top -> lavender-blue underside #B6C7E8)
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
		var cl := _make_puffy_cloud(cloud_mat, 0.92 + float(i % 2) * 0.16, i)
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
		var cl2 := _make_puffy_cloud(cloud_mat, 1.38 + float(j % 2) * 0.24, j + 10)
		cl2.position = far_spots[j]
		add_child(cl2)
		_clouds_far.append(cl2)


func _make_puffy_cloud(mat: Material, sc: float, seed_idx: int) -> Node3D:
	# Volumetric-style cloud cluster made of 6 overlapping scaled SphereMesh puffs (ZERO flat discs!)
	var cl := Node3D.new()
	var puff_layout: Array = [
		[Vector3(0.0, 0.26, 0.0),      Vector3(0.68, 0.56, 0.54)],
		[Vector3(-0.56, 0.06, 0.08),   Vector3(0.54, 0.44, 0.46)],
		[Vector3(0.58, 0.08, -0.06),   Vector3(0.56, 0.46, 0.48)],
		[Vector3(-0.98, -0.10, -0.04), Vector3(0.38, 0.30, 0.36)],
		[Vector3(1.02, -0.08, 0.05),   Vector3(0.40, 0.32, 0.36)],
		[Vector3(0.18, -0.12, 0.22),   Vector3(0.52, 0.34, 0.42)],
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
		var off: Vector3 = entry[0] as Vector3
		var sz: Vector3 = entry[1] as Vector3
		mi.position = off * sc + Vector3(0.0, sin(float(seed_idx + k) * 1.7) * 0.05 * sc, 0.0)
		mi.scale = sz * sc
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cl.add_child(mi)
	return cl


func _align_to_normal(n: Vector3) -> Basis:
	var up: Vector3 = n.normalized()
	var ref: Vector3 = Vector3.RIGHT if absf(up.y) > 0.92 else Vector3.UP
	var right: Vector3 = ref.cross(up).normalized()
	var fwd: Vector3 = up.cross(right).normalized()
	return Basis(right, up, fwd)


func _sphere_dir(lat_deg: float, lon_deg: float) -> Vector3:
	var lat: float = deg_to_rad(lat_deg)
	var lon: float = deg_to_rad(lon_deg)
	return Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon)).normalized()


func _build_toy_planetoid() -> void:
	_planet_root = Node3D.new()
	_planet_root.name = "PlanetRoot"
	_planet_root.position = PLANET_POS
	add_child(_planet_root)

	# 1) High-res sphere with flush curved spherical continents (ZERO UFO/saucer overhangs!)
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

	# 2) Soft radial-fade dark-teal contact shadow right beneath both yellow feet on sphere top!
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

	# 3) Recognizable miniature stylized landmarks seated upright along visible upper-front/right curve!
	# Coordinates match our raised continent lobes so ZERO props float or poke out sideways!
	_add_snow_peak(Vector3(0.68, 0.56, 0.48).normalized())
	_add_mini_tree(Vector3(0.56, 0.60, 0.57).normalized(), 0.96)
	_add_lighthouse(Vector3(-0.32, 0.58, 0.75).normalized())
	_add_mini_tree(Vector3(-0.46, 0.55, 0.70).normalized(), 0.88)
	_add_clock_spire(Vector3(0.20, 0.48, -0.85).normalized())
	_add_mini_cottage(Vector3(-0.78, 0.44, -0.45).normalized())
	_add_mini_tree(Vector3(-0.68, 0.52, -0.52).normalized(), 0.92)


func _add_snow_peak(n: Vector3) -> void:
	var root := Node3D.new()
	root.transform = Transform3D(_align_to_normal(n), n * (PLANET_RADIUS + 0.04))
	var m_rock := _mat(Color.html("#7F8C99"), 0.88)
	var m_snow := _mat(Color.html("#F6F9FC"), 0.82)
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.04
	cm.bottom_radius = 0.30
	cm.height = 0.48
	cm.radial_segments = 8
	cone.mesh = cm
	cone.material_override = m_rock
	cone.position = Vector3(0.0, 0.20, 0.0)
	root.add_child(cone)
	var cap := MeshInstance3D.new()
	var capm := CylinderMesh.new()
	capm.top_radius = 0.01
	capm.bottom_radius = 0.13
	capm.height = 0.20
	capm.radial_segments = 8
	cap.mesh = capm
	cap.material_override = m_snow
	cap.position = Vector3(0.0, 0.36, 0.0)
	root.add_child(cap)
	_planet_root.add_child(root)


func _add_lighthouse(n: Vector3) -> void:
	var root := Node3D.new()
	root.transform = Transform3D(_align_to_normal(n), n * (PLANET_RADIUS + 0.04))
	var m_white := _mat(Color.html("#FAF6EE"), 0.80)
	var m_red := _mat(Color.html("#D94A3F"), 0.78)
	var m_glow := _mat(Color.html("#FFE48F"), 0.2, 0.0, false, Color.html("#FFE48F"), 1.6)
	for i: int in range(3):
		var seg := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.095 - float(i) * 0.015
		sm.bottom_radius = 0.115 - float(i) * 0.015
		sm.height = 0.15
		sm.radial_segments = 12
		seg.mesh = sm
		seg.material_override = m_red if (i % 2 == 1) else m_white
		seg.position = Vector3(0.0, 0.075 + float(i) * 0.145, 0.0)
		root.add_child(seg)
	var lamp := MeshInstance3D.new()
	var lm := SphereMesh.new()
	lm.radius = 0.068
	lm.height = 0.12
	lamp.mesh = lm
	lamp.material_override = m_glow
	lamp.position = Vector3(0.0, 0.48, 0.0)
	root.add_child(lamp)
	var dome := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.01
	dm.bottom_radius = 0.085
	dm.height = 0.09
	dm.radial_segments = 10
	dome.mesh = dm
	dome.material_override = m_red
	dome.position = Vector3(0.0, 0.56, 0.0)
	root.add_child(dome)
	_planet_root.add_child(root)


func _add_clock_spire(n: Vector3) -> void:
	var root := Node3D.new()
	root.transform = Transform3D(_align_to_normal(n), n * (PLANET_RADIUS + 0.04))
	var m_wall := _mat(Color.html("#F2E5CE"), 0.86)
	var m_roof := _mat(Color.html("#C2553E"), 0.82)
	var m_face := _mat(Color.html("#FFF8E7"), 0.65)
	var tower := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.20, 0.44, 0.20)
	tower.mesh = tm
	tower.material_override = m_wall
	tower.position = Vector3(0.0, 0.20, 0.0)
	root.add_child(tower)
	var face := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 0.06
	fm.bottom_radius = 0.06
	fm.height = 0.02
	face.mesh = fm
	face.material_override = m_face
	face.position = Vector3(0.0, 0.30, 0.105)
	face.rotation.x = PI * 0.5
	root.add_child(face)
	var roof := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.01
	rm.bottom_radius = 0.16
	rm.height = 0.24
	rm.radial_segments = 4
	roof.mesh = rm
	roof.material_override = m_roof
	roof.position = Vector3(0.0, 0.52, 0.0)
	roof.rotation.y = PI * 0.25
	root.add_child(roof)
	_planet_root.add_child(root)


func _add_mini_tree(n: Vector3, sc: float) -> void:
	var root := Node3D.new()
	root.transform = Transform3D(_align_to_normal(n).scaled(Vector3.ONE * sc), n * (PLANET_RADIUS + 0.04))
	var m_trunk := _mat(Color.html("#6B4A34"), 0.90)
	var m_leaf := _mat(Color.html("#4F8F4F"), 0.86)
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.032
	tm.bottom_radius = 0.045
	tm.height = 0.20
	trunk.mesh = tm
	trunk.material_override = m_trunk
	trunk.position = Vector3(0.0, 0.09, 0.0)
	root.add_child(trunk)
	var crown := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.14
	cm.height = 0.26
	cm.radial_segments = 12
	cm.rings = 8
	crown.mesh = cm
	crown.material_override = m_leaf
	crown.position = Vector3(0.0, 0.24, 0.0)
	root.add_child(crown)
	_planet_root.add_child(root)


func _add_mini_cottage(n: Vector3) -> void:
	var root := Node3D.new()
	root.transform = Transform3D(_align_to_normal(n), n * (PLANET_RADIUS + 0.04))
	var m_wall := _mat(Color.html("#F7EEDB"), 0.86)
	var m_roof := _mat(Color.html("#CA5A42"), 0.82)
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.24, 0.18, 0.20)
	body.mesh = bm
	body.material_override = m_wall
	body.position = Vector3(0.0, 0.08, 0.0)
	root.add_child(body)
	var roof := MeshInstance3D.new()
	var rm := PrismMesh.new()
	rm.size = Vector3(0.28, 0.16, 0.24)
	roof.mesh = rm
	roof.material_override = m_roof
	roof.position = Vector3(0.0, 0.24, 0.0)
	root.add_child(roof)
	_planet_root.add_child(root)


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

	# Trailing wax-sealed mini golden envelope tucked snugly right behind the paper plane tail!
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
	# Sleek continuous thin golden-white orbital hairline rings (ZERO stray disconnected white dash bars!)
	var m_ring := _mat(Color(1.0, 0.95, 0.78, 0.58), 0.35, 0.0, false, Color(1.0, 0.91, 0.62), 0.45)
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
		tm.inner_radius = r - 0.010
		tm.outer_radius = r + 0.010
		tm.rings = 64
		tm.ring_segments = 6
		torus_mi.mesh = tm
		torus_mi.material_override = m_ring
		torus_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(torus_mi)

		# Smooth Path3D + PathFollow3D with folded paper airplane + mini golden envelope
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


func _build_boop_plane_path_and_fx() -> void:
	# Dedicated angled Path3D loop for the 10-second slapstick crown-boop gag
	_boop_path = Path3D.new()
	_boop_path.name = "CrownBoopPath"
	var c := Curve3D.new()
	var crown_pt: Vector3 = HERO_WORLD_POS + Vector3(0.0, 1.05 * HERO_SCALE * 0.85, 0.0)
	c.add_point(HERO_WORLD_POS + Vector3(0.28, 0.72, 0.45))      # Toss start
	c.add_point(PLANET_POS + Vector3(2.85, 1.65, -0.40))         # Sweeps right
	c.add_point(PLANET_POS + Vector3(0.20, 0.85, -2.95))         # Whirls behind planet
	c.add_point(PLANET_POS + Vector3(-2.45, 1.85, 0.35))         # Whips out opposite side!
	c.add_point(crown_pt)                                        # BOOP crown!
	c.add_point(HERO_WORLD_POS + Vector3(-0.78, 1.15, 0.65))     # Glides clear off left
	_boop_path.curve = c
	add_child(_boop_path)

	_boop_follow = PathFollow3D.new()
	_boop_follow.loop = false
	_boop_follow.rotation_mode = PathFollow3D.ROTATION_ORIENTED
	_boop_path.add_child(_boop_follow)
	_boop_plane = _make_paper_plane_with_envelope()
	_boop_plane.scale = Vector3.ONE * 1.15
	_boop_plane.visible = false
	_boop_follow.add_child(_boop_plane)

	# Anime blue sweatdrop manpu
	_sweatdrop = Node3D.new()
	_sweatdrop.visible = false
	var sw_m := _mat(Color.html("#38BDF8"), 0.18, 0.0, false, Color.html("#38BDF8"), 0.65)
	var sw_b := MeshInstance3D.new()
	var sb := SphereMesh.new()
	sb.radius = 0.095
	sb.height = 0.22
	sw_b.mesh = sb
	sw_b.material_override = sw_m
	_sweatdrop.add_child(sw_b)
	_sweatdrop.position = HERO_WORLD_POS + Vector3(0.46, 1.16, 0.26)
	add_child(_sweatdrop)

	# Tiny golden star pop on crown boop
	_star_pop = Node3D.new()
	_star_pop.visible = false
	var sp_m := _mat(Color.html("#F5C542"), 0.2, 0.0, false, Color.html("#F5C542"), 1.8)
	var bar_h := MeshInstance3D.new()
	var bhm := BoxMesh.new()
	bhm.size = Vector3(0.38, 0.055, 0.03)
	bar_h.mesh = bhm
	bar_h.material_override = sp_m
	_star_pop.add_child(bar_h)
	var bar_v := MeshInstance3D.new()
	var bvm := BoxMesh.new()
	bvm.size = Vector3(0.055, 0.38, 0.03)
	bar_v.mesh = bvm
	bar_v.material_override = sp_m
	_star_pop.add_child(bar_v)
	_star_pop.position = HERO_WORLD_POS + Vector3(-0.08, 1.38, 0.28)
	add_child(_star_pop)

	# Golden sparkle trail dots for clicking orbiting plane/envelope
	var d_m := _mat(Color.html("#FFE278"), 0.2, 0.0, false, Color.html("#FFE278"), 1.5)
	var d_mesh := SphereMesh.new()
	d_mesh.radius = 0.065
	d_mesh.height = 0.13
	for di: int in range(8):
		var dot := MeshInstance3D.new()
		dot.mesh = d_mesh
		dot.material_override = d_m
		dot.visible = false
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dot)
		_sparkle_dots.append(dot)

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
	_pigeon.sync_cosmetic_from_save()

	# Strictly hide satchel, teal/pink collar, violet sheen, reticle & shadow decal on Title instance!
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

	# Hide stiff pink/crimson tail ring if present & attach smooth animated fluttering crimson scarf tail!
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


func _start_10s_slapstick_loop() -> void:
	if _loop_tween != null and _loop_tween.is_valid():
		_loop_tween.kill()
	_loop_tween = create_tween()
	_loop_tween.set_loops()

	# Reset at loop boundary
	_loop_tween.tween_callback(func() -> void:
		_anim_trot_gain = 1.0
		_anim_hop_y = 0.0
		_anim_body_yaw = HERO_FACE_YAW_DEG
		_anim_head_yaw = 0.0
		_anim_head_tilt = 0.0
		_anim_brow_sq = 0.22
		_anim_crown_z = 0.0
		_anim_wing_fix = 0.0
		_anim_plane_t = -1.0
		if _boop_plane != null:
			_boop_plane.visible = false
		if _sweatdrop != null:
			_sweatdrop.visible = false
		if _star_pop != null:
			_star_pop.visible = false
	)

	# 0.0–3.2s: Brisk boss trot atop rotating planet, glances left at Continue then smugly at camera!
	_loop_tween.tween_property(self, "_anim_head_yaw", 0.34, 0.85).set_trans(Tween.TRANS_SINE)
	_loop_tween.tween_interval(0.55)
	_loop_tween.tween_property(self, "_anim_head_yaw", 0.0, 0.70).set_trans(Tween.TRANS_SINE)
	_loop_tween.tween_property(self, "_anim_brow_sq", 0.42, 0.55)
	_loop_tween.tween_interval(0.55)

	# 3.2–6.2s: Stops, puffs chest, tosses folded glowing paper plane around Path3D behind planet!
	_loop_tween.tween_property(self, "_anim_trot_gain", 0.0, 0.25)
	_loop_tween.parallel().tween_property(self, "_anim_hop_y", 0.14, 0.22).set_trans(Tween.TRANS_QUAD)
	_loop_tween.tween_property(self, "_anim_hop_y", 0.0, 0.18).set_trans(Tween.TRANS_BOUNCE)
	_loop_tween.parallel().tween_callback(func() -> void:
		if _boop_plane != null:
			_boop_plane.visible = true
	)
	_loop_tween.tween_method(func(t: float) -> void:
		_anim_plane_t = t
	, 0.0, 0.78, 2.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# 6.2–8.4s: Plane whips out opposite side -> lightly boops golden crown crooked + sweatdrop + 0.4s deadpan freeze!
	_loop_tween.tween_method(func(t: float) -> void:
		_anim_plane_t = t
	, 0.78, 1.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_loop_tween.tween_callback(func() -> void:
		_trigger_boop_visuals()
		if _boop_plane != null:
			_boop_plane.visible = false
	)
	_loop_tween.tween_property(self, "_anim_hop_y", 0.14, 0.11)
	_loop_tween.tween_property(self, "_anim_hop_y", 0.0, 0.24).set_trans(Tween.TRANS_BOUNCE)
	_loop_tween.tween_interval(0.42) # Deadpan freeze!

	# 8.4–10.0s: Dignified wing-flick straightens crown, smug head-tilt, resumes trotting seamlessly!
	_loop_tween.tween_property(self, "_anim_wing_fix", 1.0, 0.36).set_trans(Tween.TRANS_SINE)
	_loop_tween.tween_property(self, "_anim_crown_z", 0.0, 0.34).set_trans(Tween.TRANS_BACK)
	_loop_tween.parallel().tween_property(self, "_anim_wing_fix", 0.0, 0.36)
	_loop_tween.tween_callback(func() -> void:
		if _sweatdrop != null:
			_sweatdrop.visible = false
		if _star_pop != null:
			_star_pop.visible = false
	)
	_loop_tween.tween_property(self, "_anim_head_tilt", -0.14, 0.32).set_trans(Tween.TRANS_SINE)
	_loop_tween.tween_property(self, "_anim_head_tilt", 0.0, 0.32).set_trans(Tween.TRANS_SINE)
	_loop_tween.parallel().tween_property(self, "_anim_trot_gain", 1.0, 0.32)


func _trigger_boop_visuals() -> void:
	_anim_crown_z = 0.50
	if _sweatdrop != null:
		_sweatdrop.visible = true
	if _star_pop != null:
		_star_pop.visible = true
		_star_pop.scale = Vector3.ONE
	if _pigeon != null:
		_pigeon.trigger_cinematic_blink()


func _trigger_immediate_crown_boop() -> void:
	if _boop_active_override:
		return
	_boop_active_override = true
	_trigger_boop_visuals()
	var tw := create_tween()
	tw.tween_property(self, "_anim_hop_y", 0.16, 0.12)
	tw.tween_property(self, "_anim_hop_y", 0.0, 0.24).set_trans(Tween.TRANS_BOUNCE)
	tw.tween_interval(0.40)
	tw.tween_property(self, "_anim_wing_fix", 1.0, 0.32)
	tw.tween_property(self, "_anim_crown_z", 0.0, 0.30).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(self, "_anim_wing_fix", 0.0, 0.32)
	tw.tween_callback(func() -> void:
		if _sweatdrop != null:
			_sweatdrop.visible = false
		if _star_pop != null:
			_star_pop.visible = false
		_boop_active_override = false
	)


func _spawn_sparkle_burst(origin: Vector3) -> void:
	for i: int in range(_sparkle_dots.size()):
		var dot: MeshInstance3D = _sparkle_dots[i]
		dot.visible = true
		dot.global_position = origin
		dot.scale = Vector3.ONE
		var a: float = TAU * float(i) / float(_sparkle_dots.size())
		var target := origin + Vector3(cos(a) * 0.65, sin(a) * 0.45 + 0.15, sin(a * 2.0) * 0.25)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(dot, "global_position", target, 0.48)
		tw.tween_property(dot, "scale", Vector3(0.05, 0.05, 0.05), 0.48)
		tw.chain().tween_callback(func() -> void: dot.visible = false)


func _show_bubble(world_pos: Vector3, text_str: String) -> void:
	if _click_bubble == null:
		return
	_click_bubble.global_position = world_pos
	_click_bubble.pop_line(text_str, 2.0)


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
	if not visible or _cam == null:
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
			match id_s:
				"planet":
					_planet_turbo_boost = 7.5
					_show_bubble(PLANET_POS + Vector3(0.0, PLANET_RADIUS + 0.5, 0.9), "Spin faster. Confuse everyone.")
				"pigeon":
					_hover_react_t = 0.65
					var ctw := create_tween()
					ctw.tween_property(self, "_anim_crown_spin", TAU, 0.45).from(0.0).set_trans(Tween.TRANS_BACK)
					if _pigeon != null:
						_pigeon.trigger_cinematic_blink()
					_show_bubble(HERO_WORLD_POS + Vector3(0.0, 1.82, 0.0), "I run this hemisphere.")
				"plane":
					var pos_p: Vector3 = hit_d["pos"] as Vector3
					_spawn_sparkle_burst(pos_p)
					_show_bubble(pos_p + Vector3(0.0, 0.55, 0.0), "Urgent gossip en route.")


func _exit_stage() -> void:
	if _loop_tween != null and _loop_tween.is_valid():
		_loop_tween.kill()
	_loop_tween = null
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

	# Gentle ±1.5° cursor-parallax drift (never locks cursor)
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
		var offset_v: Vector3 = (CAM_BASE_POS - CAM_LOOK_BASE).rotated(Vector3.UP, yaw_off).rotated(Vector3.RIGHT, pitch_off)
		_cam.position = CAM_LOOK_BASE + offset_v
		_cam.look_at(CAM_LOOK_BASE, Vector3.UP)

	# Rotating stylized toy planetoid (with click turbo boost decay)
	if _planet_root != null:
		_planet_root.rotate_y((0.36 + _planet_turbo_boost) * dt)
		_planet_turbo_boost = maxf(0.0, _planet_turbo_boost - dt * 6.5)

	# Drifting volumetric 3D cloud clusters across 2 depth layers
	for cl: Node3D in _clouds_near:
		cl.position.x += dt * 0.14
		if cl.position.x > 9.5:
			cl.position.x = -8.5
	for cl2: Node3D in _clouds_far:
		cl2.position.x += dt * 0.07
		if cl2.position.x > 13.5:
			cl2.position.x = -11.5

	# Smoothly glide the 2 orbiting paper airplanes along Path3D rings
	for oi: int in range(_orbit_follows.size()):
		var f: PathFollow3D = _orbit_follows[oi]
		f.progress_ratio = fmod(f.progress_ratio + _orbit_speeds[oi] * dt + 1.0, 1.0)

	# Advance slapstick crown-boop Path3D plane
	if _boop_follow != null and _anim_plane_t >= 0.0:
		_boop_follow.progress_ratio = clampf(_anim_plane_t, 0.0, 1.0)

	if _star_pop != null and _star_pop.visible:
		_star_pop.rotation_degrees.z = _time_t * 140.0

	# Hover & Destinations reactions
	var hop_extra: float = 0.0
	var head_yaw_extra: float = 0.0
	if _hover_react_t > 0.0:
		_hover_react_t = maxf(0.0, _hover_react_t - dt)
		hop_extra = sin(clampf(1.0 - _hover_react_t / 0.65, 0.0, 1.0) * PI) * 0.14
	if _dest_glance_t > 0.0:
		_dest_glance_t = maxf(0.0, _dest_glance_t - dt)
		head_yaw_extra = -0.36 * sin(clampf(1.0 - _dest_glance_t / 0.85, 0.0, 1.0) * PI)

	# Cute alternating trot bob atop the spinning planetoid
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
	# Lift/tuck both downward wings slightly outward so blue feather tips sit cleanly above the sphere!
	if _wing_l != null:
		_wing_l.rotation = _wing_l_base_rot + Vector3(0.0, 0.0, 0.24)
	if _wing_r != null:
		if _anim_wing_fix > 0.01:
			_wing_r.rotation = _wing_r_base_rot + Vector3(-0.35 * _anim_wing_fix, 0.25 * _anim_wing_fix, -0.24 - 0.56 * _anim_wing_fix)
		else:
			_wing_r.rotation = _wing_r_base_rot + Vector3(0.0, 0.0, -0.24)
	# Smooth animated crimson scarf tail fluttering gently to the right in the sky breeze!
	if _scarf_tail_root != null:
		var breeze: float = _time_t * 5.2
		_scarf_tail_root.position = HERO_WORLD_POS + Vector3(0.24, 0.56 + _anim_hop_y + hop_extra + trot_bob, -0.06)
		_scarf_tail_root.rotation = Vector3(sin(breeze * 0.7) * 0.08, -0.10 + sin(breeze) * 0.14, sin(breeze * 0.85) * 0.10)
		if _scarf_tail_seg2 != null:
			_scarf_tail_seg2.rotation = Vector3(cos(breeze) * 0.10, sin(breeze - 0.9) * 0.22, cos(breeze * 0.9) * 0.14)
