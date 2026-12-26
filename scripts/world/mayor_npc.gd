class_name MayorNPC
extends BusyCitizen

# Town Hall Mayor character controller with 3 rotating comedic twists:
# Twist 0: Alien Mask Reveal (melting cheek patch + wobbling green antennae)
# Twist 1: Three Pigeons in a Suit (collar feather burst!)
# Twist 2: Stole the Giant Croissant (golden croissant peeking from hat!)
# Plus Deep Koi Pond Plunge Finale with floating Top Hat & lily pad clutch!

signal reached_escape_car(mayor: MayorNPC)

const SCENE_MAYOR: PackedScene = preload("res://assets/models/characters/mayor_vip.glb")

enum StoryTwist {
	ALIEN_MASK = 0,
	THREE_PIGEONS = 1,
	GIANT_CROISSANT = 2,
}

var escape_car_pos: Vector3 = Vector3(-9.2, 0.24, -33.2)
var _escaped_into_car: bool = false
var in_finale_cutscene: bool = false
var current_twist: int = StoryTwist.ALIEN_MASK

var _alien_cheek_patch: MeshInstance3D = null
var _antenna_l: MeshInstance3D = null
var _antenna_r: MeshInstance3D = null
var _suit_feather: MeshInstance3D = null
var _croissant_peek: MeshInstance3D = null
var _floating_hat_root: Node3D = null
var _floating_hat_mesh: MeshInstance3D = null
var _hat_mini_pigeon: Node3D = null
var _lily_clutch: MeshInstance3D = null
var _floating_croissant_pad: Node3D = null
var _pond_bubbles: GPUParticles3D = null
var _pond_splash_arcs: Array[MeshInstance3D] = []
var _mask_melting: bool = false
var _bobs_in_pond: bool = false
var _pond_bob_base: Vector3 = Vector3.ZERO
var _pond_surface_y: float = 0.44


func _ready() -> void:
	is_mayor = true
	routine = Routine.MAYOR
	super._ready()
	_build_twist_props()


