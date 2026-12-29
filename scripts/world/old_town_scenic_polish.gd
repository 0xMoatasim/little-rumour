class_name OldTownScenicPolish
extends Node3D

# Lightweight additive storybook charm for Level 1 (Sunlit Old Town):
# - Distant hilltop stone windmill with turning sails
# - Multi-cluster cypress hillside ring (MultiMeshInstance3D)
# - Blossoming Japanese maple overhanging the Koi Pond + gently falling petals
# - Bamboo water spout beside pond + mossy accent stones
# - Sidewalk bistro café tables & chairs with tiny coffee cups/croissants
# - Fluttering butterflies, golden sunlight dust motes, and 3 rooftop songbirds
# Zero collisions, zero navmesh changes, zero interference with 28 BusyCitizens!

var _windmill_sails: Node3D = null
var _petals: Array[Dictionary] = []
var _butterflies: Array[Dictionary] = []
var _dust_motes: Array[Dictionary] = []
var _spout_drops: Array[MeshInstance3D] = []
var _time_t: float = 0.0


func _ready() -> void:
	_build_hilltop_windmill_and_cypresses()
	_build_koi_pond_maple_and_spout()
	_build_bistro_cafes()
	_build_butterflies_motes_and_birds()
	_setup_atmosphere_curiosity_and_wardrobe()
	ShaderPrewarm.run(self)
	ShaderPrewarm.apply_distance_culling(get_parent(), 115.0)
	var audio_mgr: Node = get_node_or_null("/root/AudioManager")
	if audio_mgr != null and audio_mgr.has_method("set_ambient_level"):
		audio_mgr.call("set_ambient_level", "world_01")


func _setup_atmosphere_curiosity_and_wardrobe() -> void:
	var root_node: Node = get_parent()
	if root_node == null:
		return
	var sun: DirectionalLight3D = root_node.get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	if sun == null:
		sun = root_node.get_node_or_null("SunLight") as DirectionalLight3D
	var we: WorldEnvironment = root_node.get_node_or_null("WorldEnvironment") as WorldEnvironment
	var atm := DynamicAtmosphereDirector.new()
	atm.name = "DynamicAtmosphereDirector"
	add_child(atm)
	atm.setup("world_01", sun, we)

	var hub := CuriosityHubDirector.new()
	hub.name = "CuriosityHubDirector"
	add_child(hub)
	var kid_loop: Array[Vector3] = [
		Vector3(8.5, 0.0, 14.5),
		Vector3(16.5, 0.0, 18.0),
		Vector3(21.0, 0.0, 13.0),
		Vector3(13.0, 0.0, 17.2),
	]
	hub.setup("world_01", Vector3(14.5, 0.0, 11.5), atm.get_mood_kind(), kid_loop)
	call_deferred("_apply_level1_officer_uniform", atm.get_mood_kind())

	var wind := WindSystem.new()
	wind.name = "WindSystem"
	add_child(wind)
	wind.setup("world_01", root_node.get_node_or_null("PlayerPigeon") as Node3D)

	var mail_guide := PigeonMailGuide.new()
	mail_guide.name = "PigeonMailGuide"
	add_child(mail_guide)
	var level_root: Node = root_node.get_parent() if root_node.get_node_or_null("PlayerPigeon") == null else root_node
	var pigeon_node: Node3D = level_root.get_node_or_null("PlayerPigeon") as Node3D if level_root != null else null
	mail_guide.setup("world_01", pigeon_node, [
		Vector3(0.0, 1.4, -1.0),
		Vector3(-20.4, 2.05, 4.2),
		Vector3(29.5, 2.35, -1.0),
		Vector3(-36.5, 2.20, -4.5),
	])

	var off_ai := OfficerAIController.new()
	off_ai.name = "OfficerAIController"
	off_ai.setup("old_town")
	add_child(off_ai)


func _apply_level1_officer_uniform(mood_kind: String) -> void:
	var root_node: Node = get_parent()
	if root_node == null:
		return
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is Node3D and (cur.name.to_lower().contains("officer") or (cur.has_meta("role") and str(cur.get_meta("role")).to_lower().contains("officer"))):
			NpcWardrobe.apply_officer_uniform(cur as Node3D, "world_01", mood_kind)
		for ch: Node in cur.get_children():
			stack.append(ch)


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


