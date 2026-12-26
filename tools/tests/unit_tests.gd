extends SceneTree

# Headless Unit & Integration Tests for LITTLE RUMOUR (Godot 4.8).
# Run via: Godot_v4.8-stable_win64_console.exe --headless --path "little-rumour" --script res://tools/tests/unit_tests.gd

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run_all")


func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("[UNIT OK]   " + msg)
	else:
		_failures.append(msg)
		printerr("[UNIT FAIL] " + msg)


func _run_all() -> void:
	await process_frame
	_test_rumor_bank()
	_test_huddle_scheduler()
	_test_rumor_ledger()
	_test_save_manager()
	_test_score_manager()
	_test_world_registry_and_progression()
	_test_score_math_calibration()
	_test_save_codec_and_migrations()
	_test_pond_basin_and_slots()
	_finish()


func _test_rumor_bank() -> void:
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = 1337
	var bank_a := RumorBank.new(rng_a)
	_assert(bank_a.get_approved_count() >= 100, "RumorBank loads >= 100 approved entries from town_square.json (got %d)" % bank_a.get_approved_count())

	# Deterministic seeded pick
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = 1337
	var bank_b := RumorBank.new(rng_b)
	bank_a.set_cooldowns(0, 0)
	bank_b.set_cooldowns(0, 0)
	var p1: Dictionary = bank_a.pick_rumor("commuter", "huddle_whisper", 1, "", 1, 1000)
	var p2: Dictionary = bank_b.pick_rumor("commuter", "huddle_whisper", 1, "", 1, 1000)
	_assert(String(p1.get("id", "")) == String(p2.get("id", "x")), "RumorBank deterministic with injected RNG seed")

	# No immediate repeat
	var p3: Dictionary = bank_a.pick_rumor("commuter", "huddle_whisper", 1, "", 2, 2000)
	_assert(String(p3.get("id", "")) != String(p1.get("id", "")), "RumorBank avoids immediate repeats")

	# Unapproved filtering + authored fallback
	var custom_bank := RumorBank.new(rng_a, "res://nonexistent_bank.json")
	var loaded: int = custom_bank.load_entries_from_array([
		{"id": "pending_1", "text": "Should never ship", "review_status": "pending", "target": "huddle_whisper", "hop_min": 0, "hop_max": 6, "speaker_archetype": "any", "weight": 1.0},
		{"id": "rejected_1", "text": "Also blocked", "review_status": "rejected", "target": "huddle_whisper", "hop_min": 0, "hop_max": 6, "speaker_archetype": "any", "weight": 1.0},
	])
	_assert(loaded == 0, "RumorBank strictly rejects pending/rejected entries")
	var fb: Dictionary = custom_bank.pick_rumor("commuter", "huddle_whisper", 1, "", 5, 5000)
	_assert(String(fb.get("review_status", "")) == "approved" and not String(fb.get("text", "")).is_empty(), "RumorBank falls back to authored line when no approved entry exists")

	# Cooldown enforcement
	bank_a.set_cooldowns(2000, 500)
	bank_a.reset_history()
	var first_cd: Dictionary = bank_a.pick_rumor("baker", "drop_reaction", 0, "", 42, 1000)
	var second_cd: Dictionary = bank_a.pick_rumor("baker", "drop_reaction", 0, "", 42, 1200)
	_assert(not bool(first_cd.get("is_cooldown_fallback", false)) and bool(second_cd.get("is_cooldown_fallback", false)), "RumorBank enforces per-speaker/global cooldown")


func _test_huddle_scheduler() -> void:
	var sched := HuddleScheduler.new()
	sched.set_max_active_huddles(3)
	StandingSlotRegistry.ensure_initialized()
	StandingSlotRegistry.release_all()

	_assert(sched.register_huddle(101, 201, "fountain_e_pair_a", 1000), "Huddle 1 registered")
	_assert(sched.register_huddle(102, 202, "fountain_e_pair_b", 1000), "Huddle 2 registered")
	_assert(sched.register_huddle(103, 203, "newsstand_read_a", 1000), "Huddle 3 registered")
	_assert(not sched.register_huddle(104, 204, "cafe_table_a", 1000), "Huddle 4 blocked by max_active_huddles == 3")
	_assert(not sched.register_huddle(101, 202, "fountain_e_pair_a", 1000) or sched.get_active_huddle_count() == 3, "Huddle count stays capped at 3")

	# No wireless spread
	var near_ok: bool = HuddleScheduler.validate_physical_huddle(Vector3(0, 0, 0), Vector3(1.5, 0, 0), Vector3(1, 0, 0), Vector3(-1, 0, 0))
	var far_bad: bool = HuddleScheduler.validate_physical_huddle(Vector3(0, 0, 0), Vector3(6.0, 0, 0), Vector3(1, 0, 0), Vector3(-1, 0, 0))
	var back_bad: bool = HuddleScheduler.validate_physical_huddle(Vector3(0, 0, 0), Vector3(1.5, 0, 0), Vector3(-1, 0, 0), Vector3(1, 0, 0))
	_assert(near_ok and not far_bad and not back_bad, "HuddleScheduler forbids wireless spread (distance > 2.6m or back-to-back)")

	# Stale reservation cleanup
	var cleaned: int = sched.cleanup_stale_reservations([], 15000)
	_assert(cleaned == 3 and sched.get_active_huddle_count() == 0, "HuddleScheduler cleans up stale reservations")

	# StandingSlotRegistry uniqueness
	var s1: Dictionary = StandingSlotRegistry.claim_nearest_unclaimed(501, Vector3(5.0, 0.0, -7.0), 20.0)
	var s2: Dictionary = StandingSlotRegistry.claim_nearest_unclaimed(502, Vector3(5.0, 0.0, -7.0), 20.0)
	_assert(not s1.is_empty() and not s2.is_empty() and String(s1["slot_id"]) != String(s2["slot_id"]), "StandingSlotRegistry assigns unique slots with zero overlap")
	StandingSlotRegistry.release_all()


