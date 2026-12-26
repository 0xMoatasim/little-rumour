extends Node

# Persistent schema-versioned save & settings manager (user://save.json).
# Zero-server, Web-safe v3 envelope with SHA-256 canonical payload, atomic writes,
# v1->v2->v3 migrations, .bak rotation, Web localStorage fallback, and LR1 save codes.

const SAVE_PATH: String = "user://save.json"
const SAVE_TMP_PATH: String = "user://save.tmp"
const SAVE_BAK_PATH: String = "user://save.bak"
const SAVE_CORRUPT_PATH: String = "user://save.corrupt.json"
const SCHEMA_VERSION: int = 3
const CURRENT_BUILD_SAVE_VERSION: String = "little_rumour_v1_0_clean"

var data: Dictionary = {}
var _active_save_path: String = SAVE_PATH
var _active_tmp_path: String = SAVE_TMP_PATH
var _active_bak_path: String = SAVE_BAK_PATH
var _write_locked_future_schema: bool = false
var _last_load_source: String = "new"
var _last_load_error: String = ""


func _ready() -> void:
	load_data()


func _build_defaults() -> Dictionary:
	return {
		"version": 1,
		"schema_version": SCHEMA_VERSION,
		"build_save_version": CURRENT_BUILD_SAVE_VERSION,
		"progression": ProgressionManager.normalize_progression({}),
		"worlds": {
			"world_01_sunlit_town": {
				"unlocked": true,
				"best_stars": 0,
				"best_score": 0,
				"best_time": 0.0,
				"peak_panic": 0,
			},
			"world_02_skyline_airport": {
				"unlocked": true,
				"best_stars": 0,
				"best_score": 0,
				"best_time": 0.0,
				"peak_panic": 0,
			},
			"world_03_swiss_alps": {
				"unlocked": true,
				"best_stars": 0,
				"best_score": 0,
				"best_time": 0.0,
				"peak_panic": 0,
			},
			"world_04_harbor_night": {
				"unlocked": true,
				"best_stars": 0,
				"best_score": 0,
				"best_time": 0.0,
				"peak_panic": 0,
			},
		},
		"settings": {
			"master_volume": 0.85,
			"music_volume": 0.72,
			"sfx_volume": 0.90,
			"music_muted": false,
			"music_track": "cafe_mischief",
			"alien_mask_reveal": true,
			"mouse_sensitivity": 1.0,
			"mouse_look_mode": "free",
			"controller_sensitivity": 1.0,
			"vibration_enabled": true,
			"vibration_strength": 0.85,
			"screen_shake_enabled": true,
			"show_controls_legend": true,
			"auto_follow_cam": true,
			"invert_y": false,
			"fullscreen": false,
			"intro_seen": false,
			"sound_captions_enabled": true,
			"speedrun_timer_enabled": false,
			"ui_scale": 1.0,
			"reduce_motion": false,
		},
		"cosmetics": {
			"equipped": "default",
			"equipped_slots": {"head": "", "eyes": "", "neck": "default"},
			"auto_adapt_world": false,
			"unlocked": [
				"default", "spy_shades", "golden_bowtie", "press_fedora",
				"trench_collar", "golden_monocle", "aviator_goggles",
				"alpine_beanie", "harbor_cap", "pearl_tiara"
			],
			"golden_breadcrumbs": 0,
		},
		"badges": [],
		"career": {
			"combined_points": 0,
			"lifetime_perfect_drops": 0,
			"total_rumors_started": 0,
			"total_officer_escapes": 0,
			"highest_single_run_score": 0,
			"demo_completed_count": 0,
			"demo_skipped_count": 0,
			"last_story_twist": -1,
		},
	}


func purge_legacy_user_data() -> void:
	_remove_dir_recursive("user://profiles")
	var da: DirAccess = DirAccess.open("user://")
	if da != null:
		da.list_dir_begin()
		var fname: String = da.get_next()
		while not fname.is_empty():
			if not da.current_is_dir():
				var low: String = fname.to_lower()
				if low.begins_with("auth") or low.begins_with("tiny_rumor") or low.ends_with(".tmp"):
					DirAccess.remove_absolute("user://" + fname)
			fname = da.get_next()
		da.list_dir_end()


