class_name ShopTownhouse
extends StaticBody3D

# Handcrafted modular European shop/townhouse with recessed door alcove, shutters,
# Juliet balconies, skylights, chimney smoke, and thematic street-level props.

const SURFACE_SHADER: Shader = preload("res://shaders/stylized_surface.gdshader")
const PROP_OUTLINE_MAT: Material = preload("res://resources/mat_prop_outline.tres")

@export var building_size: Vector3 = Vector3(8.6, 8.2, 6.2)
@export var wall_color: Color = Color(0.875, 0.784, 0.635, 1.0)     # #DFC8A2
@export var roof_color: Color = Color(0.710, 0.314, 0.208, 1.0)     # #B55035
@export var shop_type: String = "none"  # none | bakery | post_office | florist | bookshop | cafe
@export var sign_text: String = ""
@export var teal_awning: bool = false
@export var has_chimney_smoke: bool = true

static var _shared_mats: Dictionary = {}


func _ready() -> void:
	collision_layer = 3
	_build_architecture()


func _surf(key: String, mode: int, base: Color, accent: Color, scale: Vector2, strength: float = 0.35, outline: bool = false) -> ShaderMaterial:
	if _shared_mats.has(key):
		return _shared_mats[key] as ShaderMaterial
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = SURFACE_SHADER
	m.set_shader_parameter("pattern_mode", mode)
	m.set_shader_parameter("base_color", base)
	m.set_shader_parameter("accent_color", accent)
	m.set_shader_parameter("detail_scale", scale)
	m.set_shader_parameter("roughness_val", 0.90)
	m.set_shader_parameter("pattern_strength", strength)
	if outline:
		m.next_pass = PROP_OUTLINE_MAT
	_shared_mats[key] = m
	return m


func _flat(key: String, col: Color, rough: float = 0.88, emit_col: Color = Color.BLACK, emit_e: float = 0.0) -> StandardMaterial3D:
	if _shared_mats.has(key):
		return _shared_mats[key] as StandardMaterial3D
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit_col
		m.emission_energy_multiplier = emit_e
	_shared_mats[key] = m
	return m


func _add_box(pos: Vector3, size: Vector3, mat: Material, with_col: bool = false, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	var t := Transform3D(Basis.from_euler(Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z))), pos)
	mi.transform = t
	add_child(mi)

	if with_col:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		cs.transform = t
		add_child(cs)
	return mi


