class_name SwissChalet
extends StaticBody3D

# Detailed Swiss Alpine Chalet with deep 3.6m stone plinth foundation (zero floating or sinking on slopes),
# warm cream/timber upper story, recessed wooden door, shuttered multi-pane windows, balcony railing,
# overhanging gabled roof with wooden eaves rafters, flower boxes, and brick chimney.

const SURFACE_SHADER: Shader = preload("res://shaders/stylized_surface.gdshader")
const PROP_OUTLINE_MAT: Material = preload("res://resources/mat_prop_outline.tres")

@export var chalet_scale: float = 1.0
@export var foundation_depth: float = 3.6
@export var enable_collisions: bool = true
@export var add_cafe_patio: bool = false

static var _mats: Dictionary = {}


func _ready() -> void:
	collision_layer = 3 if enable_collisions else 0
	scale = Vector3(chalet_scale, chalet_scale, chalet_scale)
	_build_chalet()


func _surf(key: String, mode: int, base: Color, accent: Color, sc: Vector2, strength: float = 0.35) -> ShaderMaterial:
	if _mats.has(key):
		return _mats[key] as ShaderMaterial
	var m := ShaderMaterial.new()
	m.shader = SURFACE_SHADER
	m.set_shader_parameter("pattern_mode", mode)
	m.set_shader_parameter("base_color", base)
	m.set_shader_parameter("accent_color", accent)
	m.set_shader_parameter("detail_scale", sc)
	m.set_shader_parameter("roughness_val", 0.90)
	m.set_shader_parameter("pattern_strength", strength)
	_mats[key] = m
	return m


func _flat(key: String, col: Color, rough: float = 0.88, emit_col: Color = Color.BLACK, emit_e: float = 0.0) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit_col
		m.emission_energy_multiplier = emit_e
	_mats[key] = m
	return m


func _box(pos: Vector3, size: Vector3, mat: Material, col_flag: bool = false, rot_deg: Vector3 = Vector3.ZERO, shad: bool = true) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	if not shad:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var t := Transform3D(Basis.from_euler(Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z))), pos)
	mi.transform = t
	add_child(mi)

	if col_flag and enable_collisions:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		cs.transform = t
		add_child(cs)