func _remove_dir_recursive(dir_path: String) -> void:
	var da: DirAccess = DirAccess.open(dir_path)
	if da == null:
		return
	da.list_dir_begin()
	var fname: String = da.get_next()
	while not fname.is_empty():
		if fname != "." and fname != "..":
			var full: String = dir_path.path_join(fname)
			if da.current_is_dir():
				_remove_dir_recursive(full)
			else:
				DirAccess.remove_absolute(full)
		fname = da.get_next()
	da.list_dir_end()
	DirAccess.remove_absolute(dir_path)


func _purge_save_files() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
	if FileAccess.file_exists(SAVE_BAK_PATH):
		DirAccess.remove_absolute(SAVE_BAK_PATH)
	if FileAccess.file_exists(SAVE_TMP_PATH):
		DirAccess.remove_absolute(SAVE_TMP_PATH)


func load_data() -> void:
	# Always purge legacy profiles/temp files first (deterministic on Web IndexedDB & Desktop)
	purge_legacy_user_data()
	data = _build_defaults()
	_write_locked_future_schema = false
	_last_load_error = ""

	if FileAccess.file_exists(SAVE_PATH):
		var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f != null:
			var raw_text: String = f.get_as_text()
			f.close()
			var json := JSON.new()
			if json.parse(raw_text) == OK and typeof(json.data) == TYPE_DICTIONARY:
				var parsed: Dictionary = json.data as Dictionary
				var ver: String = String(parsed.get("build_save_version", ""))
				# Strict version match — NEVER migrate old or unversioned saves!
				if ver == CURRENT_BUILD_SAVE_VERSION:
					var res: Dictionary = _load_from_json_detailed(raw_text)
					if bool(res.get("ok", false)):
						_last_load_source = "save.json"
						return
				else:
					_purge_save_files()
					data = _build_defaults()
					_last_load_source = "purged_legacy"
					save_data()
					return
		_purge_save_files()

	data = _build_defaults()
	_last_load_source = "new"
	save_data()


func _try_load_file(path: String) -> Dictionary:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"ok": false, "status": "open_failed", "error": "Unable to open %s" % path}
	var raw_text: String = f.get_as_text()
	f.close()
	return _load_from_json_detailed(raw_text)


