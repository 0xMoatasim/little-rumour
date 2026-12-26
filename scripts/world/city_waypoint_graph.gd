class_name CityWaypointGraph
extends RefCounted

# Pre-baked 34-node walkable street/bridge/park graph with O(1) precomputed all-pairs next-hop table.
# All nodes maintain >= 2.2m clearance from walls, fountains, pillars, and canal seawalls.

static var _initialized: bool = false
static var _nodes: Array[Vector3] = []
static var _next_hop: PackedInt32Array = PackedInt32Array()


static func ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true

	_nodes = [
		# Zone A: Central Square Loop (0..7)
		Vector3(-10.5, 0.0, -10.5), # 0 NW Plaza
		Vector3(0.0, 0.0, -13.0),   # 1 N of Fountain
		Vector3(11.0, 0.0, -10.5),  # 2 NE Plaza
		Vector3(12.0, 0.0, -1.0),   # 3 E Plaza
		Vector3(12.0, 0.0, 5.5),    # 4 SE Plaza
		Vector3(0.0, 0.0, 5.8),     # 5 S of Fountain
		Vector3(-11.5, 0.0, 5.5),   # 6 SW Plaza
		Vector3(-12.0, 0.0, -2.0),  # 7 W Plaza

		# Zone B: West Market Street (8..11)
		Vector3(-19.5, 0.0, -2.0),  # 8 Market East Entrance / Post Office
		Vector3(-29.0, 0.0, -2.0),  # 9 Mid Market (Bookshop / Cafe)
		Vector3(-39.0, 0.0, -2.0),  # 10 West Market (Bakery / Florist)
		Vector3(-46.5, 0.0, -2.0),  # 11 West Market Turnaround

		# Zone C: Canal West Bank, Arched Bridges & East Harbor (12..25)
		Vector3(19.0, 0.0, -1.0),   # 12 Canal West South Bridgehead
		Vector3(19.0, 0.0, -14.0),  # 13 Canal West Mid
		Vector3(19.0, 0.0, -24.0),  # 14 Canal West North Bridgehead
		Vector3(19.0, 0.0, 11.0),   # 15 Canal West South Bench
		Vector3(24.2, 0.55, -1.0),  # 16 South Bridge W Ramp
		Vector3(29.5, 1.38, -1.0),  # 17 South Bridge Crown
		Vector3(34.8, 0.55, -1.0),  # 18 South Bridge E Ramp
		Vector3(24.2, 0.55, -24.0), # 19 North Bridge W Ramp
		Vector3(29.5, 1.38, -24.0), # 20 North Bridge Crown
		Vector3(34.8, 0.55, -24.0), # 21 North Bridge E Ramp
		Vector3(38.5, 0.0, 12.0),   # 22 East Bank South
		Vector3(38.5, 0.0, -1.0),   # 23 East Bank South Bridgehead
		Vector3(38.5, 0.0, -14.0),  # 24 East Bank Mid
		Vector3(38.5, 0.0, -24.0),  # 25 East Bank North Bridgehead

		# Zone D: North Boulevard & Town Hall Courtyard (26..29)
		Vector3(0.0, 0.0, -21.0),   # 26 North Avenue
		Vector3(0.0, 0.24, -28.0),  # 27 Town Hall Courtyard Entry
		Vector3(-5.5, 0.24, -31.0), # 28 Town Hall West Audience
		Vector3(5.5, 0.24, -31.0),  # 29 Town Hall East Audience

		# Zone E: Hillside Park & Alpine Overlook (30..33)
		Vector3(-13.0, 0.0, 13.5),  # 30 SW Avenue Exit
		Vector3(-17.5, 0.20, 22.5), # 31 Park Lower Entrance
		Vector3(-25.5, 0.20, 34.0), # 32 Park Stair Base
		Vector3(-34.0, 1.48, 35.5), # 33 Alpine Overlook Cottage Patio
	]

	var n: int = _nodes.size()
	var adj: Array = []
	for i: int in range(n):
		adj.append([])

	var edges: Array = [
		[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 7], [7, 0],
		[7, 8], [8, 9], [9, 10], [10, 11],
		[3, 12], [2, 13], [13, 14], [12, 13], [12, 15], [4, 15],
		[12, 16], [16, 17], [17, 18], [18, 23],
		[14, 19], [19, 20], [20, 21], [21, 25],
		[22, 23], [23, 24], [24, 25],
		[1, 26], [26, 27], [27, 28], [27, 29], [28, 29],
		[2, 26], [14, 29], [0, 26],
		[6, 30], [30, 31], [31, 32], [32, 33], [8, 30],
	]

	for e: Array in edges:
		var a: int = int(e[0])
		var b: int = int(e[1])
		(adj[a] as Array).append(b)
		(adj[b] as Array).append(a)

	# Precompute exact shortest next-hop table using BFS from each destination node
	_next_hop.resize(n * n)
	_next_hop.fill(-1)

	for dst: int in range(n):
		var visited: PackedByteArray = PackedByteArray()
		visited.resize(n)
		visited.fill(0)
		var queue: Array[int] = [dst]
		visited[dst] = 1
		_next_hop[dst * n + dst] = dst

		var head: int = 0
		while head < queue.size():
			var cur: int = queue[head]
			head += 1
			for nb: int in adj[cur]:
				if visited[nb] == 0:
					visited[nb] = 1
					_next_hop[nb * n + dst] = cur
					queue.append(nb)


static func get_node_pos(idx: int) -> Vector3:
	ensure_initialized()
	if idx < 0 or idx >= _nodes.size():
		return Vector3.ZERO
	return _nodes[idx]


static func get_node_count() -> int:
	ensure_initialized()
	return _nodes.size()


static func find_nearest_node(pos: Vector3) -> int:
	ensure_initialized()
	var best: int = 0
	var best_d2: float = 1e12
	for i: int in range(_nodes.size()):
		var p: Vector3 = _nodes[i]
		var dx: float = p.x - pos.x
		var dz: float = p.z - pos.z
		var d2: float = dx * dx + dz * dz
		if d2 < best_d2:
			best_d2 = d2
			best = i
	return best


static func get_next_waypoint_pos(from_pos: Vector3, to_pos: Vector3) -> Vector3:
	ensure_initialized()
	# If very close and not separated across canal water, go directly
	var same_side_of_canal: bool = (from_pos.x < 24.5 and to_pos.x < 24.5) or (from_pos.x > 34.0 and to_pos.x > 34.0)
	if same_side_of_canal and from_pos.distance_squared_to(to_pos) < 56.0:
		return to_pos

	var src: int = find_nearest_node(from_pos)
	var dst: int = find_nearest_node(to_pos)
	if src == dst:
		return to_pos

	var n: int = _nodes.size()
	var hop: int = _next_hop[src * n + dst]
	if hop < 0 or hop >= n:
		return to_pos
	# If already within 1.4m of src and hop exists, advance cleanly to hop
	var src_pos: Vector3 = _nodes[src]
	var dx: float = src_pos.x - from_pos.x
	var dz: float = src_pos.z - from_pos.z
	if dx * dx + dz * dz <= 3.2:
		return _nodes[hop]
	return src_pos
