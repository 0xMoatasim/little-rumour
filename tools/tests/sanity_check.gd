extends SceneTree

# Automated headless sanity check for "Little Rumour" (Godot 4.8).
# Run via: Godot_v4.8-stable_win64_console.exe --headless --path "little-rumour" --script res://tools/tests/sanity_check.gd

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append("FAIL: " + msg)
		printerr("[SANITY FAIL] " + msg)
	else:
		print("[SANITY OK]   " + msg)


func _init() -> void:
	call_deferred("_run_all_checks")


func _run_all_checks() -> void:
	await process_frame
	await process_frame

	# 1) Autoloads check
	var ge: Node = root.get_node_or_null("GameEvents")
	var sm_save: Node = root.get_node_or_null("SaveManager")
	var am: Node = root.get_node_or_null("AudioManager")
	var sm_score: Node = root.get_node_or_null("ScoreManager")
	_assert(ge != null, "Autoload GameEvents exists")
	_assert(sm_save != null, "Autoload SaveManager exists")
	_assert(am != null, "Autoload AudioManager exists")
	_assert(sm_score != null, "Autoload ScoreManager exists")

	# Load main TestPlaza scene
	var packed: PackedScene = load("res://scenes/world/TestPlaza.tscn") as PackedScene
	_assert(packed != null, "TestPlaza.tscn loads cleanly")
	if packed == null:
		_finish_and_exit()
		return

	var plaza: Node = packed.instantiate()
	_assert(plaza != null, "TestPlaza.tscn instantiates cleanly")
	root.add_child(plaza)
	await process_frame
	await physics_frame
	await process_frame

	var gm: GameManager = plaza.get_node_or_null("GameManager") as GameManager
	var pigeon: PlayerPigeon = plaza.get_node_or_null("PlayerPigeon") as PlayerPigeon
	var cam_rig: HeroCameraRig = plaza.get_node_or_null("HeroCameraRig") as HeroCameraRig
	var director: CityPopulationDirector = plaza.get_node_or_null("CityPopulationDirector") as CityPopulationDirector
	var hud: ObjectiveHUD = plaza.get_node_or_null("ObjectiveHUD") as ObjectiveHUD
	var ledger: ScoringGuideOverlay = plaza.get_node_or_null("ScoringGuideOverlay") as ScoringGuideOverlay
	var hero_intro: HeroIntroCinematic = plaza.get_node_or_null("HeroIntroCinematic") as HeroIntroCinematic

	_assert(gm != null, "Scene GameManager present")
	_assert(pigeon != null, "Scene PlayerPigeon present")
	_assert(cam_rig != null, "Scene HeroCameraRig present")
	_assert(director != null, "Scene CityPopulationDirector present")
	_assert(hud != null, "Scene ObjectiveHUD present")
	_assert(ledger != null, "Scene ScoringGuideOverlay present")
	_assert(hero_intro != null, "Scene HeroIntroCinematic present")

	# 2) Single Camera3D & WorldEnvironment in TestPlaza (excluding standalone TitleStage) & Zero Legacy Nodes
	var ts_skip: Node = plaza.get_node_or_null("TitleStage")
	var cams_all: Array[Node] = _find_by_class(plaza, "Camera3D")
	var cams: Array[Node] = []
	for c: Node in cams_all:
		if ts_skip == null or not ts_skip.is_ancestor_of(c):
			cams.append(c)
	var envs_all: Array[Node] = _find_by_class(plaza, "WorldEnvironment")
	var envs: Array[Node] = []
	for e: Node in envs_all:
		if ts_skip == null or not ts_skip.is_ancestor_of(e):
			envs.append(e)
	var spring_arm: SpringArm3D = cam_rig.get_node_or_null("CameraPivot/SpringArm3D") as SpringArm3D if cam_rig != null else null
	_assert(cams.size() == 1, "Single Camera3D in TestPlaza (found %d)" % cams.size())
	_assert(envs.size() == 1, "Single WorldEnvironment in TestPlaza (found %d)" % envs.size())
	_assert(spring_arm != null and spring_arm.collision_mask == 2, "SpringArm3D uses dedicated camera_blocking layer 2 (mask=%d)" % (spring_arm.collision_mask if spring_arm != null else -1))
	_assert(plaza.get_node_or_null("IntroSequenceDirector") == null, "Legacy IntroSequenceDirector removed")
	_assert(plaza.get_node_or_null("StarterNpcPair") == null, "Legacy StarterNpcPair clones removed")

	# 3) All .glb models in res://assets/models/ load cleanly
	var glb_count: int = 0
	var da: DirAccess = DirAccess.open("res://assets/models")
	if da != null:
		da.list_dir_begin()
		var fname: String = da.get_next()
		while not fname.is_empty():
			if not da.current_is_dir() and fname.to_lower().ends_with(".glb"):
				var glb_res: Resource = ResourceLoader.load("res://assets/models/" + fname)
				_assert(glb_res != null, "GLB model loads: " + fname)
				glb_count += 1
			fname = da.get_next()
		da.list_dir_end()
	_assert(glb_count >= 1, "Found %d .glb models in res://assets/models/" % glb_count)

	# 3b) All 4 new Blender characters in res://assets/models/characters/ load cleanly
	for ch_name: String in ["citizen_tourist.glb", "citizen_journalist.glb", "citizen_grandma.glb", "citizen_waiter.glb"]:
		var ch_res: Resource = ResourceLoader.load("res://assets/models/characters/" + ch_name)
		_assert(ch_res != null, "New Blender character loads: " + ch_name)

	# 3c) All 13 Blender props & fish in res://assets/models/props/ load cleanly
	for pr_name: String in [
		"officer_comedy_stick.glb", "officer_brass_whistle.glb", "pond_koi_fish.glb", "pond_goldfish.glb",
		"japanese_koi_kohaku.glb", "japanese_koi_orange.glb", "japanese_koi_gold.glb",
		"crooked_town_signpost.glb", "pigeon_wanted_poster_board.glb", "wobbly_birdhouse.glb",
		"spilled_flowerpot.glb", "rooster_weathervane.glb", "delivery_cart_props.glb",
		"investigation_corkboard.glb", "brass_binoculars.glb"
	]:
		var pr_res: Resource = ResourceLoader.load("res://assets/models/props/" + pr_name)
		_assert(pr_res != null, "Blender prop/fish GLB loads: " + pr_name)

	# 3d) Living Koi Pond (12 Japanese Koi) & Fountain (4 Goldfish) + TownCar Path3D
	var decor_node: PlazaDecor = plaza.get_node_or_null("Environment/TownDecor") as PlazaDecor
	_assert(decor_node != null and decor_node.get_pond_fish_count() == 12, "Koi Pond stocked with 12 animated Japanese koi (%d)" % (decor_node.get_pond_fish_count() if decor_node != null else 0))
	_assert(decor_node != null and decor_node.get_fountain_fish_count() == 4, "Central Fountain stocked with 4 goldfish (%d)" % (decor_node.get_fountain_fish_count() if decor_node != null else 0))
	var town_car: TownCar = decor_node.get_node_or_null("TownCar") as TownCar if decor_node != null else null
	var car_path: Path3D = decor_node.get_node_or_null("TownCarRoadwayPath3D") as Path3D if decor_node != null else null
	_assert(town_car != null and car_path != null and car_path.curve != null and car_path.curve.point_count >= 4, "TownCar & closed TownCarRoadwayPath3D initialized cleanly")

	# 3e) StandingSlotRegistry min spacing >= 1.45m
	StandingSlotRegistry.ensure_initialized()
	_assert(StandingSlotRegistry.get_min_slot_spacing() >= 1.45, "StandingSlotRegistry min spacing >= 1.45m (%.2fm)" % StandingSlotRegistry.get_min_slot_spacing())

	# 4) 28 registered BusyCitizens, min_dist >= 1.2m, over walkable Layer 1 ground, clear of lamps >= 0.75m
	var citizens: Array = director.get("_citizens") if director != null else []
	_assert(citizens.size() == 28, "Exactly 28 registered BusyCitizens (found %d)" % citizens.size())
	_assert(director != null and director.get_total_citizen_count() == 28, "Director total citizen count == 28")

	var lamp_clear_ok: bool = true
	for c_var: Variant in citizens:
		var c: BusyCitizen = c_var as BusyCitizen
		if ObstacleRegistry.min_clearance_from_kinds(c.global_position, PackedStringArray(["lamp"])) < 0.75:
			lamp_clear_ok = false
	_assert(lamp_clear_ok, "All citizens spawn >= 0.75m clear of registered streetlamps")

	var env_node: Node = plaza.get_node_or_null("Environment")
	var pf_node: CityPathfinding = env_node.get_node_or_null("CityPathfinding") as CityPathfinding if env_node != null else null
	_assert(pf_node != null and pf_node.nav_region != null, "CityPathfinding & NavigationRegion3D initialized")

	var min_dist: float = 9999.0
	var min_pair: String = ""
	for i: int in range(citizens.size()):
		var ci: BusyCitizen = citizens[i] as BusyCitizen
		for j: int in range(i + 1, citizens.size()):
			var cj: BusyCitizen = citizens[j] as BusyCitizen
			var d: float = Vector2(ci.global_position.x - cj.global_position.x, ci.global_position.z - cj.global_position.z).length()
			if d < min_dist:
				min_dist = d
				min_pair = "%s <-> %s" % [ci.name, cj.name]
	_assert(min_dist >= 1.15, "All citizens separated >= 1.15m (min=%.2fm: %s)" % [min_dist, min_pair])

	var space_state: PhysicsDirectSpaceState3D = (plaza as Node3D).get_world_3d().direct_space_state
	var ground_hits: int = 0
	for c_var: Variant in citizens:
		var c: BusyCitizen = c_var as BusyCitizen
		var from_p: Vector3 = c.global_position + Vector3(0.0, 2.0, 0.0)
		var to_p: Vector3 = c.global_position + Vector3(0.0, -3.5, 0.0)
		var q := PhysicsRayQueryParameters3D.create(from_p, to_p, 1)
		var res: Dictionary = space_state.intersect_ray(q)
		if not res.is_empty():
			ground_hits += 1
	_assert(ground_hits == citizens.size(), "All citizens stand over Layer 1 solid ground (%d/%d)" % [ground_hits, citizens.size()])

	# 5) SaveManager JSON corruption recovery
	var orig_data: Dictionary = (sm_save.get("data") as Dictionary).duplicate(true)
	var recovered_ok: bool = bool(sm_save.call("load_from_json_string", "{bad json"))
	_assert(not recovered_ok, "SaveManager.load_from_json_string rejects malformed JSON gracefully")
	var post_data: Dictionary = sm_save.get("data") as Dictionary
	_assert(post_data.has("settings") and post_data.has("worlds"), "SaveManager restores valid default schema after corruption")
	sm_save.set("data", orig_data)

	# 6) InputMap zero collisions across ui_pause / ui_skip_intro / fly_ascend + dive_boost KEY_SHIFT
	_assert(InputMap.has_action("ui_pause") and InputMap.has_action("ui_skip_intro") and InputMap.has_action("fly_ascend") and InputMap.has_action("dive_boost"), "Core InputMap actions exist")
	var pause_keys := _extract_keycodes("ui_pause")
	var skip_keys := _extract_keycodes("ui_skip_intro")
	var fly_keys := _extract_keycodes("fly_ascend")
	var dive_keys := _extract_keycodes("dive_boost")
	var overlap_ps: bool = _sets_overlap(pause_keys, skip_keys)
	var overlap_sf: bool = _sets_overlap(skip_keys, fly_keys)
	var overlap_pf: bool = _sets_overlap(pause_keys, fly_keys)
	_assert(not overlap_ps and not overlap_sf and not overlap_pf and KEY_SHIFT in dive_keys, "Zero key collision across ui_pause/ui_skip_intro/fly_ascend & KEY_SHIFT bound to dive_boost")

	# 7) reset_run_state() hygiene
	if gm != null:
		gm.start_level1_gameplay()
		await process_frame
		# Mutate a citizen, StandingSlotRegistry reservation & score intentionally, then reset
		if citizens.size() >= 2:
			var c0: BusyCitizen = citizens[0] as BusyCitizen
			c0.reserved_by_id = 99999
			c0.catch_rumor(true, false)
		StandingSlotRegistry.claim_nearest_unclaimed(99999, Vector3.ZERO, 50.0)
		Engine.time_scale = 0.25
		gm.reset_run_state()
		await process_frame

		var any_reserved: bool = false
		for c_var: Variant in citizens:
			if (c_var as BusyCitizen).reserved_by_id != -1:
				any_reserved = true
		_assert(director.infected_count == 0, "reset_run_state clears infected_count to 0 (got %d)" % director.infected_count)
		_assert(int(sm_score.get("total_score")) == 0, "reset_run_state clears ScoreManager.total_score to 0")
		_assert(pigeon.letters_held == 3, "reset_run_state restores pigeon.letters_held to 3 (got %d)" % pigeon.letters_held)
		_assert(is_equal_approx(Engine.time_scale, 1.0), "reset_run_state restores Engine.time_scale == 1.0")
		var any_slot_held: bool = false
		for sl: Dictionary in StandingSlotRegistry.get_all_slots():
			if int(sl["claimed_by_npc_id"]) != -1:
				any_slot_held = true
		_assert(not any_reserved and not any_slot_held, "reset_run_state clears all citizen & StandingSlotRegistry reservations to -1")

		# 8) ScoringGuideOverlay hidden during TITLE & HERO_INTRO & ControlsMiniDemo + Arc/Reticle checks
		gm.enter_title_screen()
		await process_frame
		_assert(not ledger.visible, "ScoringGuideOverlay stays hidden on TITLE")
		gm.start_hero_intro(false)
		await process_frame
		_assert(not ledger.visible, "ScoringGuideOverlay stays hidden during HERO_INTRO")
		gm.start_level1_gameplay()
		await process_frame
		var arc_dots: Variant = pigeon.get("_arc_dots")
		var ret_dots: Variant = pigeon.get("_reticle_dots")
		var mini_demo: ControlsMiniDemo = hud.get_node_or_null("GameplayHUDRoot/ControlsMiniDemo") as ControlsMiniDemo
		var gameplay_root: Control = hud.get_node_or_null("GameplayHUDRoot") as Control
		_assert(arc_dots is Array and (arc_dots as Array).size() == 10, "PlayerPigeon parabolic trajectory arc initialized (10 beads)")
		_assert(ret_dots is Array and (ret_dots as Array).size() == 16, "PlayerPigeon conforming surface reticle ring initialized (16 beads)")
		_assert(gameplay_root != null and gameplay_root.visible, "GameplayHUDRoot visible during PLAYING")
		_assert(mini_demo != null and mini_demo.visible, "ControlsMiniDemo visible on gameplay start")
		if mini_demo != null:
			var tiles_ok: bool = true
			for tk: String in ["move", "fly", "dive", "hover", "drop", "swoop", "chirp"]:
				if not mini_demo._tiles.has(tk):
					tiles_ok = false
			mini_demo.notify_action("move")
			mini_demo.notify_action("dive")
			var prog_lbl: Label = mini_demo.get_node_or_null("Card/Margin/VBox/TopRow/ProgressPill/Txt") as Label
			var skip_all_btn: Button = mini_demo.get_node_or_null("Card/Margin/VBox/TopRow/SkipBtn") as Button
			_assert(tiles_ok and prog_lbl != null and prog_lbl.text == "2 / 7" and skip_all_btn is SkipHeroButton, "ControlsMiniDemo has 7 mechanic tiles, 2/7 live counter & SkipHeroButton")
			mini_demo.reset_learned()

		# 9) THE PIGEON LEDGER 4-tab separation (Zero 'Mayor' in Universal Rules)
		ledger.show_guide("universal", false)
		await process_frame
		var uni_grid: Node = ledger.get_node_or_null("Center/LedgerCard/Margin/VBox/ContentBox/PageUniversal/Grid")
		var uni_has_mayor: bool = false
		if uni_grid != null:
			for card: Node in uni_grid.get_children():
				for lbl: Node in _find_by_class(card, "Label"):
					if String((lbl as Label).text).to_lower().find("mayor") >= 0:
						uni_has_mayor = true
		_assert(not uni_has_mayor, "THE PIGEON LEDGER Universal Rules contains zero destination-specific 'Mayor' text")
		ledger.hide_guide(false)

		# 10) WorldRegistry Order + DestinationsOverlay Coming Soon cards strictly disabled & unclickable
		var worlds: Array[Dictionary] = WorldRegistry.get_all_worlds()
		var order_ok: bool = (
			worlds.size() == 5
			and String(worlds[0]["title"]) == "Sunlit Old Town" and not bool(worlds[0]["coming_soon"])
			and String(worlds[1]["title"]) == "Skyline Airport" and not bool(worlds[1]["coming_soon"])
			and String(worlds[2]["title"]) == "Swiss Alpine Village" and not bool(worlds[2]["coming_soon"])
			and String(worlds[3]["title"]) == "Harbor Night Market" and not bool(worlds[3]["coming_soon"])
			and String(worlds[4]["title"]) == "Grand Sky Station" and bool(worlds[4]["coming_soon"])
		)
		_assert(order_ok, "WorldRegistry order matches 1.Sunlit Old Town -> 2.Skyline Airport -> 3.Swiss Alpine Village -> 4.Harbor Night Market -> 5.Grand Sky Station")

		var dest_ov: DestinationsOverlay = plaza.get_node_or_null("DestinationsOverlay") as DestinationsOverlay
		_assert(dest_ov != null, "DestinationsOverlay present in scene")
		if dest_ov != null:
			dest_ov.show_overlay()
			await process_frame
			var cs_ok: bool = true
			for lock_id: String in ["world_05_sky_station"]:
				var cs_btn: Button = dest_ov.find_child("ComingSoonBtn_" + lock_id, true, false) as Button
				if cs_btn == null or not cs_btn.disabled or cs_btn.mouse_filter != Control.MOUSE_FILTER_IGNORE:
					cs_ok = false
			_assert(cs_ok, "Only Coming Soon Destination card (Grand Sky Station) is disabled & unclickable; Levels 1-4 are open!")
			dest_ov.hide_overlay(false)

		# 11) Officer pursuit never arrests/ends run + VisionRadar3D wall occlusion + whistle cooldown
		var obs_dummy := Node3D.new()
		obs_dummy.position = Vector3(0.0, 0.0, 0.0)
		plaza.add_child(obs_dummy)
		var open_los: bool = VisionRadar3D.can_see_target(obs_dummy, Vector3(0.0, 0.5, -5.0), 10.5, 100.0)
		var wall_body := StaticBody3D.new()
		wall_body.collision_layer = 1
		var wall_shape := CollisionShape3D.new()
		var box_s := BoxShape3D.new()
		box_s.size = Vector3(4.0, 4.0, 0.6)
		wall_shape.shape = box_s
		wall_body.add_child(wall_shape)
		wall_body.position = Vector3(0.0, 1.0, -2.5)
		plaza.add_child(wall_body)
		await physics_frame
		var blocked_los: bool = VisionRadar3D.can_see_target(obs_dummy, Vector3(0.0, 0.5, -5.0), 10.5, 100.0)
		_assert(open_los and not blocked_los, "VisionRadar3D sees unobstructed target and blocks LOS through Layer 1 wall")
		wall_body.queue_free()
		obs_dummy.queue_free()

		var officers: Array = director.get("_officers")
		if officers.size() > 0:
			var off0: BusyCitizen = officers[0] as BusyCitizen
			BusyCitizen.global_whistle_cooldown_msec = -10000
			var front_target: Vector3 = off0.global_position - off0.global_transform.basis.z * 4.0 + Vector3(0.0, 0.5, 0.0)
			off0.start_officer_pursuit(front_target)
			_assert(off0.is_pursuing_player and BusyCitizen.global_whistle_cooldown_msec > 0, "Officer pursuit activates & arms global whistle cooldown")
			off0.officer_tripped_on_player.emit(off0)
			_assert(gm.current_state == GameManager.GameState.PLAYING, "Officer trip keeps GameManager in PLAYING (never arrests)")

		# 13) ScoreManager accounting invariant & StoryTwist non-repeat rotation
		sm_score.call("reset_run")
		sm_score.call("record_direct_drop", true)
		sm_score.call("record_huddle_confirmed")
		sm_score.call("record_clock_bell")
		var bd: Dictionary = sm_score.call("get_breakdown") as Dictionary
		var d_pts: int = int(bd.get("drops_score", 0))
		var p_cnt: int = int(bd.get("perfect_drops_count", 0))
		var sum_pts: int = d_pts + int(bd.get("chains_score", 0)) + int(bd.get("setpieces_score", 0)) + int(bd.get("finale_score", 0))
		_assert(d_pts >= p_cnt * 250 and int(bd.get("total_score", -1)) == sum_pts, "ScoreManager invariant holds (Drops>=Perfect*250 & TOTAL==sum)")
		sm_score.call("reset_run")

		var tw_a: int = int(sm_save.call("pick_next_story_twist"))
		var tw_b: int = int(sm_save.call("pick_next_story_twist"))
		_assert(tw_a != tw_b, "SaveManager.pick_next_story_twist rotates without immediate repeat (%d -> %d)" % [tw_a, tw_b])

		# 14) VictoryOverlay drawer, Crown Stars, NextLevelBtn, and UPCOMING EDITIONS
		var vic_ov: VictoryOverlay = plaza.get_node_or_null("VictoryOverlay") as VictoryOverlay
		_assert(vic_ov != null, "VictoryOverlay present in scene")
		if vic_ov != null:
			vic_ov.show_daily_crumb({
				"stars": 2,
				"story_twist": 1,
				"new_best": true,
				"peak_panic": 100,
				"max_chain": 3,
				"set_pieces": 2,
				"clear_time": 95.0,
				"style_bonus": true,
				"perfect_drops": 2,
				"pigeon_title": "SNIPER COURIER",
				"total_score": 1950,
				"drops_score": 700,
				"chains_score": 450,
				"setpieces_score": 500,
				"finale_score": 300,
				"best_score": 1950,
			})
			await process_frame
			var next_btn: Button = vic_ov.find_child("NextLevelBtn", true, false) as Button
			var l2_card: Control = vic_ov.find_child("Level2Card", true, false) as Control
			var l2_kicker: Label = vic_ov.find_child("Kicker", true, false) as Label
			var star0: TextureRect = vic_ov.find_child("Star0", true, false) as TextureRect
			var cue_lbl: Label = vic_ov.find_child("NextStarCue", true, false) as Label
			var story_row: Control = vic_ov.find_child("StoryRow", true, false) as Control
			_assert(next_btn != null and l2_card != null and l2_card.mouse_filter == Control.MOUSE_FILTER_IGNORE, "VictoryOverlay has NextLevelBtn & unclickable UPCOMING EDITIONS")
			_assert(l2_kicker != null and l2_kicker.text.find("GRAND SKY STATION") >= 0, "VictoryOverlay UPCOMING EDITIONS pulled dynamically from WorldRegistry")
			_assert(star0 != null and star0.texture != null and star0.texture.resource_path.ends_with("icon_crown.svg"), "VictoryOverlay uses icon_crown.svg for Crown Stars")
			_assert(cue_lbl != null and cue_lbl.visible and story_row != null and not story_row.visible, "VictoryOverlay starts docked (StoryRow collapsed) & shows 3-Crown Cue when <3 stars")
			vic_ov._toggle_expanded()
			_assert(story_row.visible, "VictoryOverlay Expand Newspaper shows StoryRow & UPCOMING EDITIONS")
			vic_ov.hide_overlay()

		# 15) AudioManager Selectable Jukebox + Voice Pool (<= 10) + Expressive Babbles
		var tracks: Array = am.call("get_available_music_tracks") as Array
		am.call("set_music_track", "sneaky_spy", false)
		var active_tid: String = String(am.call("get_current_music_track_id"))
		am.call("play_voice_babble", "pigeon")
		am.call("play_voice_babble", "pigeon_victory")
		am.call("play_voice_babble", "citizen_drop")
		am.call("play_voice_babble", "citizen_huddle")
		am.call("play_voice_babble", "citizen_slip")
		am.call("play_voice_babble", "citizen_rescue")
		am.call("play_voice_babble", "mayor_calm")
		am.call("play_voice_babble", "mayor_exposed")
		am.call("play_voice_babble", "mayor_pond")
		am.call("play_voice_babble", "officer_hey")
		am.call("play_voice_babble", "officer_oof")
		am.call("set_music_track", "cafe_mischief", false)
		var vpool: int = int(am.call("get_voice_pool_size"))
		_assert(tracks.size() >= 5 and active_tid == "sneaky_spy" and vpool > 0 and vpool <= 10, "AudioManager Jukebox (%d tracks) & Voice Pool (%d <= 10) valid" % [tracks.size(), vpool])

		# 16) InputManager & HapticsManager Controller Bindings + Clean Reset/Pause Cancel
		var im: Node = root.get_node_or_null("InputManager")
		var hm: Node = root.get_node_or_null("HapticsManager")
		_assert(im != null and hm != null, "Autoloads InputManager & HapticsManager exist")
		var joy_ok: bool = true
		for act: StringName in [&"fly_ascend", &"dive_boost", &"hover_brake", &"action_drop", &"swoop_whisper", &"taunt_chirp", &"ui_pause", &"toggle_points", &"ui_skip_intro"]:
			var has_joy: bool = false
			for ev: InputEvent in InputMap.action_get_events(act):
				if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
					has_joy = true
					break
			if not has_joy:
				joy_ok = false
		_assert(joy_ok, "All core gameplay & menu InputMap actions include Joypad bindings")
		if hm != null:
			hm.call("on_perfect_drop")
			var active_before: bool = bool(hm.call("is_rumble_active"))
			gm.start_level1_gameplay()
			await process_frame
			gm.pause_game()
			var active_after_pause: bool = bool(hm.call("is_rumble_active"))
			_assert(active_before and not active_after_pause, "HapticsManager triggers rumble & clears cleanly on Pause")
			gm.reset_run_state()

		# 17) TitleOverlay Diorama, Spoiler-Free Main Menu & Skip Intro/Demo Buttons
		gm.enter_title_screen()
		await process_frame
		var title_ov: TitleOverlay = plaza.get_node_or_null("TitleOverlay") as TitleOverlay
		var title_bad_txt: bool = false
		if title_ov != null:
			for lbl: Node in _find_by_class(title_ov, "Label"):
				var lt: String = String((lbl as Label).text).to_lower()
				if lt.find("level 1") >= 0 or lt.find("skip first") >= 0 or lt.find("direct drop") >= 0:
					title_bad_txt = true
		_assert(title_ov != null and title_ov.visible and not title_bad_txt, "TitleOverlay visible with zero Level 1 / Skip First / score-table spoilers (vis=%s bad=%s)" % [str(title_ov != null and title_ov.visible), str(title_bad_txt)])
		var ts_root: Node3D = plaza.get_node_or_null("TitleStage") as Node3D
		var env_hidden: bool = false
		var env_check: Node3D = plaza.get_node_or_null("Environment") as Node3D
		if env_check != null:
			env_hidden = not env_check.visible
		_assert(ts_root != null and ts_root.visible and env_hidden, "Standalone TitleStage active on Main Menu & Level 1 hidden (ts=%s ts_vis=%s env_hid=%s)" % [str(ts_root != null), str(ts_root != null and ts_root.visible), str(env_hidden)])

		var h_skip_btn: Button = hero_intro.get_node_or_null("Overlay/SkipButton") as Button
		gm.start_hero_intro(false)
		if not hero_intro.is_playing:
			hero_intro.start_intro()
		for _f: int in range(3):
			await process_frame
		_assert(h_skip_btn != null and h_skip_btn.visible and plaza.get_node_or_null("TitleStage") == null, "HeroIntroCinematic displays SkipButton & cleanly unloads TitleStage (skip=%s play=%s ts=%s el=%.2f)" % [str(h_skip_btn != null and h_skip_btn.visible), str(hero_intro.is_playing), str(plaza.get_node_or_null("TitleStage") != null), float(hero_intro.get("_elapsed"))])
		hero_intro.skip_intro()
		await process_frame

		# 12) Opaque Demo Opening, 01 -> 06 Linear Progression (incl. 03 Dive SHIFT), & Skip Curtain Wipe
		var demo: OnboardingDemoDirector = plaza.get_node_or_null("OnboardingDemoOverlay") as OnboardingDemoDirector
		_assert(demo != null, "OnboardingDemoDirector present in scene")
		if demo != null:
			var backdrop: ColorRect = demo.get_node_or_null("OpaqueStartBackdrop") as ColorRect
			var skip_start: Button = demo.get_node_or_null("OpaqueStartBackdrop/Center/BriefingCard/VBox/ActionRow/SkipStartBtn") as Button
			var skip_live: Button = demo.get_node_or_null("SkipLiveBtn") as Button
			_assert(backdrop != null and is_equal_approx(backdrop.color.a, 1.0) and skip_start != null, "OnboardingDemo has 100% opaque backdrop & SkipStartBtn")
			demo.open_briefing()
			demo.begin_step_01()
			_assert(demo.current_step == OnboardingDemoDirector.Step.STEP_01_MOVE and skip_live != null and skip_live.visible, "Demo starts at Step 01 Move with SkipLiveBtn visible")
			demo._complete_step(0, OnboardingDemoDirector.Step.STEP_02_FLY)
			demo._enter_step(OnboardingDemoDirector.Step.STEP_02_FLY)
			demo._complete_step(1, OnboardingDemoDirector.Step.STEP_03_DIVE)
			demo._enter_step(OnboardingDemoDirector.Step.STEP_03_DIVE)
			_assert(demo.current_step == OnboardingDemoDirector.Step.STEP_03_DIVE, "Demo includes Step 03 Dive [SHIFT]")
			demo._complete_step(2, OnboardingDemoDirector.Step.STEP_04_SWOOP)
			demo._enter_step(OnboardingDemoDirector.Step.STEP_06_CHIRP)
			demo._complete_step(5, OnboardingDemoDirector.Step.COMPLETE_SWEEP)
			_assert(demo.completed_steps[0] and demo.completed_steps[2] and demo.completed_steps[5], "Steps 01, 03 [SHIFT], and 06 marked complete & green")
			var curtain: ColorRect = demo.get_node_or_null("SkipCurtain") as ColorRect
			demo.play_skip_curtain_wipe(func() -> void: pass)
			_assert(curtain != null and curtain.visible and is_equal_approx(curtain.color.a, 1.0) and is_equal_approx(curtain.modulate.a, 1.0), "Skip transition curtain reaches opaque alpha==1.0")
			demo.close_immediate()
			demo.visible = false

		gm.enter_title_screen()

	plaza.queue_free()
	await process_frame

	# 16) Level 2: Skyline Airport Cartridge, 32 non-overlapping NPCs, Carousel Clamp & Radar LOS
	var air_sc: PackedScene = load("res://scenes/levels/SkylineAirport.tscn") as PackedScene
	_assert(air_sc != null, "SkylineAirport.tscn loads cleanly")
	if air_sc != null:
		var air: SkylineAirportLevel = air_sc.instantiate() as SkylineAirportLevel
		root.add_child(air)
		await process_frame
		await process_frame
		var lc_errs: Array[String] = LevelContract.validate_scene(air)
		_assert(lc_errs.is_empty() and air.has_method("get_refill_points") and air.has_method("get_stunt_nodes") and air.has_method("get_perch_spots") and air.has_method("get_finale_anchor") and air.has_method("apply_escalation_stage"), "SkylineAirport implements all LevelContract hooks")
		_assert(air.get_citizen_count() == 32, "SkylineAirport spawns exactly 32 citizens (got %d)" % air.get_citizen_count())
		var pos_list: Array[Vector3] = air.get_citizen_positions()
		var min_d: float = 999.0
		for i: int in range(pos_list.size()):
			for j: int in range(i + 1, pos_list.size()):
				min_d = minf(min_d, pos_list[i].distance_to(pos_list[j]))
		_assert(min_d >= 1.50, "SkylineAirport 32 citizens non-overlapping >= 1.50m (min=%.2fm)" % min_d)
		var out_p: Vector3 = air.clamp_carousel_point(air.get_finale_anchor() + Vector3(25.0, 12.0, -18.0))
		var rx_n: float = (out_p.x - air._carousel_center.x) / SkylineAirportLevel.BELT_RX
		var rz_n: float = (out_p.z - air._carousel_center.z) / SkylineAirportLevel.BELT_RZ
		_assert(sqrt(rx_n * rx_n + rz_n * rz_n) <= 1.001 and out_p.y <= 2.36, "SkylineAirport clamps carousel suitcases strictly on oval belt")
		var wall_blocked: bool = not air.check_officer_los(Vector3(-24.0, 0.0, -28.0), Vector3(-24.0, 0.0, -12.0))
		_assert(wall_blocked, "SkylineAirport Officer radar LOS strictly blocked through Layer 1 wall")
		var vic_sub_txt: String = air._victory_sub.text.to_lower() if air._victory_sub != null else ""
		var vic_cue_txt: String = air._victory_cue.text.to_lower() if air._victory_cue != null else ""
		_assert(vic_sub_txt.find("pond") < 0 and vic_cue_txt.find("pond") < 0 and vic_cue_txt.find("car") < 0, "SkylineAirport victory drawer has zero stale pond/car copy")
		_assert(air.get_intake_confetti_count() <= 24, "SkylineAirport intake fan confetti strictly pooled <= 24 (%d)" % air.get_intake_confetti_count())
		_assert(air.is_skylight_bypass_clear(), "SkylineAirport sliding doors keep open upper skylight bypass")
		_assert(air.get_trolley_handler_forward_dot() > 0.85, "SkylineAirport trolley handler stands behind cart & faces travel direction (dot=%.2f)" % air.get_trolley_handler_forward_dot())
		_assert(air.get_tall_cover_count() >= 3, "SkylineAirport has >= 3 tall Layer 1 stealth suitcases (%d)" % air.get_tall_cover_count())
		air._start_carousel_finale()
		_assert(not air.is_snack_radar_active(), "SkylineAirport start_finale() disables snack radar & rubber-flap riding cleanly")
		air.queue_free()
		await process_frame

	# 17) Verify Auth/Sign-In UI completely removed & Open Access to Levels 1-4
	_assert(root.get_node_or_null("AuthProfileManager") == null, "AuthProfileManager autoload completely removed")
	var w_open_ok: bool = true
	for wi: int in range(4):
		if bool(WorldRegistry.get_all_worlds()[wi]["coming_soon"]):
			w_open_ok = false
	var w5_entry: LevelEntry = WorldRegistry.get_entry("sky_station")
	_assert(w_open_ok and w5_entry != null and w5_entry.coming_soon, "Levels 1-4 open immediately from launch; Level 5 Grand Sky Station locked")

	# 18) Level 3: Swiss Alpine Village Cartridge, LevelContract, Hazards, AI, Finale & Victory Drawer
	var alp_sc: PackedScene = load("res://scenes/levels/SwissAlpineVillage.tscn") as PackedScene
	_assert(alp_sc != null, "SwissAlpineVillage.tscn loads cleanly")
	if alp_sc != null:
		var alp: SwissAlpineLevel = alp_sc.instantiate() as SwissAlpineLevel
		root.add_child(alp)
		await process_frame
		await process_frame
		var alc_errs: Array[String] = LevelContract.validate_scene(alp)
		_assert(alc_errs.is_empty() and alp.has_method("get_refill_points") and alp.has_method("get_stunt_nodes") and alp.has_method("get_perch_spots") and alp.has_method("get_finale_anchor") and alp.has_method("apply_escalation_stage"), "SwissAlpineVillage implements all LevelContract hooks")
		_assert(alp.get_citizen_count() == 36, "SwissAlpineVillage spawns exactly 36 citizens (got %d)" % alp.get_citizen_count())
		var a_pos: Array[Vector3] = alp.get_citizen_positions()
		var a_min_d: float = 999.0
		for i: int in range(a_pos.size()):
			for j: int in range(i + 1, a_pos.size()):
				a_min_d = minf(a_min_d, a_pos[i].distance_to(a_pos[j]))
		_assert(a_min_d >= 1.50, "SwissAlpineVillage 36 citizens non-overlapping >= 1.50m (min=%.2fm)" % a_min_d)
		var a_wall := StaticBody3D.new()
		a_wall.collision_layer = 1
		var a_ws := CollisionShape3D.new()
		var a_box := BoxShape3D.new()
		a_box.size = Vector3(4.0, 4.0, 0.8)
		a_ws.shape = a_box
		a_wall.add_child(a_ws)
		a_wall.position = Vector3(0.0, 4.8, -4.0)
		alp.add_child(a_wall)
		await physics_frame
		_assert(not alp.check_officer_los(Vector3(-4.0, 3.5, -4.0), Vector3(4.0, 3.5, -4.0)), "SwissAlpineVillage Ski Patrol LOS blocked by Layer 1 wall")
		a_wall.queue_free()
		_assert(alp.get_snowball_path_bounded(), "SwissAlpineVillage finale snowball path strictly bounded inside Hot-Spring rim")
		var hs_clamped: Vector3 = alp.clamp_hot_spring_point(alp.get_finale_anchor() + Vector3(20.0, 12.0, -18.0))
		var hs_dist: float = Vector2(hs_clamped.x - alp._hot_spring_center.x, hs_clamped.z - alp._hot_spring_center.z).length()
		_assert(hs_dist <= SwissAlpineLevel.HOT_SPRING_RADIUS + 0.01, "SwissAlpineVillage hot-spring splash strictly clamped inside rock rim")
		var cw_clamped: Vector3 = alp.clamp_cheese_wheel_point(Vector3(50.0, 10.0, 40.0))
		_assert(cw_clamped.x <= 16.0 and cw_clamped.z <= 18.0, "SwissAlpineVillage cheese wheel strictly bounded on ramp")
		_assert(alp.get_chimney_count() == 3 and alp.test_apply_snow_puff_and_chimney_melt(), "SwissAlpineVillage snow_puff applies & insta-melts cleanly on chimney thermal")
		alp.trigger_finale_for_test()
		alp._enter_hot_spring_aftermath()
		_assert(alp.is_finale_active(), "SwissAlpineVillage Hot-Spring Finale activates cleanly")
		_assert(not alp._victory_panel.visible, "SwissAlpineVillage holds live finale for 2.4s before Victory drawer opens")
		alp._step_finale(2.5)
		_assert(alp._victory_panel.visible, "SwissAlpineVillage Victory drawer opens cleanly after 2.4s aftermath hold")
		var a_sub: String = alp._victory_sub.text.to_lower() if alp._victory_sub != null else ""
		var a_cue: String = alp._victory_cue.text.to_lower() if alp._victory_cue != null else ""
		_assert(a_sub.find("hot-spring") >= 0 and a_cue.find("hot-spring") >= 0 and a_sub.find("pond") < 0 and a_cue.find("car") < 0, "SwissAlpineVillage victory drawer uses ALPINE Hot-Spring copy (zero stale pond/car)")
		var a_sum: int = alp._score_drops + alp._score_chains + alp._score_stunts + alp._score_finale
		_assert(alp._score == a_sum, "SwissAlpineVillage ScoreManager breakdown sums cleanly (%d == %d)" % [alp._score, a_sum])
		alp.queue_free()
		await process_frame

	# 19) Level 4: Harbor Night Market Cartridge (Complete), LevelContract, Hazards, AI, Finale & Unlock Chain
	var har_sc: PackedScene = load("res://scenes/levels/HarborNightMarket.tscn") as PackedScene
	_assert(har_sc != null, "HarborNightMarket.tscn loads cleanly")
	if har_sc != null:
		var har: HarborNightMarketLevel = har_sc.instantiate() as HarborNightMarketLevel
		root.add_child(har)
		await process_frame
		await process_frame
		var hlc_errs: Array[String] = LevelContract.validate_scene(har)
		_assert(hlc_errs.is_empty() and har.has_method("get_refill_points") and har.has_method("get_stunt_nodes") and har.has_method("get_perch_spots") and har.has_method("get_finale_anchor") and har.has_method("apply_escalation_stage"), "HarborNightMarket implements all LevelContract hooks")
		_assert(har.get_citizen_count() == 40, "HarborNightMarket spawns exactly 40 citizens (got %d)" % har.get_citizen_count())
		_assert(har.get_omni_light_count() <= 6, "HarborNightMarket caps OmniLight3D <= 6 (got %d)" % har.get_omni_light_count())
		var h_pos: Array[Vector3] = har.get_citizen_positions()
		var h_min_d: float = 999.0
		for i: int in range(h_pos.size()):
			for j: int in range(i + 1, h_pos.size()):
				h_min_d = minf(h_min_d, h_pos[i].distance_to(h_pos[j]))
		_assert(h_min_d >= 1.45, "HarborNightMarket 40 citizens non-overlapping >= 1.45m (min=%.2fm)" % h_min_d)
		var h_wall := StaticBody3D.new()
		h_wall.collision_layer = 1
		var h_ws := CollisionShape3D.new()
		var h_box := BoxShape3D.new()
		h_box.size = Vector3(4.0, 4.0, 0.8)
		h_ws.shape = h_box
		h_wall.add_child(h_ws)
		h_wall.position = Vector3(0.0, 1.5, -6.0)
		har.add_child(h_wall)
		await physics_frame
		_assert(not har.check_officer_los(Vector3(-4.0, 0.1, -6.0), Vector3(4.0, 0.1, -6.0)), "HarborNightMarket Harbor Patrol LOS blocked by Layer 1 wall")
		h_wall.queue_free()
		_assert(har.get_steam_cart_count() == 3 and har.test_steam_fog_and_dive_clear(), "HarborNightMarket 3 steam carts & steam_fog apply/clear cleanly")
		var b_clamped: Vector3 = har.clamp_basin_point(har.get_finale_anchor() + Vector3(30.0, 10.0, -25.0))
		var b_dist: float = Vector2(b_clamped.x - har._basin_center.x, b_clamped.z - har._basin_center.z).length()
		_assert(b_dist <= HarborNightMarketLevel.BASIN_RADIUS + 0.01, "HarborNightMarket Duck Raft strictly bounded inside cove basin")
		har.trigger_finale_for_test()
		har._enter_duck_raft_aftermath()
		_assert(har.is_finale_active(), "HarborNightMarket Duck Raft Finale activates cleanly")
		_assert(not har._victory_panel.visible, "HarborNightMarket holds live finale for 2.4s before Victory drawer opens")
		har._step_finale(2.5)
		_assert(har._victory_panel.visible, "HarborNightMarket Victory drawer opens cleanly after 2.4s aftermath hold")
		var h_sub: String = har._victory_sub.text.to_lower() if har._victory_sub != null else ""
		var h_cue: String = har._victory_cue.text.to_lower() if har._victory_cue != null else ""
		_assert(h_sub.find("duck raft") >= 0 and h_cue.find("harbor") >= 0 and h_sub.find("pond") < 0 and h_cue.find("snow") < 0, "HarborNightMarket victory drawer uses HARBOR Duck-Raft copy (zero stale pond/snow)")
		var h_sum: int = har._score_drops + har._score_chains + har._score_stunts + har._score_finale
		_assert(har._score == h_sum, "HarborNightMarket ScoreManager breakdown sums cleanly (%d == %d)" % [har._score, h_sum])
		_assert(har._preview_modal != null and _node_text_contains(har._preview_modal, "grand sky station"), "HarborNightMarket Next Level modal previews Grand Sky Station — Coming Soon!")
		har.queue_free()
		await process_frame

	# 20) Main Menu exact label check across VictoryOverlay + Level 1-4
	var vic_menu_sc: PackedScene = load("res://scenes/ui/VictoryOverlay.tscn") as PackedScene
	if vic_menu_sc != null:
		var vic_n: Node = vic_menu_sc.instantiate()
		var mb_n: Button = vic_n.find_child("MenuBtn", true, false) as Button
		_assert(mb_n != null and mb_n.text == "Main Menu", "VictoryOverlay MenuBtn reads exact 'Main Menu'")
		vic_n.queue_free()

	# 21) Clean Current-Version Save Purge (no legacy save/profile migration)
	var sm_purge: Node = root.get_node_or_null("SaveManager")
	if sm_purge != null:
		var cur_ver: String = String(sm_purge.get("CURRENT_BUILD_SAVE_VERSION"))
		DirAccess.make_dir_recursive_absolute("user://profiles")
		var pf := FileAccess.open("user://profiles/old.json", FileAccess.WRITE)
		if pf != null:
			pf.store_string("{\"old_user\":true}")
			pf.flush()
			pf.close()
		var sf := FileAccess.open("user://save.json", FileAccess.WRITE)
		if sf != null:
			sf.store_string("{\"legacy_key\":999,\"worlds\":{\"world_01_sunlit_town\":{\"best_score\":9999}}}")
			sf.flush()
			sf.close()
		sm_purge.call("load_data")
		var profiles_gone: bool = not DirAccess.dir_exists_absolute("user://profiles")
		var d_after: Dictionary = sm_purge.get("data") as Dictionary
		var w1_after: Dictionary = (d_after.get("worlds", {}) as Dictionary).get("world_01_sunlit_town", {}) as Dictionary
		var w4_after: Dictionary = (d_after.get("worlds", {}) as Dictionary).get("world_04_harbor_night", {}) as Dictionary
		_assert(
			profiles_gone
			and String(d_after.get("build_save_version", "")) == cur_ver
			and not d_after.has("legacy_key")
			and int(w1_after.get("best_score", -1)) == 0
			and bool(w4_after.get("unlocked", false)),
			"Legacy user://save.json & user://profiles/ purged cleanly to %s with Levels 1-4 open" % cur_ver
		)

	await _verify_wardrobe_hubs_and_atmosphere()
	_finish_and_exit()