func _build_chalet() -> void:
	var m_stone := _surf("ch_stone", 4, Color.html("#9E988E"), Color.html("#736C63"), Vector2(5, 5), 0.42)
	var m_cream := _surf("ch_cream", 0, Color.html("#EAE0CC"), Color.html("#D2C4AA"), Vector2(4.5, 4.5), 0.30)
	var m_walnut := _surf("ch_walnut", 2, Color.html("#6E482E"), Color.html("#4A2F1D"), Vector2(6, 6), 0.42)
	var m_shutter := _surf("ch_shutter", 2, Color.html("#457D76"), Color.html("#2D5651"), Vector2(7, 7), 0.38)
	var m_roof := _surf("ch_roof", 1, Color.html("#A64B32"), Color.html("#7D321F"), Vector2(5.5, 5.5), 0.45)
	var m_chimney := _surf("ch_chim", 4, Color.html("#9E4B39"), Color.html("#753325"), Vector2(6, 6), 0.42)
	var m_win_lit := _flat("ch_win_lit", Color.html("#F2D994"), 0.35, Color.html("#F2C96B"), 0.45)
	var m_brass := _flat("ch_brass", Color.html("#D9A83B"), 0.35)
	var m_leaf := _surf("ch_leaf", 3, Color.html("#4B8442"), Color.html("#305D2C"), Vector2(6, 6), 0.42)
	var m_fl_c := _flat("ch_fl_c", Color.html("#D95E52"), 0.80)
	var m_fl_g := _flat("ch_fl_g", Color.html("#E3B746"), 0.80)

	var w: float = 6.2
	var d: float = 5.4
	var front_z: float = d * 0.5

	# 1. Deep carved stone plinth extending foundation_depth below y=0 (zero floating/sinking!)
	var base_top: float = 2.0
	var base_h: float = base_top + foundation_depth
	_box(Vector3(0.0, (base_top - foundation_depth) * 0.5, 0.0), Vector3(w + 0.36, base_h, d + 0.36), m_stone, true)
	# Carved stone front doorstep stoop
	_box(Vector3(0.0, -0.35, front_z + 0.72), Vector3(2.2, 1.4, 1.15), m_stone, true)

	# 2. Ground floor recessed wooden doorway + stone trim + lintel
	var recess_d: float = 0.42
	_box(Vector3(0.0, 2.0 + 1.0, 0.0), Vector3(w, 2.0, d), m_cream, true)
	# Cutout look via deep doorway frame & paneled recessed wood door
	_box(Vector3(0.0, 1.32, front_z + 0.14), Vector3(1.52, 2.15, 0.24), m_stone)
	_box(Vector3(0.0, 1.24, front_z + 0.18), Vector3(1.16, 1.94, 0.14), m_walnut)
	_box(Vector3(0.38, 1.16, front_z + 0.26), Vector3(0.10, 0.10, 0.08), m_brass)

	# Ground-floor flanking lit multi-pane windows with teal-sage shutters
	for wx: float in [-1.85, 1.85]:
		_box(Vector3(wx, 2.95, front_z + 0.04), Vector3(1.12, 1.08, 0.10), m_walnut)
		_box(Vector3(wx, 2.95, front_z + 0.07), Vector3(0.90, 0.86, 0.08), m_win_lit)
		_box(Vector3(wx, 2.95, front_z + 0.11), Vector3(0.90, 0.05, 0.04), m_walnut)
		_box(Vector3(wx, 2.95, front_z + 0.11), Vector3(0.05, 0.86, 0.04), m_walnut)
		_box(Vector3(wx - 0.68, 2.95, front_z + 0.06), Vector3(0.26, 0.94, 0.08), m_shutter)
		_box(Vector3(wx + 0.68, 2.95, front_z + 0.06), Vector3(0.26, 0.94, 0.08), m_shutter)

	# 3. Upper timber-framed story (y = 4.0 .. 6.2) with half-timber crossbeams
	_box(Vector3(0.0, 5.1, 0.0), Vector3(w + 0.18, 2.2, d + 0.18), m_cream, true)
	# Dark walnut horizontal beams & corner posts
	_box(Vector3(0.0, 4.05, 0.0), Vector3(w + 0.34, 0.22, d + 0.34), m_walnut)
	for cx: float in [-w * 0.49, w * 0.49]:
		for cz: float in [-d * 0.49, d * 0.49]:
			_box(Vector3(cx, 5.1, cz), Vector3(0.22, 2.25, 0.22), m_walnut)

	# 4. Protruding Wooden Front Balcony with carved railing & flower boxes
	var balc_z: float = front_z + 0.68
	_box(Vector3(0.0, 4.06, balc_z), Vector3(w + 0.26, 0.20, 1.35), m_walnut, true)
	# Balcony beams underneath
	for bx: float in [-2.4, 0.0, 2.4]:
		_box(Vector3(bx, 3.84, front_z + 0.55), Vector3(0.20, 0.22, 1.15), m_walnut)
	# Balcony railing + vertical balusters
	_box(Vector3(0.0, 4.86, balc_z + 0.60), Vector3(w + 0.28, 0.12, 0.14), m_walnut)
	_box(Vector3(-w * 0.5 - 0.08, 4.86, balc_z), Vector3(0.14, 0.12, 1.25), m_walnut)
	_box(Vector3(w * 0.5 + 0.08, 4.86, balc_z), Vector3(0.14, 0.12, 1.25), m_walnut)
	for ri: int in range(9):
		var rx: float = -2.8 + float(ri) * 0.70
		_box(Vector3(rx, 4.46, balc_z + 0.60), Vector3(0.10, 0.72, 0.10), m_walnut)

	# Flower boxes hanging along balcony front rail
	for fx: float in [-1.6, 1.6]:
		_box(Vector3(fx, 4.52, balc_z + 0.72), Vector3(1.15, 0.20, 0.24), m_leaf)
		_box(Vector3(fx - 0.28, 4.66, balc_z + 0.72), Vector3(0.20, 0.14, 0.20), m_fl_c, false, Vector3.ZERO, false)
		_box(Vector3(fx + 0.28, 4.66, balc_z + 0.72), Vector3(0.20, 0.14, 0.20), m_fl_g, false, Vector3.ZERO, false)

	# Upper story lit windows + balcony door
	_box(Vector3(0.0, 5.05, front_z + 0.11), Vector3(1.18, 1.68, 0.10), m_walnut)
	_box(Vector3(0.0, 5.20, front_z + 0.14), Vector3(0.92, 0.96, 0.08), m_win_lit)
	for uwx: float in [-1.75, 1.75]:
		_box(Vector3(uwx, 5.22, front_z + 0.11), Vector3(1.02, 0.96, 0.10), m_walnut)
		_box(Vector3(uwx, 5.22, front_z + 0.14), Vector3(0.82, 0.76, 0.08), m_win_lit)

	# 5. Deep overhanging Swiss gabled roof + exposed walnut eaves rafters + chimney
	var gable := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(w + 1.9, 2.55, d + 1.65)
	gable.mesh = pm
	gable.material_override = m_roof
	gable.position = Vector3(0.0, 7.45, 0.0)
	add_child(gable)

	# Roof perch slab collider
	_box(Vector3(0.0, 6.75, 0.0), Vector3(w + 1.1, 1.15, d + 1.1), m_roof, true)

	# Exposed walnut roof eaves & side ridge purlins
	for ex: float in [-2.7, -0.9, 0.9, 2.7]:
		_box(Vector3(ex, 6.18, 0.0), Vector3(0.18, 0.18, d + 1.55), m_walnut)
	_box(Vector3(0.0, 8.70, 0.0), Vector3(0.24, 0.24, d + 1.70), m_walnut)

	# Brick chimney
	_box(Vector3(1.85, 7.9, -1.0), Vector3(0.76, 1.9, 0.76), m_chimney, true)
	_box(Vector3(1.85, 8.9, -1.0), Vector3(0.92, 0.18, 0.92), m_stone)

	# Optional Café Patio out front (for Hillside Cottage replacing hollow park pavilion)
	if add_cafe_patio:
		_box(Vector3(0.0, 0.12, front_z + 2.4), Vector3(w + 1.6, 0.24, 3.6), m_stone, true)
		for tx: float in [-1.85, 1.85]:
			_box(Vector3(tx, 0.56, front_z + 2.55), Vector3(0.95, 0.12, 0.95), m_walnut, true)
			_box(Vector3(tx, 0.30, front_z + 2.55), Vector3(0.16, 0.50, 0.16), m_walnut)
			_box(Vector3(tx + 0.1, 0.68, front_z + 2.55), Vector3(0.14, 0.14, 0.14), m_win_lit, false, Vector3.ZERO, false)
		# Crisp hanging café sign above porch
		var lbl := Label3D.new()
		lbl.text = "ALPINE CAFÉ"
		lbl.font_size = 38
		lbl.outline_size = 8
		lbl.modulate = Color.html("#F7E3A8")
		lbl.outline_modulate = Color.html("#1B2238")
		lbl.position = Vector3(0.0, 3.55, front_z + 0.55)
		add_child(lbl)
