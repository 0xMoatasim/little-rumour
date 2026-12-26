class_name RumorLedger
extends RefCounted

# Tracks briefed citizen IDs, prevents duplicate rumor-crediting in a run,
# and provides save-compatible serialization/migration for career stats.

const LEDGER_SCHEMA_VERSION: int = 1

var _briefed_ids: Dictionary = {} # int/String id -> Dictionary{hop, source, timestamp_msec}
var _seen_rumor_ids: Dictionary = {}
var _mutation_chain: Array[Dictionary] = [] # Ordered "Telephone Game" trail


func reset_run() -> void:
	_briefed_ids.clear()
	_seen_rumor_ids.clear()
	_mutation_chain.clear()


func record_mutation_step(archetype: String, claim: String, source: String = "huddle") -> void:
	if claim.strip_edges().is_empty():
		return
	var arch_key: String = archetype.strip_edges().to_lower()
	if arch_key.is_empty():
		arch_key = "citizen"
	if not _mutation_chain.is_empty():
		var last: Dictionary = _mutation_chain[_mutation_chain.size() - 1]
		if String(last.get("archetype", "")) == arch_key and String(last.get("claim", "")) == claim:
			return
	_mutation_chain.append({
		"archetype": arch_key,
		"claim": claim.strip_edges(),
		"source": source,
		"hop": _mutation_chain.size(),
	})


func get_mutation_chain() -> Array[Dictionary]:
	return _mutation_chain.duplicate(true)


func get_compact_mutation_trail(max_steps: int = 4) -> Array[Dictionary]:
	if _mutation_chain.size() <= max_steps:
		return get_mutation_chain()
	var out: Array[Dictionary] = []
	out.append(_mutation_chain[0].duplicate(true))
	var mid_slots: int = maxi(0, max_steps - 2)
	if mid_slots > 0:
		for i: int in range(mid_slots):
			var idx: int = int(round(lerpf(1.0, float(_mutation_chain.size() - 2), float(i + 1) / float(mid_slots + 1))))
			out.append(_mutation_chain[clampi(idx, 1, _mutation_chain.size() - 2)].duplicate(true))
	out.append(_mutation_chain[_mutation_chain.size() - 1].duplicate(true))
	return out


func mark_briefed(citizen_id: Variant, hop_count: int = 0, source: String = "drop") -> bool:
	var key: String = str(citizen_id)
	if _briefed_ids.has(key):
		return false
	_briefed_ids[key] = {
		"hop": maxi(0, hop_count),
		"source": source,
		"timestamp_msec": Time.get_ticks_msec(),
	}
	return true


func is_briefed(citizen_id: Variant) -> bool:
	return _briefed_ids.has(str(citizen_id))


func get_briefed_count() -> int:
	return _briefed_ids.size()


func get_briefed_ids() -> Array[String]:
	var out: Array[String] = []
	for k: Variant in _briefed_ids.keys():
		out.append(String(k))
	return out


func record_rumor_line_used(rumor_id: String) -> void:
	if not rumor_id.is_empty():
		_seen_rumor_ids[rumor_id] = int(_seen_rumor_ids.get(rumor_id, 0)) + 1


func export_snapshot() -> Dictionary:
	return {
		"schema_version": LEDGER_SCHEMA_VERSION,
		"briefed_count": _briefed_ids.size(),
		"briefed_ids": get_briefed_ids(),
		"seen_rumor_ids": _seen_rumor_ids.duplicate(true),
	}


func import_snapshot(raw: Dictionary) -> bool:
	reset_run()
	if raw.is_empty():
		return false
	var ver: int = int(raw.get("schema_version", 1))
	if ver < 1:
		return false
	var ids: Variant = raw.get("briefed_ids", [])
	if typeof(ids) == TYPE_ARRAY:
		for k: Variant in (ids as Array):
			_briefed_ids[String(k)] = {"hop": 0, "source": "migrated", "timestamp_msec": 0}
	var seen: Variant = raw.get("seen_rumor_ids", {})
	if typeof(seen) == TYPE_DICTIONARY:
		_seen_rumor_ids = (seen as Dictionary).duplicate(true)
	return true
