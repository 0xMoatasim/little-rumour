class_name TownCar
extends CharacterBody3D

# Roadway-constrained Vintage Town Car with real collision, Path3D roadway loop
# (>= 2.2m clearance from every building wall, fountain rim, lamppost, bench & tree),
# forward safety raycasts (Layer 1 + Layer 4) that slow & honk for citizens.

signal car_bonked()

var roadway_path: Path3D = null
var _path_follow: PathFollow3D = null
var _holder: Node3D = null
var _exhaust: GPUParticles3D = null
var _human_sign: Label3D = null
var _honk_lbl: Label3D = null

var _ray_c: RayCast3D = null
var _ray_l: RayCast3D = null
var _ray_r: RayCast3D = null

var is_driving: bool = false
var is_bonked: bool = false
var home_pos: Vector3 = Vector3(-10.8, 0.24, -33.2)
var home_yaw_rad: float = deg_to_rad(-22.0)

var _cruise_speed: float = 10.6
var _cur_speed: float = 0.0
var _honk_cooldown: float = 0.0
var _anim_t: float = 0.0


func setup_roadway(path_parent: Node3D, visual_holder: Node3D, exhaust_fx: GPUParticles3D, sign_lbl: Label3D) -> void:
	_holder = visual_holder
	_exhaust = exhaust_fx
	_human_sign = sign_lbl

	# Build explicit closed Roadway-Only Path3D with >= 2.2m clearance everywhere
	roadway_path = Path3D.new()
	roadway_path.name = "TownCarRoadwayPath3D"
	var curve := Curve3D.new()
	var pts: Array[Vector3] = [
		Vector3(-10.8, 0.24, -33.2),
		Vector3(-5.5, 0.24, -26.2),
		Vector3(0.0, 0.05, -19.5),
		Vector3(0.0, 0.05, -8.2),
		Vector3(7.0, 0.05, -1.0),
		Vector3(0.0, 0.05, 5.8),
		Vector3(-7.0, 0.05, -1.0),
		Vector3(-7.0, 0.05, -16.5),
		Vector3(-11.2, 0.24, -25.0),
	]
	for p: Vector3 in pts:
		curve.add_point(p)
	curve.closed = true
	roadway_path.curve = curve
	path_parent.add_child(roadway_path)

	_path_follow = PathFollow3D.new()
	_path_follow.loop = true
	_path_follow.rotation_mode = PathFollow3D.ROTATION_ORIENTED
	roadway_path.add_child(_path_follow)

	# Forward safety raycasts (Layer 1 world_solid | Layer 4 citizens = 9)
	_ray_c = _make_safety_ray(Vector3(0.0, 0.65, -2.0), Vector3(0.0, 0.0, -4.5))
	_ray_l = _make_safety_ray(Vector3(-0.85, 0.65, -1.9), Vector3(-0.7, 0.0, -3.8))
	_ray_r = _make_safety_ray(Vector3(0.85, 0.65, -1.9), Vector3(0.7, 0.0, -3.8))

	_honk_lbl = Label3D.new()
	_honk_lbl.position = Vector3(0.0, 2.35, 0.0)
	_honk_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_honk_lbl.font_size = 38
	_honk_lbl.outline_size = 8
	_honk_lbl.modulate = Color.html("#FDE047")
	_honk_lbl.text = "HONK!!"
	_honk_lbl.visible = false
	add_child(_honk_lbl)

	reset_car()


func _make_safety_ray(origin: Vector3, target: Vector3) -> RayCast3D:
	var r := RayCast3D.new()
	r.position = origin
	r.target_position = target
	r.collision_mask = 9
	add_child(r)
	return r


func reset_car() -> void:
	is_driving = false
	is_bonked = false
	_cur_speed = 0.0
	_honk_cooldown = 0.0
	global_position = home_pos
	rotation = Vector3(0.0, home_yaw_rad, 0.0)
	if _path_follow != null:
		_path_follow.progress = 0.0
	if _exhaust != null:
		_exhaust.emitting = false
	if _human_sign != null:
		_human_sign.visible = false
	if _honk_lbl != null:
		_honk_lbl.visible = false
	if _holder != null:
		_holder.global_transform = global_transform
		_holder.scale = Vector3.ONE
	collision_layer = 3


func start_chase_loop() -> void:
	if is_driving:
		return
	is_driving = true
	is_bonked = false
	_cur_speed = 4.5
	if _path_follow != null:
		_path_follow.progress = 0.0
	if _exhaust != null:
		_exhaust.emitting = true
	if _human_sign != null:
		_human_sign.visible = true
	collision_layer = 0
	collision_mask = 0


func trigger_bonk_spinout() -> void:
	is_bonked = true
	is_driving = false
	_cur_speed = 0.0
	if _exhaust != null:
		_exhaust.emitting = false
	if _honk_lbl != null:
		_honk_lbl.visible = false
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "rotation:y", rotation.y + TAU * 1.5, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector3(1.14, 0.84, 1.14), 0.16)
	tw.chain().tween_property(self, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	car_bonked.emit()


func _physics_process(delta: float) -> void:
	_anim_t += delta
	if _honk_cooldown > 0.0:
		_honk_cooldown = maxf(0.0, _honk_cooldown - delta)
		if _honk_cooldown < 1.2 and _honk_lbl != null:
			_honk_lbl.visible = false

	if not is_driving or is_bonked or _path_follow == null:
		if _holder != null:
			_holder.global_transform = global_transform
		return

	var hazard_c: bool = _ray_c != null and _ray_c.is_colliding()
	var hazard_l: bool = _ray_l != null and _ray_l.is_colliding()
	var hazard_r: bool = _ray_r != null and _ray_r.is_colliding()
	var obstacle_ahead: bool = hazard_c or hazard_l or hazard_r

	if obstacle_ahead and _honk_cooldown <= 0.0:
		_honk_cooldown = 1.8
		if _honk_lbl != null:
			_honk_lbl.visible = true
		# Nudge detected citizen politely onto sidewalk!
		for ray: RayCast3D in [_ray_c, _ray_l, _ray_r]:
			if ray != null and ray.is_colliding():
				var hit_obj: Object = ray.get_collider()
				if hit_obj is Node3D and (hit_obj as Node3D).get_parent() is BusyCitizen:
					var cit: BusyCitizen = (hit_obj as Node3D).get_parent() as BusyCitizen
					cit.step_aside_for_car(global_position)

	var target_spd: float = 3.5 if obstacle_ahead else _cruise_speed
	_cur_speed = lerpf(_cur_speed, target_spd, minf(1.0, delta * 4.5))
	_path_follow.progress += _cur_speed * delta

	var tgt_pos: Vector3 = _path_follow.global_position
	global_position.x = lerpf(global_position.x, tgt_pos.x, minf(1.0, delta * 12.0))
	global_position.z = lerpf(global_position.z, tgt_pos.z, minf(1.0, delta * 12.0))
	global_position.y = tgt_pos.y + absf(sin(_anim_t * 18.0)) * 0.03
	rotation.y = lerp_angle(rotation.y, _path_follow.rotation.y, minf(1.0, delta * 8.0))
	if _holder != null:
		_holder.global_transform = global_transform
