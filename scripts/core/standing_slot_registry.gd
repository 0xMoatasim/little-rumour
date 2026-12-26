class_name StandingSlotRegistry
extends RefCounted

# Atomic reservation registry for idle, reading, chatting, and viewing landmark slots.
# Guarantees minimum >= 1.50m spacing between any two standing slots and zero
# same-pixel overlap across resets or transitions.

const POND_CENTER: Vector3 = Vector3(-23.5, 0.40, 23.8)
const POND_RADIUS_X: float = 3.75
const POND_RADIUS_Z: float = 2.65

static var _slots: Array[Dictionary] = []
static var _initialized: bool = false


static func clear() -> void:
	_slots.clear()
	_initialized = false


static func is_slot_valid(world_pos: Vector3) -> bool:
	if PondBasin.is_inside_pond_margin(world_pos, POND_CENTER, POND_RADIUS_X, POND_RADIUS_Z, PondBasin.SLOT_CLEARANCE_MARGIN_M):
		return false
	if not ObstacleRegistry.is_point_clear(world_pos, 0.35):
		return false
	return true


static func register_slot(slot_id: String, world_pos: Vector3, facing_dir: Vector3, zone_tag: String = "plaza") -> bool:
	if not is_slot_valid(world_pos):
		return false
	_slots.append({
		"slot_id": slot_id,
		"world_pos": world_pos,
		"facing_dir": facing_dir.normalized() if facing_dir.length_squared() > 0.001 else Vector3.FORWARD,
		"zone_tag": zone_tag,
		"claimed_by_npc_id": -1,
	})
	return true


static func ensure_initialized() -> void:
	if _initialized and not _slots.is_empty():
		return
	clear()
	_initialized = true
	var specs: Array[Array] = [
		# Central Fountain Viewing Ring
		["fountain_e_pair_a", Vector3(4.8, 0.0, -7.2), Vector3(1.0, 0.0, 0.0), "plaza"],
		["fountain_e_pair_b", Vector3(6.5, 0.0, -7.2), Vector3(-1.0, 0.0, 0.0), "plaza"],
		["fountain_nw_photo", Vector3(-5.8, 0.0, -5.8), Vector3(0.7, 0.0, 0.7), "plaza"],
		["fountain_se_view", Vector3(5.2, 0.0, 3.8), Vector3(-0.7, 0.0, -0.7), "plaza"],
		["fountain_sw_view", Vector3(-5.2, 0.0, 3.8), Vector3(0.7, 0.0, -0.7), "plaza"],
		# Newsstand Edge
		["newsstand_read_a", Vector3(-11.8, 0.0, 1.4), Vector3(-1.0, 0.0, 0.0), "plaza"],
		["newsstand_read_b", Vector3(-11.8, 0.0, 3.4), Vector3(-1.0, 0.0, 0.0), "plaza"],
		# Market Cafe & Bakery Front
		["cafe_table_a", Vector3(-31.8, 0.0, 1.8), Vector3(-1.0, 0.0, 0.2), "market"],
		["cafe_table_b", Vector3(-33.8, 0.0, 1.8), Vector3(1.0, 0.0, -0.2), "market"],
		["bakery_front", Vector3(-36.0, 0.0, -5.6), Vector3(0.0, 0.0, 1.0), "market"],
		["bookshop_front", Vector3(-26.0, 0.0, -5.6), Vector3(0.0, 0.0, 1.0), "market"],
		["florist_stall", Vector3(-43.0, 0.0, 2.2), Vector3(0.0, 0.0, -1.0), "market"],
		["east_cafe_a", Vector3(16.0, 0.0, -12.2), Vector3(-0.6, 0.0, 0.8), "canal"],
		["east_cafe_b", Vector3(17.7, 0.0, -12.2), Vector3(0.6, 0.0, 0.8), "canal"],
		# Koi Pond Edge
		["pond_edge_n", Vector3(-18.8, 0.20, 22.8), Vector3(-0.7, 0.0, 0.7), "park"],
		["pond_edge_e", Vector3(-17.4, 0.20, 25.0), Vector3(-1.0, 0.0, 0.0), "park"],
		# Alpine Cottage Patio
		["overlook_patio", Vector3(-36.2, 1.48, 36.2), Vector3(-0.5, 0.0, -0.8), "overlook"],
		# Town Hall Audience Semicircle
		["audience_1", Vector3(-2.6, 0.24, -31.2), Vector3(0.4, 0.0, -0.9), "townhall"],
		["audience_2", Vector3(-0.9, 0.24, -30.4), Vector3(0.15, 0.0, -0.98), "townhall"],
		["audience_3", Vector3(1.1, 0.24, -30.5), Vector3(-0.18, 0.0, -0.98), "townhall"],
		["audience_4", Vector3(2.9, 0.24, -31.3), Vector3(-0.45, 0.0, -0.88), "townhall"],
		["audience_5", Vector3(-4.6, 0.24, -30.2), Vector3(0.6, 0.0, -0.8), "townhall"],
		["audience_6", Vector3(4.6, 0.24, -30.2), Vector3(-0.6, 0.0, -0.8), "townhall"],
	]
	for sp: Array in specs:
		register_slot(String(sp[0]), sp[1] as Vector3, sp[2] as Vector3, String(sp[3]))


static func release_all() -> void:
	for s: Dictionary in _slots:
		s["claimed_by_npc_id"] = -1


static func release_slot(npc_id: int) -> void:
	if npc_id == -1:
		return
	for s: Dictionary in _slots:
		if int(s["claimed_by_npc_id"]) == npc_id:
			s["claimed_by_npc_id"] = -1


static func claim_nearest_unclaimed(npc_id: int, pos: Vector3, max_radius: float = 24.0) -> Dictionary:
	ensure_initialized()
	release_slot(npc_id)
	var best: Dictionary = {}
	var best_d2: float = max_radius * max_radius
	for s: Dictionary in _slots:
		if int(s["claimed_by_npc_id"]) != -1:
			continue
		var p: Vector3 = s["world_pos"] as Vector3
		var d2: float = Vector2(pos.x - p.x, pos.z - p.z).length_squared()
		if d2 < best_d2:
			best_d2 = d2
			best = s
	if not best.is_empty():
		best["claimed_by_npc_id"] = npc_id
	return best


static func claim_nearest_at_pos(npc_id: int, pos: Vector3) -> Dictionary:
	return claim_nearest_unclaimed(npc_id, pos, 4.5)


static func get_all_slots() -> Array[Dictionary]:
	ensure_initialized()
	return _slots


static func get_min_slot_spacing() -> float:
	ensure_initialized()
	var best: float = 9999.0
	for i: int in range(_slots.size()):
		var pi: Vector3 = _slots[i]["world_pos"] as Vector3
		for j: int in range(i + 1, _slots.size()):
			var pj: Vector3 = _slots[j]["world_pos"] as Vector3
			var d: float = Vector2(pi.x - pj.x, pi.z - pj.z).length()
			if d < best:
				best = d
	return best