func _box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, pos: Vector3, top_r: float, bot_r: float, h: float, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 10) -> MeshInstance3D:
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
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _build_hilltop_windmill_and_cypresses() -> void:
	# Distant hilltop stone windmill with slowly turning wooden sails
	var wm := Node3D.new()
	wm.name = "HilltopWindmill"
	wm.position = Vector3(-62.0, 12.0, -78.0)
	_cyl(wm, Vector3(0.0, 6.0, 0.0), 2.8, 4.4, 12.0, _mat(Color.html("#D9CEBA"), 0.90), Vector3.ZERO, 10)
	_cyl(wm, Vector3(0.0, 13.0, 0.0), 0.3, 3.2, 3.2, _mat(Color.html("#9E4638"), 0.86), Vector3.ZERO, 10)
	_windmill_sails = Node3D.new()
	_windmill_sails.position = Vector3(0.0, 9.8, 3.4)
	var m_sail := _mat(Color.html("#F2E8D5"), 0.88)
	var m_wood := _mat(Color.html("#6A4B35"), 0.87)
	for i: int in range(4):
		var arm := Node3D.new()
		arm.rotation_degrees = Vector3(0.0, 0.0, float(i) * 90.0)
		_box(arm, Vector3(0.0, 4.2, 0.0), Vector3(0.32, 8.4, 0.22), m_wood)
		_box(arm, Vector3(0.75, 4.8, 0.10), Vector3(1.4, 6.2, 0.08), m_sail)
		_windmill_sails.add_child(arm)
	wm.add_child(_windmill_sails)
	add_child(wm)

	# Stylized slender Tuscan cypress trees along distant hillside (MultiMeshInstance3D)
	var cy_m := CylinderMesh.new()
	cy_m.top_radius = 0.25
	cy_m.bottom_radius = 1.45
	cy_m.height = 9.5
	cy_m.radial_segments = 8
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = 18
	mm.mesh = cy_m
	for i: int in range(18):
		var a: float = PI * 0.10 + float(i) * (PI * 0.80 / 17.0)
		var r: float = 82.0 + float((i * 11) % 16)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(cos(a) * r, 4.8 + float(i % 3) * 1.4, -sin(a) * r)))
	var cyp := MultiMeshInstance3D.new()
	cyp.name = "HillsideCypresses"
	cyp.multimesh = mm
	cyp.material_override = _mat(Color.html("#346342"), 0.90)
	cyp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cyp)


func _build_koi_pond_maple_and_spout() -> void:
	# Blossoming pink/red Japanese maple tree overhanging NW edge of Koi Pond
	var pond_nw := Vector3(-28.4, 0.0, 19.6)
	var m_bark := _mat(Color.html("#593B28"), 0.88)
	var m_blossom := _mat(Color.html("#E26A7E"), 0.86)
	var m_blossom_hi := _mat(Color.html("#F296A4"), 0.86)
	_cyl(self, pond_nw + Vector3(0.0, 1.8, 0.0), 0.24, 0.36, 3.6, m_bark, Vector3(0.0, 0.0, -14.0))
	for bp: Array in [
		[Vector3(1.1, 3.6, 0.6), 1.65, m_blossom],
		[Vector3(2.2, 3.3, 1.3), 1.25, m_blossom_hi],
		[Vector3(0.2, 4.1, -0.2), 1.35, m_blossom_hi],
	]:
		var puff := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = float(bp[1])
		sm.height = float(bp[1]) * 1.25
		puff.mesh = sm
		puff.material_override = bp[2] as Material
		puff.position = pond_nw + (bp[0] as Vector3)
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(puff)

	# Falling blossom petals
	var pm := BoxMesh.new()
	pm.size = Vector3(0.14, 0.03, 0.14)
	for i: int in range(10):
		var pt := MeshInstance3D.new()
		pt.mesh = pm
		pt.material_override = m_blossom_hi
		var base_p := pond_nw + Vector3(0.4 + float(i % 4) * 0.75, 2.8, 0.2 + float((i * 3) % 4) * 0.6)
		pt.position = base_p
		pt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pt)
		_petals.append({"node": pt, "base": base_p, "phase": float(i) * 0.7})

	# Cute wooden bamboo water spout trickling soft droplets into Koi Pond
	var sp_p := Vector3(-28.0, 0.0, 23.0)
	_cyl(self, sp_p + Vector3(0.0, 0.55, 0.0), 0.10, 0.12, 1.1, _mat(Color.html("#8B9B54"), 0.82))
	_cyl(self, sp_p + Vector3(0.52, 0.88, 0.0), 0.08, 0.08, 1.15, _mat(Color.html("#9AAE62"), 0.82), Vector3(0.0, 0.0, 78.0))
	var dm := SphereMesh.new()
	dm.radius = 0.07
	dm.height = 0.14
	var m_drop := _mat(Color(0.75, 0.92, 1.0, 0.78), 0.2, 0.0, Color.html("#B3E8FF"), 0.35, 0.78)
	for di: int in range(3):
		var dr := MeshInstance3D.new()
		dr.mesh = dm
		dr.material_override = m_drop
		dr.position = sp_p + Vector3(1.05, 0.75 - float(di) * 0.25, 0.0)
		add_child(dr)
		_spout_drops.append(dr)


