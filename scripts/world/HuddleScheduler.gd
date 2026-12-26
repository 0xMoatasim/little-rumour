class_name HuddleScheduler
extends RefCounted

# Centralized 10 Hz huddle scheduler for LITTLE RUMOUR.
# - Caps simultaneous active huddles (default 3)
# - Scores candidate listeners by proximity & archetype value
# - Enforces StandingSlotRegistry uniqueness and stale reservation cleanup
# - Enforces physical proximity & face-to-face constraints (NO wireless spread)

const DEFAULT_TICK_INTERVAL: float = 0.10 # 10 Hz
const DEFAULT_MAX_HUDDLES: int = 3
const MAX_HUDDLE_DISTANCE: float = 2.60
const MIN_FACE_TO_FACE_DOT: float = 0.20
const STALE_RESERVATION_MSEC: int = 9000

var max_active_huddles: int = DEFAULT_MAX_HUDDLES
var tick_interval: float = DEFAULT_TICK_INTERVAL
var _tick_accum: float = 0.0
var _active_huddles: Dictionary = {} # speaker_id (int) -> Dictionary{listener_id, started_msec, slot_id}
var _max_tick_ms: float = 0.0
var _stale_cleanups_total: int = 0


func reset() -> void:
	_tick_accum = 0.0
	_active_huddles.clear()
	_max_tick_ms = 0.0
	_stale_cleanups_total = 0


func set_max_active_huddles(cap: int) -> void:
	max_active_huddles = clampi(cap, 1, 8)


func get_active_huddle_count() -> int:
	return _active_huddles.size()


func step(delta: float, citizens: Array, now_msec: int = -1) -> bool:
	_tick_accum += delta
	if _tick_accum < tick_interval:
		return false
	var t0_usec: int = Time.get_ticks_usec()
	_tick_accum = fmod(_tick_accum, tick_interval)
	var cur_msec: int = now_msec if now_msec >= 0 else Time.get_ticks_msec()
	cleanup_stale_reservations(citizens, cur_msec)
	var elapsed_ms: float = float(Time.get_ticks_usec() - t0_usec) / 1000.0
	_max_tick_ms = maxf(_max_tick_ms, elapsed_ms)
	return true


func get_telemetry() -> Dictionary:
	return {
		"active_huddles": _active_huddles.size(),
		"stale_cleanups": _stale_cleanups_total,
		"max_tick_ms": _max_tick_ms,
	}


func cleanup_stale_reservations(citizens: Array, now_msec: int = -1) -> int:
	var cur_msec: int = now_msec if now_msec >= 0 else Time.get_ticks_msec()
	var removed: int = 0
	var to_erase: Array[int] = []
	for sp_id: Variant in _active_huddles.keys():
		var rec: Dictionary = _active_huddles[sp_id] as Dictionary
		if (cur_msec - int(rec.get("started_msec", 0))) > STALE_RESERVATION_MSEC:
			to_erase.append(int(sp_id))
	for sp_id: int in to_erase:
		var rec: Dictionary = _active_huddles[sp_id] as Dictionary
		var lid: int = int(rec.get("listener_id", -1))
		StandingSlotRegistry.release_slot(sp_id)
		StandingSlotRegistry.release_slot(lid)
		for c: Variant in citizens:
			if c is Object and is_instance_valid(c):
				var cid: int = (c as Object).get_instance_id()
				if cid == lid and c.get("reserved_by_id") == sp_id:
					c.set("reserved_by_id", -1)
		_active_huddles.erase(sp_id)
		removed += 1
		_stale_cleanups_total += 1
	return removed


func can_start_huddle(speaker_id: int) -> bool:
	if _active_huddles.has(speaker_id):
		return true
	return _active_huddles.size() < max_active_huddles


func register_huddle(speaker_id: int, listener_id: int, slot_id: String = "", now_msec: int = -1) -> bool:
	if not can_start_huddle(speaker_id):
		return false
	for sp_id: Variant in _active_huddles.keys():
		var rec: Dictionary = _active_huddles[sp_id] as Dictionary
		if int(rec.get("listener_id", -1)) == listener_id and int(sp_id) != speaker_id:
			return false
	var cur_msec: int = now_msec if now_msec >= 0 else Time.get_ticks_msec()
	_active_huddles[speaker_id] = {
		"listener_id": listener_id,
		"slot_id": slot_id,
		"started_msec": cur_msec,
	}
	return true


func release_huddle(speaker_id: int) -> void:
	if _active_huddles.has(speaker_id):
		var rec: Dictionary = _active_huddles[speaker_id] as Dictionary
		StandingSlotRegistry.release_slot(speaker_id)
		StandingSlotRegistry.release_slot(int(rec.get("listener_id", -1)))
		_active_huddles.erase(speaker_id)


func score_candidate(speaker_pos: Vector3, candidate_pos: Vector3, archetype: String, is_already_infected: bool) -> float:
	if is_already_infected:
		return -1.0
	var dist: float = Vector2(speaker_pos.x - candidate_pos.x, speaker_pos.z - candidate_pos.z).length()
	var score: float = maxf(0.0, 40.0 - dist * 1.4)
	match archetype:
		"journalist":
			score += 18.0
		"tourist":
			score += 12.0
		"baker", "florist", "waiter":
			score += 5.0
	return score


static func validate_physical_huddle(
	speaker_pos: Vector3,
	listener_pos: Vector3,
	speaker_fwd: Vector3 = Vector3.ZERO,
	listener_fwd: Vector3 = Vector3.ZERO
) -> bool:
	# Strictly forbids wireless rumor spread across distance or back-to-back.
	var flat_dist: float = Vector2(speaker_pos.x - listener_pos.x, speaker_pos.z - listener_pos.z).length()
	if flat_dist > MAX_HUDDLE_DISTANCE:
		return false
	if speaker_fwd.length_squared() > 0.01 and listener_fwd.length_squared() > 0.01:
		var to_listener: Vector3 = Vector3(listener_pos.x - speaker_pos.x, 0.0, listener_pos.z - speaker_pos.z)
		if to_listener.length_squared() > 0.001:
			var dir: Vector3 = to_listener.normalized()
			var sf: Vector3 = Vector3(speaker_fwd.x, 0.0, speaker_fwd.z).normalized()
			var lf: Vector3 = Vector3(listener_fwd.x, 0.0, listener_fwd.z).normalized()
			if sf.dot(dir) < MIN_FACE_TO_FACE_DOT or lf.dot(-dir) < MIN_FACE_TO_FACE_DOT:
				return false
	return true