func _build_twist_props() -> void:
	var m_alien := StandardMaterial3D.new()
	m_alien.albedo_color = Color.html("#72E5A8")
	m_alien.emission_enabled = true
	m_alien.emission = Color.html("#5AD496")
	m_alien.emission_energy_multiplier = 0.28
	m_alien.roughness = 0.72

	var cheek_m := SphereMesh.new()
	cheek_m.radius = 0.085
	cheek_m.height = 0.14
	_alien_cheek_patch = MeshInstance3D.new()
	_alien_cheek_patch.mesh = cheek_m
	_alien_cheek_patch.material_override = m_alien
	_alien_cheek_patch.visible = false
	if _head_pivot != null:
		_alien_cheek_patch.position = Vector3(0.14, 0.16, -0.16)
		_head_pivot.add_child(_alien_cheek_patch)

	var ant_m := CylinderMesh.new()
	ant_m.top_radius = 0.025
	ant_m.bottom_radius = 0.012
	ant_m.height = 0.24
	_antenna_l = MeshInstance3D.new()
	_antenna_l.mesh = ant_m
	_antenna_l.material_override = m_alien
	_antenna_l.visible = false
	_antenna_r = MeshInstance3D.new()
	_antenna_r.mesh = ant_m
	_antenna_r.material_override = m_alien
	_antenna_r.visible = false
	if _head_pivot != null:
		_antenna_l.position = Vector3(-0.08, 0.44, 0.0)
		_antenna_l.rotation.z = 0.26
		_antenna_r.position = Vector3(0.08, 0.44, 0.0)
		_antenna_r.rotation.z = -0.26
		_head_pivot.add_child(_antenna_l)
		_head_pivot.add_child(_antenna_r)

	# Twist 1: Feathers peeking from coat collar
	var m_feather := StandardMaterial3D.new()
	m_feather.albedo_color = Color.html("#F2F4FA")
	m_feather.roughness = 0.85
	var fm := BoxMesh.new()
	fm.size = Vector3(0.18, 0.12, 0.08)
	_suit_feather = MeshInstance3D.new()
	_suit_feather.mesh = fm
	_suit_feather.material_override = m_feather
	_suit_feather.visible = false
	if _torso != null:
		_suit_feather.position = Vector3(0.0, 0.46, -0.12)
		_torso.add_child(_suit_feather)

	# Twist 2: Mini golden croissant under top hat
	var m_crois := StandardMaterial3D.new()
	m_crois.albedo_color = Color.html("#E59A38")
	m_crois.roughness = 0.78
	var cm := TorusMesh.new()
	cm.inner_radius = 0.05
	cm.outer_radius = 0.11
	_croissant_peek = MeshInstance3D.new()
	_croissant_peek.mesh = cm
	_croissant_peek.material_override = m_crois
	_croissant_peek.visible = false
	if _head_pivot != null:
		_croissant_peek.position = Vector3(0.04, 0.36, -0.04)
		_head_pivot.add_child(_croissant_peek)

	# Floating upside-down Top Hat root for Deep Pond Plunge (+ brim + smug mini-pigeon inside for Twist 1!)
	var m_hat := StandardMaterial3D.new()
	m_hat.albedo_color = Color.html("#1B2230")
	m_hat.roughness = 0.62
	var m_band := StandardMaterial3D.new()
	m_band.albedo_color = Color.html("#C4302B")
	m_band.roughness = 0.72
	_floating_hat_root = Node3D.new()
	_floating_hat_root.name = "FloatingTopHatRoot"
	_floating_hat_root.top_level = true
	_floating_hat_root.visible = false
	add_child(_floating_hat_root)

	var hm := CylinderMesh.new()
	hm.top_radius = 0.19
	hm.bottom_radius = 0.17
	hm.height = 0.28
	_floating_hat_mesh = MeshInstance3D.new()
	_floating_hat_mesh.mesh = hm
	_floating_hat_mesh.material_override = m_hat
	_floating_hat_mesh.position = Vector3(0.0, 0.08, 0.0)
	_floating_hat_root.add_child(_floating_hat_mesh)

	var brim_m := CylinderMesh.new()
	brim_m.top_radius = 0.34
	brim_m.bottom_radius = 0.34
	brim_m.height = 0.035
	var brim := MeshInstance3D.new()
	brim.mesh = brim_m
	brim.material_override = m_hat
	brim.position = Vector3(0.0, 0.21, 0.0)
	_floating_hat_root.add_child(brim)

	var band_m := CylinderMesh.new()
	band_m.top_radius = 0.20
	band_m.bottom_radius = 0.20
	band_m.height = 0.055
	var band := MeshInstance3D.new()
	band.mesh = band_m
	band.material_override = m_band
	band.position = Vector3(0.0, 0.15, 0.0)
	_floating_hat_root.add_child(band)

	# Twist 1 Gag: Tiny smug mini-pigeon peeking straight out of the upside-down floating top hat!
	_hat_mini_pigeon = Node3D.new()
	_hat_mini_pigeon.name = "HatMiniPigeon"
	_hat_mini_pigeon.position = Vector3(0.0, 0.24, 0.0)
	_hat_mini_pigeon.visible = false
	var m_pwhite := StandardMaterial3D.new()
	m_pwhite.albedo_color = Color.html("#F4F6FA")
	m_pwhite.roughness = 0.85
	var m_pbeak := StandardMaterial3D.new()
	m_pbeak.albedo_color = Color.html("#F0A42E")
	m_pbeak.roughness = 0.65
	var m_peye := StandardMaterial3D.new()
	m_peye.albedo_color = Color.html("#151C28")
	m_peye.roughness = 0.18
	var pbody_m := SphereMesh.new()
	pbody_m.radius = 0.125
	pbody_m.height = 0.24
	var pbody := MeshInstance3D.new()
	pbody.mesh = pbody_m
	pbody.material_override = m_pwhite
	pbody.position = Vector3(0.0, 0.05, 0.0)
	_hat_mini_pigeon.add_child(pbody)
	var phead_m := SphereMesh.new()
	phead_m.radius = 0.095
	phead_m.height = 0.18
	var phead := MeshInstance3D.new()
	phead.mesh = phead_m
	phead.material_override = m_pwhite
	phead.position = Vector3(0.0, 0.19, 0.02)
	_hat_mini_pigeon.add_child(phead)
	var pbeak_m := CylinderMesh.new()
	pbeak_m.top_radius = 0.004
	pbeak_m.bottom_radius = 0.032
	pbeak_m.height = 0.095
	pbeak_m.radial_segments = 8
	var pbeak := MeshInstance3D.new()
	pbeak.mesh = pbeak_m
	pbeak.material_override = m_pbeak
	pbeak.position = Vector3(0.0, 0.18, 0.12)
	pbeak.rotation.x = PI * 0.5
	_hat_mini_pigeon.add_child(pbeak)
	var peye_m := SphereMesh.new()
	peye_m.radius = 0.018
	peye_m.height = 0.036
	for ex: float in [-0.055, 0.055]:
		var pe := MeshInstance3D.new()
		pe.mesh = peye_m
		pe.material_override = m_peye
		pe.position = Vector3(ex, 0.22, 0.08)
		_hat_mini_pigeon.add_child(pe)
	# Tiny crimson scarf ring around the mini-pigeon's neck!
	var m_scarf := StandardMaterial3D.new()
	m_scarf.albedo_color = Color.html("#C4302B")
	m_scarf.roughness = 0.78
	var ps_m := TorusMesh.new()
	ps_m.inner_radius = 0.07
	ps_m.outer_radius = 0.115
	var ps := MeshInstance3D.new()
	ps.mesh = ps_m
	ps.material_override = m_scarf
	ps.position = Vector3(0.0, 0.12, 0.0)
	_hat_mini_pigeon.add_child(ps)
	_floating_hat_root.add_child(_hat_mini_pigeon)

	var m_pad := StandardMaterial3D.new()
	m_pad.albedo_color = Color.html("#4C8E46")
	m_pad.roughness = 0.85
	var pm := CylinderMesh.new()
	pm.top_radius = 0.36
	pm.bottom_radius = 0.34
	pm.height = 0.035
	pm.radial_segments = 16
	_lily_clutch = MeshInstance3D.new()
	_lily_clutch.mesh = pm
	_lily_clutch.material_override = m_pad
	_lily_clutch.top_level = true
	_lily_clutch.visible = false
	add_child(_lily_clutch)

	# Twist 2 Gag: Tiny golden croissant floating beside Mayor on a round lily pad!
	_floating_croissant_pad = Node3D.new()
	_floating_croissant_pad.name = "FloatingCroissantPad"
	_floating_croissant_pad.top_level = true
	_floating_croissant_pad.visible = false
	var cpad := MeshInstance3D.new()
	cpad.mesh = pm
	cpad.material_override = m_pad
	cpad.scale = Vector3(0.75, 1.0, 0.75)
	_floating_croissant_pad.add_child(cpad)
	var c_mesh := MeshInstance3D.new()
	c_mesh.mesh = cm
	c_mesh.material_override = m_crois
	c_mesh.position = Vector3(0.0, 0.09, 0.0)
	c_mesh.rotation = Vector3(PI * 0.5, 0.4, 0.0)
	c_mesh.scale = Vector3(1.65, 1.45, 1.35)
	_floating_croissant_pad.add_child(c_mesh)
	add_child(_floating_croissant_pad)

	# Rising white bubble column around Mayor's collar during Deep Pond bob!
	_pond_bubbles = GPUParticles3D.new()
	_pond_bubbles.name = "MayorPondBubbles"
	_pond_bubbles.top_level = true
	_pond_bubbles.emitting = false
	_pond_bubbles.amount = 18
	_pond_bubbles.lifetime = 1.05
	var bpm := ParticleProcessMaterial.new()
	bpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	bpm.emission_ring_axis = Vector3(0.0, 1.0, 0.0)
	bpm.emission_ring_height = 0.08
	bpm.emission_ring_radius = 0.48
	bpm.emission_ring_inner_radius = 0.30
	bpm.direction = Vector3(0.0, 1.0, 0.0)
	bpm.spread = 22.0
	bpm.initial_velocity_min = 0.55
	bpm.initial_velocity_max = 1.25
	bpm.gravity = Vector3(0.0, 0.15, 0.0)
	bpm.scale_min = 0.65
	bpm.scale_max = 1.35
	_pond_bubbles.process_material = bpm
	var bsm := SphereMesh.new()
	bsm.radius = 0.065
	bsm.height = 0.13
	bsm.radial_segments = 8
	bsm.rings = 4
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color(0.95, 0.99, 1.0, 0.92)
	bsm.material = bmat
	_pond_bubbles.draw_pass_1 = bsm
	add_child(_pond_bubbles)

	# Small stylized white splash arcs dancing around Mayor's paddling arms
	var arc_m := TorusMesh.new()
	arc_m.inner_radius = 0.10
	arc_m.outer_radius = 0.15
	arc_m.rings = 10
	arc_m.ring_segments = 5
	for ai: int in range(4):
		var arc := MeshInstance3D.new()
		arc.mesh = arc_m
		arc.material_override = bmat
		arc.top_level = true
		arc.visible = false
		arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(arc)
		_pond_splash_arcs.append(arc)


