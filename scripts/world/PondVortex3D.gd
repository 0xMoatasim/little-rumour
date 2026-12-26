class_name PondVortex3D
extends RefCounted

# Bounded 3D swirl trajectory helper for the Koi Pond Finale Vortex.
# Guarantees every swirling fish stays within PondBasin (orbit factor <= 0.92, y <= water_y + 0.35).


static func compute_swirl_position(
	pond_center: Vector3,
	radius_x: float,
	radius_z: float,
	angle: float,
	h_cycle: float,
	water_y: float
) -> Vector3:
	var t: float = clampf(h_cycle / 2.2, 0.0, 1.0)
	var orbit_factor: float = lerpf(0.88, 0.42, t)
	orbit_factor = minf(orbit_factor, PondBasin.MAX_ORBIT_FACTOR)
	var rx: float = radius_x * orbit_factor
	var rz: float = radius_z * orbit_factor
	var nx: float = pond_center.x + cos(angle) * rx
	var nz: float = pond_center.z + sin(angle) * rz
	var ny: float = water_y + sin(t * PI) * PondBasin.MAX_HEIGHT_OFFSET
	return PondBasin.clamp_world_point(Vector3(nx, ny, nz), pond_center, radius_x, radius_z, water_y)
