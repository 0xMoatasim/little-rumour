class_name GuidePathCues
extends Node3D

# Lightweight dotted Bezier trails, balcony ledge ring, and golden sky ring (zero per-frame allocs)

var _ledge_ring: MeshInstance3D = null
var _ledge_mat: StandardMaterial3D = null
var _sky_ring: MeshInstance3D = null
var _sky_mat: StandardMaterial3D = null

var _arc_fountain_dots: Array[MeshInstance3D] = []
var _arc_npcs_dots: Array[MeshInstance3D] = []
var _dot_mat_fountain: StandardMaterial3D = null
var _dot_mat_npcs: StandardMaterial3D = null

var _phase: float = 0.0
var _shimmer_boost: float = 0.0
var _show_ledge_ring: bool = false
var _show_sky_ring: bool = false
var _show_fountain_arc: bool = false
var _show_npcs_arc: bool = false


func _ready() -> void:
	_build_rings()
	_build_dotted_arcs()
	hide_all()


func _process(delta: float) -> void:
	_phase += delta * (3.2 + _shimmer_boost * 3.0)
	_shimmer_boost = maxf(0.0, _shimmer_boost - delta * 0.8)

	if _ledge_ring != null and _ledge_ring.visible:
		var s: float = 1.0 + sin(_phase * 1.8) * 0.08
		_ledge_ring.scale = Vector3(s, 1.0, s)
		if _ledge_mat != null:
			_ledge_mat.emission_energy_multiplier = 0.75 + _shimmer_boost * 0.85

	if _sky_ring != null and _sky_ring.visible:
		var ss: float = 1.0 + sin(_phase * 1.4) * 0.06
		_sky_ring.scale = Vector3(ss, ss, ss)
		_sky_ring.rotation.z = sin(_phase * 0.6) * 0.08
		if _sky_mat != null:
			_sky_mat.emission_energy_multiplier = 0.85 + _shimmer_boost * 0.9

	if _show_fountain_arc:
		_animate_dots(_arc_fountain_dots, _dot_mat_fountain)
	if _show_npcs_arc:
		_animate_dots(_arc_npcs_dots, _dot_mat_npcs)


func _animate_dots(dots: Array[MeshInstance3D], mat: StandardMaterial3D) -> void:
	var count: int = dots.size()
	for i: int in range(count):
		var dot: MeshInstance3D = dots[i]
		var wave: float = sin(_phase * 1.8 - float(i) * 0.55) * 0.5 + 0.5
		var sc: float = 0.72 + wave * (0.55 + _shimmer_boost * 0.35)
		dot.scale = Vector3(sc, sc, sc)
	if mat != null:
		mat.emission_energy_multiplier = 0.85 + _shimmer_boost * 1.1


func pulse_idle_shimmer() -> void:
	_shimmer_boost = 1.0


func hide_all() -> void:
	set_ledge_ring_visible(false)
	set_sky_ring_visible(false)
	set_fountain_arc_visible(false)
	set_npcs_arc_visible(false)


func set_ledge_ring_visible(enabled: bool) -> void:
	_show_ledge_ring = enabled
	if _ledge_ring != null:
		_ledge_ring.visible = enabled


func set_sky_ring_visible(enabled: bool) -> void:
	_show_sky_ring = enabled
	if _sky_ring != null:
		_sky_ring.visible = enabled


func set_fountain_arc_visible(enabled: bool) -> void:
	_show_fountain_arc = enabled
	for dot: MeshInstance3D in _arc_fountain_dots:
		dot.visible = enabled


func set_npcs_arc_visible(enabled: bool) -> void:
	_show_npcs_arc = enabled
	for dot: MeshInstance3D in _arc_npcs_dots:
		dot.visible = enabled


func _build_rings() -> void:
	_ledge_mat = StandardMaterial3D.new()
	_ledge_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ledge_mat.albedo_color = Color(1.0, 0.84, 0.24, 0.9)
	_ledge_mat.emission_enabled = true
	_ledge_mat.emission = Color(1.0, 0.82, 0.2, 1.0)
	_ledge_mat.emission_energy_multiplier = 0.8

	_ledge_ring = MeshInstance3D.new()
	var lm: TorusMesh = TorusMesh.new()
	lm.inner_radius = 0.72
	lm.outer_radius = 0.94
	lm.rings = 24
	lm.ring_segments = 8
	_ledge_ring.mesh = lm
	_ledge_ring.material_override = _ledge_mat
	_ledge_ring.position = Vector3(0.0, 3.24, 9.25)
	_ledge_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ledge_ring)

	_sky_mat = StandardMaterial3D.new()
	_sky_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sky_mat.albedo_color = Color(1.0, 0.86, 0.26, 0.88)
	_sky_mat.emission_enabled = true
	_sky_mat.emission = Color(1.0, 0.85, 0.25, 1.0)
	_sky_mat.emission_energy_multiplier = 0.9

	_sky_ring = MeshInstance3D.new()
	var sm: TorusMesh = TorusMesh.new()
	sm.inner_radius = 1.35
	sm.outer_radius = 1.58
	sm.rings = 28
	sm.ring_segments = 8
	_sky_ring.mesh = sm
	_sky_ring.material_override = _sky_mat
	_sky_ring.position = Vector3(0.0, 4.45, 4.1)
	_sky_ring.rotation.x = PI * 0.5
	_sky_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sky_ring)


func _build_dotted_arcs() -> void:
	_dot_mat_fountain = StandardMaterial3D.new()
	_dot_mat_fountain.albedo_color = Color(1.0, 0.86, 0.28, 1.0)
	_dot_mat_fountain.emission_enabled = true
	_dot_mat_fountain.emission = Color(1.0, 0.84, 0.24, 1.0)
	_dot_mat_fountain.emission_energy_multiplier = 0.85

	_dot_mat_npcs = _dot_mat_fountain.duplicate() as StandardMaterial3D

	var dot_mesh: SphereMesh = SphereMesh.new()
	dot_mesh.radius = 0.13
	dot_mesh.height = 0.26
	dot_mesh.radial_segments = 10
	dot_mesh.rings = 6

	_spawn_arc(Vector3(0.0, 3.65, 8.6), Vector3(0.0, 5.1, 3.8), Vector3(0.0, 3.65, -1.0), 11, dot_mesh, _dot_mat_fountain, _arc_fountain_dots)
	_spawn_arc(Vector3(0.0, 3.65, -1.0), Vector3(2.8, 4.5, -4.1), Vector3(5.5, 1.75, -7.2), 12, dot_mesh, _dot_mat_npcs, _arc_npcs_dots)


func _spawn_arc(a: Vector3, ctrl: Vector3, b: Vector3, count: int, dot_mesh: Mesh, mat: Material, out_list: Array[MeshInstance3D]) -> void:
	for i: int in range(count):
		var t: float = float(i + 1) / float(count + 1)
		var omt: float = 1.0 - t
		var pos: Vector3 = omt * omt * a + 2.0 * omt * t * ctrl + t * t * b
		var dot: MeshInstance3D = MeshInstance3D.new()
		dot.mesh = dot_mesh
		dot.material_override = mat
		dot.position = pos
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dot)
		out_list.append(dot)
