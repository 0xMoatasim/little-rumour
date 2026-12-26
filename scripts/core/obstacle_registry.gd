class_name ObstacleRegistry
extends RefCounted

# Centralized static obstacle clearance registry for NPC pathing, spawning & F3 debug view.
# Every lamp post, bench, planter, hydrant, trash bin, fountain, podium & bridge parapet
# registers a 2D clearance circle (x, z, radius) with >= 0.85m minimum lamp clearance.

static var _obstacles: Array[Dictionary] = []


static func clear() -> void:
	_obstacles.clear()


static func register_circle(pos: Vector3, radius: float, kind: String = "prop") -> void:
	_obstacles.append({
		"x": pos.x,
		"z": pos.z,
		"y": pos.y,
		"radius": radius,
		"kind": kind,
	})


static func get_all() -> Array[Dictionary]:
	return _obstacles


static func is_point_clear(pos: Vector3, margin: float = 0.0) -> bool:
	for ob: Dictionary in _obstacles:
		var dx: float = pos.x - float(ob["x"])
		var dz: float = pos.z - float(ob["z"])
		var r: float = float(ob["radius"]) + margin
		if dx * dx + dz * dz < r * r:
			return false
	return true


static func min_clearance_from_kinds(pos: Vector3, kinds: PackedStringArray) -> float:
	var best: float = 9999.0
	for ob: Dictionary in _obstacles:
		if String(ob["kind"]) in kinds:
			var dx: float = pos.x - float(ob["x"])
			var dz: float = pos.z - float(ob["z"])
			var d: float = sqrt(dx * dx + dz * dz)
			if d < best:
				best = d
	return best
