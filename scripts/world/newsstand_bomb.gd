class_name NewsstandBomb
extends Node3D

# Interactive Level 1 Set-Piece: dropping a letter or swooping through
# blasts newspaper pages skyward and infects the 5 nearest citizens!

signal newsstand_triggered(origin: Vector3)
signal flyers_landed(landed_positions: Array[Vector3])

const PROP_OUTLINE: Material = preload("res://resources/mat_prop_outline.tres")

const FLYER_LAND_OFFSETS: Array[Vector3] = [
	Vector3(2.5, 0.06, 7.2),
	Vector3(6.8, 0.06, 5.8),
	Vector3(-4.2, 0.06, 9.5),
	Vector3(8.5, 0.06, -3.5),
	Vector3(3.2, 0.06, -9.8),
]

var is_triggered: bool = false
var _trigger_area: Area3D = null
var _ring_mesh: MeshInstance3D = null
var _papers_holder: Node3D = null
var _burst_particles: GPUParticles3D = null
var _headline_label: Label3D = null
var _anim_t: float = 0.0
var _swirl_sheets: Array[MeshInstance3D] = []
var _flyer_meshes: Array[MeshInstance3D] = []
var _flyer_rings: Array[MeshInstance3D] = []
var _flyer_tween: Tween = null


func _ready() -> void:
	_build_visuals()
	_build_trigger_and_vfx()


func _process(delta: float) -> void:
	_anim_t += delta
	for i: int in range(_swirl_sheets.size()):
		var sh: MeshInstance3D = _swirl_sheets[i]
		if sh == null:
			continue
		var a: float = _anim_t * 2.0 + float(i) * 2.1
		sh.position = Vector3(cos(a) * 0.72, 2.35 + sin(a * 1.8) * 0.22, sin(a) * 0.72)
		sh.rotation = Vector3(sin(a) * 0.35, a, cos(a) * 0.25)

	if _ring_mesh != null and not is_triggered:
		var s: float = 1.0 + sin(_anim_t * 4.5) * 0.08
		_ring_mesh.scale = Vector3(s, 1.0, s)


func is_pos_in_trigger_zone(world_pos: Vector3) -> bool:
	if is_triggered:
		return false
	var dx: float = world_pos.x - global_position.x
	var dz: float = world_pos.z - global_position.z
	return (dx * dx + dz * dz) <= 23.0


func trigger_bomb() -> void:
	if is_triggered:
		return
	is_triggered = true
	if _trigger_area != null:
		_trigger_area.set_deferred("monitoring", false)
	if _ring_mesh != null:
		_ring_mesh.visible = false
	if _papers_holder != null:
		_papers_holder.visible = false
	for sh: MeshInstance3D in _swirl_sheets:
		sh.visible = false

	if _burst_particles != null:
		_burst_particles.restart()
		_burst_particles.emitting = true

	if _headline_label != null:
		_headline_label.visible = true
		_headline_label.scale = Vector3(0.2, 0.2, 0.2)
		var tw: Tween = create_tween()
		tw.tween_property(_headline_label, "scale", Vector3(1.18, 1.18, 1.18), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_headline_label, "scale", Vector3.ONE, 0.12)
		tw.tween_interval(2.6)
		tw.tween_property(_headline_label, "modulate:a", 0.0, 0.45)
		tw.tween_callback(func() -> void:
			_headline_label.visible = false
			_headline_label.modulate.a = 1.0
		)

	var body := $RackVisual if has_node("RackVisual") else self
	var shake_tw: Tween = create_tween()
	shake_tw.tween_property(body, "scale", Vector3(1.18, 0.82, 1.18), 0.10)
	shake_tw.tween_property(body, "scale", Vector3.ONE, 0.24).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

	_launch_five_physical_flyers()
	newsstand_triggered.emit(global_position)