func _build_architecture() -> void:
	var whd: Vector3 = building_size
	var m_wall := _surf("wall_" + wall_color.to_html(false), 0, wall_color, wall_color.darkened(0.11), Vector2(4.2, 4.2))
	var m_roof := _surf("roof_" + roof_color.to_html(false), 1, roof_color, roof_color.darkened(0.16), Vector2(5.5, 5.5), 0.45)
	var m_stone := _surf("shop_stone", 4, Color.html("#9E988E"), Color.html("#7E7970"), Vector2(4.5, 4.5), 0.38)
	var m_wood := _surf("shop_wood", 2, Color.html("#785035"), Color.html("#52351F"), Vector2(6.5, 6.5), 0.42)
	var m_iron := _flat("shop_iron", Color.html("#2A313A"), 0.58)
	var m_brass := _flat("shop_brass", Color.html("#D9A83B"), 0.35)
	var m_glass_warm := _flat("shop_glass_warm", Color.html("#F2D99B"), 0.30, Color.html("#F0C86E"), 0.35)
	var m_glass_cool := _flat("shop_glass_cool", Color.html("#4E738C"), 0.35)
	var m_cornice := _surf("shop_cornice", 0, Color.html("#DED2BE"), Color.html("#C2B59E"), Vector2(5.5, 5.5), 0.25)
	var m_chimney := _surf("shop_chimney", 4, Color.html("#A85842"), Color.html("#803F2E"), Vector2(6.0, 6.0), 0.42)

	# 1. Stone ground plinth & raised front doorstep
	_add_box(Vector3(0.0, 0.55, 0.0), Vector3(whd.x + 0.16, 1.1, whd.z + 0.16), m_stone, true)
	_add_box(Vector3(0.0, 0.12, whd.z * 0.5 + 0.34), Vector3(2.2, 0.24, 0.65), m_stone, true)

	# 2. Recessed doorway alcove built from left/right flanking bays & upper body
	var door_w: float = 1.65
	var recess_d: float = 0.48
	var bay_w: float = (whd.x - door_w) * 0.5
	var door_h: float = 2.85

	# Upper full torso above doorway height
	_add_box(Vector3(0.0, door_h + (whd.y - door_h) * 0.5, 0.0), Vector3(whd.x, whd.y - door_h, whd.z), m_wall, true)
	# Rear half behind alcove
	_add_box(Vector3(0.0, door_h * 0.5, -recess_d * 0.5), Vector3(whd.x, door_h, whd.z - recess_d), m_wall, true)
	# Left & Right front piers framing recessed alcove
	_add_box(Vector3(-whd.x * 0.5 + bay_w * 0.5, door_h * 0.5, whd.z * 0.5 - recess_d * 0.5), Vector3(bay_w, door_h, recess_d), m_wall, true)
	_add_box(Vector3(whd.x * 0.5 - bay_w * 0.5, door_h * 0.5, whd.z * 0.5 - recess_d * 0.5), Vector3(bay_w, door_h, recess_d), m_wall, true)

	var front_z: float = whd.z * 0.5 + 0.04
	var alcove_back_z: float = whd.z * 0.5 - recess_d

	# Framed paneled wooden door + brass doorknob + stone lintel inside recess
	_add_box(Vector3(0.0, 1.38, alcove_back_z + 0.06), Vector3(1.38, 2.45, 0.10), m_wood)
	_add_box(Vector3(0.0, 2.68, alcove_back_z + 0.24), Vector3(1.88, 0.22, 0.42), m_cornice)
	_add_box(Vector3(0.46, 1.25, alcove_back_z + 0.14), Vector3(0.10, 0.10, 0.10), m_brass)

	# Ground-floor shopfront display windows flanking the recessed entrance
	if bay_w >= 2.1:
		for sx: float in [-whd.x * 0.5 + bay_w * 0.5, whd.x * 0.5 - bay_w * 0.5]:
			_add_box(Vector3(sx, 1.55, front_z), Vector3(1.55, 1.45, 0.10), m_wood)
			_add_box(Vector3(sx, 1.55, front_z + 0.03), Vector3(1.32, 1.20, 0.08), m_glass_warm)
			_add_box(Vector3(sx, 0.80, front_z + 0.12), Vector3(1.68, 0.16, 0.26), m_stone)

	# Horizontal timber belt + vertical corner posts
	_add_box(Vector3(0.0, 3.45, front_z), Vector3(whd.x + 0.14, 0.20, 0.14), m_wood)
	_add_box(Vector3(-whd.x * 0.47, whd.y * 0.5, front_z), Vector3(0.22, whd.y, 0.14), m_wood)
	_add_box(Vector3(whd.x * 0.47, whd.y * 0.5, front_z), Vector3(0.22, whd.y, 0.14), m_wood)

	# Upper multi-pane windows with cross mullions, shutters & Juliet balcony + flower box
	var win_y: float = whd.y * 0.68
	for wx: float in [-whd.x * 0.26, whd.x * 0.26]:
		_add_box(Vector3(wx, win_y, front_z), Vector3(1.32, 1.58, 0.10), m_iron)
		_add_box(Vector3(wx, win_y, front_z + 0.03), Vector3(1.08, 1.34, 0.08), m_glass_cool)
		# Window cross mullions
		_add_box(Vector3(wx, win_y, front_z + 0.07), Vector3(1.08, 0.06, 0.04), m_cornice)
		_add_box(Vector3(wx, win_y, front_z + 0.07), Vector3(0.06, 1.34, 0.04), m_cornice)
		# Shutters
		_add_box(Vector3(wx - 0.84, win_y, front_z + 0.02), Vector3(0.34, 1.40, 0.10), m_wood)
		_add_box(Vector3(wx + 0.84, win_y, front_z + 0.02), Vector3(0.34, 1.40, 0.10), m_wood)
		# Wrought-iron Juliet balcony + sill flower box
		_add_box(Vector3(wx, win_y - 0.84, front_z + 0.24), Vector3(1.48, 0.12, 0.48), m_stone, true)
		_add_box(Vector3(wx, win_y - 0.52, front_z + 0.44), Vector3(1.46, 0.42, 0.06), m_iron)
		_add_box(Vector3(wx - 0.68, win_y - 0.52, front_z + 0.24), Vector3(0.06, 0.42, 0.42), m_iron)
		_add_box(Vector3(wx + 0.68, win_y - 0.52, front_z + 0.24), Vector3(0.06, 0.42, 0.42), m_iron)
		_add_flower_box(Vector3(wx, win_y - 0.68, front_z + 0.26))

	# Back & Side Facade Detailing (eliminates blank beige box walls from Koi Pond & Canal views!)
	var back_z: float = -whd.z * 0.5 - 0.04
	# Back horizontal timber belt & corner posts
	_add_box(Vector3(0.0, 3.45, back_z), Vector3(whd.x + 0.14, 0.20, 0.14), m_wood)
	_add_box(Vector3(-whd.x * 0.47, whd.y * 0.5, back_z), Vector3(0.22, whd.y, 0.14), m_wood)
	_add_box(Vector3(whd.x * 0.47, whd.y * 0.5, back_z), Vector3(0.22, whd.y, 0.14), m_wood)
	# Back windows (upper & lower rows with shutters, cross mullions & flower boxes)
	for bwy: float in [2.15, win_y]:
		for wx: float in [-whd.x * 0.26, whd.x * 0.26]:
			_add_box(Vector3(wx, bwy, back_z), Vector3(1.22, 1.44, 0.09), m_iron)
			_add_box(Vector3(wx, bwy, back_z - 0.03), Vector3(0.98, 1.20, 0.07), m_glass_warm if bwy < 3.0 else m_glass_cool)
			_add_box(Vector3(wx, bwy, back_z - 0.06), Vector3(0.98, 0.06, 0.04), m_cornice)
			_add_box(Vector3(wx, bwy, back_z - 0.06), Vector3(0.06, 1.20, 0.04), m_cornice)
			_add_box(Vector3(wx - 0.78, bwy, back_z - 0.02), Vector3(0.32, 1.28, 0.09), m_wood)
			_add_box(Vector3(wx + 0.78, bwy, back_z - 0.02), Vector3(0.32, 1.28, 0.09), m_wood)
			_add_box(Vector3(wx, bwy - 0.76, back_z - 0.12), Vector3(1.36, 0.13, 0.26), m_stone)
			if bwy > 3.0:
				_add_flower_box(Vector3(wx, bwy - 0.64, back_z - 0.16))

	# Left & Right Side Walls (timber belts, shuttered windows, stone sills)
	for side_sign: float in [-1.0, 1.0]:
		var sx_wall: float = side_sign * (whd.x * 0.5 + 0.04)
		_add_box(Vector3(sx_wall, 3.45, 0.0), Vector3(0.14, 0.20, whd.z + 0.14), m_wood)
		for swy: float in [2.15, win_y]:
			_add_box(Vector3(sx_wall, swy, 0.0), Vector3(0.09, 1.42, 1.22), m_iron)
			_add_box(Vector3(sx_wall + side_sign * 0.03, swy, 0.0), Vector3(0.07, 1.18, 0.98), m_glass_warm if swy < 3.0 else m_glass_cool)
			_add_box(Vector3(sx_wall + side_sign * 0.06, swy, 0.0), Vector3(0.04, 0.06, 0.98), m_cornice)
			_add_box(Vector3(sx_wall + side_sign * 0.06, swy, 0.0), Vector3(0.04, 1.18, 0.06), m_cornice)
			_add_box(Vector3(sx_wall + side_sign * 0.02, swy, -0.78), Vector3(0.09, 1.26, 0.32), m_wood)
			_add_box(Vector3(sx_wall + side_sign * 0.02, swy, 0.78), Vector3(0.09, 1.26, 0.32), m_wood)
			_add_box(Vector3(sx_wall + side_sign * 0.12, swy - 0.75, 0.0), Vector3(0.26, 0.13, 1.36), m_stone)

	# Cornice, Pitched Gable Roof, Skylight & Chimney + Smoke
	_add_box(Vector3(0.0, whd.y + 0.15, 0.0), Vector3(whd.x + 0.55, 0.30, whd.z + 0.55), m_cornice, true)

	var gable: MeshInstance3D = MeshInstance3D.new()
	var prism: PrismMesh = PrismMesh.new()
	prism.size = Vector3(whd.z + 0.9, 2.35, whd.x + 0.7)
	gable.mesh = prism
	gable.material_override = m_roof
	gable.position = Vector3(0.0, whd.y + 1.45, 0.0)
	gable.rotation.y = PI * 0.5
	add_child(gable)

	_add_box(Vector3(0.0, whd.y + 0.9, 0.0), Vector3(whd.x + 0.4, 1.15, whd.z * 0.75), m_roof, true)
	# Roof skylight dormer facing front
	_add_box(Vector3(-whd.x * 0.18, whd.y + 1.25, whd.z * 0.22), Vector3(0.95, 0.65, 0.75), m_cornice, false)
	_add_box(Vector3(-whd.x * 0.18, whd.y + 1.28, whd.z * 0.56), Vector3(0.68, 0.42, 0.08), m_glass_cool, false)

	# Brick chimney + gentle smoke wisps
	var ch_pos := Vector3(whd.x * 0.28, whd.y + 2.25, -0.5)
	_add_box(ch_pos, Vector3(0.75, 1.3, 0.75), m_chimney, true)
	_add_box(ch_pos + Vector3(0.0, 0.70, 0.0), Vector3(0.92, 0.16, 0.92), m_cornice)
	if has_chimney_smoke:
		_add_chimney_smoke(ch_pos + Vector3(0.0, 0.85, 0.0))

	# Striped Awning (perchable!)
	_build_awning(Vector3(0.0, 3.05, front_z + 0.92), whd.x * 0.74, 1.92)

	# Thematic shopfront props & hanging wooden signboard
	if shop_type != "none":
		_build_shop_props(front_z)


