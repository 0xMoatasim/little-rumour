class_name VisionRadar3D
extends RefCounted

# Unified Vision & Line-of-Sight radar helper for Officers and Citizens.
# Requires (a) distance <= radar_range, (b) target inside forward cone (fov_deg),
# AND (c) unobstructed PhysicsRayQueryParameters3D raycast against Layer 1 (world_solid).
# Includes a per-frame raycast budget & per-observer throttle for Web/CPU scaling.

const DEFAULT_RAYCAST_BUDGET_PER_FRAME: int = 8
static var _budget_frame_id: int = -1
static var _budget_used: int = 0
static var _observer_cache: Dictionary = {}


static func reset_budget() -> void:
	_budget_frame_id = -1
	_budget_used = 0
	_observer_cache.clear()


static func can_see_target_throttled(
	observer: Node3D,
	target_pos: Vector3,
	radar_range: float,
	fov_deg: float,
	min_interval_msec: int = 100
) -> bool:
	if observer == null or not is_instance_valid(observer):
		return false
	var oid: int = observer.get_instance_id()
	var now: int = Time.get_ticks_msec()
	if _observer_cache.has(oid):
		var rec: Dictionary = _observer_cache[oid] as Dictionary
		if (now - int(rec.get("msec", 0))) < min_interval_msec:
			return bool(rec.get("res", false))

	var cur_frame: int = Engine.get_physics_frames()
	if cur_frame != _budget_frame_id:
		_budget_frame_id = cur_frame
		_budget_used = 0
	if _budget_used >= DEFAULT_RAYCAST_BUDGET_PER_FRAME:
		return bool((_observer_cache.get(oid, {}) as Dictionary).get("res", false))

	_budget_used += 1
	var vis: bool = can_see_target(observer, target_pos, radar_range, fov_deg)
	_observer_cache[oid] = {"msec": now, "res": vis}
	return vis


static func can_see_target(
	observer: Node3D,
	target_pos: Vector3,
	radar_range: float,
	fov_deg: float,
	eye_height: float = 1.50,
	target_height: float = 0.65
) -> bool:
	if observer == null or not is_instance_valid(observer) or not observer.is_inside_tree():
		return false
	var diff: Vector3 = target_pos - observer.global_position
	var flat_dist_sq: float = diff.x * diff.x + diff.z * diff.z
	if flat_dist_sq > radar_range * radar_range:
		return false
	if flat_dist_sq > 0.04:
		var fwd: Vector3 = -observer.global_basis.z
		fwd.y = 0.0
		var dir: Vector3 = Vector3(diff.x, 0.0, diff.z).normalized()
		var cos_half: float = cos(deg_to_rad(fov_deg * 0.5))
		if fwd.length_squared() > 0.001 and fwd.normalized().dot(dir) < cos_half:
			return false

	var world_3d: World3D = observer.get_world_3d()
	if world_3d == null:
		return false
	var space_state: PhysicsDirectSpaceState3D = world_3d.direct_space_state
	var from_p: Vector3 = observer.global_position + Vector3(0.0, eye_height, 0.0)
	var to_p: Vector3 = target_pos + Vector3(0.0, target_height, 0.0)
	var q := PhysicsRayQueryParameters3D.create(from_p, to_p, 1)
	var hit: Dictionary = space_state.intersect_ray(q)
	return hit.is_empty()