func _verify_wardrobe_hubs_and_atmosphere() -> void:
	# Verify all 4 levels have:
	# 1) Unified Policeman with distinct wardrobe outfits across all 4 levels
	# 2) Signature curiosity stall + mid-size centerpiece + >= 4 shoppers
	# 3) Running children (>= 3) that actively displace over time
	# 4) DynamicAtmosphereDirector mood rotation & strict light/exposure/OmniLight caps
	var specs: Array[Dictionary] = [
		{"id": "world_01", "path": "res://scenes/world/TestPlaza.tscn", "stall": "OldTownCurioStall", "center": "BrassBirdOrreryDisplay", "outfit": "old_town_summer_blue"},
		{"id": "world_02", "path": "res://scenes/levels/SkylineAirport.tscn", "stall": "AirportSouvenirBooth", "center": "DisplayJetlinerCenterpiece", "outfit": "airport_highvis_security"},
		{"id": "world_03", "path": "res://scenes/levels/SwissAlpineVillage.tscn", "stall": "AlpineCraftStall", "center": "ChaletSnowGlobeDisplay", "outfit": "alpine_winter_parka"},
		{"id": "world_04", "path": "res://scenes/levels/HarborNightMarket.tscn", "stall": "HarborPearlStore", "center": "MidSizePearlDisplay", "outfit": "harbor_coastal_peacoat"},
	]
	var seen_outfits: Array[String] = []
	for sp: Dictionary in specs:
		var ps: PackedScene = load(str(sp["path"])) as PackedScene
		var inst: Node = ps.instantiate()
		root.add_child(inst)
		for _f: int in range(3):
			await process_frame
		var lid: String = str(sp["id"])
		var stall: Node = inst.find_child(str(sp["stall"]), true, false)
		var center: Node = inst.find_child(str(sp["center"]), true, false)
		_assert(stall != null and center != null, "%s has %s + %s" % [lid, str(sp["stall"]), str(sp["center"])])

		var hub: CuriosityHubDirector = inst.find_child("CuriosityHubDirector", true, false) as CuriosityHubDirector
		_assert(hub != null and hub.get_shopper_count() >= 4, "%s curiosity hub has >= 4 rotating shoppers" % lid)
		if hub != null and hub.get_running_children_count() >= 3:
			var kids: Array[Node3D] = hub.get_children_nodes()
			_assert(kids[0].has_meta("unified_l1_glb") and bool(kids[0].get_meta("unified_l1_glb")), "%s running kids use unified Level 1 GLB rig" % lid)
			var p0: Vector3 = kids[0].position
			for _f2: int in range(12):
				await process_frame
			var moved_v: Vector3 = kids[0].position - p0
			moved_v.y = 0.0
			var moved: float = moved_v.length()
			_assert(moved > 0.08, "%s running children displace actively (moved=%.2fm)" % [lid, moved])
			if moved > 0.01:
				var move_dir: Vector3 = moved_v.normalized()
				var vis_fwd: Vector3 = -kids[0].global_transform.basis.z
				vis_fwd.y = 0.0
				var fwd_dot: float = vis_fwd.normalized().dot(move_dir)
				_assert(fwd_dot > 0.80, "%s moving NPC faces forward (dot=%.2f > 0.80)" % [lid, fwd_dot])

			var mail_guide: PigeonMailGuide = inst.find_child("PigeonMailGuide", true, false) as PigeonMailGuide
			_assert(mail_guide != null and mail_guide.get_refill_post_count() >= 2, "%s has PigeonMailGuide with >= 2 Refill Posts" % lid)
			var pig: Node3D = inst.find_child("PlayerPigeon", true, false) as Node3D
			if lid == "world_01":
				var gm_i: GameManager = inst.get_node_or_null("GameManager") as GameManager
				if gm_i != null:
					gm_i.start_level1_gameplay()
					await process_frame
			if mail_guide != null and pig != null and "letters_held" in pig:
				var orig_p: Vector3 = pig.global_position
				pig.set("cinematic_override_active", false)
				pig.visible = true
				pig.set_meta("pouch_paused", false)
				pig.global_position = Vector3(80.0, 5.0, 80.0)
				pig.set("letters_held", 0)
				await process_frame
				_assert(mail_guide.is_guide_active(), "%s PigeonMailGuide activates golden trail at letters == 0" % lid)
				var all_posts_ok: bool = true
				var posts_arr: Array[Vector3] = mail_guide.get("_posts") as Array[Vector3]
				for post_p: Vector3 in posts_arr:
					mail_guide.set("_refill_cooldown", 0.0)
					pig.set("letters_held", 0)
					pig.global_position = post_p + Vector3(0.0, 2.5, 0.0)
					await physics_frame
					await physics_frame
					await process_frame
					if int(pig.get("letters_held")) != 3 or mail_guide.is_guide_active():
						all_posts_ok = false
				_assert(all_posts_ok and posts_arr.size() >= 2, "%s auto-refills to 3/3 automatically at +2.5m above ALL %d Mail Posts & hides guide" % [lid, posts_arr.size()])
				pig.call("set_letters", 3)
				pig.global_position = orig_p

			var pool: Array = ComicBubble3D.get_short_rumor_pool(lid)
			var brevity_ok: bool = not pool.is_empty()
			for line_v: Variant in pool:
				var s: String = str(line_v)
				if s.length() > 28 or s.split(" ", false).size() > 5:
					brevity_ok = false
			_assert(brevity_ok, "%s short rumor bubble pool <= 28 chars & <= 5 words" % lid)
		else:
			_assert(false, "%s has >= 3 running children" % lid)

		if lid != "world_01":
			var pill: Node = inst.find_child("LevelTwistBannerPill", true, false)
			_assert(pill != null, "%s has dark-navy LevelTwistBannerPill" % lid)
		if lid == "world_03":
			var cheese: Node3D = inst.find_child("GiantCheeseWheelStand", true, false) as Node3D
			_assert(cheese != null and cheese.position.y <= 0.1, "world_03 GiantCheeseWheelStand is grounded (y=%.2f)" % (cheese.position.y if cheese != null else -1.0))

		var atm: DynamicAtmosphereDirector = inst.find_child("DynamicAtmosphereDirector", true, false) as DynamicAtmosphereDirector
		if atm != null:
			var m1: String = atm.get_mood_name()
			var m2: String = atm.cycle_mood()
			_assert(m1 != "" and m2 != "" and m1 != m2, "%s DynamicAtmosphereDirector cycles moods (%s -> %s)" % [lid, m1, m2])
		else:
			_assert(false, "%s has DynamicAtmosphereDirector" % lid)

		var dirs: Array[Node] = _find_by_class_excluding(inst, "DirectionalLight3D", "TitleStage")
		var d_ok: bool = true
		for dn: Node in dirs:
			var dl: DirectionalLight3D = dn as DirectionalLight3D
			if dl.light_energy < 0.54 or dl.light_energy > 0.90:
				d_ok = false
		_assert(d_ok, "%s DirectionalLight3D energy within safe cap" % lid)

		var omnis: Array[Node] = _find_by_class_excluding(inst, "OmniLight3D", "TitleStage")
		var active_omnis: int = 0
		for onode: Node in omnis:
			if (onode as OmniLight3D).visible:
				active_omnis += 1
		_assert(active_omnis <= 6, "%s active OmniLight3D count <= 6 (got %d/%d)" % [lid, active_omnis, omnis.size()])

		# Check unified officer uniform metadata
		var found_outfit: String = ""
		var stack: Array[Node] = [inst]
		while not stack.is_empty():
			var cur: Node = stack.pop_back()
			if cur.has_meta("wardrobe_unified_officer") and bool(cur.get_meta("wardrobe_unified_officer")):
				found_outfit = str(cur.get_meta("wardrobe_outfit"))
				break
			for ch: Node in cur.get_children():
				stack.append(ch)
		_assert(found_outfit == str(sp["outfit"]), "%s unified Policeman outfit == %s (got %s)" % [lid, str(sp["outfit"]), found_outfit])
		if found_outfit != "" and not (found_outfit in seen_outfits):
			seen_outfits.append(found_outfit)

		inst.queue_free()
		await process_frame

	_assert(seen_outfits.size() == 4, "Unified Policeman wears 4 distinct level uniforms (%d/4)" % seen_outfits.size())

	# Audio Verification: SFX bus separation + >= 18 non-empty PCM AudioStreamWAV clips
	var am: Node = root.get_node_or_null("AudioManager")
	_assert(am != null, "AudioManager autoload present for Audio Verification")
	if am != null:
		var prev_track: String = str(am.call("get_current_music_track_id"))
		am.call("set_music_track", "off", false)
		am.call("apply_volume_settings")
		var sfx_idx: int = AudioServer.get_bus_index("SFX")
		_assert(sfx_idx >= 0 and not AudioServer.is_bus_mute(sfx_idx) and AudioServer.get_bus_volume_db(sfx_idx) >= -6.0, "SFX bus exists, unmuted & >= -6 dB even with Music Off")
		am.call("set_music_track", prev_track, false)
		am.call("apply_volume_settings")

		var bank: Dictionary = am.call("get_sfx_bank") as Dictionary
		var valid_clips: int = 0
		for k: Variant in bank.keys():
			var w: AudioStreamWAV = bank[k] as AudioStreamWAV
			if w != null and w.data.size() > 500 and int(am.call("get_sfx_clip_peak", w)) > 0:
				valid_clips += 1
		_assert(bank.size() >= 18 and valid_clips == bank.size(), "AudioManager pre-builds >= 18 non-empty PCM WAV clips (%d/%d valid)" % [valid_clips, bank.size()])

	# OfficerAIController Verification: 4 distinct profiles, altitude cap & zero legacy leaks
	var expected_profiles: Array[String] = ["old_town", "airport", "alpine", "harbor"]
	var expected_dodges: Array[String] = ["WHOA—MY HAT!", "WHOA—SLIPPERY!", "WHOA—BLACK ICE!", "WHOA—MY LANTERN!"]
	for pi: int in range(expected_profiles.size()):
		var oai := OfficerAIController.new()
		oai.setup(expected_profiles[pi])
		_assert(oai.get_profile_id() == expected_profiles[pi] and oai.get_dodge_line(0) == expected_dodges[pi], "OfficerAIController profile %s has level-matched dodge line (%s)" % [expected_profiles[pi], oai.get_dodge_line(0)])
		# Verify high-flying pigeon (y > officer.y + 4.2m) never triggers ground dodge
		var dummy_off := Node3D.new()
		var dummy_pig := Node3D.new()
		root.add_child(dummy_off)
		root.add_child(dummy_pig)
		dummy_off.position = Vector3.ZERO
		dummy_pig.position = Vector3(0.0, 4.5, 0.0)
		var off_arr: Array[Dictionary] = [{"node": dummy_off, "bubble": null, "chasing": false, "tripped_t": 0.0, "home": Vector3.ZERO}]
		oai.step_officers(0.016, off_arr, dummy_pig, 12.0, 1, Callable(), Callable(), Callable())
		_assert(float(off_arr[0]["tripped_t"]) == 0.0 and not bool(off_arr[0]["chasing"]), "OfficerAIController %s blocks ground dodge/chase at altitude +4.5m" % expected_profiles[pi])
		dummy_off.queue_free()
		dummy_pig.queue_free()
		oai.free()

	# Officer Hat Attachment & Hat-Pop Recovery Verification across ALL 4 Uniforms
	var off_glb: PackedScene = load(NpcWardrobe.L1_OFFICER_GLB) as PackedScene
	if off_glb != null:
		for wid_u: String in ["world_01", "world_02", "world_03", "world_04"]:
			var off_n: Node3D = off_glb.instantiate() as Node3D
			root.add_child(off_n)
			NpcWardrobe.apply_officer_uniform(off_n, wid_u, "day")
			var hat_p: Node3D = off_n.find_child("HatPivot", true, false) as Node3D
			var hs: Node3D = off_n.find_child("HeadSocket", true, false) as Node3D
			var wgear: Node3D = off_n.get_node_or_null("WardrobeGear") as Node3D
			var stray_root_hats: int = 0
			if wgear != null:
				for ch: Node in wgear.get_children():
					if ch.name in ["PeakedCap", "WinterCap", "NauticalCap", "SunHat", "RainHat", "Beanie"]:
						stray_root_hats += 1
			var mounted_ok: bool = hs != null and (hs.get_child_count() == 0 or (hs.get_child(0) as Node3D).position.length() < 0.15)
			ComedySlapstick.pop_hat_and_bounce(off_n)
			await process_frame
			ComedySlapstick.reset_hat_to_rest(off_n)
			var rest_p: Vector3 = hat_p.get_meta("rest_pos") as Vector3 if (hat_p != null and hat_p.has_meta("rest_pos")) else Vector3.ZERO
			var offset_after: float = (hat_p.position - rest_p).length() if hat_p != null else 999.0
			var hat_local_len: float = (hs.get_child(0) as Node3D).position.length() if (hs != null and hs.get_child_count() > 0) else 0.0
			_assert(stray_root_hats == 0 and mounted_ok and hat_local_len < 0.15 and offset_after < 0.01, "Officer %s single attached hat recovers cleanly (stray=%d hat_pos=%.2f rest_err=%.3f)" % [wid_u, stray_root_hats, hat_local_len, offset_after])
			root.remove_child(off_n)
			off_n.free()

	# WardrobeManager & WindSystem Verification (All 10 unlocked, Auto-Adapt, Shake-Off, 4-level Wind)
	var sm_w: Node = root.get_node_or_null("SaveManager")
	var all_w_ids: Array[String] = WardrobeManager.get_all_item_ids()
	var unlocked_cnt: int = 0
	if sm_w != null:
		for wid: String in all_w_ids:
			if bool(sm_w.call("is_cosmetic_unlocked", wid)):
				unlocked_cnt += 1
	_assert(all_w_ids.size() >= 10 and unlocked_cnt == all_w_ids.size(), "WardrobeManager has >= 10 items & all unlocked on clean save (%d/%d)" % [unlocked_cnt, all_w_ids.size()])

	if sm_w != null:
		WardrobeManager.clear_all(sm_w)
		WardrobeManager.toggle_item(sm_w, "spy_shades")
		WardrobeManager.toggle_item(sm_w, "harbor_cap")
		WardrobeManager.toggle_item(sm_w, "golden_bowtie")
		var eq_slots: Dictionary = WardrobeManager.get_equipped_slots(sm_w)
		_assert(String(eq_slots.get("eyes", "")) == "spy_shades" and String(eq_slots.get("head", "")) == "harbor_cap" and String(eq_slots.get("neck", "")) == "golden_bowtie", "WardrobeManager mix-and-match equips eyes+head+neck slots")
		for wid_lvl: String in ["world_01", "world_02", "world_03", "world_04"]:
			var auto_s: Dictionary = WardrobeManager.get_world_auto_slots(wid_lvl)
			_assert(not auto_s.is_empty(), "Auto-Adapt to World provides outfit for %s" % wid_lvl)
		WardrobeManager.clear_all(sm_w)
		var cleared_s: Dictionary = WardrobeManager.get_equipped_slots(sm_w)
		_assert(String(cleared_s.get("head", "")) == "" and String(cleared_s.get("eyes", "")) == "" and String(cleared_s.get("neck", "")) == "", "Wardrobe Shake-Off / clear_all leaves zero equipped accessories")

	for wid_w: String in ["world_01", "world_02", "world_03", "world_04"]:
		var ws := WindSystem.new()
		root.add_child(ws)
		ws.setup(wid_w)
		var wv: Vector3 = ws.get_wind_at(Vector3(4.0, 6.0, 4.0))
		_assert(wv.is_finite() and wv.length() > 0.01, "WindSystem active in %s with finite wind vector %s" % [wid_w, str(wv)])
		ws.free()

	# TitleReelDirector, 4-Quadrant TitleStage & Logo Accent Verification (Zero-Race Unmount)
	var title_sc: PackedScene = load("res://scenes/menu/TitleStage.tscn") as PackedScene
	_assert(title_sc != null, "TitleStage.tscn loads cleanly")
	await process_frame
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	if title_sc != null:
		var ts: TitleStageDirector = title_sc.instantiate() as TitleStageDirector
		root.add_child(ts)
		await process_frame
		var reel: TitleReelDirector = ts.get_reel_director()
		_assert(reel != null and reel.get_skit_count() == 6 and is_equal_approx(reel.get_skit_interval(), 10.0), "TitleReelDirector defines all 6 skits with interval == 10.0s")
		var dlights: Array[Node] = _find_by_class(ts, "DirectionalLight3D")
		var slights: Array[Node] = _find_by_class(ts, "SpotLight3D")
		var olights: Array[Node] = _find_by_class(ts, "OmniLight3D")
		var max_dir_e: float = 0.0
		for dl: Node in dlights:
			max_dir_e = maxf(max_dir_e, (dl as DirectionalLight3D).light_energy)
		_assert((dlights.size() + slights.size() + olights.size()) <= 4 and max_dir_e <= 0.86, "TitleStage lighting strictly balanced (lights=%d <= 4, max DirectionalLight3D=%.2f <= 0.86)" % [dlights.size() + slights.size() + olights.size(), max_dir_e])
		if reel != null:
			var seen_taglines: Dictionary = {}
			var seen_moods: Dictionary = {}
			for _step_i: int in range(6):
				var cur_i: int = reel.get_current_skit_index()
				var sk: Dictionary = reel.get_current_skit()
				seen_taglines[String(sk.get("tagline", ""))] = true
				seen_moods[String(sk.get("mood", ""))] = true
				_assert(cur_i == _step_i and not String(sk.get("tagline", "")).is_empty() and sk.has("wardrobe"), "Skit %d valid (%s / %s)" % [cur_i, String(sk.get("mood", "")), String(sk.get("tagline", ""))])
				reel.advance_time(10.0)
			_assert(seen_taglines.size() == 6 and seen_moods.size() == 6, "All 6 skits have distinct taglines (%d/6) & moods (%d/6)" % [seen_taglines.size(), seen_moods.size()])
			# Unmount synchronously mid-transition & verify 0 new orphan nodes
			reel.jump_to_skit(3, false)
			await process_frame
		ts._exit_stage()
		root.remove_child(ts)
		ts.queue_free()
		await process_frame
		await process_frame
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after <= orphans_before, "TitleStage synchronous unmount mid-skit leaves 0 new orphan nodes (before=%d after=%d)" % [orphans_before, orphans_after])

	# Verify TitleOverlay logo fixes (landscape envelope, crown over R, Wardrobe button, 6 reel dots)
	var tov_sc: PackedScene = load("res://scenes/ui/TitleOverlay.tscn") as PackedScene
	_assert(tov_sc != null, "TitleOverlay.tscn loads cleanly")
	if tov_sc != null:
		var t_ov: TitleOverlay = tov_sc.instantiate() as TitleOverlay
		root.add_child(t_ov)
		await process_frame
		var title_lbl_w: Label = t_ov.get_node_or_null("TopEmblem/TitleRow/Title") as Label
		var env_w: Control = t_ov.get_node_or_null("TopEmblem/TitleRow/EnvelopeEmblem") as Control
		var crown_w: Control = t_ov.get_node_or_null("TopEmblem/TitleRow/Title/CrownOverR") as Control
		var ward_btn: Button = t_ov.get_node_or_null("ActionDock/WardrobeBtn") as Button
		var dots_bar: Control = t_ov.get_node_or_null("ReelDotsBar") as Control
		_assert(String(ProjectSettings.get_setting("application/config/name", "")) == "TINY RUMOR", "Project display name reads 'TINY RUMOR'")
		_assert(title_lbl_w != null and title_lbl_w.text == "TINY RUMOR", "TitleOverlay brand logo reads 'TINY RUMOR'")
		_assert(env_w != null and env_w.custom_minimum_size.x > env_w.custom_minimum_size.y, "TitleOverlay has horizontal landscape EnvelopeEmblem (%.0fx%.0f)" % [env_w.custom_minimum_size.x if env_w != null else 0.0, env_w.custom_minimum_size.y if env_w != null else 0.0])
		_assert(crown_w != null and is_equal_approx(rad_to_deg(crown_w.rotation), -12.0), "TitleOverlay has -12 deg tilted CrownOverR")
		_assert(ward_btn != null and ward_btn.text == "Wardrobe", "TitleOverlay ActionDock includes Wardrobe quick-access button")
		_assert(dots_bar != null and dots_bar.get_child_count() > 0 and dots_bar.get_child(0).get_child_count() == 6, "TitleOverlay includes 6-dot Story Reel Bar")
		root.remove_child(t_ov)
		t_ov.free()


