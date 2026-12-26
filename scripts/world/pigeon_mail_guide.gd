class_name PigeonMailGuide
extends Node3D

# Pigeon-Only Secret Message Refill Posts & Guide across ALL 4 levels:
# - Secret chalk feather/envelope markings + soft golden beacon ring at each Refill Post
# - Crisp "MAIL POST" badge above each pillar
# - When pigeon.letters_held <= 1 (stronger pulse at 0), activates a glowing golden
#   dotted air-ribbon / chevron trail curving from Hero Pigeon to the nearest Refill Post!
# - Pops a joyful golden feather burst + smug coo-hoo! chime on refill.

var _level_id: String = "world_01"
var _pigeon: Node3D = null
var _posts: Array[Vector3] = []
var _rings: Array[MeshInstance3D] = []
var _badges: Array[Label3D] = []
var _trail_dots: Array[MeshInstance3D] = []
var _burst_feathers: Array[Dictionary] = []
var _burst_timer: float = 0.0
var _prev_letters: int = 3
var _time_t: float = 0.0
var _guide_active: bool = false


func setup(p_level_id: String, p_pigeon: Node3D, p_posts: Array[Vector3]) -> void:
	_level_id = p_level_id
	_pigeon = p_pigeon
	_posts = p_posts.duplicate()
	if _posts.size() < 2:
		# Guarantee >= 2 grounded Refill Posts in every level
		var fallback_b := Vector3(14.0, 0.2, 16.0)
		if _posts.is_empty():
			_posts.append(Vector3(0.0, 0.2, 0.0))
		_posts.append(fallback_b)

	_build_post_markers()
	_build_air_ribbon_trail()


func get_refill_post_count() -> int:
	return _posts.size()


func is_guide_active() -> bool:
	return _guide_active


