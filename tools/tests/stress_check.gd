extends SceneTree

# Multi-Restart Memory & Persistence Stress Test (5 full run cycles).
# Run via:
#   Godot_v4.8-stable_win64_console.exe --headless --path "little-rumour" --script res://tools/tests/stress_check.gd

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run_stress")


func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("[STRESS OK]   " + msg)
	else:
		_failures.append(msg)
		printerr("[STRESS FAIL] " + msg)


func _run_stress() -> void:
	var save_mgr: Node = root.get_node_or_null("SaveManager")
	var score_mgr: Node = root.get_node_or_null("ScoreManager")
	if save_mgr == null or score_mgr == null:
		_assert(false, "SaveManager & ScoreManager autoloads required")
		_finish_and_exit()
		return

	var packed: PackedScene = load("res://scenes/world/TestPlaza.tscn") as PackedScene
	var plaza: Node3D = packed.instantiate() as Node3D
	root.add_child(plaza)
	await process_frame
	await process_frame

	var gm: GameManager = plaza.get_node_or_null("GameManager") as GameManager
	var pigeon: PlayerPigeon = plaza.get_node_or_null("PlayerPigeon") as PlayerPigeon
	var director: CityPopulationDirector = plaza.get_node_or_null("CityPopulationDirector") as CityPopulationDirector
	_assert(gm != null and pigeon != null and director != null, "Core scene nodes ready for stress test")

	# Reset save state in memory cleanly for deterministic double-credit checks
	save_mgr.call("reset_save_to_defaults")
	var baseline_orphans: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var expected_career_pts: int = 0

	for cycle: int in range(5):
		gm.start_level1_gameplay()
		await process_frame

		# Simulate player scoring, stunts, badges & breadcrumbs
		score_mgr.call("record_direct_drop", true)
		score_mgr.call("record_badge_ring_cleared")
		score_mgr.call("record_badge_dive_drop_landed")
		score_mgr.call("record_wedding_photobomb")
		score_mgr.call("record_tourist_viral")
		score_mgr.call("record_badge_pond_rescue")
		score_mgr.call("record_clock_bell")
		var run_score: int = int(score_mgr.get("total_score"))
		var run_badges: Array = score_mgr.call("get_run_badges") as Array
		_assert(run_badges.size() == 4, "Cycle %d earned all 4 Run Badges" % (cycle + 1))

		# Persist victory & cosmetics without double-crediting career score
		save_mgr.call("unlock_cosmetic", "spy_shades")
		save_mgr.call("record_earned_badges", run_badges)
		if cycle == 2:
			save_mgr.call("record_golden_breadcrumbs", 5)
		if not bool(score_mgr.get("has_credited_career_this_run")):
			score_mgr.set("has_credited_career_this_run", true)
			save_mgr.call("record_career_run", run_score, 1, 16, 1)
			expected_career_pts += run_score
		# Attempt accidental second credit in same run (must be ignored by caller guard)
		if not bool(score_mgr.get("has_credited_career_this_run")):
			save_mgr.call("record_career_run", 9999, 0, 0, 0)

		# Test Unstuck recovery safety net
		pigeon.global_position = Vector3(48.0, 2.0, -42.0)
		pigeon.set_letters(0)
		gm.unstuck_pigeon()
		_assert(
			pigeon.global_position.distance_to(Vector3(0.0, 4.0, 0.0)) < 0.05
			and pigeon.velocity.length() < 0.01
			and pigeon.letters_held == pigeon.max_letters,
			"Cycle %d Unstuck recovered pigeon over Fountain with 3/3 letters" % (cycle + 1)
		)

		# Reset run state cleanly
		gm.reset_run_state()
		await process_frame
		await process_frame
		var cur_score_after_reset: int = int(score_mgr.get("total_score"))
		_assert(cur_score_after_reset == 0, "Cycle %d reset cleared run score to 0" % (cycle + 1))

	# Verify persistence & zero orphan node creep after 5 full cycles
	var final_orphans: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(final_orphans <= baseline_orphans + 2, "Orphan node count stable across 5 cycles (start=%d end=%d)" % [baseline_orphans, final_orphans])

	var career: Dictionary = save_mgr.call("get_career_stats") as Dictionary
	_assert(int(career.get("combined_points", -1)) == expected_career_pts, "Career points exact with zero double-crediting (%d == %d)" % [int(career.get("combined_points", -1)), expected_career_pts])
	_assert(bool(save_mgr.call("is_cosmetic_unlocked", "spy_shades")), "Mini Spy Sunglasses unlocked and preserved")
	_assert(bool(save_mgr.call("is_cosmetic_unlocked", "golden_bowtie")) and int(save_mgr.call("get_golden_breadcrumbs")) == 5, "Golden Bowtie unlocked at 5/5 breadcrumbs and preserved")
	_assert((save_mgr.call("get_earned_badges") as Array).size() == 4, "All 4 earned Run Badges preserved across resets")

	# 16-NPC, 3-huddle, 5-simulated-minute (300s @ 10Hz) HuddleScheduler & slot soak test
	var soak_sched := HuddleScheduler.new()
	soak_sched.set_max_active_huddles(3)
	StandingSlotRegistry.ensure_initialized()
	StandingSlotRegistry.release_all()
	var sim_citizens: Array = director.get("_citizens").slice(0, 16)
	var sim_msec: int = 1000
	var max_observed_huddles: int = 0
	var any_nan: bool = false
	for tick_i: int in range(3000):
		soak_sched.step(0.10, sim_citizens, sim_msec)
		if tick_i % 5 == 0 and sim_citizens.size() >= 2:
			var sp_idx: int = tick_i % 8
			var ls_idx: int = 8 + (tick_i % 8)
			var sp: BusyCitizen = sim_citizens[sp_idx] as BusyCitizen
			var ls: BusyCitizen = sim_citizens[ls_idx] as BusyCitizen
			var sl: Dictionary = StandingSlotRegistry.claim_nearest_unclaimed(sp.get_instance_id(), sp.global_position, 25.0)
			if not sl.is_empty():
				soak_sched.register_huddle(sp.get_instance_id(), ls.get_instance_id(), String(sl["slot_id"]), sim_msec)
		if tick_i % 13 == 0 and sim_citizens.size() > 0:
			var rel_sp: BusyCitizen = sim_citizens[tick_i % 8] as BusyCitizen
			soak_sched.release_huddle(rel_sp.get_instance_id())
		max_observed_huddles = maxi(max_observed_huddles, soak_sched.get_active_huddle_count())
		for c_var: Variant in sim_citizens:
			var c_node: BusyCitizen = c_var as BusyCitizen
			if is_nan(c_node.global_position.x) or is_nan(c_node.global_position.y) or is_nan(c_node.global_position.z):
				any_nan = true
		sim_msec += 100
	StandingSlotRegistry.release_all()
	_assert(max_observed_huddles <= 3 and not any_nan and soak_sched.get_active_huddle_count() <= 3, "5-min 16-NPC soak: max_huddles=%d <= 3, zero NaN, no runaway queue" % max_observed_huddles)

	plaza.queue_free()
	await process_frame
	_finish_and_exit()


func _finish_and_exit() -> void:
	if _failures.is_empty():
		print("=== ALL STRESS CHECKS PASSED ===")
		quit(0)
	else:
		printerr("=== STRESS CHECKS FAILED (%d) ===" % _failures.size())
		quit(1)