func _find_by_class(root_node: Node, cls_name: String) -> Array[Node]:
	var out: Array[Node] = []
	if root_node.get_class() == cls_name:
		out.append(root_node)
	for ch: Node in root_node.get_children():
		out.append_array(_find_by_class(ch, cls_name))
	return out


func _find_by_class_excluding(root_node: Node, cls_name: String, skip_name: String) -> Array[Node]:
	var out: Array[Node] = []
	if root_node.name == skip_name:
		return out
	if root_node.get_class() == cls_name:
		out.append(root_node)
	for ch: Node in root_node.get_children():
		out.append_array(_find_by_class_excluding(ch, cls_name, skip_name))
	return out


func _extract_keycodes(action: StringName) -> Array[int]:
	var keys: Array[int] = []
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventKey:
			var k: InputEventKey = ev
			keys.append(int(k.keycode if k.keycode != 0 else k.physical_keycode))
	return keys


func _sets_overlap(a: Array[int], b: Array[int]) -> bool:
	for x: int in a:
		if x in b:
			return true
	return false


func _node_text_contains(n: Node, needle: String) -> bool:
	if n is Label and (n as Label).text.to_lower().contains(needle):
		return true
	if n is Button and (n as Button).text.to_lower().contains(needle):
		return true
	if n is CheckBox and (n as CheckBox).text.to_lower().contains(needle):
		return true
	for ch: Node in n.get_children():
		if _node_text_contains(ch, needle):
			return true
	return false


func _finish_and_exit() -> void:
	if _failures.is_empty():
		print("=== ALL SANITY CHECKS PASSED ===")
		quit(0)
	else:
		printerr("=== SANITY CHECKS FAILED (%d) ===" % _failures.size())
		quit(1)