func _get_character_scene() -> PackedScene:
	return SCENE_MAYOR


func reset_citizen_for_run() -> void:
	_escaped_into_car = false
	in_finale_cutscene = false
	_mask_melting = false
	_bobs_in_pond = false
	if _hat_pivot != null:
		_hat_pivot.visible = true
	if _alien_cheek_patch != null:
		_alien_cheek_patch.visible = false
	if _antenna_l != null:
		_antenna_l.visible = false
	if _antenna_r != null:
		_antenna_r.visible = false
	if _suit_feather != null:
		_suit_feather.visible = false
	if _croissant_peek != null:
		_croissant_peek.visible = false
	if _floating_hat_root != null:
		_floating_hat_root.visible = false
	if _hat_mini_pigeon != null:
		_hat_mini_pigeon.visible = false
	if _lily_clutch != null:
		_lily_clutch.visible = false
	if _floating_croissant_pad != null:
		_floating_croissant_pad.visible = false
	if _pond_bubbles != null:
		_pond_bubbles.emitting = false
	for arc: MeshInstance3D in _pond_splash_arcs:
		if arc != null:
			arc.visible = false
	rotation.z = 0.0
	super.reset_citizen_for_run()


func reveal_story_twist(twist_id: int) -> void:
	current_twist = twist_id
	_mask_melting = true
	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	var allow_alien: bool = true
	if save_mgr != null and save_mgr.has_method("get_setting"):
		allow_alien = bool(save_mgr.call("get_setting", "alien_mask_reveal", true))

	if twist_id == StoryTwist.ALIEN_MASK and allow_alien:
		if _alien_cheek_patch != null:
			_alien_cheek_patch.visible = true
		if _antenna_l != null:
			_antenna_l.visible = true
		if _antenna_r != null:
			_antenna_r.visible = true
	elif twist_id == StoryTwist.THREE_PIGEONS:
		if _suit_feather != null:
			_suit_feather.visible = true
	elif twist_id == StoryTwist.GIANT_CROISSANT:
		if _croissant_peek != null:
			_croissant_peek.visible = true