func _mat(col: Color, rough: float = 0.82, metal: float = 0.0, emit_e: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit_e
	return m


func _build_post_markers() -> void:
	var m_gold := _mat(Color.html("#F5C542"), 0.25, 0.45, 1.35, 0.78)
	var m_chalk := _mat(Color.html("#FFF3C4"), 0.88, 0.0, 0.45, 0.85)
	var m_post := _mat(Color.html("#D9A83B"), 0.34, 0.68)
	var m_cap := _mat(Color.html("#1B2D48"), 0.75)

	for i: int in range(_posts.size()):
		var p: Vector3 = _posts[i]
		var ground_p := Vector3(p.x, 0.06, p.z)

		# Distinct grounded Refill Pillar for extra posts if not already at fountain/central
		if i > 0 or _level_id != "world_01":
			var cyl := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.32
			cm.bottom_radius = 0.42
			cm.height = 1.65
			cyl.mesh = cm
			cyl.material_override = m_post
			cyl.position = Vector3(p.x, 0.82, p.z)
			cyl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(cyl)

			var cap := MeshInstance3D.new()
			var ccm := BoxMesh.new()
			ccm.size = Vector3(0.78, 0.22, 0.78)
			cap.mesh = ccm
			cap.material_override = m_cap
			cap.position = Vector3(p.x, 1.72, p.z)
			cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(cap)

		# Secret Pigeon-Only Chalk Envelope + Feather Markings on the ground
		var env := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(1.15, 0.03, 0.78)
		env.mesh = em
		env.material_override = m_chalk
		env.position = ground_p + Vector3(0.0, 0.02, 1.25)
		env.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(env)

		# Soft Golden Beacon Ring
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.45
		tm.outer_radius = 1.68
		tm.rings = 24
		ring.mesh = tm
		ring.material_override = m_gold
		ring.position = ground_p
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		_rings.append(ring)

		# Clean "MAIL POST" badge above pillar
		var lbl := Label3D.new()
		lbl.text = "MAIL POST"
		lbl.font_size = 36
		lbl.modulate = Color.html("#FFE47A")
		lbl.outline_modulate = Color.html("#141E2E")
		lbl.outline_size = 8
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.position = Vector3(p.x, maxf(2.6, p.y + 0.9), p.z)
		add_child(lbl)
		_badges.append(lbl)


func _build_air_ribbon_trail() -> void:
	var m_dot := _mat(Color.html("#FFD54F"), 0.2, 0.2, 1.8)
	var sm := SphereMesh.new()
	sm.radius = 0.19
	sm.height = 0.30
	for _i: int in range(8):
		var d := MeshInstance3D.new()
		d.mesh = sm
		d.material_override = m_dot
		d.visible = false
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(d)
		_trail_dots.append(d)

	var fm := BoxMesh.new()
	fm.size = Vector3(0.24, 0.06, 0.12)
	var m_f := _mat(Color.html("#FFF2A6"), 0.4, 0.0, 1.4)
	for _j: int in range(10):
		var f := MeshInstance3D.new()
		f.mesh = fm
		f.material_override = m_f
		f.visible = false
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(f)
		_burst_feathers.append({"node": f, "vel": Vector3.ZERO})


func trigger_refill_burst(at_pos: Vector3) -> void:
	_burst_timer = 0.95
	for i: int in range(_burst_feathers.size()):
		var bf: Dictionary = _burst_feathers[i]
		var fn: Node3D = bf["node"] as Node3D
		fn.position = at_pos + Vector3(0.0, 0.8, 0.0)
		fn.visible = true
		var a: float = TAU * float(i) / float(_burst_feathers.size())
		bf["vel"] = Vector3(cos(a) * 3.4, 3.2 + float(i % 3) * 0.9, sin(a) * 3.4)
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_coo_chime"):
		am.call("play_coo_chime")


func _get_nearest_post(from_p: Vector3) -> Vector3:
	if _posts.is_empty():
		return from_p
	var best: Vector3 = _posts[0]
	var best_d: float = from_p.distance_squared_to(best)
	for i: int in range(1, _posts.size()):
		var d: float = from_p.distance_squared_to(_posts[i])
		if d < best_d:
			best_d = d
			best = _posts[i]
	return best


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_time_t += dt

	# C Chirp Startle across ALL 4 levels!
	if _pigeon != null and is_instance_valid(_pigeon) and Input.is_key_pressed(KEY_C) and not has_meta("chirp_cd"):
		set_meta("chirp_cd", true)
		ComedySlapstick.startle_chirp_nearby(get_tree().current_scene if get_tree() != null else get_parent(), _pigeon.global_position)
		get_tree().create_timer(1.2).timeout.connect(func() -> void:
			if is_instance_valid(self):
				remove_meta("chirp_cd")
		)

	var letters: int = 3
	if _pigeon != null and is_instance_valid(_pigeon):
		if "letters_held" in _pigeon:
			letters = int(_pigeon.get("letters_held"))
		if letters > _prev_letters:
			trigger_refill_burst(_pigeon.global_position)
		_prev_letters = letters

	_guide_active = letters <= 1
	var pulse_spd: float = 6.5 if letters == 0 else (3.5 if _guide_active else 1.8)
	var pulse_amp: float = 0.20 if letters == 0 else (0.12 if _guide_active else 0.05)
	for ri: int in range(_rings.size()):
		var r: MeshInstance3D = _rings[ri]
		r.scale = Vector3.ONE * (1.0 + sin(_time_t * pulse_spd + float(ri)) * pulse_amp)
		r.rotation.y += dt * (1.8 if _guide_active else 0.5)
	for bi: int in range(_badges.size()):
		_badges[bi].visible = _guide_active or (_pigeon != null and _pigeon.global_position.distance_to(_posts[bi]) < 24.0)

	# Glowing golden dotted air-ribbon curving from Hero Pigeon to nearest Refill Post
	if _guide_active and _pigeon != null and is_instance_valid(_pigeon) and not _posts.is_empty():
		var start_p: Vector3 = _pigeon.global_position + Vector3(0.0, 0.6, 0.0)
		var end_p: Vector3 = _get_nearest_post(start_p) + Vector3(0.0, 1.4, 0.0)
		for di: int in range(_trail_dots.size()):
			var t: float = fmod((float(di) / float(_trail_dots.size())) + _time_t * 0.45, 1.0)
			var arc_p: Vector3 = start_p.lerp(end_p, t)
			arc_p.y += sin(t * PI) * 2.2
			var dnode: MeshInstance3D = _trail_dots[di]
			dnode.position = arc_p
			dnode.scale = Vector3.ONE * (0.65 + 0.55 * sin(t * PI))
			dnode.visible = true
	else:
		for dnode: MeshInstance3D in _trail_dots:
			dnode.visible = false

	# Refill feather burst
	if _burst_timer > 0.0:
		_burst_timer -= dt
		for bf: Dictionary in _burst_feathers:
			var fn: Node3D = bf["node"] as Node3D
			var v: Vector3 = bf["vel"] as Vector3
			v.y -= 6.5 * dt
			bf["vel"] = v
			fn.position += v * dt
			fn.rotation.y += dt * 7.0
			if _burst_timer <= 0.0:
				fn.visible = false
