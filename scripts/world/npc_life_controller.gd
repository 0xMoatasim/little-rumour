class_name NpcLifeController
extends Node

# Reusable busy-life controller for Level 2/3/4 NPCs:
# - Cyclic 3-5 stop ActivityPoint job route (walk -> work 1.5-2.5s -> next stop)
# - 1.8s stuck-recovery watchdog (moves < 0.25m -> advance to next clear stop)
# - Gentle separation (>= 1.45m) & face-to-face rumor chaining (1.1-1.4m, 1.4s huddle, 1-2 hops max)

const WORK_TIME_MIN: float = 1.2
const WORK_TIME_MAX: float = 2.2
const STUCK_TIME_LIMIT: float = 1.6
const STUCK_MIN_DIST: float = 0.25
const WALK_SPEED: float = 2.35
const MIN_SEPARATION: float = 1.40
const CHAIN_SEARCH_RADIUS: float = 14.0
const HUDDLE_DIST: float = 1.25
const HUDDLE_DURATION_CALM: float = 1.2
const HUDDLE_DURATION_FAST: float = 0.85

var monitor_only: bool = false
var panic_speed_mult: float = 1.0
var fast_huddles: bool = false
var _agents: Array[Dictionary] = []


func set_escalation(panic_pct: int) -> void:
	if panic_pct >= 65:
		panic_speed_mult = 1.38
		fast_huddles = true
	elif panic_pct >= 35:
		panic_speed_mult = 1.20
		fast_huddles = true
	else:
		panic_speed_mult = 1.0
		fast_huddles = false


func register_agent(node: Node3D, route: Array[Vector3], role: String = "citizen") -> void:
	if node == null or route.is_empty():
		return
	_agents.append({
		"node": node,
		"route": route,
		"stop_idx": randi() % route.size(),
		"work_timer": randf_range(0.0, 0.55),
		"stuck_timer": 0.0,
		"last_pos": node.global_position,
		"role": role,
		"hops_done": 0,
		"max_hops": 2,
		"briefed": false,
		"huddle_timer": 0.0,
		"huddle_target_idx": -1,
		"chain_scan_cd": randf_range(0.05, 0.25),
	})


func mark_briefed(node: Node3D) -> void:
	for a: Dictionary in _agents:
		if a["node"] == node and not bool(a["briefed"]):
			a["briefed"] = true
			break


func get_agent_count() -> int:
	return _agents.size()


func get_stuck_count() -> int:
	var c: int = 0
	for a: Dictionary in _agents:
		if float(a["stuck_timer"]) >= STUCK_TIME_LIMIT:
			c += 1
	return c