func begin_pond_bobbing(pond_surface_pos: Vector3, face_target_pos: Vector3 = Vector3.INF) -> void:
	in_finale_cutscene = true
	_escaped_into_car = true
	_bobs_in_pond = true
	_pond_surface_y = pond_surface_pos.y + 0.06
	# Sink deeper to chest/shoulder level bobbing comically in the deceptive-depth pond!
	_pond_bob_base = pond_surface_pos + Vector3(0.0, -0.78, 0.0)
	global_position = _pond_bob_base
	# Face 3/4 toward the finale camera (BusyCitizen faces local -Z!)
	if face_target_pos.is_finite():
		var dx: float = face_target_pos.x - global_position.x
		var dz: float = face_target_pos.z - global_position.z
		rotation.y = atan2(-dx, -dz) + deg_to_rad(14.0)
	else:
		rotation.y = PI - deg_to_rad(18.0)
	visible = true
	if _leg_l != null:
		_leg_l.rotation.x = 0.0
	if _leg_r != null:
		_leg_r.rotation.x = 0.0
	if _hat_pivot != null:
		_hat_pivot.visible = false
	var hat_dir := Vector3(-1.05, 0.0, 0.85)
	if face_target_pos.is_finite():
		var to_cam := Vector2(face_target_pos.x - pond_surface_pos.x, face_target_pos.z - pond_surface_pos.z).normalized()
		var right_cam := Vector2(to_cam.y, -to_cam.x)
		hat_dir = Vector3(to_cam.x * 0.65 - right_cam.x * 0.95, 0.0, to_cam.y * 0.65 - right_cam.y * 0.95)
	if _floating_hat_root != null:
		_floating_hat_root.visible = true
		_floating_hat_root.global_position = Vector3(pond_surface_pos.x + hat_dir.x, _pond_surface_y + 0.02, pond_surface_pos.z + hat_dir.z)
		_floating_hat_root.rotation = Vector3(0.10, rotation.y + 0.25, -0.14)
	if _hat_mini_pigeon != null:
		_hat_mini_pigeon.visible = (current_twist == StoryTwist.THREE_PIGEONS)
	if _lily_clutch != null:
		_lily_clutch.visible = (current_twist != StoryTwist.GIANT_CROISSANT)
		_lily_clutch.global_position = Vector3(pond_surface_pos.x + 0.56, _pond_surface_y + 0.025, pond_surface_pos.z + 0.22)
	if _floating_croissant_pad != null:
		_floating_croissant_pad.visible = (current_twist == StoryTwist.GIANT_CROISSANT)
		_floating_croissant_pad.global_position = Vector3(pond_surface_pos.x + 0.72, _pond_surface_y + 0.03, pond_surface_pos.z + 0.35)
	if _pond_bubbles != null:
		_pond_bubbles.global_position = Vector3(pond_surface_pos.x, _pond_surface_y + 0.02, pond_surface_pos.z)
		_pond_bubbles.restart()
		_pond_bubbles.emitting = true
	for arc: MeshInstance3D in _pond_splash_arcs:
		if arc != null:
			arc.visible = true
	if _sweatdrop != null:
		_sweatdrop.visible = true
		_sweatdrop.scale = Vector3(2.0, 2.0, 2.0)
	if _bubble != null:
		var line: String = "Everything is fine!! *blub*"
		if current_twist == StoryTwist.ALIEN_MASK:
			line = "MY MASK IS MELTING!! *blub*"
		elif current_twist == StoryTwist.THREE_PIGEONS:
			line = "WE ARE ONE HUMAN MAN!! *coo-blub*"
		else:
			line = "DON'T CHECK THE HAT CROISSANT!! *blub*"
		_bubble.pop_line(line, 9.5)
	var am_p: Node = get_node_or_null("/root/AudioManager")
	if am_p != null and am_p.has_method("play_voice_babble"):
		am_p.call("play_voice_babble", "mayor_pond")