func _add_flower_box(pos: Vector3) -> void:
	var m_leaf := _surf("box_leaf", 3, Color.html("#4B8442"), Color.html("#305D2C"), Vector2(6, 6), 0.88)
	var m_c := _flat("box_coral", Color.html("#D95E52"), 0.82)
	var m_m := _flat("box_gold", Color.html("#E3B746"), 0.82)
	_add_box(pos, Vector3(0.95, 0.18, 0.24), m_leaf)
	var b1 := _add_box(pos + Vector3(-0.26, 0.12, 0.0), Vector3(0.18, 0.14, 0.18), m_c)
	b1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var b2 := _add_box(pos + Vector3(0.24, 0.12, 0.0), Vector3(0.18, 0.14, 0.18), m_m)
	b2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_chimney_smoke(pos: Vector3) -> void:
	var gp := GPUParticles3D.new()
	gp.position = pos
	gp.amount = 6
	gp.lifetime = 2.6
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.18, 1.0, 0.05)
	pm.spread = 14.0
	pm.initial_velocity_min = 0.55
	pm.initial_velocity_max = 0.95
	pm.gravity = Vector3(0.12, 0.08, 0.0)
	pm.scale_min = 0.65
	pm.scale_max = 1.45
	gp.process_material = pm

	var sm := SphereMesh.new()
	sm.radius = 0.18
	sm.height = 0.34
	sm.radial_segments = 6
	sm.rings = 4
	var mat := _flat("smoke_wisp", Color(0.88, 0.91, 0.95, 0.42), 0.95)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = mat
	gp.draw_pass_1 = sm
	add_child(gp)