func reset_all() -> void:
	for a: Dictionary in _agents:
		a["work_timer"] = randf_range(0.2, 1.4)
		a["stuck_timer"] = 0.0
		a["briefed"] = false
		a["hops_done"] = 0
		a["huddle_timer"] = 0.0
		a["huddle_target_idx"] = -1


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	if _agents.is_empty() or monitor_only:
		return
	for i: int in range(_agents.size()):
		var a: Dictionary = _agents[i]
		var n: Node3D = a["node"] as Node3D
		if n == null or not is_instance_valid(n):
			continue

		# Face-to-face whisper huddle pause (1.4s): both speaker & listener face each other (-Z forward)
		var ht: float = float(a["huddle_timer"])
		if ht > 0.0:
			ht -= dt
			a["huddle_timer"] = ht
			var tidx_face: int = int(a["huddle_target_idx"])
			if tidx_face >= 0 and tidx_face < _agents.size():
				var other_n: Node3D = _agents[tidx_face]["node"] as Node3D
				if other_n != null and is_instance_valid(other_n):
					var to_o: Vector3 = other_n.global_position - n.global_position
					to_o.y = 0.0
					if to_o.length_squared() > 0.01:
						n.rotation.y = lerp_angle(n.rotation.y, atan2(-to_o.x, -to_o.z), minf(1.0, dt * 8.0))
						other_n.rotation.y = lerp_angle(other_n.rotation.y, atan2(to_o.x, to_o.z), minf(1.0, dt * 8.0))
			if ht <= 0.0:
				var tidx: int = int(a["huddle_target_idx"])
				if tidx >= 0 and tidx < _agents.size():
					_agents[tidx]["briefed"] = true
				a["huddle_target_idx"] = -1
			continue

		# Errand/work pause (1.5-2.5s)
		var wt: float = float(a["work_timer"])
		if wt > 0.0:
			a["work_timer"] = wt - dt
			a["stuck_timer"] = 0.0
			continue

		# Find nearest unaware NPC to jog to if briefed & hops remaining (throttled scan!)
		var target_pos: Vector3 = (a["route"] as Array[Vector3])[int(a["stop_idx"])]
		var chaining: bool = false
		if bool(a["briefed"]) and int(a["hops_done"]) < int(a["max_hops"]):
			var cached_t: int = int(a.get("chain_tgt_idx", -1))
			var scan_cd: float = float(a.get("chain_scan_cd", 0.0)) - dt
			var best_j: int = -1
			var best_d: float = CHAIN_SEARCH_RADIUS
			if scan_cd <= 0.0 or cached_t < 0 or cached_t >= _agents.size() or bool(_agents[cached_t]["briefed"]):
				scan_cd = 0.28
				for j: int in range(_agents.size()):
					if j == i or bool(_agents[j]["briefed"]):
						continue
					var other: Node3D = _agents[j]["node"] as Node3D
					if other == null:
						continue
					var d: float = n.global_position.distance_to(other.global_position)
					if d < best_d:
						best_d = d
						best_j = j
				a["chain_tgt_idx"] = best_j
			else:
				var c_other: Node3D = _agents[cached_t]["node"] as Node3D
				if c_other != null:
					best_j = cached_t
					best_d = n.global_position.distance_to(c_other.global_position)
			a["chain_scan_cd"] = scan_cd
			if best_j >= 0:
				var tgt: Node3D = _agents[best_j]["node"] as Node3D
				target_pos = tgt.global_position
				chaining = true
				if best_d <= HUDDLE_DIST:
					a["huddle_timer"] = HUDDLE_DURATION_FAST if fast_huddles else HUDDLE_DURATION_CALM
					a["huddle_target_idx"] = best_j
					a["hops_done"] = int(a["hops_done"]) + 1
					var am: Node = get_node_or_null("/root/AudioManager")
					if am != null and am.has_method("play_whisper_chatter"):
						am.call("play_whisper_chatter")
					continue

		var to_t: Vector3 = target_pos - n.global_position
		to_t.y = 0.0
		var dist: float = to_t.length()
		if dist < 0.65 and not chaining:
			var r_sz: int = (a["route"] as Array[Vector3]).size()
			a["stop_idx"] = (int(a["stop_idx"]) + 1) % maxi(1, r_sz)
			a["work_timer"] = randf_range(WORK_TIME_MIN, WORK_TIME_MAX)
			a["stuck_timer"] = 0.0
			continue

		var step_dir: Vector3 = to_t.normalized() if dist > 0.01 else Vector3.ZERO
		var speed: float = WALK_SPEED * panic_speed_mult * (1.24 if chaining else 1.0)
		var next_p: Vector3 = n.global_position + step_dir * (speed * dt)
		next_p.y = n.global_position.y
		n.global_position = next_p
		if step_dir.length_squared() > 0.01:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-step_dir.x, -step_dir.z), minf(1.0, dt * 6.0))

		# 1.8s stuck-recovery watchdog
		var moved: float = n.global_position.distance_to(a["last_pos"] as Vector3)
		if moved < STUCK_MIN_DIST * dt * 2.0:
			a["stuck_timer"] = float(a["stuck_timer"]) + dt
			if float(a["stuck_timer"]) >= STUCK_TIME_LIMIT:
				var r_sz2: int = (a["route"] as Array[Vector3]).size()
				a["stop_idx"] = (int(a["stop_idx"]) + 1) % maxi(1, r_sz2)
				a["stuck_timer"] = 0.0
		else:
			a["stuck_timer"] = 0.0
		a["last_pos"] = n.global_position
