class_name ProgressionManager
extends RefCounted

# Enforces progression rules over v3 progression state:
# - Level 1 starts unlocked = true.
# - Completing level N sets level N+1 unlocked = true.
# - selectable = unlocked && !coming_soon.
# - Replaying never relocks anything.
# - best_score = max, best_time_sec = min, crowns = max, badges/collectibles = union.
# - selected_level cannot point at a locked or coming-soon level; fallback to Level 1.

const DEFAULT_LEVEL_ID: String = "sunlit_old_town"


static func default_level_record(unlocked: bool = false) -> Dictionary:
	return {
		"unlocked": unlocked,
		"completed": false,
		"best_score": 0,
		"best_time_sec": 0.0,
		"crowns": 0,
		"badges": [],
		"collectibles": [],
		"twist_state": {"active_id": "", "seen": []},
	}


static func normalize_progression(raw_prog: Dictionary) -> Dictionary:
	var entries: Array[LevelEntry] = WorldRegistry.get_entries()
	var levels_out: Dictionary = {}
	var raw_levels: Variant = raw_prog.get("levels", {})
	var src_levels: Dictionary = raw_levels as Dictionary if typeof(raw_levels) == TYPE_DICTIONARY else {}

	for idx: int in range(entries.size()):
		var entry: LevelEntry = entries[idx]
		var rec: Dictionary = default_level_record(entry.unlocked_by_default or idx == 0)
		var src_var: Variant = _find_source_record(src_levels, entry.id)
		if typeof(src_var) == TYPE_DICTIONARY:
			var src: Dictionary = src_var as Dictionary
			if bool(src.get("unlocked", false)) or idx == 0 or entry.unlocked_by_default:
				rec["unlocked"] = true
			rec["completed"] = bool(src.get("completed", false))
			rec["best_score"] = maxi(0, int(src.get("best_score", 0)))
			rec["best_time_sec"] = maxf(0.0, float(src.get("best_time_sec", src.get("best_time", 0.0))))
			rec["crowns"] = clampi(int(src.get("crowns", src.get("best_stars", 0))), 0, 3)
			rec["badges"] = _merge_string_union([], src.get("badges", []))
			rec["collectibles"] = _merge_string_union([], src.get("collectibles", []))
			var ts_var: Variant = src.get("twist_state", {})
			if typeof(ts_var) == TYPE_DICTIONARY:
				var ts: Dictionary = ts_var as Dictionary
				rec["twist_state"] = {
					"active_id": String(ts.get("active_id", "")),
					"seen": _merge_string_union([], ts.get("seen", [])),
				}
		levels_out[entry.id] = rec

	# Completing level N guarantees level N+1 unlocked = true
	for idx: int in range(entries.size() - 1):
		var cur_rec: Dictionary = levels_out[entries[idx].id] as Dictionary
		if bool(cur_rec.get("completed", false)):
			var next_rec: Dictionary = levels_out[entries[idx + 1].id] as Dictionary
			next_rec["unlocked"] = true

	var selected: String = WorldRegistry.canonical_level_id(String(raw_prog.get("selected_level", DEFAULT_LEVEL_ID)))
	if not is_level_selectable(selected, levels_out):
		selected = DEFAULT_LEVEL_ID

	return {
		"selected_level": selected,
		"levels": levels_out,
	}


static func is_level_selectable(level_id: String, levels_dict: Dictionary) -> bool:
	var cid: String = WorldRegistry.canonical_level_id(level_id)
	var entry: LevelEntry = WorldRegistry.get_entry(cid)
	if entry == null:
		return false
	var rec: Variant = levels_dict.get(cid, null)
	var unlocked: bool = bool((rec as Dictionary).get("unlocked", false)) if typeof(rec) == TYPE_DICTIONARY else entry.unlocked_by_default
	return unlocked and not entry.coming_soon


static func select_level(prog: Dictionary, level_id: String) -> String:
	var cid: String = WorldRegistry.canonical_level_id(level_id)
	var levels_dict: Dictionary = prog.get("levels", {}) as Dictionary
	if is_level_selectable(cid, levels_dict):
		prog["selected_level"] = cid
	else:
		prog["selected_level"] = DEFAULT_LEVEL_ID
	return String(prog["selected_level"])


static func record_level_completion(
	prog: Dictionary,
	level_id: String,
	score_val: int,
	time_sec: float,
	crowns_val: int,
	badges: Array = [],
	collectibles: Array = [],
	twist_id: String = ""
) -> Dictionary:
	var cid: String = WorldRegistry.canonical_level_id(level_id)
	var levels_dict: Dictionary = prog.get("levels", {}) as Dictionary
	if not levels_dict.has(cid):
		levels_dict[cid] = default_level_record(true)
	var rec: Dictionary = levels_dict[cid] as Dictionary
	rec["unlocked"] = true
	rec["completed"] = true
	rec["best_score"] = maxi(int(rec.get("best_score", 0)), maxi(0, score_val))
	var prev_t: float = float(rec.get("best_time_sec", 0.0))
	if time_sec > 0.0 and (prev_t <= 0.0 or time_sec < prev_t):
		rec["best_time_sec"] = time_sec
	rec["crowns"] = maxi(int(rec.get("crowns", 0)), clampi(crowns_val, 0, 3))
	rec["badges"] = _merge_string_union(rec.get("badges", []) as Array, badges)
	rec["collectibles"] = _merge_string_union(rec.get("collectibles", []) as Array, collectibles)
	if not twist_id.is_empty():
		var ts: Dictionary = rec.get("twist_state", {"active_id": "", "seen": []}) as Dictionary
		ts["active_id"] = twist_id
		ts["seen"] = _merge_string_union(ts.get("seen", []) as Array, [twist_id])
		rec["twist_state"] = ts

	# Unlock next level in order (even if coming_soon internally, remains unselectable until shipped)
	var entries: Array[LevelEntry] = WorldRegistry.get_entries()
	for idx: int in range(entries.size() - 1):
		if entries[idx].id == cid:
			var next_id: String = entries[idx + 1].id
			if not levels_dict.has(next_id):
				levels_dict[next_id] = default_level_record(true)
			(levels_dict[next_id] as Dictionary)["unlocked"] = true
			break

	return normalize_progression(prog)


static func _find_source_record(src_levels: Dictionary, canonical_id: String) -> Variant:
	if src_levels.has(canonical_id):
		return src_levels[canonical_id]
	var legacy_id: String = WorldRegistry.legacy_world_id(canonical_id)
	if not legacy_id.is_empty() and src_levels.has(legacy_id):
		return src_levels[legacy_id]
	return null


static func _merge_string_union(existing: Array, incoming: Variant) -> Array:
	var out: Array = []
	for item: Variant in existing:
		var s: String = String(item.get("id", item)) if typeof(item) == TYPE_DICTIONARY else String(item)
		if not s.is_empty() and not (s in out):
			out.append(s)
	if typeof(incoming) == TYPE_ARRAY:
		for item: Variant in (incoming as Array):
			var s: String = String(item.get("id", item)) if typeof(item) == TYPE_DICTIONARY else String(item)
			if not s.is_empty() and not (s in out):
				out.append(s)
	return out