func start_finale_hat_rocket(stand_pos: Vector3) -> void:
	in_finale_cutscene = true
	_escaped_into_car = true
	visible = true
	global_position = stand_pos
	rotation.y = PI
	if _sweatdrop != null:
		_sweatdrop.visible = true
		_sweatdrop.scale = Vector3(1.9, 1.9, 1.9)
	if _bubble != null:
		_bubble.pop_line("I NEED TO COOL OFF!!", 2.5)
	if _hat_pivot != null:
		_hat_pivot.visible = true
		_hat_pivot.position = _hat_base_pos
		_hat_pivot.rotation = _hat_base_rot
		var htw: Tween = create_tween()
		htw.tween_property(_hat_pivot, "position", _hat_base_pos + Vector3(0.15, 4.8, 0.1), 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		htw.parallel().tween_property(_hat_pivot, "rotation", _hat_base_rot + Vector3(1.2, TAU * 4.0, -2.5), 0.75)
		htw.tween_callback(func() -> void: _hat_pivot.visible = false)


func get_head_perch_world_pos() -> Vector3:
	return global_position + Vector3(0.0, 1.84, 0.0)


func begin_finale_sprint(start_pos: Vector3, bubble_line: String = "") -> void:
	in_finale_cutscene = true
	_escaped_into_car = true
	_bobs_in_pond = false
	visible = true
	global_position = start_pos
	if _sweatdrop != null:
		_sweatdrop.visible = true
		_sweatdrop.scale = Vector3(1.85, 1.85, 1.85)
	if not bubble_line.is_empty() and _bubble != null:
		_bubble.pop_line(bubble_line, 2.4)


func animate_finale_sprint(delta_step: float) -> void:
	_anim_phase += delta_step * 9.0
	_animate_walk(delta_step, 7.2, true)
	if _arm_l != null:
		_arm_l.rotation.x = -2.35 + sin(_anim_phase * 2.1) * 0.45
	if _arm_r != null:
		_arm_r.rotation.x = -2.35 - sin(_anim_phase * 2.1) * 0.45


func show_finale_bubble(line: String, duration: float = 2.4) -> void:
	if _bubble != null:
		_bubble.pop_line(line, duration)


func _process_mayor_meltdown(delta: float) -> void:
	if _mask_melting:
		if _antenna_l != null and _antenna_l.visible:
			_antenna_l.rotation.z = 0.26 + sin(_anim_phase * 14.0) * 0.22
		if _antenna_r != null and _antenna_r.visible:
			_antenna_r.rotation.z = -0.26 - sin(_anim_phase * 14.0) * 0.22

	if _bobs_in_pond:
		global_position.y = _pond_bob_base.y + sin(_anim_phase * 3.8) * 0.12
		rotation.z = sin(_anim_phase * 2.9) * 0.10
		if _floating_hat_root != null and _floating_hat_root.visible:
			_floating_hat_root.global_position.y = _pond_surface_y + 0.02 + sin(_anim_phase * 2.5) * 0.045
			_floating_hat_root.rotation.z = -0.14 + sin(_anim_phase * 1.9) * 0.12
			if _hat_mini_pigeon != null and _hat_mini_pigeon.visible:
				_hat_mini_pigeon.position.y = 0.24 + absf(sin(_anim_phase * 2.2)) * 0.04
				_hat_mini_pigeon.rotation.y = sin(_anim_phase * 1.4) * 0.35
		if _floating_croissant_pad != null and _floating_croissant_pad.visible:
			_floating_croissant_pad.global_position.y = _pond_surface_y + 0.03 + sin(_anim_phase * 2.1 + 1.0) * 0.03
		for ai: int in range(_pond_splash_arcs.size()):
			var arc: MeshInstance3D = _pond_splash_arcs[ai]
			if arc != null and arc.visible:
				var aa: float = float(ai) * (TAU / 4.0) + _anim_phase * 1.8
				var pulse: float = fmod(_anim_phase * 1.6 + float(ai) * 0.25, 1.0)
				arc.global_position = Vector3(_pond_bob_base.x + cos(aa) * (0.46 + pulse * 0.42), _pond_surface_y + 0.05 + sin(pulse * PI) * 0.18, _pond_bob_base.z + sin(aa) * (0.46 + pulse * 0.42))
				var s: float = (1.0 - pulse * 0.5) * 0.85
				arc.scale = Vector3(s, s, s)
		if _arm_l != null:
			_arm_l.rotation.x = -2.35 + sin(_anim_phase * 12.5) * 0.48
			_arm_l.rotation.z = 0.38 + cos(_anim_phase * 9.0) * 0.26
		if _arm_r != null:
			_arm_r.rotation.x = -2.35 - sin(_anim_phase * 12.5) * 0.48
			_arm_r.rotation.z = -0.38 - cos(_anim_phase * 9.0) * 0.26
		if _head_pivot != null:
			_head_pivot.rotation.y = sin(_anim_phase * 3.1) * 0.22
		return

	if in_finale_cutscene:
		_animate_idle(delta, 0.0)
		if _arm_l != null:
			_arm_l.rotation.x = -2.2 + sin(_anim_phase * 14.0) * 0.3
		if _arm_r != null:
			_arm_r.rotation.x = -2.2 - sin(_anim_phase * 14.0) * 0.3
		return
	if _escaped_into_car:
		return
	var dist_sq: float = global_position.distance_squared_to(escape_car_pos)
	if dist_sq <= 4.0:
		_escaped_into_car = true
		visible = false
		if _bubble != null:
			_bubble.visible = false
		reached_escape_car.emit(self)
		return
	_steer_with_avoidance(escape_car_pos, 5.8, delta)
	_animate_walk(delta, 6.4, true)


func _pop_mayor_hat() -> void:
	if _hat_pivot == null:
		return
	var tw := create_tween()
	tw.tween_property(_hat_pivot, "position", _hat_base_pos + Vector3(0.06, 1.25, -0.04), 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_hat_pivot, "rotation", _hat_base_rot + Vector3(0.45, TAU * 2.0, -0.95), 0.30)
	tw.tween_property(_hat_pivot, "position", _hat_base_pos + Vector3(0.03, 0.025, -0.02), 0.38).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_hat_pivot, "rotation", _hat_base_rot + Vector3(0.20, 0.24, -0.32), 0.38)
