class_name RumorBank
extends RefCounted

# Deterministic runtime rumor bank for LITTLE RUMOUR.
# - Filters strictly to review_status == "approved"
# - Weighted pick by speaker_archetype, target, hop_count, tone, and recent history
# - Enforces no immediate repeats, per-speaker cooldown, and global cooldown
# - Deterministic when an explicit RandomNumberGenerator is injected
# - Falls back to authored lines if no approved variant matches

const DEFAULT_BANK_PATH: String = "res://assets/data/rumor_banks/town_square.json"
const FALLBACK_BANK_PATH: String = "res://assets/data/rumor_banks/fallback.json"

const AUTHORED_FALLBACK_LINES: PackedStringArray = [
	"Form 12-P states the Mayor's top hat has an orbital permit.",
	"Keep your voice down—the baker saw him filing taxes in binary.",
	"CHECK HIS TOP HAT! THERE IS A BLINKING ANTENNA UNDER THE RIBBON!",
	"A very authoritative pigeon just dropped a notarized memo on my shoulder.",
	"Move along! Unlicensed whispering is a Class-C municipal nuisance!",
]

var _entries: Array[Dictionary] = []
var _fallback_entries: Array[Dictionary] = []
var _rng: RandomNumberGenerator = null
var _recent_ids: Array[String] = []
var _recent_window: int = 8
var _last_id: String = ""
var _speaker_last_pick_msec: Dictionary = {}
var _global_last_pick_msec: int = -100000
var _per_speaker_cooldown_msec: int = 1800
var _global_cooldown_msec: int = 250


func _init(rng: RandomNumberGenerator = null, bank_path: String = DEFAULT_BANK_PATH) -> void:
	if rng != null:
		_rng = rng
	else:
		_rng = RandomNumberGenerator.new()
		_rng.randomize()
	load_bank(bank_path)


func set_rng(rng: RandomNumberGenerator) -> void:
	if rng != null:
		_rng = rng


func set_cooldowns(per_speaker_msec: int, global_msec: int) -> void:
	_per_speaker_cooldown_msec = maxi(0, per_speaker_msec)
	_global_cooldown_msec = maxi(0, global_msec)


func reset_history() -> void:
	_recent_ids.clear()
	_last_id = ""
	_speaker_last_pick_msec.clear()
	_global_last_pick_msec = -100000


func load_bank(bank_path: String = DEFAULT_BANK_PATH) -> bool:
	_entries = _load_approved_from_path(bank_path)
	_fallback_entries = _load_approved_from_path(FALLBACK_BANK_PATH)
	return not _entries.is_empty()


func load_entries_from_array(raw_entries: Array) -> int:
	_entries.clear()
	for item: Variant in raw_entries:
		if typeof(item) == TYPE_DICTIONARY:
			var d: Dictionary = item as Dictionary
			if _is_entry_shippable(d):
				_entries.append(d)
	return _entries.size()


func get_approved_count() -> int:
	return _entries.size()


func pick_rumor(
	speaker_archetype: String = "any",
	target: String = "huddle_whisper",
	hop_count: int = 1,
	tone: String = "",
	speaker_id: int = -1,
	now_msec: int = -1
) -> Dictionary:
	var cur_msec: int = now_msec if now_msec >= 0 else Time.get_ticks_msec()

	# Respect global & per-speaker cooldowns when caller passes real time or simulated msec
	if _global_cooldown_msec > 0 and (cur_msec - _global_last_pick_msec) < _global_cooldown_msec:
		return _build_fallback_result(target, true)
	if speaker_id >= 0 and _per_speaker_cooldown_msec > 0:
		var prev_sp: int = int(_speaker_last_pick_msec.get(speaker_id, -100000))
		if (cur_msec - prev_sp) < _per_speaker_cooldown_msec:
			return _build_fallback_result(target, true)

	var pool: Array[Dictionary] = _filter_candidates(_entries, speaker_archetype, target, hop_count, tone)
	if pool.is_empty():
		pool = _filter_candidates(_entries, "any", target, hop_count, "")
	if pool.is_empty():
		pool = _filter_candidates(_entries, "any", "", hop_count, "")
	if pool.is_empty():
		pool = _filter_candidates(_fallback_entries, "any", "", hop_count, "")

	if pool.is_empty():
		var fb: Dictionary = _build_fallback_result(target, false)
		_record_pick(String(fb["id"]), speaker_id, cur_msec)
		return fb

	# Avoid immediate repeat if pool has > 1 item
	var non_repeat: Array[Dictionary] = []
	for c: Dictionary in pool:
		var cid: String = String(c.get("id", ""))
		if cid != _last_id and not (cid in _recent_ids):
			non_repeat.append(c)
	if non_repeat.is_empty():
		for c: Dictionary in pool:
			if String(c.get("id", "")) != _last_id:
				non_repeat.append(c)
	if not non_repeat.is_empty():
		pool = non_repeat

	var chosen: Dictionary = _weighted_pick(pool)
	_record_pick(String(chosen.get("id", "")), speaker_id, cur_msec)
	return chosen