func _launch_five_physical_flyers() -> void:
	if _flyer_tween != null and _flyer_tween.is_valid():
		_flyer_tween.kill()
	_flyer_tween = create_tween()
	_flyer_tween.set_parallel(true)

	var landed_world: Array[Vector3] = []
	for i: int in range(_flyer_meshes.size()):
		var fm: MeshInstance3D = _flyer_meshes[i]
		var fr: MeshInstance3D = _flyer_rings[i]
		var dest_local: Vector3 = FLYER_LAND_OFFSETS[i]
		fm.visible = true
		fm.position = Vector3(0.0, 2.2, 0.0)
		fm.rotation = Vector3.ZERO
		fr.visible = false
		_flyer_tween.tween_property(fm, "position:x", dest_local.x, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_flyer_tween.tween_property(fm, "position:z", dest_local.z, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_flyer_tween.tween_property(fm, "position:y", dest_local.y, 0.65).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_flyer_tween.tween_property(fm, "rotation:y", TAU * (1.2 + float(i) * 0.35), 0.65)
		landed_world.append(to_global(dest_local))

	_flyer_tween.chain().tween_callback(func() -> void:
		for i: int in range(_flyer_rings.size()):
			_flyer_rings[i].position = FLYER_LAND_OFFSETS[i] + Vector3(0.0, 0.02, 0.0)
			_flyer_rings[i].visible = true
		flyers_landed.emit(landed_world)
	)


func reset_set_piece() -> void:
	is_triggered = false
	if _flyer_tween != null and _flyer_tween.is_valid():
		_flyer_tween.kill()
	for fm: MeshInstance3D in _flyer_meshes:
		fm.visible = false
	for fr: MeshInstance3D in _flyer_rings:
		fr.visible = false
	if _trigger_area != null:
		_trigger_area.monitoring = true
	if _ring_mesh != null:
		_ring_mesh.visible = true
	if _papers_holder != null:
		_papers_holder.visible = true
	for sh: MeshInstance3D in _swirl_sheets:
		sh.visible = true
	if _headline_label != null:
		_headline_label.visible = false
		_headline_label.modulate.a = 1.0


func _build_visuals() -> void:
	var rack := Node3D.new()
	rack.name = "RackVisual"
	add_child(rack)

	var m_wood := StandardMaterial3D.new()
	m_wood.albedo_color = Color.html("#7A5235")
	m_wood.roughness = 0.88
	m_wood.metallic_specular = 0.12
	m_wood.next_pass = PROP_OUTLINE

	var m_awning := StandardMaterial3D.new()
	m_awning.albedo_color = Color.html("#C24E3B")
	m_awning.roughness = 0.86
	m_awning.metallic_specular = 0.12
	m_awning.next_pass = PROP_OUTLINE

	var m_cream := StandardMaterial3D.new()
	m_cream.albedo_color = Color.html("#EDE1CD")
	m_cream.roughness = 0.88
	m_cream.metallic_specular = 0.12
	m_cream.next_pass = PROP_OUTLINE

	var m_paper := StandardMaterial3D.new()
	m_paper.albedo_color = Color.html("#FAF3E3")
	m_paper.roughness = 0.84
	m_paper.metallic_specular = 0.10
	m_paper.next_pass = PROP_OUTLINE

	# Base booth counter & awning roof
	_add_mesh_box(rack, Vector3(0.0, 0.55, 0.0), Vector3(1.85, 1.1, 1.15), m_wood)
	_add_mesh_box(rack, Vector3(-0.82, 1.55, -0.45), Vector3(0.14, 1.6, 0.14), m_wood)
	_add_mesh_box(rack, Vector3(0.82, 1.55, -0.45), Vector3(0.14, 1.6, 0.14), m_wood)
	_add_mesh_box(rack, Vector3(0.0, 2.38, -0.05), Vector3(2.15, 0.18, 1.45), m_awning, Vector3(14.0, 0.0, 0.0))
	_add_mesh_box(rack, Vector3(0.0, 2.32, 0.65), Vector3(2.15, 0.16, 0.16), m_cream)

	# Newspaper stacks atop counter
	_papers_holder = Node3D.new()
	rack.add_child(_papers_holder)
	for px: float in [-0.52, 0.0, 0.52]:
		_add_mesh_box(_papers_holder, Vector3(px, 1.24, 0.08), Vector3(0.38, 0.28, 0.30), m_paper)

	# Orbiting swirling papers signalling interactive set-piece
	var qm := BoxMesh.new()
	qm.size = Vector3(0.34, 0.03, 0.24)
	for i: int in range(3):
		var sh := MeshInstance3D.new()
		sh.mesh = qm
		sh.material_override = m_paper
		add_child(sh)
		_swirl_sheets.append(sh)

	# Subtle ground target ring
	var rm := TorusMesh.new()
	rm.inner_radius = 2.05
	rm.outer_radius = 2.28
	var rmat := StandardMaterial3D.new()
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(0.98, 0.65, 0.18, 0.65)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.62, 0.14, 1.0)
	rmat.emission_energy_multiplier = 0.65
	rm.material = rmat
	_ring_mesh = MeshInstance3D.new()
	_ring_mesh.mesh = rm
	_ring_mesh.position = Vector3(0.0, 0.05, 0.0)
	_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring_mesh)