func _test_rumor_ledger() -> void:
	var ledger := RumorLedger.new()
	_assert(ledger.mark_briefed(10, 0, "drop") and not ledger.mark_briefed(10, 1, "huddle"), "RumorLedger prevents duplicate briefing of same citizen")
	_assert(ledger.get_briefed_count() == 1, "RumorLedger tracks briefed count == 1")
	var snap: Dictionary = ledger.export_snapshot()
	var ledger2 := RumorLedger.new()
	_assert(ledger2.import_snapshot(snap) and ledger2.is_briefed(10), "RumorLedger snapshot export/import preserves briefed IDs")


func _test_save_manager() -> void:
	var sm: Node = root.get_node_or_null("SaveManager")
	_assert(sm != null, "SaveManager autoload present")
	if sm == null:
		return
	var orig: Dictionary = (sm.get("data") as Dictionary).duplicate(true)
	var ok_bad: bool = bool(sm.call("load_from_json_string", "not_json"))
	_assert(not ok_bad, "SaveManager rejects corrupt JSON")
	var ok_clamp: bool = bool(sm.call("load_from_json_string", "{\"settings\":{\"ui_scale\":9.5,\"reduce_motion\":true}}"))
	_assert(ok_clamp and is_equal_approx(float(sm.call("get_setting", "ui_scale", 1.0)), 1.30) and bool(sm.call("get_setting", "reduce_motion", false)), "SaveManager clamps ui_scale <= 1.30 and preserves reduce_motion")
	sm.set("data", orig)


func _test_score_manager() -> void:
	var sm: Node = root.get_node_or_null("ScoreManager")
	_assert(sm != null, "ScoreManager autoload present")
	if sm == null:
		return
	sm.call("reset_run")
	sm.call("record_direct_drop", true)
	sm.call("record_direct_drop", false)
	sm.call("record_huddle_confirmed")
	var before_calm: int = int(sm.get("total_score"))
	sm.call("record_officer_calm")
	var after_calm: int = int(sm.get("total_score"))
	_assert(before_calm > 0 and after_calm == before_calm and int(sm.get("chain_events")) == 0, "ScoreManager officer calm resets chain without subtracting points")
	sm.call("reset_run")


func _test_world_registry_and_progression() -> void:
	var val_res: Dictionary = WorldRegistry.validate()
	_assert(bool(val_res.get("ok", false)), "WorldRegistry.validate() passes on canonical entries")

	# Reject skip / duplicate / gap
	var bad_entries: Array[LevelEntry] = WorldRegistry.get_entries()
	bad_entries[2].unlock_requires = "sunlit_old_town" # skip path
	var bad_val: Dictionary = WorldRegistry.validate(bad_entries)
	_assert(not bool(bad_val.get("ok", true)), "WorldRegistry.validate() catches skip path")

	var prog: Dictionary = ProgressionManager.normalize_progression({})
	_assert(ProgressionManager.is_level_selectable("sunlit_old_town", prog["levels"] as Dictionary), "Level 1 starts unlocked & selectable")
	_assert(not ProgressionManager.is_level_selectable("skyline_airport", prog["levels"] as Dictionary), "Locked Level 2 is not selectable until Level 1 is cleared")

	# Completing Level 1 unlocks Level 2 permanently and makes it selectable!
	prog = ProgressionManager.record_level_completion(prog, "sunlit_old_town", 3690, 158.0, 2, ["clean_feathers"], ["breadcrumb_1"], "alien")
	var lvls: Dictionary = prog["levels"] as Dictionary
	_assert(bool(lvls["skyline_airport"]["unlocked"]), "Completing Level 1 unlocks Level 2 permanently")
	_assert(ProgressionManager.is_level_selectable("skyline_airport", lvls), "Unlocked Level 2 is selectable after clearing Level 1")

	# Replaying with worse score/time never regresses bests or relocks; union merges badges/collectibles
	prog = ProgressionManager.record_level_completion(prog, "sunlit_old_town", 1800, 210.0, 1, ["sky_acrobat"], ["breadcrumb_2"], "pigeon_suit")
	var rec1: Dictionary = (prog["levels"] as Dictionary)["sunlit_old_town"] as Dictionary
	_assert(int(rec1["best_score"]) == 3690 and is_equal_approx(float(rec1["best_time_sec"]), 158.0) and int(rec1["crowns"]) == 2, "Replay preserves best_score=max, best_time_sec=min, crowns=max")
	_assert((rec1["badges"] as Array).size() == 2 and (rec1["collectibles"] as Array).size() == 2, "Replay unions badges and collectibles")

	# selected_level fallback when pointing at locked/coming-soon
	var sel: String = ProgressionManager.select_level(prog, "harbor_night")
	_assert(sel == "sunlit_old_town", "selected_level falls back to Level 1 when target is unselectable")


