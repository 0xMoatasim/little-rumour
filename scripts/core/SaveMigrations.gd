class_name SaveMigrations
extends RefCounted

# Schema migrations: v1 -> v2 -> v3.
# Unknown future schema (> 3) is strictly refused and preserved.

const CURRENT_SCHEMA_VERSION: int = 3


static func migrate(raw: Dictionary) -> Dictionary:
	var ver_check: Dictionary = SaveCodec.verify_envelope(raw)
	if not bool(ver_check.get("ok", false)):
		return {
			"ok": false,
			"status": String(ver_check.get("status", "corrupt")),
			"schema_version": int(ver_check.get("schema_version", 0)),
			"error": String(ver_check.get("error", "Envelope verification failed")),
		}

	var sv: int = int(ver_check.get("schema_version", 1))
	if sv > CURRENT_SCHEMA_VERSION:
		return {
			"ok": false,
			"status": "future_schema",
			"schema_version": sv,
			"error": "Future schema version %d cannot be loaded by v%d" % [sv, CURRENT_SCHEMA_VERSION],
		}

	var payload: Dictionary = (ver_check.get("payload", {}) as Dictionary).duplicate(true)
	if sv < 2:
		payload = _migrate_v1_to_v2(payload)
	if sv < 3:
		payload = _migrate_v2_to_v3(payload)

	payload["progression"] = ProgressionManager.normalize_progression(payload.get("progression", {}) as Dictionary)
	if typeof(payload.get("settings", null)) != TYPE_DICTIONARY:
		payload["settings"] = {}

	var envelope: Dictionary = SaveCodec.encode_envelope(payload, CURRENT_SCHEMA_VERSION)
	var legacy_data: Dictionary = _to_legacy_runtime_dict(payload)
	return {
		"ok": true,
		"status": "ok",
		"schema_version": CURRENT_SCHEMA_VERSION,
		"envelope": envelope,
		"payload": payload,
		"legacy_data": legacy_data,
	}


static func _migrate_v1_to_v2(v1: Dictionary) -> Dictionary:
	var v2: Dictionary = v1.duplicate(true)
	v2["schema_version"] = 2
	if not v2.has("progression"):
		var levels: Dictionary = {}
		var old_worlds: Variant = v2.get("worlds", {})
		if typeof(old_worlds) == TYPE_DICTIONARY:
			for wid: Variant in (old_worlds as Dictionary).keys():
				var cid: String = WorldRegistry.canonical_level_id(String(wid))
				var rec: Variant = (old_worlds as Dictionary)[wid]
				if typeof(rec) == TYPE_DICTIONARY:
					var d: Dictionary = rec as Dictionary
					var stars: int = int(d.get("best_stars", 0))
					var bscore: int = int(d.get("best_score", 0))
					var btime: float = float(d.get("best_time", 0.0))
					levels[cid] = {
						"unlocked": bool(d.get("unlocked", cid == "sunlit_old_town")),
						"completed": stars > 0 or bscore > 0 or btime > 0.0,
						"best_score": bscore,
						"best_time_sec": btime,
						"crowns": stars,
						"badges": v2.get("badges", []) if cid == "sunlit_old_town" else [],
						"collectibles": [],
						"twist_state": {"active_id": "", "seen": []},
					}
		v2["progression"] = {
			"selected_level": "sunlit_old_town",
			"levels": levels,
		}
	return v2


static func _migrate_v2_to_v3(v2: Dictionary) -> Dictionary:
	var v3: Dictionary = v2.duplicate(true)
	v3.erase("version")
	v3.erase("schema_version")
	v3["progression"] = ProgressionManager.normalize_progression(v3.get("progression", {}) as Dictionary)
	if not v3.has("settings") or typeof(v3["settings"]) != TYPE_DICTIONARY:
		v3["settings"] = {}
	return v3


static func _to_legacy_runtime_dict(payload: Dictionary) -> Dictionary:
	var prog: Dictionary = payload.get("progression", {}) as Dictionary
	var levels: Dictionary = prog.get("levels", {}) as Dictionary
	var worlds: Dictionary = {}
	for cid: Variant in levels.keys():
		var lid: String = WorldRegistry.legacy_world_id(String(cid))
		var rec: Dictionary = levels[cid] as Dictionary
		worlds[lid] = {
			"unlocked": bool(rec.get("unlocked", false)),
			"best_stars": clampi(int(rec.get("crowns", 0)), 0, 3),
			"best_score": maxi(0, int(rec.get("best_score", 0))),
			"best_time": maxf(0.0, float(rec.get("best_time_sec", 0.0))),
			"peak_panic": int(rec.get("peak_panic", 0)),
		}
	return {
		"version": 1,
		"schema_version": CURRENT_SCHEMA_VERSION,
		"progression": prog,
		"worlds": worlds,
		"settings": payload.get("settings", {}),
		"cosmetics": payload.get("cosmetics", {"equipped": "default", "unlocked": ["default"], "golden_breadcrumbs": 0}),
		"badges": payload.get("badges", []),
		"career": payload.get("career", {}),
	}