func pick_text(
	speaker_archetype: String = "any",
	target: String = "huddle_whisper",
	hop_count: int = 1,
	tone: String = "",
	speaker_id: int = -1,
	now_msec: int = -1
) -> String:
	var row: Dictionary = pick_rumor(speaker_archetype, target, hop_count, tone, speaker_id, now_msec)
	return String(row.get("text", AUTHORED_FALLBACK_LINES[0]))


func mutate_line_for_hop(base_text: String, hop_count: int, speaker_archetype: String = "any") -> String:
	# Telephone-game mutation hook: prefers approved bank line for the target hop,
	# falls back to deterministic deadpan escalation if bank has no match.
	var target: String = "huddle_whisper"
	if hop_count <= 0:
		target = "drop_reaction"
	elif hop_count >= 3:
		target = "panic_shout"
	var picked: Dictionary = pick_rumor(speaker_archetype, target, hop_count)
	var txt: String = String(picked.get("text", ""))
	if not txt.is_empty() and not bool(picked.get("is_cooldown_fallback", false)):
		return txt
	if base_text.strip_edges().is_empty():
		return AUTHORED_FALLBACK_LINES[0]
	if hop_count >= 3:
		return base_text.to_upper()
	return base_text


func _filter_candidates(
	source: Array[Dictionary],
	speaker_archetype: String,
	target: String,
	hop_count: int,
	tone: String
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d: Dictionary in source:
		if not _is_entry_shippable(d):
			continue
		if target != "" and String(d.get("target", "")) != target:
			continue
		var hmin: int = int(d.get("hop_min", 0))
		var hmax: int = int(d.get("hop_max", 99))
		if hop_count < hmin or hop_count > hmax:
			continue
		var arch: String = String(d.get("speaker_archetype", "any"))
		if speaker_archetype != "any" and speaker_archetype != "" and arch != "any" and arch != speaker_archetype:
			continue
		if tone != "" and String(d.get("tone", "")) != tone:
			continue
		out.append(d)
	return out


func _weighted_pick(pool: Array[Dictionary]) -> Dictionary:
	var total_w: float = 0.0
	for d: Dictionary in pool:
		total_w += maxf(0.01, float(d.get("weight", 1.0)))
	var r: float = _rng.randf_range(0.0, total_w)
	var acc: float = 0.0
	for d: Dictionary in pool:
		acc += maxf(0.01, float(d.get("weight", 1.0)))
		if r <= acc:
			return d
	return pool[pool.size() - 1]


func _record_pick(rid: String, speaker_id: int, cur_msec: int) -> void:
	_last_id = rid
	_recent_ids.append(rid)
	if _recent_ids.size() > _recent_window:
		_recent_ids.remove_at(0)
	_global_last_pick_msec = cur_msec
	if speaker_id >= 0:
		_speaker_last_pick_msec[speaker_id] = cur_msec


func _build_fallback_result(target: String, is_cooldown: bool) -> Dictionary:
	var idx: int = _rng.randi_range(0, AUTHORED_FALLBACK_LINES.size() - 1)
	var txt: String = AUTHORED_FALLBACK_LINES[idx]
	return {
		"id": "authored_fallback_%d" % idx,
		"text": txt,
		"speaker_archetype": "any",
		"tone": "bureaucratic",
		"target": target,
		"hop_min": 0,
		"hop_max": 6,
		"spoiler_level": 0,
		"weight": 1.0,
		"tags": ["authored_fallback"],
		"review_status": "approved",
		"is_cooldown_fallback": is_cooldown,
	}


static func _is_entry_shippable(d: Dictionary) -> bool:
	if String(d.get("review_status", "")) != "approved":
		return false
	if String(d.get("text", "")).strip_edges().is_empty():
		return false
	return true


static func _load_approved_from_path(path: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not FileAccess.file_exists(path):
		return out
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var raw: String = f.get_as_text()
	f.close()
	var json := JSON.new()
	if json.parse(raw) != OK:
		return out
	var entries: Array = []
	if typeof(json.data) == TYPE_DICTIONARY:
		entries = (json.data as Dictionary).get("entries", []) as Array
	elif typeof(json.data) == TYPE_ARRAY:
		entries = json.data as Array
	for item: Variant in entries:
		if typeof(item) == TYPE_DICTIONARY:
			var d: Dictionary = item as Dictionary
			if _is_entry_shippable(d):
				out.append(d)
	return out
