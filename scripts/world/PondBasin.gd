class_name PondBasin
extends RefCounted

# Elliptical pond basin containment & clearance rules:
# - Orbit radius factor <= 0.92 inside pond ellipse.
# - Fish height clamped to [water_y - 0.05, water_y + 0.35].
# - No standing slots inside pond ellipse + 0.45 m margin.

const MAX_ORBIT_FACTOR: float = 0.92
const MIN_DEPTH_OFFSET: float = -0.05
const MAX_HEIGHT_OFFSET: float = 0.35
const SLOT_CLEARANCE_MARGIN_M: float = 0.45


static func clamp_fish_position(
	pond_node: Node3D,
	fish: Node3D,
	radius_x: float,
	radius_z: float,
	water_y: float
) -> void:
	if fish == null:
		return
	var rx: float = maxf(0.25, radius_x)
	var rz: float = maxf(0.25, radius_z)
	if pond_node != null and pond_node.is_inside_tree() and fish.is_inside_tree():
		var local: Vector3 = pond_node.to_local(fish.global_position)
		var e: float = sqrt(pow(local.x / rx, 2.0) + pow(local.z / rz, 2.0))
		if e > MAX_ORBIT_FACTOR:
			local.x = (local.x / e) * MAX_ORBIT_FACTOR
			local.z = (local.z / e) * MAX_ORBIT_FACTOR
		local.y = clampf(local.y, water_y + MIN_DEPTH_OFFSET, water_y + MAX_HEIGHT_OFFSET)
		fish.global_position = pond_node.to_global(local)
	else:
		var e2: float = sqrt(pow(fish.position.x / rx, 2.0) + pow(fish.position.z / rz, 2.0))
		if e2 > MAX_ORBIT_FACTOR:
			fish.position.x = (fish.position.x / e2) * MAX_ORBIT_FACTOR
			fish.position.z = (fish.position.z / e2) * MAX_ORBIT_FACTOR
		fish.position.y = clampf(fish.position.y, water_y + MIN_DEPTH_OFFSET, water_y + MAX_HEIGHT_OFFSET)


static func clamp_world_point(
	world_pos: Vector3,
	pond_center: Vector3,
	radius_x: float,
	radius_z: float,
	water_y: float
) -> Vector3:
	var rx: float = maxf(0.25, radius_x)
	var rz: float = maxf(0.25, radius_z)
	var lx: float = world_pos.x - pond_center.x
	var lz: float = world_pos.z - pond_center.z
	var e: float = sqrt(pow(lx / rx, 2.0) + pow(lz / rz, 2.0))
	if e > MAX_ORBIT_FACTOR:
		lx = (lx / e) * MAX_ORBIT_FACTOR
		lz = (lz / e) * MAX_ORBIT_FACTOR
	var ly: float = clampf(world_pos.y, water_y + MIN_DEPTH_OFFSET, water_y + MAX_HEIGHT_OFFSET)
	return Vector3(pond_center.x + lx, ly, pond_center.z + lz)


static func is_inside_pond_margin(
	world_pos: Vector3,
	pond_center: Vector3,
	radius_x: float,
	radius_z: float,
	margin_m: float = SLOT_CLEARANCE_MARGIN_M
) -> bool:
	var rx: float = maxf(0.25, radius_x + margin_m)
	var rz: float = maxf(0.25, radius_z + margin_m)
	var dx: float = (world_pos.x - pond_center.x) / rx
	var dz: float = (world_pos.z - pond_center.z) / rz
	return (dx * dx + dz * dz) <= 1.0