func _test_score_math_calibration() -> void:
	var events: Array[Dictionary] = []
	for _i: int in range(10):
		events.append({"type": "direct_drop", "perfect": false})
	for _j: int in range(9):
		events.append({"type": "rumor_hop"})
	events.append({"type": "set_piece"})
	events.append({"type": "finale"})

	var bd := ScoreMath.compute(events, ScoringProfile.new(), ScoringModifier.new(), 158.0)
	_assert(bd.drops_score == 500 and bd.chains_score == 1170 and bd.setpieces_score == 500 and bd.finale_score == 500, "ScoreMath baseline matches 500 + 1170 + 500 + 500")
	_assert(bd.total_score == 2670 and bd.crowns == 2 and bd.time_bonus == 0, "ScoreMath baseline totals 2670 = 2 crowns with 0 negative time bonus")

	# Under par time bonus (+5/s) + 3-crown threshold (4000)
	var mod := ScoringModifier.new()
	mod.score_multiplier = 1.5
	var bd_fast := ScoreMath.compute(events, ScoringProfile.new(), mod, 140.0)
	_assert(bd_fast.time_bonus == 50 and bd_fast.total_score == 4055 and bd_fast.crowns == 3, "ScoreMath applies multiplier + under-par time bonus for 3 crowns")


func _test_save_codec_and_migrations() -> void:
	var sm: Node = root.get_node_or_null("SaveManager")
	if sm == null:
		return
	var orig: Dictionary = (sm.get("data") as Dictionary).duplicate(true)

	# LR1 save code round-trip
	var code: String = String(sm.call("export_save_code"))
	_assert(code.begins_with("LR1.") and code.split(".").size() == 3, "SaveCodec produces valid LR1.<code>.<hash> save code")
	var dec_ok: Dictionary = SaveCodec.decode_save_code(code)
	_assert(bool(dec_ok.get("ok", false)), "SaveCodec decodes and verifies LR1 save code cleanly")
	var dec_bad: Dictionary = SaveCodec.decode_save_code(code + "deadbeef")
	_assert(not bool(dec_bad.get("ok", true)), "SaveCodec rejects tampered LR1 save code")
	var dec_prefix: Dictionary = SaveCodec.decode_save_code("BAD.abc.12345678")
	_assert(not bool(dec_prefix.get("ok", true)), "SaveCodec rejects invalid save code prefix")

	# v1 -> v3 migration & future schema refusal
	var v1_raw: Dictionary = {"version": 1, "worlds": {"world_01_sunlit_town": {"unlocked": true, "best_stars": 2, "best_score": 2670, "best_time": 158.0}}, "settings": {"ui_scale": 1.15}}
	var mig_v1: Dictionary = SaveMigrations.migrate(v1_raw)
	_assert(bool(mig_v1.get("ok", false)) and int(mig_v1.get("schema_version", 0)) == 3, "SaveMigrations upgrades v1 -> v3 cleanly")
	var future_raw: Dictionary = {"schema_version": 99, "checksum": "00", "payload": {}}
	var mig_future: Dictionary = SaveMigrations.migrate(future_raw)
	_assert(not bool(mig_future.get("ok", true)) and String(mig_future.get("status", "")) == "future_schema", "SaveMigrations refuses unknown future schema")

	sm.set("data", orig)


func _test_pond_basin_and_slots() -> void:
	var pond_c := Vector3(-23.5, 0.25, 23.8)
	var clamped: Vector3 = PondBasin.clamp_world_point(pond_c + Vector3(10.0, 3.0, 0.0), pond_c, 3.65, 2.55, pond_c.y)
	var e_factor: float = sqrt(pow((clamped.x - pond_c.x) / 3.65, 2.0) + pow((clamped.z - pond_c.z) / 2.55, 2.0))
	_assert(e_factor <= 0.9201 and clamped.y <= pond_c.y + 0.3501, "PondBasin clamps fish inside <= 0.92 ellipse and <= water_y + 0.35")

	StandingSlotRegistry.ensure_initialized()
	_assert(not StandingSlotRegistry.register_slot("bad_pond_slot", Vector3(-23.5, 0.2, 23.8), Vector3.FORWARD, "park"), "StandingSlotRegistry rejects slot inside pond ellipse + 0.45 m")


func _finish() -> void:
	if _failures.is_empty():
		print("=== ALL UNIT TESTS PASSED ===")
		quit(0)
	else:
		printerr("=== UNIT TESTS FAILED (%d) ===" % _failures.size())
		quit(1)