func _preserve_corrupt_file(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var raw: String = f.get_as_text()
	f.close()
	if raw.strip_edges().is_empty():
		return
	var out: FileAccess = FileAccess.open(SAVE_CORRUPT_PATH, FileAccess.WRITE)
	if out != null:
		out.store_string(raw)
		out.flush()
		out.close()


func load_from_json_string(raw_text: String) -> bool:
	var res: Dictionary = _load_from_json_detailed(raw_text)
	return bool(res.get("ok", false))


func _load_from_json_detailed(raw_text: String) -> Dictionary:
	if raw_text.strip_edges().is_empty():
		data = _build_defaults()
		return {"ok": false, "status": "empty", "error": "Empty save text"}
	var json := JSON.new()
	var err: Error = json.parse(raw_text)
	if err != OK or typeof(json.data) != TYPE_DICTIONARY:
		data = _build_defaults()
		return {"ok": false, "status": "corrupt", "error": "Invalid JSON"}

	var parsed: Dictionary = json.data as Dictionary
	if String(parsed.get("build_save_version", "")) != CURRENT_BUILD_SAVE_VERSION:
		data = _build_defaults()
		return {"ok": false, "status": "legacy_version_rejected", "error": "Legacy save rejected"}

	_merge_validated(parsed)
	return {"ok": true, "status": "ok"}


func _merge_validated(loaded: Dictionary) -> void:
	var defaults: Dictionary = _build_defaults()

	# Normalize progression & mirror into legacy worlds dict
	var raw_prog: Variant = loaded.get("progression", {})
	var prog: Dictionary = ProgressionManager.normalize_progression(raw_prog as Dictionary if typeof(raw_prog) == TYPE_DICTIONARY else {})
	var raw_worlds: Variant = loaded.get("worlds", {})
	if typeof(raw_worlds) == TYPE_DICTIONARY:
		var lw: Dictionary = raw_worlds as Dictionary
		var dw: Dictionary = defaults["worlds"] as Dictionary
		for w_id: String in dw.keys():
			if lw.has(w_id) and typeof(lw[w_id]) == TYPE_DICTIONARY:
				var src: Dictionary = lw[w_id] as Dictionary
				var dst: Dictionary = dw[w_id] as Dictionary
				dst["unlocked"] = bool(src.get("unlocked", dst["unlocked"]))
				dst["best_stars"] = clampi(int(src.get("best_stars", 0)), 0, 3)
				dst["best_score"] = maxi(0, int(src.get("best_score", 0)))
				dst["best_time"] = maxf(0.0, float(src.get("best_time", 0.0)))
				dst["peak_panic"] = clampi(int(src.get("peak_panic", 0)), 0, 100)
	(defaults["worlds"]["world_01_sunlit_town"] as Dictionary)["unlocked"] = true
	defaults["progression"] = prog

	var raw_settings: Variant = loaded.get("settings", {})
	if typeof(raw_settings) == TYPE_DICTIONARY:
		var ls: Dictionary = raw_settings as Dictionary
		var ds: Dictionary = defaults["settings"] as Dictionary
		ds["master_volume"] = clampf(float(ls.get("master_volume", 0.85)), 0.0, 1.0)
		ds["music_volume"] = clampf(float(ls.get("music_volume", 0.72)), 0.0, 1.0)
		ds["sfx_volume"] = clampf(float(ls.get("sfx_volume", 0.90)), 0.0, 1.0)
		ds["music_muted"] = bool(ls.get("music_muted", false))
		ds["music_track"] = String(ls.get("music_track", "cafe_mischief"))
		ds["alien_mask_reveal"] = bool(ls.get("alien_mask_reveal", true))
		ds["mouse_sensitivity"] = clampf(float(ls.get("mouse_sensitivity", 1.0)), 0.25, 2.5)
		ds["mouse_look_mode"] = String(ls.get("mouse_look_mode", "free"))
		ds["controller_sensitivity"] = clampf(float(ls.get("controller_sensitivity", 1.0)), 0.25, 2.5)
		ds["vibration_enabled"] = bool(ls.get("vibration_enabled", true))
		ds["vibration_strength"] = clampf(float(ls.get("vibration_strength", 0.85)), 0.0, 1.0)
		ds["screen_shake_enabled"] = bool(ls.get("screen_shake_enabled", true))
		ds["show_controls_legend"] = bool(ls.get("show_controls_legend", true))
		ds["auto_follow_cam"] = bool(ls.get("auto_follow_cam", true))
		ds["invert_y"] = bool(ls.get("invert_y", false))
		ds["fullscreen"] = bool(ls.get("fullscreen", false))
		ds["intro_seen"] = bool(ls.get("intro_seen", false))
		ds["sound_captions_enabled"] = bool(ls.get("sound_captions_enabled", true))
		ds["speedrun_timer_enabled"] = bool(ls.get("speedrun_timer_enabled", false))
		ds["ui_scale"] = clampf(float(ls.get("ui_scale", 1.0)), 1.0, 1.30)
		ds["reduce_motion"] = bool(ls.get("reduce_motion", false))

	var raw_cos: Variant = loaded.get("cosmetics", {})
	if typeof(raw_cos) == TYPE_DICTIONARY:
		var lcos: Dictionary = raw_cos as Dictionary
		var dcos: Dictionary = defaults["cosmetics"] as Dictionary
		var eq: String = String(lcos.get("equipped", "default"))
		var ul: Array = ["default"]
		if typeof(lcos.get("unlocked", [])) == TYPE_ARRAY:
			for it: Variant in (lcos.get("unlocked", []) as Array):
				var s: String = String(it)
				if not (s in ul):
					ul.append(s)
		dcos["unlocked"] = ul
		dcos["equipped"] = eq if (eq in ul) else "default"
		dcos["golden_breadcrumbs"] = clampi(int(lcos.get("golden_breadcrumbs", 0)), 0, 5)

	var raw_badges: Variant = loaded.get("badges", [])
	if typeof(raw_badges) == TYPE_ARRAY:
		var b_arr: Array = []
		for b: Variant in (raw_badges as Array):
			var bs: String = String(b)
			if not (bs in b_arr):
				b_arr.append(bs)
		defaults["badges"] = b_arr

	var raw_career: Variant = loaded.get("career", {})
	if typeof(raw_career) == TYPE_DICTIONARY:
		var lc: Dictionary = raw_career as Dictionary
		var dc: Dictionary = defaults["career"] as Dictionary
		dc["combined_points"] = maxi(0, int(lc.get("combined_points", 0)))
		dc["lifetime_perfect_drops"] = maxi(0, int(lc.get("lifetime_perfect_drops", 0)))
		dc["total_rumors_started"] = maxi(0, int(lc.get("total_rumors_started", 0)))
		dc["total_officer_escapes"] = maxi(0, int(lc.get("total_officer_escapes", 0)))
		dc["highest_single_run_score"] = maxi(0, int(lc.get("highest_single_run_score", 0)))
		dc["demo_completed_count"] = maxi(0, int(lc.get("demo_completed_count", 0)))
		dc["demo_skipped_count"] = maxi(0, int(lc.get("demo_skipped_count", 0)))
		dc["last_story_twist"] = int(lc.get("last_story_twist", -1))

	data = defaults


func _build_v3_payload() -> Dictionary:
	var prog: Dictionary = ProgressionManager.normalize_progression(data.get("progression", {}) as Dictionary)
	var worlds_dict: Dictionary = data.get("worlds", {}) as Dictionary
	var levels: Dictionary = prog.get("levels", {}) as Dictionary
	for wid: Variant in worlds_dict.keys():
		var cid: String = WorldRegistry.canonical_level_id(String(wid))
		if levels.has(cid) and typeof(worlds_dict[wid]) == TYPE_DICTIONARY:
			var wrec: Dictionary = worlds_dict[wid] as Dictionary
			var lrec: Dictionary = levels[cid] as Dictionary
			lrec["unlocked"] = bool(lrec.get("unlocked", false)) or bool(wrec.get("unlocked", false))
			lrec["best_score"] = maxi(int(lrec.get("best_score", 0)), int(wrec.get("best_score", 0)))
			lrec["crowns"] = maxi(int(lrec.get("crowns", 0)), int(wrec.get("best_stars", 0)))
			var wt: float = float(wrec.get("best_time", 0.0))
			var lt: float = float(lrec.get("best_time_sec", 0.0))
			if wt > 0.0 and (lt <= 0.0 or wt < lt):
				lrec["best_time_sec"] = wt
			if int(lrec.get("crowns", 0)) > 0 or int(lrec.get("best_score", 0)) > 0:
				lrec["completed"] = true
	prog = ProgressionManager.normalize_progression(prog)
	data["progression"] = prog
	return {
		"progression": prog,
		"settings": data.get("settings", {}),
		"cosmetics": data.get("cosmetics", {}),
		"badges": data.get("badges", []),
		"career": data.get("career", {}),
	}


func get_v3_envelope() -> Dictionary:
	return SaveCodec.encode_envelope(_build_v3_payload(), SCHEMA_VERSION)


func export_save_json() -> String:
	return SaveCodec.encode_envelope_json(_build_v3_payload(), SCHEMA_VERSION)


func export_save_code() -> String:
	return SaveCodec.encode_save_code(_build_v3_payload(), SCHEMA_VERSION)


func import_save_code(code: String) -> Dictionary:
	var decoded: Dictionary = SaveCodec.decode_save_code(code)
	if not bool(decoded.get("ok", false)):
		return decoded
	_write_locked_future_schema = false
	_merge_validated(decoded["legacy_data"] as Dictionary)
	save_data()
	return {"ok": true, "error": ""}


func import_save_json(raw_text: String) -> Dictionary:
	var res: Dictionary = _load_from_json_detailed(raw_text)
	if bool(res.get("ok", false)):
		_write_locked_future_schema = false
		save_data()
	return res


func is_storage_persistent() -> bool:
	return WebStorage.is_persistent()


func get_storage_warning() -> String:
	return WebStorage.get_persistence_warning()


func switch_to_profile(safe_id: String) -> void:
	if safe_id == "guest" or safe_id.is_empty():
		_active_save_path = SAVE_PATH
		_active_tmp_path = SAVE_TMP_PATH
		_active_bak_path = SAVE_BAK_PATH
	else:
		if not DirAccess.dir_exists_absolute("user://profiles"):
			DirAccess.make_dir_recursive_absolute("user://profiles")
		_active_save_path = "user://profiles/%s.json" % safe_id
		_active_tmp_path = "user://profiles/%s.tmp" % safe_id
		_active_bak_path = "user://profiles/%s.bak" % safe_id
	data = _build_defaults()
	_write_locked_future_schema = false
	if FileAccess.file_exists(_active_save_path):
		var res: Dictionary = _try_load_file(_active_save_path)
		if bool(res.get("ok", false)):
			return
	if FileAccess.file_exists(_active_bak_path):
		var bres: Dictionary = _try_load_file(_active_bak_path)
		if bool(bres.get("ok", false)):
			save_data()
			return


func init_profile_save(safe_id: String, carry_over_data: Dictionary = {}) -> void:
	switch_to_profile(safe_id)
	if not carry_over_data.is_empty():
		_merge_validated(carry_over_data)
	else:
		data = _build_defaults()
	save_data()


func apply_imported_save_dict(imported: Dictionary) -> void:
	_write_locked_future_schema = false
	_merge_validated(imported)
	save_data()


func get_active_save_path() -> String:
	return _active_save_path


func save_data() -> void:
	if _write_locked_future_schema:
		return
	var canon: String = export_save_json()
	if _active_save_path == SAVE_PATH:
		WebStorage.write_local_storage(canon)

	# Atomic write: *.tmp -> flush/close -> read-back verify -> rotate *.json to *.bak -> rename *.tmp to *.json
	var f_tmp: FileAccess = FileAccess.open(_active_tmp_path, FileAccess.WRITE)
	if f_tmp == null:
		return
	f_tmp.store_string(canon)
	f_tmp.flush()
	f_tmp.close()

	var f_verify: FileAccess = FileAccess.open(_active_tmp_path, FileAccess.READ)
	if f_verify == null:
		return
	var read_back: String = f_verify.get_as_text()
	f_verify.close()
	var j := JSON.new()
	if j.parse(read_back) != OK or typeof(j.data) != TYPE_DICTIONARY:
		return
	var ver: Dictionary = SaveCodec.verify_envelope(j.data as Dictionary)
	if not bool(ver.get("ok", false)):
		return

	if FileAccess.file_exists(_active_save_path):
		var f_old: FileAccess = FileAccess.open(_active_save_path, FileAccess.READ)
		if f_old != null:
			var old_txt: String = f_old.get_as_text()
			f_old.close()
			var f_bak: FileAccess = FileAccess.open(_active_bak_path, FileAccess.WRITE)
			if f_bak != null:
				f_bak.store_string(old_txt)
				f_bak.flush()
				f_bak.close()

	var abs_tmp: String = ProjectSettings.globalize_path(_active_tmp_path)
	var abs_save: String = ProjectSettings.globalize_path(_active_save_path)
	var err: Error = DirAccess.rename_absolute(abs_tmp, abs_save)
	if err != OK:
		var f_dir: FileAccess = FileAccess.open(_active_save_path, FileAccess.WRITE)
		if f_dir != null:
			f_dir.store_string(canon)
			f_dir.flush()
			f_dir.close()


func get_setting(key: String, default_val: Variant = null) -> Variant:
	var settings_dict: Dictionary = data.get("settings", {}) as Dictionary
	return settings_dict.get(key, default_val)


func set_setting(key: String, val: Variant) -> void:
	if not data.has("settings") or typeof(data["settings"]) != TYPE_DICTIONARY:
		data["settings"] = _build_defaults()["settings"]
	(data["settings"] as Dictionary)[key] = val
	save_data()


func get_world_record(world_id: String = "world_01_sunlit_town") -> Dictionary:
	var worlds_dict: Dictionary = data.get("worlds", {}) as Dictionary
	if worlds_dict.has(world_id) and typeof(worlds_dict[world_id]) == TYPE_DICTIONARY:
		return worlds_dict[world_id] as Dictionary
	return {"unlocked": world_id == "world_01_sunlit_town", "best_stars": 0, "best_score": 0, "best_time": 0.0, "peak_panic": 0}


func record_world_result(world_id: String, stars: int, clear_time: float, peak_panic: int, run_score: int = 0) -> void:
	if not data.has("worlds") or typeof(data["worlds"]) != TYPE_DICTIONARY:
		data["worlds"] = _build_defaults()["worlds"]
	var worlds_dict: Dictionary = data["worlds"] as Dictionary
	if not worlds_dict.has(world_id):
		worlds_dict[world_id] = {"unlocked": true, "best_stars": 0, "best_score": 0, "best_time": 0.0, "peak_panic": 0}
	var rec: Dictionary = worlds_dict[world_id] as Dictionary
	rec["unlocked"] = true
	rec["best_stars"] = maxi(int(rec.get("best_stars", 0)), clampi(stars, 0, 3))
	rec["best_score"] = maxi(int(rec.get("best_score", 0)), maxi(0, run_score))
	rec["peak_panic"] = maxi(int(rec.get("peak_panic", 0)), clampi(peak_panic, 0, 100))
	var prev_time: float = float(rec.get("best_time", 0.0))
	if clear_time > 0.0 and (prev_time <= 0.0 or clear_time < prev_time):
		rec["best_time"] = clear_time

	var prog: Dictionary = data.get("progression", {}) as Dictionary
	data["progression"] = ProgressionManager.record_level_completion(
		prog,
		world_id,
		run_score,
		clear_time,
		stars,
		get_earned_badges()
	)
	save_data()


func reset_save_to_defaults() -> void:
	_write_locked_future_schema = false
	data = _build_defaults()
	save_data()


func _ensure_career() -> Dictionary:
	if not data.has("career") or typeof(data["career"]) != TYPE_DICTIONARY:
		data["career"] = _build_defaults()["career"]
	return data["career"] as Dictionary


func record_career_run(run_score: int, perfect_drops: int, rumors_started: int, officer_escapes: int) -> void:
	var c: Dictionary = _ensure_career()
	c["combined_points"] = int(c.get("combined_points", 0)) + maxi(0, run_score)
	c["lifetime_perfect_drops"] = int(c.get("lifetime_perfect_drops", 0)) + maxi(0, perfect_drops)
	c["total_rumors_started"] = int(c.get("total_rumors_started", 0)) + maxi(0, rumors_started)
	c["total_officer_escapes"] = int(c.get("total_officer_escapes", 0)) + maxi(0, officer_escapes)
	c["highest_single_run_score"] = maxi(int(c.get("highest_single_run_score", 0)), maxi(0, run_score))
	save_data()


func record_officer_escape_stat() -> void:
	var c: Dictionary = _ensure_career()
	c["total_officer_escapes"] = int(c.get("total_officer_escapes", 0)) + 1
	save_data()


func record_demo_choice(choice: String) -> void:
	var c: Dictionary = _ensure_career()
	if choice == "completed":
		c["demo_completed_count"] = int(c.get("demo_completed_count", 0)) + 1
	elif choice == "skipped":
		c["demo_skipped_count"] = int(c.get("demo_skipped_count", 0)) + 1
	save_data()


func pick_next_story_twist() -> int:
	var c: Dictionary = _ensure_career()
	var prev: int = int(c.get("last_story_twist", -1))
	var pool: Array[int] = [0, 1, 2]
	if prev in pool:
		pool.erase(prev)
	var chosen: int = pool[randi() % pool.size()]
	c["last_story_twist"] = chosen
	save_data()
	return chosen


func get_career_stats() -> Dictionary:
	var c: Dictionary = _ensure_career()
	var total_stars: int = 0
	var worlds_dict: Dictionary = data.get("worlds", {}) as Dictionary
	for w_key: Variant in worlds_dict.keys():
		var w_rec: Variant = worlds_dict[w_key]
		if typeof(w_rec) == TYPE_DICTIONARY:
			total_stars += int((w_rec as Dictionary).get("best_stars", 0))
	var max_stars: int = WorldRegistry.get_total_possible_stars()
	var pts: int = int(c.get("combined_points", 0))
	var rank: String = "Probationary Bird"
	if pts >= 15000:
		rank = "Continental Syndicate"
	elif pts >= 6500:
		rank = "Municipal Nuisance"
	elif pts >= 2000:
		rank = "Alley Correspondent"
	return {
		"combined_points": pts,
		"total_stars": total_stars,
		"max_stars": max_stars,
		"lifetime_perfect_drops": int(c.get("lifetime_perfect_drops", 0)),
		"total_rumors_started": int(c.get("total_rumors_started", 0)),
		"total_officer_escapes": int(c.get("total_officer_escapes", 0)),
		"highest_single_run_score": int(c.get("highest_single_run_score", 0)),
		"demo_completed_count": int(c.get("demo_completed_count", 0)),
		"demo_skipped_count": int(c.get("demo_skipped_count", 0)),
		"career_rank": rank,
	}


func _ensure_cosmetics() -> Dictionary:
	if not data.has("cosmetics") or typeof(data["cosmetics"]) != TYPE_DICTIONARY:
		data["cosmetics"] = _build_defaults()["cosmetics"]
	return data["cosmetics"] as Dictionary


func get_unlocked_cosmetics() -> Array:
	return WardrobeManager.get_all_item_ids()


func is_cosmetic_unlocked(cosmetic_id: String) -> bool:
	return cosmetic_id == "none" or (cosmetic_id in WardrobeManager.get_all_item_ids())


func get_equipped_slots() -> Dictionary:
	var c: Dictionary = _ensure_cosmetics()
	if not c.has("equipped_slots") or typeof(c["equipped_slots"]) != TYPE_DICTIONARY:
		c["equipped_slots"] = {"head": "", "eyes": "", "neck": "default"}
	return c["equipped_slots"] as Dictionary


func set_equipped_slots(slots: Dictionary) -> void:
	var c: Dictionary = _ensure_cosmetics()
	c["equipped_slots"] = slots.duplicate()
	save_data()


func is_auto_adapt_world() -> bool:
	var c: Dictionary = _ensure_cosmetics()
	return bool(c.get("auto_adapt_world", false))


func set_auto_adapt_world(enabled: bool) -> void:
	var c: Dictionary = _ensure_cosmetics()
	c["auto_adapt_world"] = enabled
	save_data()


func unlock_cosmetic(cosmetic_id: String) -> bool:
	var c: Dictionary = _ensure_cosmetics()
	var ul: Array = c.get("unlocked", ["default"]) as Array
	if cosmetic_id in ul:
		return false
	ul.append(cosmetic_id)
	c["unlocked"] = ul
	save_data()
	return true


func get_equipped_cosmetic() -> String:
	var c: Dictionary = _ensure_cosmetics()
	var eq: String = String(c.get("equipped", "default"))
	return eq if is_cosmetic_unlocked(eq) else "default"


func set_equipped_cosmetic(cosmetic_id: String) -> void:
	if not is_cosmetic_unlocked(cosmetic_id):
		return
	var c: Dictionary = _ensure_cosmetics()
	c["equipped"] = cosmetic_id
	save_data()


func get_golden_breadcrumbs() -> int:
	var c: Dictionary = _ensure_cosmetics()
	return clampi(int(c.get("golden_breadcrumbs", 0)), 0, 5)


func record_golden_breadcrumbs(count_val: int) -> void:
	var c: Dictionary = _ensure_cosmetics()
	var next_c: int = maxi(get_golden_breadcrumbs(), clampi(count_val, 0, 5))
	c["golden_breadcrumbs"] = next_c
	if next_c >= 5:
		unlock_cosmetic("golden_bowtie")
	save_data()


func record_earned_badges(badge_list: Array) -> void:
	if not data.has("badges") or typeof(data["badges"]) != TYPE_ARRAY:
		data["badges"] = []
	var arr: Array = data["badges"] as Array
	for b: Variant in badge_list:
		var bid: String = String(b.get("id", b)) if typeof(b) == TYPE_DICTIONARY else String(b)
		if bid != "" and not (bid in arr):
			arr.append(bid)
	data["badges"] = arr
	save_data()


func get_earned_badges() -> Array:
	if not data.has("badges") or typeof(data["badges"]) != TYPE_ARRAY:
		data["badges"] = []
	return data["badges"] as Array
