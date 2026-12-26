class_name WindRibbonCue
extends MeshInstance3D

@export var start_point: Vector3 = Vector3(0.0, 3.6, 8.6)
@export var end_point: Vector3 = Vector3(0.0, 3.9, -1.0)
@export var arc_height: float = 1.65
@export var ribbon_width: float = 0.42
@export var segments: int = 24

var _mat: ShaderMaterial = null
var _faded: bool = false


func _ready() -> void:
	_build_ribbon_mesh()
	var base_mat: Material = material_override if material_override != null else get_active_material(0)
	if base_mat is ShaderMaterial:
		_mat = base_mat.duplicate() as ShaderMaterial
		material_override = _mat


func fade_out(duration: float = 0.65) -> void:
	if _faded:
		return
	_faded = true
	if _mat != null:
		var tw: Tween = create_tween()
		tw.tween_method(_set_fade_alpha, 1.0, 0.0, duration)
		tw.tween_callback(func() -> void: visible = false)
	else:
		visible = false


func _set_fade_alpha(val: float) -> void:
	if _mat != null:
		_mat.set_shader_parameter("fade_alpha", val)


func _build_ribbon_mesh() -> void:
	var ctrl: Vector3 = (start_point + end_point) * 0.5
	ctrl.y += arc_height

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)

	for i: int in range(segments + 1):
		var t: float = float(i) / float(segments)
		var omt: float = 1.0 - t
		var pos: Vector3 = omt * omt * start_point + 2.0 * omt * t * ctrl + t * t * end_point

		var next_t: float = minf(1.0, t + 0.02)
		var n_omt: float = 1.0 - next_t
		var next_pos: Vector3 = n_omt * n_omt * start_point + 2.0 * n_omt * next_t * ctrl + next_t * next_t * end_point
		if t > 0.98:
			var prev_t: float = t - 0.02
			var p_omt: float = 1.0 - prev_t
			next_pos = pos
			pos = p_omt * p_omt * start_point + 2.0 * p_omt * prev_t * ctrl + prev_t * prev_t * end_point

		var tangent: Vector3 = (next_pos - pos).normalized()
		var side: Vector3 = tangent.cross(Vector3.UP)
		if side.length_squared() < 0.001:
			side = Vector3.RIGHT
		else:
			side = side.normalized()

		var half_w: float = ribbon_width * 0.5 * (0.65 + 0.35 * sin(t * PI))
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(t, 0.0))
		st.add_vertex(pos - side * half_w)

		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(t, 1.0))
		st.add_vertex(pos + side * half_w)

	mesh = st.commit()