func _build_trigger_and_vfx() -> void:
	_trigger_area = Area3D.new()
	_trigger_area.collision_layer = 16
	_trigger_area.collision_mask = 4
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 2.8
	cs.shape = sp
	cs.position = Vector3(0.0, 1.4, 0.0)
	_trigger_area.add_child(cs)
	_trigger_area.body_entered.connect(func(b: Node3D) -> void:
		if b is PlayerPigeon and not is_triggered:
			trigger_bomb()
	)
	add_child(_trigger_area)

	# Upward spinning white newspaper burst
	_burst_particles = GPUParticles3D.new()
	_burst_particles.position = Vector3(0.0, 1.4, 0.0)
	_burst_particles.emitting = false
	_burst_particles.amount = 30
	_burst_particles.lifetime = 1.65
	_burst_particles.one_shot = true
	_burst_particles.explosiveness = 0.94

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.6
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 68.0
	pm.initial_velocity_min = 6.5
	pm.initial_velocity_max = 11.5
	pm.gravity = Vector3(0.0, -5.2, 0.0)
	pm.damping_min = 1.2
	pm.damping_max = 2.4
	pm.angular_velocity_min = -320.0
	pm.angular_velocity_max = 320.0
	pm.scale_min = 0.9
	pm.scale_max = 1.5
	_burst_particles.process_material = pm

	var qm := QuadMesh.new()
	qm.size = Vector2(0.42, 0.30)
	var pmat := StandardMaterial3D.new()
	pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(0.98, 0.95, 0.88, 1.0)
	qm.material = pmat
	_burst_particles.draw_pass_1 = qm
	add_child(_burst_particles)

	_headline_label = Label3D.new()
	_headline_label.position = Vector3(0.0, 3.85, 0.0)
	_headline_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_headline_label.text = "EXTRA! EXTRA! ALIEN MAYOR!"
	_headline_label.font_size = 54
	_headline_label.outline_size = 14
	_headline_label.modulate = Color(1.0, 0.88, 0.28, 1.0)
	_headline_label.outline_modulate = Color(0.094, 0.141, 0.212, 1.0)
	_headline_label.visible = false
	add_child(_headline_label)

	# Pre-allocate 5 physical spinning sidewalk flyers + subtle ground rings
	var fmesh := BoxMesh.new()
	fmesh.size = Vector3(0.55, 0.04, 0.40)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color.html("#FAF3E3")
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.85, 0.35, 1.0)
	fmat.emission_energy_multiplier = 0.4
	fmesh.material = fmat

	var ring_m := TorusMesh.new()
	ring_m.inner_radius = 0.50
	ring_m.outer_radius = 0.60
	var rmat2 := StandardMaterial3D.new()
	rmat2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat2.albedo_color = Color(1.0, 0.78, 0.20, 0.65)
	ring_m.material = rmat2

	for i: int in range(5):
		var fm := MeshInstance3D.new()
		fm.mesh = fmesh
		fm.visible = false
		add_child(fm)
		_flyer_meshes.append(fm)

		var fr := MeshInstance3D.new()
		fr.mesh = ring_m
		fr.visible = false
		fr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fr)
		_flyer_rings.append(fr)


func _add_mesh_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z))
	parent.add_child(mi)