func _build_awning(pos: Vector3, width: float, depth: float) -> void:
	var m_cream := _flat("awning_cream_bldg", Color.html("#EDE1CD"), 0.88)
	var m_stripe := _flat("awning_teal_bldg" if teal_awning else "awning_terra_bldg",
		Color.html("#457D76") if teal_awning else Color.html("#C24E3B"), 0.88)

	var awning_body := StaticBody3D.new()
	awning_body.collision_layer = 33
	awning_body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(width, 0.20, depth)
	cs.shape = bs
	cs.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(14.0), 0.0, 0.0)), pos)
	awning_body.add_child(cs)
	add_child(awning_body)

	var stripes: int = 7
	var sw: float = width / float(stripes)
	for i: int in range(stripes):
		var sx: float = -width * 0.5 + sw * (float(i) + 0.5)
		_add_box(pos + Vector3(sx, 0.0, 0.0), Vector3(sw * 0.98, 0.14, depth),
			m_stripe if (i % 2 == 0) else m_cream, false, Vector3(14.0, 0.0, 0.0))


func _build_shop_props(front_z: float) -> void:
	var m_wood := _surf("prop_wood", 2, Color.html("#7A5235"), Color.html("#52351F"), Vector2(7, 7), 0.88)
	var m_iron := _flat("shop_iron", Color.html("#2A313A"), 0.58)
	var m_sign_bg := _flat("sign_wood", Color.html("#4A3423"), 0.82)

	# Hanging wooden signboard under the corner of the awning
	if not sign_text.is_empty():
		var sx: float = building_size.x * 0.34
		_add_box(Vector3(sx, 3.25, front_z + 0.65), Vector3(0.08, 0.08, 1.3), m_iron)
		_add_box(Vector3(sx, 2.86, front_z + 0.98), Vector3(1.15, 0.54, 0.10), m_sign_bg)
		var lbl := Label3D.new()
		lbl.text = sign_text
		lbl.font_size = 38
		lbl.outline_size = 8
		lbl.modulate = Color.html("#F7E3A8")
		lbl.outline_modulate = Color.html("#1B2238")
		lbl.position = Vector3(sx, 2.86, front_z + 1.05)
		add_child(lbl)

	match shop_type:
		"bakery":
			var m_bread := _flat("prop_bread", Color.html("#C9863E"), 0.82)
			_add_box(Vector3(-2.3, 0.48, front_z + 0.82), Vector3(1.6, 0.82, 0.68), m_wood, true)
			for bi: int in range(3):
				_add_box(Vector3(-2.75 + float(bi) * 0.45, 0.96, front_z + 0.82), Vector3(0.28, 0.18, 0.46), m_bread, false, Vector3(0, 12 * bi, 0))
		"post_office":
			var m_post_red := _flat("post_red", Color.html("#C43C31"), 0.68)
			var m_post_blue := _flat("post_blue", Color.html("#2D588A"), 0.68)
			_add_box(Vector3(2.4, 0.62, front_z + 0.95), Vector3(0.62, 1.24, 0.56), m_post_blue, true)
			_add_box(Vector3(2.4, 1.18, front_z + 0.95), Vector3(0.68, 0.24, 0.62), m_post_red)
		"florist":
			var m_f1 := _flat("fl_coral_s", Color.html("#D95E52"), 0.80)
			var m_f2 := _flat("fl_gold_s", Color.html("#E3B746"), 0.80)
			var m_f3 := _flat("fl_peach_s", Color.html("#E69466"), 0.80)
			var m_bucket := _flat("fl_bucket", Color.html("#5C6B73"), 0.72)
			_add_box(Vector3(-2.2, 0.34, front_z + 0.85), Vector3(2.0, 0.58, 0.75), m_wood, true)
			var fls: Array[Material] = [m_f1, m_f2, m_f3]
			for fi: int in range(3):
				var fx: float = -2.8 + float(fi) * 0.60
				_add_box(Vector3(fx, 0.74, front_z + 0.85), Vector3(0.34, 0.32, 0.34), m_bucket)
				var b := _add_box(Vector3(fx, 0.96, front_z + 0.85), Vector3(0.38, 0.24, 0.38), fls[fi])
				b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"bookshop":
			var m_paper := _flat("news_paper", Color.html("#ECE4D3"), 0.85)
			var m_cover := _flat("book_teal", Color.html("#457D76"), 0.78)
			_add_box(Vector3(-2.2, 0.45, front_z + 0.78), Vector3(1.5, 0.85, 0.58), m_wood, true)
			_add_box(Vector3(-2.45, 0.92, front_z + 0.78), Vector3(0.55, 0.14, 0.40), m_paper, false, Vector3(18, 0, 0))
			_add_box(Vector3(-1.85, 0.92, front_z + 0.78), Vector3(0.45, 0.16, 0.38), m_cover, false, Vector3(18, 0, 0))
		"cafe":
			var m_board := _flat("chalkboard", Color.html("#222B35"), 0.88)
			var m_cup := _flat("coffee_cup", Color.html("#F0ECE1"), 0.45)
			_add_box(Vector3(2.4, 0.44, front_z + 0.92), Vector3(0.52, 0.86, 0.08), m_board, true, Vector3(10, -18, 0))
			_add_box(Vector3(-2.2, 0.38, front_z + 1.35), Vector3(0.82, 0.74, 0.82), m_wood, true)
			var c := _add_box(Vector3(-2.2, 0.81, front_z + 1.35), Vector3(0.14, 0.14, 0.14), m_cup)
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