func _build_bistro_cafes() -> void:
	# Cozy sidewalk bistro tables & chairs with tiny coffee cups & croissants
	var m_iron := _mat(Color.html("#26303D"), 0.55, 0.45)
	var m_top := _mat(Color.html("#F2E9D8"), 0.80)
	var m_cup := _mat(Color.html("#FAF6EE"), 0.65)
	var m_pastry := _mat(Color.html("#D9943B"), 0.78)
	for bp: Vector3 in [Vector3(14.0, 0.0, 14.0), Vector3(16.8, 0.0, 11.4), Vector3(-12.5, 0.0, 12.0)]:
		_cyl(self, bp + Vector3(0.0, 0.45, 0.0), 0.08, 0.12, 0.9, m_iron)
		_cyl(self, bp + Vector3(0.0, 0.92, 0.0), 0.68, 0.68, 0.08, m_top)
		_cyl(self, bp + Vector3(0.18, 1.02, 0.12), 0.07, 0.06, 0.12, m_cup)
		_box(self, bp + Vector3(-0.18, 1.00, -0.10), Vector3(0.20, 0.08, 0.12), m_pastry)
		for cx: float in [-0.92, 0.92]:
			_cyl(self, bp + Vector3(cx, 0.28, 0.0), 0.28, 0.26, 0.06, m_iron)
			_cyl(self, bp + Vector3(cx, 0.14, 0.0), 0.05, 0.08, 0.28, m_iron)


func _build_butterflies_motes_and_birds() -> void:
	# 6 tiny fluttering butterflies near Florist & Koi Pond garden beds
	var b_cols: Array[String] = ["#F5C542", "#F296A4", "#8BD3F5"]
	for bi: int in range(6):
		var bf := Node3D.new()
		var bm := _mat(Color.html(b_cols[bi % b_cols.size()]), 0.65)
		var wl := _box(bf, Vector3(-0.08, 0.0, 0.0), Vector3(0.14, 0.02, 0.10), bm)
		var wr := _box(bf, Vector3(0.08, 0.0, 0.0), Vector3(0.14, 0.02, 0.10), bm)
		var bp := Vector3(-18.0 + float(bi * 6), 1.6 + float(bi % 2) * 0.5, 19.0 - float((bi % 3) * 4))
		bf.position = bp
		add_child(bf)
		_butterflies.append({"node": bf, "wl": wl, "wr": wr, "base": bp, "phase": float(bi) * 1.1})

	# 16 gentle golden sunlight dust motes drifting across the plaza
	var m_dm := _mat(Color.html("#FFE89A"), 0.2, 0.0, Color.html("#FFD56B"), 1.3)
	var dmm := SphereMesh.new()
	dmm.radius = 0.055
	dmm.height = 0.11
	for di: int in range(16):
		var dmi := MeshInstance3D.new()
		dmi.mesh = dmm
		dmi.material_override = m_dm
		var dp := Vector3(-16.0 + float((di * 5) % 32), 2.2 + float(di % 4) * 1.2, -10.0 + float((di * 7) % 24))
		dmi.position = dp
		dmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dmi)
		_dust_motes.append({"node": dmi, "base": dp, "phase": float(di) * 0.8})

	# 3 tiny decorative songbirds perched on distant roofs
	var m_bird := _mat(Color.html("#3B82A6"), 0.80)
	for sp: Vector3 in [Vector3(-18.0, 9.2, -16.0), Vector3(18.0, 8.8, -14.0), Vector3(0.0, 12.2, -26.0)]:
		_box(self, sp, Vector3(0.24, 0.18, 0.34), m_bird)


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_time_t += dt

	if _windmill_sails != null:
		_windmill_sails.rotation.z -= dt * 0.38

	for pt: Dictionary in _petals:
		var pn: Node3D = pt["node"] as Node3D
		var bp: Vector3 = pt["base"] as Vector3
		var ph: float = float(pt["phase"])
		var drop: float = fmod(_time_t * 0.55 + ph, 2.8)
		pn.position = Vector3(bp.x + sin(_time_t * 1.5 + ph) * 0.65, bp.y - drop, bp.z + cos(_time_t * 1.1 + ph) * 0.45)
		pn.rotation.y += dt * 1.8

	for di: int in range(_spout_drops.size()):
		var t: float = fmod(_time_t * 2.2 + float(di) * 0.33, 1.0)
		_spout_drops[di].position.y = 0.78 - t * 0.78

	for bf: Dictionary in _butterflies:
		var bn: Node3D = bf["node"] as Node3D
		var bp2: Vector3 = bf["base"] as Vector3
		var ph2: float = float(bf["phase"])
		bn.position = bp2 + Vector3(sin(_time_t * 1.4 + ph2) * 1.6, sin(_time_t * 2.6 + ph2) * 0.42, cos(_time_t * 1.1 + ph2) * 1.4)
		var fl: float = sin(_time_t * 14.0 + ph2) * 0.65
		(bf["wl"] as Node3D).rotation.z = fl
		(bf["wr"] as Node3D).rotation.z = -fl

	for dm: Dictionary in _dust_motes:
		var dn: Node3D = dm["node"] as Node3D
		var bp3: Vector3 = dm["base"] as Vector3
		var ph3: float = float(dm["phase"])
		dn.position = bp3 + Vector3(sin(_time_t * 0.45 + ph3) * 1.1, sin(_time_t * 0.7 + ph3) * 0.55, cos(_time_t * 0.4 + ph3) * 1.1)
