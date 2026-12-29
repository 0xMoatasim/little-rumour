class_name CityPopulationDirector
extends Node3D

# Unified Level 1 ("Operation Alien Mayor") Game Director:
# Tracks 28 citizens, 4 Refill Pillars,
# 3 interactive Set-Pieces (Newsstand, Clock Tower Bell, Shush Officer Hijack),
# Chain Combo juice, Smart Lock-On, Mayor Car Escape & The Daily Crumb Victory.

signal victory_triggered()

const CITIZEN_SCENE: PackedScene = preload("res://scenes/world/BusyCitizen.tscn")
const MAYOR_SCENE: PackedScene = preload("res://scenes/world/MayorNPC.tscn")
const LETTER_SCENE: PackedScene = preload("res://scenes/world/RumourLetterPickup.tscn")
const WORLD_CFG: LevelWorldConfig = preload("res://resources/world_town_square.tres")

@export var pigeon: PlayerPigeon = null
@export var camera_rig: HeroCameraRig = null
@export var sfx: ProceduralSfx = null
@export var central_letter: RumourLetterPickup = null
@export var town_decor: PlazaDecor = null
@export var objective_hud: ObjectiveHUD = null
@export var victory_overlay: VictoryOverlay = null

var _citizens: Array[BusyCitizen] = []
var _officers: Array[BusyCitizen] = []
var _pickups: Array[RumourLetterPickup] = []
var _mayor: MayorNPC = null
var _courtyard_confetti: GPUParticles3D = null
var _pond_feathers: GPUParticles3D = null
var _newsstand: NewsstandBomb = null
var _clock_tower: ClockTower = null
var _falling_drop_letter: MeshInstance3D = null

var gameplay_active: bool = false
var infected_count: int = 0
var _panic_bonus_pct: int = 0
var _peak_panic_pct: int = 0
var _mayor_melted_down: bool = false
var _mayor_spotlight_on: bool = false
var _victory_shown: bool = false
var _chaos_continue_mode: bool = false

var _run_elapsed: float = 0.0
var _chain_count: int = 0
var _max_chain: int = 0
var _chain_timer: float = 0.0
var _whisper_cooldown: float = 0.0

var _setpiece_news_hit: bool = false
var _setpiece_bell_hit: bool = false
var _setpiece_officer_hit: bool = false
var _bonus_style_awarded: bool = false
var _car_escape_timer: float = -1.0
var _chase_timer: float = -1.0
var _finale_pending_timer: float = -1.0
var _finale_cutscene_active: bool = false
var _finale_tween: Tween = null
var _finale_snapshot: ImageTexture = null
var _hitstop_end_msec: int = 0
var _perfect_drops_count: int = 0
var _officer_escapes_count: int = 0
var _wedding_photobomb_done: bool = false
var _active_story_twist: int = 0
const WEDDING_PHOTO_POS: Vector3 = Vector3(-5.8, 0.0, -5.8)
var _buzz_value: float = 0.0
var _buzz_hype_mult: int = 1
var _no_spread_timer: float = 0.0
var _megaphone_cone: MeshInstance3D = null
var _megaphone_cone_mat: StandardMaterial3D = null

var _current_district: String = "CENTRAL FOUNTAIN SQUARE"
var _drop_anim_active: bool = false
var _drop_anim_t: float = 0.0
var _drop_start_w: Vector3 = Vector3.ZERO
var _drop_end_w: Vector3 = Vector3.ZERO
var _pending_drop_citizen: BusyCitizen = null
var _pending_drop_mode: String = "" # "citizen" | "newsstand" | "car"
var _pending_drop_perfect: bool = false

var _arc_dots: Array[MeshInstance3D] = []
var _active_arcs: Array[Dictionary] = []
var _shockwave_ring: MeshInstance3D = null
var _shockwave_mat: StandardMaterial3D = null
var huddle_scheduler: HuddleScheduler = HuddleScheduler.new()
var rumor_ledger: RumorLedger = RumorLedger.new()

# Standout polish: Comic speedlines, world chaos escalation & floating debris
var _speedline_layer: CanvasLayer = null
var _speedline_rect: ColorRect = null
var _speedline_mat: ShaderMaterial = null
var _speedline_intensity: float = 0.0
var _flash_light: OmniLight3D = null
var _chaos_papers: Array[MeshInstance3D] = []
var _sun_light: DirectionalLight3D = null
var _base_sun_color: Color = Color(1.0, 0.96, 0.88, 1.0)
var _base_sun_energy: float = 0.88
var _base_fog_color: Color = Color(0.75, 0.86, 0.95, 1.0)
var _world_env: WorldEnvironment = null
var _chaos_phase_t: float = 0.0
var _chaos_target_tint: float = 0.0
var _cur_chaos_tint: float = 0.0
var _twilight_mode: bool = false
var _twilight_lanterns: Array[OmniLight3D] = []
var _base_sky_top: Color = Color(0.239, 0.522, 0.776, 1.0)
var _base_sky_horizon: Color = Color(0.651, 0.824, 0.941, 1.0)
var _base_ambient_color: Color = Color(0.561, 0.698, 0.831, 1.0)
var _base_ambient_energy: float = 0.32

# Automated 5-beat Spy-Comedy Finale Letterbox & Beat Stamp
var _finale_cinema_layer: CanvasLayer = null
var _finale_bar_top: ColorRect = null
var _finale_bar_bot: ColorRect = null
var _finale_stamp_panel: PanelContainer = null
var _finale_stamp_kicker: Label = null
var _finale_stamp_title: Label = null
var _finale_skip_lbl: Label = null
var _finale_skip_requested: bool = false
var _finale_last_beat_t: float = 0.0


func _ready() -> void:
	var parent := get_parent()
	if parent != null:
		if pigeon == null:
			pigeon = parent.get_node_or_null("PlayerPigeon") as PlayerPigeon
		if camera_rig == null:
			camera_rig = parent.get_node_or_null("HeroCameraRig") as HeroCameraRig
		if sfx == null:
			sfx = parent.get_node_or_null("ProceduralSfx") as ProceduralSfx
		if central_letter == null:
			central_letter = parent.get_node_or_null("RumourLetterPickup") as RumourLetterPickup
		if town_decor == null:
			town_decor = parent.get_node_or_null("Environment/TownDecor") as PlazaDecor
		if objective_hud == null:
			objective_hud = parent.get_node_or_null("ObjectiveHUD") as ObjectiveHUD
		if victory_overlay == null:
			victory_overlay = parent.get_node_or_null("VictoryOverlay") as VictoryOverlay

	_spawn_extra_letter_pickups()
	_spawn_28_city_citizens()
	var life_ctrl := NpcLifeController.new()
	life_ctrl.name = "NpcLifeController"
	life_ctrl.monitor_only = true
	add_child(life_ctrl)
	var old_town_polish := OldTownScenicPolish.new()
	old_town_polish.name = "OldTownScenicPolish"
	add_child(old_town_polish)
	for c_ref: BusyCitizen in _citizens:
		if c_ref != null:
			var cp: Vector3 = c_ref.global_position
			life_ctrl.register_agent(c_ref, [cp, cp + Vector3(1.5, 0.0, 0.5), cp + Vector3(-1.2, 0.0, 1.0)], "citizen")
	_build_courtyard_confetti_and_drop_prop()
	_build_gossip_arc_pool()
	_build_comic_speedline_overlay()
	_build_finale_cinema_overlay()
	_build_chaos_atmosphere_refs()
	_wire_set_pieces()

	if pigeon != null:
		pigeon.rumour_letter_dropped_detailed.connect(_on_pigeon_dropped_letter_detailed)
		pigeon.player_swoop_teased.connect(_on_pigeon_swooped)
		pigeon.letters_changed.connect(_on_pigeon_letters_changed)
		if pigeon.has_signal("taunt_chirp_triggered"):
			pigeon.taunt_chirp_triggered.connect(_on_pigeon_taunt_chirp)

	if victory_overlay != null:
		victory_overlay.keep_flying_requested.connect(keep_flying_chaos_mode)
		victory_overlay.replay_requested.connect(restart_full_level1)


func activate_city_gameplay(give_full_pouch: bool = true) -> void:
	gameplay_active = true
	_run_elapsed = 0.0
	_victory_shown = false
	_chaos_continue_mode = false

	var sm: Node = get_node_or_null("/root/ScoreManager")
	if sm != null and sm.has_method("reset_run"):
		sm.call("reset_run")
	huddle_scheduler.reset()
	rumor_ledger.reset_run()
	VisionRadar3D.reset_budget()

	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	if save_mgr != null and save_mgr.has_method("pick_next_story_twist"):
		_active_story_twist = int(save_mgr.call("pick_next_story_twist"))
	else:
		_active_story_twist = 0
	rumor_ledger.record_mutation_step("YOU", _get_seed_short_claim(), "seed")

	for lp: RumourLetterPickup in _pickups:
		lp.respawn_enabled = true
		lp.respawn_delay = 6.0
		if lp != central_letter or lp.is_collected:
			lp.reset_pickup()

	if give_full_pouch and pigeon != null:
		pigeon.set_letters(pigeon.max_letters)

	_sync_hud()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func clear_transient_vfx() -> void:
	_drop_anim_active = false
	_pending_drop_citizen = null
	_pending_drop_mode = ""
	_pending_drop_perfect = false
	if _falling_drop_letter != null:
		_falling_drop_letter.visible = false
	if _shockwave_ring != null:
		_shockwave_ring.visible = false
	if _megaphone_cone != null:
		_megaphone_cone.visible = false
	if _courtyard_confetti != null:
		_courtyard_confetti.emitting = false
	if _pond_feathers != null:
		_pond_feathers.emitting = false
	for d: MeshInstance3D in _arc_dots:
		d.visible = false
	_active_arcs.clear()
	_speedline_intensity = 0.0
	if _speedline_mat != null:
		_speedline_mat.set_shader_parameter("intensity", 0.0)
	if _flash_light != null:
		_flash_light.visible = false
	for cp: MeshInstance3D in _chaos_papers:
		if is_instance_valid(cp):
			cp.visible = false
	_set_finale_cinema_visible(false)
	_cur_chaos_tint = 0.0
	_chaos_target_tint = 0.0
	_apply_chaos_lighting(0.0)
	ComicBubble3D.clear_all_bubbles()


func get_total_citizen_count() -> int:
	return _citizens.size()


func get_panic_percent() -> int:
	var total: int = _citizens.size()
	var raw_pct: int = roundi((float(infected_count) / maxf(1.0, float(total))) * 100.0)
	var chain_bonus: int = mini(14, _max_chain * 2) if _max_chain >= 2 else 0
	var pct: int = clampi(raw_pct + _panic_bonus_pct + chain_bonus, 0, 100)
	if _mayor_melted_down:
		pct = 100 if _bonus_style_awarded else maxi(pct, 88)
	return pct


func get_primary_bench_reader() -> BusyCitizen:
	for c: BusyCitizen in _citizens:
		if is_instance_valid(c) and c.routine == BusyCitizen.Routine.BENCH_READER:
			return c
	return null


func get_mayor() -> MayorNPC:
	return _mayor


func reset_for_intro() -> void:
	Engine.time_scale = 1.0
	_hitstop_end_msec = 0
	if _finale_tween != null and _finale_tween.is_valid():
		_finale_tween.kill()
	_finale_tween = null
	_finale_cutscene_active = false
	_finale_pending_timer = -1.0
	_finale_snapshot = null
	gameplay_active = false
	BusyCitizen.stuck_recoveries_total = 0
	BusyCitizen.global_buzz_speed_mult = 1.0
	clear_transient_vfx()
	_current_district = "CENTRAL FOUNTAIN SQUARE"
	infected_count = 0
	_panic_bonus_pct = 0
	_peak_panic_pct = 0
	_mayor_melted_down = false
	_mayor_spotlight_on = false
	_victory_shown = false
	_chaos_continue_mode = false
	_run_elapsed = 0.0
	_chain_count = 0
	_max_chain = 0
	_chain_timer = 0.0
	_whisper_cooldown = 0.0
	_setpiece_news_hit = false
	_setpiece_bell_hit = false
	_setpiece_officer_hit = false
	_bonus_style_awarded = false
	_car_escape_timer = -1.0
	_chase_timer = -1.0
	_perfect_drops_count = 0
	_officer_escapes_count = 0
	_wedding_photobomb_done = false
	_buzz_value = 0.0
	_buzz_hype_mult = 1
	_no_spread_timer = 0.0

	var sm: Node = get_node_or_null("/root/ScoreManager")
	if sm != null and sm.has_method("reset_run"):
		sm.call("reset_run")
	huddle_scheduler.reset()
	rumor_ledger.reset_run()
	VisionRadar3D.reset_budget()

	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	if save_mgr != null and save_mgr.has_method("pick_next_story_twist"):
		_active_story_twist = int(save_mgr.call("pick_next_story_twist"))
	else:
		_active_story_twist = 0
	rumor_ledger.record_mutation_step("YOU", _get_seed_short_claim(), "seed")

	StandingSlotRegistry.ensure_initialized()
	StandingSlotRegistry.release_all()
	if town_decor != null:
		town_decor.reset_decor_for_run()
	for c: BusyCitizen in _citizens:
		if is_instance_valid(c):
			c.exit_active_state()
			c.reset_citizen_for_run()
	for lp: RumourLetterPickup in _pickups:
		lp.respawn_enabled = false
		if lp != central_letter:
			lp.visible = false
			lp.monitoring = false
	if central_letter != null:
		central_letter.respawn_enabled = false
		central_letter.reset_pickup()
	if victory_overlay != null:
		victory_overlay.hide_overlay()


func set_pickups_visible(vis: bool) -> void:
	for lp: RumourLetterPickup in _pickups:
		if lp != null and is_instance_valid(lp):
			lp.visible = vis and (lp == central_letter or gameplay_active)
			lp.monitoring = vis and gameplay_active


func restart_full_level1() -> void:
	reset_for_intro()
	if pigeon != null:
		pigeon.reset_for_gameplay(Vector3(0.0, 4.3, 6.2), 3)
	if camera_rig != null:
		camera_rig.start_smooth_handoff(0.25)
	if objective_hud != null:
		objective_hud.unlock_free_roam()
	activate_city_gameplay(true)


func keep_flying_chaos_mode() -> void:
	_chaos_continue_mode = true
	_finale_cutscene_active = false
	_finale_snapshot = null
	Engine.time_scale = 1.0
	if _mayor != null and is_instance_valid(_mayor):
		_mayor.in_finale_cutscene = false
	gameplay_active = true
	if victory_overlay != null:
		victory_overlay.hide_overlay()
	if pigeon != null:
		pigeon.set_finale_clean_scarf(false)
		pigeon.reset_for_gameplay(Vector3(0.0, 6.0, -24.0), 3)
	if camera_rig != null:
		camera_rig.start_smooth_handoff(0.35)
	_sync_hud()


func _process(delta: float) -> void:
	if _hitstop_end_msec > 0 and Time.get_ticks_msec() >= _hitstop_end_msec:
		_hitstop_end_msec = 0
		Engine.time_scale = 1.0
	if _speedline_intensity > 0.001 and _speedline_mat != null:
		_speedline_intensity = maxf(0.0, _speedline_intensity - delta * 2.4)
		_speedline_mat.set_shader_parameter("intensity", _speedline_intensity)
	if _chaos_papers.size() > 0 or _sun_light != null:
		_chaos_phase_t += delta
		var panic_norm: float = clampf(float(get_panic_percent()) / 100.0, 0.0, 1.0) if gameplay_active else 0.0
		_chaos_target_tint = panic_norm
		if absf(_cur_chaos_tint - _chaos_target_tint) > 0.002:
			_cur_chaos_tint = lerpf(_cur_chaos_tint, _chaos_target_tint, minf(1.0, delta * 1.4))
			_apply_chaos_lighting(_cur_chaos_tint)
		_update_chaos_papers(delta, panic_norm)


func _physics_process(delta: float) -> void:
	_update_gossip_arcs(delta)

	if _drop_anim_active and _falling_drop_letter != null:
		_drop_anim_t += delta
		var t: float = clampf(_drop_anim_t / 0.24, 0.0, 1.0)
		var p: Vector3 = _drop_start_w.lerp(_drop_end_w, t)
		p.y += sin(t * PI) * 0.45
		_falling_drop_letter.global_position = p
		_falling_drop_letter.rotation.y += delta * 14.0
		if t >= 1.0:
			_drop_anim_active = false
			_falling_drop_letter.visible = false
			_complete_pending_drop()

	if _finale_cutscene_active:
		return

	if not gameplay_active or pigeon == null:
		return
	huddle_scheduler.step(delta, _citizens)

	if _chaos_continue_mode and pigeon.letters_held == 0:
		pigeon.set_letters(pigeon.max_letters)

	if not _victory_shown:
		_run_elapsed += delta
		if objective_hud != null and objective_hud.has_method("update_speedrun_timer"):
			objective_hud.update_speedrun_timer(_run_elapsed)
		if objective_hud != null and objective_hud.has_method("update_compass"):
			_feed_compass_bar()
		_no_spread_timer += delta

	if _whisper_cooldown > 0.0:
		_whisper_cooldown = maxf(0.0, _whisper_cooldown - delta)

	if _chain_timer > 0.0:
		_chain_timer -= delta
		if _chain_timer <= 0.0:
			_chain_count = 0

	var sm: Node = get_node_or_null("/root/ScoreManager")
	if sm != null and sm.has_method("tick"):
		sm.call("tick", delta)

	if _buzz_value > 0.0:
		_buzz_value = maxf(0.0, _buzz_value - delta * 2.2)
		_refresh_buzz_hype()

	# Officer sight cone & low flyby pursuit detection (non-violent! max 1 chaser until Panic >= 65%)
	var max_chasers: int = 2 if get_panic_percent() >= 65 else 1
	var cur_chasers: int = 0
	for o_cnt: BusyCitizen in _officers:
		if is_instance_valid(o_cnt) and o_cnt.is_pursuing_player:
			cur_chasers += 1
	for off: BusyCitizen in _officers:
		if cur_chasers >= max_chasers:
			break
		if not is_instance_valid(off) or off.is_infected or off.is_pursuing_player:
			continue
		var alt: float = pigeon.global_position.y - off.global_position.y
		if alt <= 4.5 and off.is_pos_in_sight_cone(pigeon.global_position):
			if pigeon.horizontal_speed > 6.5 or alt <= 2.4:
				off.start_officer_pursuit(pigeon.global_position)
				if off.is_pursuing_player:
					cur_chasers += 1

	if _finale_pending_timer >= 0.0:
		_finale_pending_timer -= delta
		if _finale_pending_timer <= 0.0:
			_finale_pending_timer = -1.0
			_start_finale_cutscene()
			return

	if _chase_timer >= 0.0 and not _victory_shown:
		_chase_timer -= delta
		_sync_hud()
		if _chase_timer <= 0.0:
			_chase_timer = -1.0
			_start_finale_cutscene()
			return

	_update_smart_lock_on_and_hints()
	_update_world_beacons_ui()

	# District Discovery Banners as player explores the 5 districts
	var next_dist: String = _detect_district(pigeon.global_position)
	if next_dist != _current_district:
		_current_district = next_dist
		if objective_hud != null:
			objective_hud.show_district_banner(next_dist)


func _update_smart_lock_on_and_hints() -> void:
	var check_pos: Vector3 = pigeon.reticle_world_pos if pigeon.has_ground_below else pigeon.global_position
	var target_locked: bool = false

	if town_decor != null and town_decor.is_escape_car_driving() and not _bonus_style_awarded:
		if check_pos.distance_squared_to(town_decor.get_escape_car_world_pos()) <= 26.0 or pigeon.global_position.distance_squared_to(town_decor.get_escape_car_world_pos()) <= 22.0:
			target_locked = true

	if not target_locked and _newsstand != null and _newsstand.is_pos_in_trigger_zone(check_pos):
		target_locked = true
	if not target_locked and _find_drop_candidate(check_pos, 2.2) != null:
		target_locked = true

	pigeon.set_drop_lock_on(target_locked and pigeon.letters_held > 0)

	if objective_hud == null:
		return

	if town_decor != null and town_decor.is_escape_car_driving() and not _bonus_style_awarded:
		objective_hud.set_context_chip("Click / E", "Intercept Car (%ds)" % maxi(0, ceili(_chase_timer)))
	elif pigeon.letters_held == 0:
		var near_u: BusyCitizen = _find_nearest_unaware_within(pigeon.global_position, 2.6)
		if near_u != null:
			objective_hud.set_context_chip("F / R-Click", "Swoop Whisper")
		else:
			objective_hud.set_context_chip("", "")
	elif target_locked:
		objective_hud.set_context_chip("Click / E", "Deliver Rumour")
	elif pigeon.current_state == PlayerPigeon.State.GROUND_WALK:
		objective_hud.set_context_chip("Space", "Take Flight")
	else:
		objective_hud.set_context_chip("", "")


func _update_world_beacons_ui() -> void:
	if objective_hud == null or camera_rig == null:
		return
	var cam: Camera3D = camera_rig.get_active_camera()
	if cam == null:
		return

	var list: Array[Dictionary] = []
	if town_decor != null and town_decor.is_escape_car_driving() and not _bonus_style_awarded:
		list.append({"pos": town_decor.get_escape_car_world_pos() + Vector3(0.0, 2.4, 0.0), "label": "BONK CAR! %ds" % maxi(0, ceili(_chase_timer)), "color": Color.html("#F87171")})

	if _newsstand != null and not _newsstand.is_triggered:
		list.append({"pos": _newsstand.global_position + Vector3(0.0, 3.1, 0.0), "label": "NEWS BOMB!", "color": Color.html("#FB923C")})
	if _clock_tower != null and not _clock_tower.has_been_rung:
		list.append({"pos": _clock_tower.get_bell_world_pos(), "label": "RING BELL!", "color": Color.html("#F5C542")})

	if not _setpiece_officer_hit:
		var best_off: BusyCitizen = null
		var best_d2: float = 1e12
		for off: BusyCitizen in _officers:
			if is_instance_valid(off) and not off.is_infected:
				var d2: float = pigeon.global_position.distance_squared_to(off.global_position)
				if d2 < best_d2:
					best_d2 = d2
					best_off = off
		if best_off != null:
			list.append({"pos": best_off.global_position + Vector3(0.0, 2.5, 0.0), "label": "HIJACK!", "color": Color.html("#60A5FA")})

	if _mayor != null and is_instance_valid(_mayor) and not _mayor.is_infected and _mayor_spotlight_on:
		list.append({"pos": _mayor.global_position + Vector3(0.0, 2.8, 0.0), "label": "MAYOR!", "color": Color.html("#FDE047")})

	var edge_targets: Array[Dictionary] = []
	if town_decor != null and town_decor.is_escape_car_driving() and not _bonus_style_awarded:
		edge_targets.append({"pos": town_decor.get_escape_car_world_pos() + Vector3(0.0, 2.4, 0.0), "label": "CAR", "color": Color.html("#F87171")})
	if _mayor != null and is_instance_valid(_mayor) and not _mayor.is_infected and _mayor_spotlight_on:
		edge_targets.append({"pos": _mayor.global_position + Vector3(0.0, 2.8, 0.0), "label": "MAYOR", "color": Color.html("#FDE047")})

	if pigeon.letters_held == 0:
		var near_p: RumourLetterPickup = _find_nearest_active_pickup(pigeon.global_position)
		if near_p != null:
			var r_pos: Vector3 = near_p.global_position + Vector3(0.0, 2.2, 0.0)
			if pigeon.global_position.distance_to(near_p.global_position) > 12.0:
				list.append({"pos": r_pos, "label": "REFILL", "color": Color.html("#F5C542")})
				edge_targets.append({"pos": r_pos, "label": "REFILL", "color": Color.html("#F5C542")})
	elif _no_spread_timer >= 12.0:
		var cluster_pos: Vector3 = _find_best_unaware_cluster_pos()
		if cluster_pos != Vector3.ZERO:
			var c_beacon: Vector3 = cluster_pos + Vector3(0.0, 2.4, 0.0)
			list.append({"pos": c_beacon, "label": "GOSSIP CLUSTER!", "color": Color.html("#86EFAC")})
			edge_targets.append({"pos": c_beacon, "label": "CROWD", "color": Color.html("#86EFAC")})

	objective_hud.update_world_beacons(cam, list, edge_targets)


func _find_best_unaware_cluster_pos() -> Vector3:
	var best_pos: Vector3 = Vector3.ZERO
	var best_score: int = -1
	for c: BusyCitizen in _citizens:
		if not is_instance_valid(c) or c.is_infected or c.is_mayor:
			continue
		var cnt: int = 0
		for other: BusyCitizen in _citizens:
			if is_instance_valid(other) and not other.is_infected and not other.is_mayor:
				if c.global_position.distance_squared_to(other.global_position) <= 49.0:
					cnt += 1
		if cnt > best_score:
			best_score = cnt
			best_pos = c.global_position
	return best_pos


func _detect_district(p: Vector3) -> String:
	if p.x > 19.5:
		return "CANAL PROMENADE"
	if p.z < -20.5 and absf(p.x) <= 21.0:
		return "TOWN HALL COURTYARD"
	if p.x < -17.5 and p.z >= 16.5:
		return "ALPINE OVERLOOK"
	if p.x < -17.5 and p.z < 16.5:
		return "MARKET & CAFÉ STREET"
	return "CENTRAL FOUNTAIN SQUARE"


func _wire_set_pieces() -> void:
	if town_decor == null:
		return
	_newsstand = town_decor.get_newsstand()
	if _newsstand != null:
		_newsstand.newsstand_triggered.connect(_on_newsstand_triggered)
		_newsstand.flyers_landed.connect(_on_newsstand_flyers_landed)
	if town_decor.has_signal("bonus_sky_ring_cleared"):
		town_decor.bonus_sky_ring_cleared.connect(_on_bonus_sky_ring_cleared)
	if town_decor.has_signal("slalom_gust_triggered"):
		town_decor.slalom_gust_triggered.connect(_on_slalom_gust_triggered)
	_clock_tower = town_decor.get_clock_tower()
	if _clock_tower != null:
		_clock_tower.bell_rung.connect(_on_clock_bell_rung)


func _spawn_extra_letter_pickups() -> void:
	if central_letter != null:
		_pickups.append(central_letter)

	# 3 Additional strategic Rumour Letter Refill Pillars across districts
	var extra_positions: Array[Vector3] = [
		Vector3(-20.4, 2.05, 4.2),   # Post Office Mailbox outside Market entrance
		Vector3(29.5, 2.35, -1.0),   # Crown of Southern Canal Stone Footbridge
		Vector3(-36.5, 2.20, -4.5),  # Market Street Bakery awning pillar
	]
	for pos: Vector3 in extra_positions:
		var lp: RumourLetterPickup = LETTER_SCENE.instantiate() as RumourLetterPickup
		lp.position = pos
		lp.respawn_enabled = false
		lp.respawn_delay = 6.0
		lp.visible = false
		lp.monitoring = false
		lp.picked_up.connect(_on_extra_letter_picked_up)
		add_child(lp)
		_pickups.append(lp)


func _build_unique_civilian_wardrobes() -> Array[Dictionary]:
	# Non-repeating European storybook ensembles for casual townsfolk
	var specs: Array = [
		["#B84A39", "#3B4A59", "#EFE5D1", "#9C3B44", "#4A2E1E", "#F2C6AA", "#4B3022", true, "briefcase"],
		["#2F6F6D", "#C89B54", "#F4EAD5", "#3A5F6E", "#CFA054", "#F4CBB2", "#593A28", false, "none"],
		["#D18E38", "#35493E", "#E6EEF2", "#8C3B32", "#2B1D16", "#ECC0A0", "#322723", true, "newspaper"],
		["#784F82", "#D6C5A9", "#F5E9DC", "#4B3D60", "#9C492A", "#F2C6AA", "#52372A", true, "none"],
		["#3E6990", "#6B5344", "#F6D992", "#2E4C6B", "#AEB5C0", "#DDA37E", "#3C2920", false, "none"],
		["#5E7F53", "#40384A", "#F0D3C8", "#B5484E", "#5E3824", "#F4CBB2", "#473228", true, "none"],
		["#9E4B5A", "#2C3540", "#DFECE9", "#75323E", "#1D2028", "#C58863", "#241F21", false, "briefcase"],
		["#4A7B9D", "#B86B43", "#F3EBDD", "#3A607A", "#7D5236", "#ECC0A0", "#4A3123", false, "newspaper"],
		["#C96D56", "#395266", "#E7DFCF", "#457D76", "#3B261C", "#DDA37E", "#523729", true, "newspaper"],
		["#3C5B4D", "#C29B6B", "#F2DDD5", "#2B4237", "#8F3F26", "#F2C6AA", "#412D23", true, "newspaper"],
		["#825F45", "#4D6478", "#E6D4B8", "#9C463B", "#261E1C", "#C58863", "#2D221D", true, "newspaper"],
		["#617C8C", "#A8524C", "#F6EFE2", "#405563", "#C7964E", "#F4CBB2", "#4F3728", false, "newspaper"],
		["#7C3E4A", "#576146", "#F2E6D4", "#5E2B35", "#AEB5C0", "#F2C6AA", "#4A3122", false, "none"],
		["#B58239", "#3B3E4C", "#E2ECE9", "#7C5824", "#5E3824", "#ECC0A0", "#3D2B1F", true, "briefcase"],
		["#4A827A", "#694B3E", "#F7E7CE", "#315953", "#2B1D16", "#DDA37E", "#38261D", false, "none"],
		["#D17A5A", "#46556B", "#EFE6D8", "#9E4C34", "#CFA054", "#F4CBB2", "#593927", false, "none"],
		["#4E7D5E", "#B5836B", "#F5EDE2", "#D95E52", "#4A2E1E", "#F2C6AA", "#4B3022", true, "flowers"],
		["#A65A38", "#324E4B", "#ECE2D0", "#7D3E23", "#7D5236", "#C58863", "#2B201B", false, "none"],
		["#8C4962", "#3C4654", "#EFE4D6", "#663245", "#5E3824", "#ECC0A0", "#3B281E", true, "none"],
		["#6A8569", "#784C3D", "#F4E8D4", "#B86E3C", "#D4A356", "#F4CBB2", "#4E3424", true, "none"],
		["#3B6682", "#C4A882", "#EDE7DC", "#26465C", "#9C492A", "#DDA37E", "#422C20", false, "none"],
		["#5D5378", "#9C7B4C", "#F0ECE1", "#443B5C", "#3D291E", "#ECC0A0", "#3A271E", true, "briefcase"],
	]
	var out: Array[Dictionary] = []
	for s: Array in specs:
		out.append({
			"coat": Color.html(String(s[0])),
			"pants": Color.html(String(s[1])),
			"shirt": Color.html(String(s[2])),
			"accent": Color.html(String(s[3])),
			"hat": Color.html(String(s[3])),
			"hair": Color.html(String(s[4])),
			"skin": Color.html(String(s[5])),
			"shoe": Color.html(String(s[6])),
			"show_hat": bool(s[7]),
			"prop_mode": String(s[8]),
		})
	return out


func _spawn_28_city_citizens() -> void:
	# 28 exact registered citizens (including the 2 central square chatting friends)
	var wardrobes: Array[Dictionary] = _build_unique_civilian_wardrobes()
	var w_idx: int = 0

	CityWaypointGraph.ensure_initialized()
	var loop_ids: Array = [
		[7, 8, 9, 10, 11, 10, 9, 8],
		[0, 7, 8, 9, 8, 7],
		[3, 12, 16, 17, 18, 23, 22, 23, 18, 17, 16, 12],
		[14, 19, 20, 21, 25, 24, 25, 21, 20, 19],
		[1, 26, 27, 28, 29, 27, 26],
		[2, 13, 14, 13, 12, 3],
		[6, 30, 31, 32, 31, 30],
		[32, 33, 32, 31],
		[4, 5, 6, 7, 0, 1, 2, 3],
		[22, 23, 24, 25, 24, 23],
	]
	var commuter_archs: PackedStringArray = [
		"tourist", "florist", "officer", "grandma", "florist",
		"journalist", "florist", "commuter", "officer", "commuter",
	]
	for i: int in range(loop_ids.size()):
		var ids: Array = loop_ids[i]
		var pts := PackedVector3Array()
		for nid: int in ids:
			pts.append(CityWaypointGraph.get_node_pos(nid))
		var arch: String = commuter_archs[i]
		var cfg: Dictionary = {}
		if arch != "officer":
			cfg = wardrobes[w_idx % wardrobes.size()]
			w_idx += 1
		var c := _create_citizen(
			pts[0], BusyCitizen.Routine.SIDEWALK_COMMUTER, 0.0, pts,
			cfg.get("coat", Color.WHITE), cfg.get("accent", Color.WHITE),
			i % 5, (i % 3) + 1, (i % 4 == 0), false, arch, cfg
		)
		if arch == "officer":
			_officers.append(c)

	# 2) 4 Bench Readers
	var readers: Array = [
		[Vector3(21.1, 0.0, 4.0), -90.0, Vector3(-1.8, 0.0, 0.0)],
		[Vector3(9.2, 0.24, -31.2), -35.0, Vector3(-2.0, 0.0, 0.5)],
		[Vector3(-22.6, 0.20, 32.0), 90.0, Vector3(-1.8, 0.0, 0.0)],
		[Vector3(-34.5, 1.45, 31.9), 180.0, Vector3(0.0, 0.0, 2.2)],
	]
	for ri: int in range(readers.size()):
		var r: Array = readers[ri]
		var cfg_r: Dictionary = wardrobes[w_idx % wardrobes.size()]
		w_idx += 1
		var cr: BusyCitizen = _create_citizen(
			r[0], BusyCitizen.Routine.BENCH_READER, deg_to_rad(float(r[1])), PackedVector3Array(),
			cfg_r["coat"], cfg_r["accent"],
			(ri + 1) % 5, 4, (ri % 2 == 0), false, "commuter", cfg_r
		)
		cr.standup_street_offset = r[2]

	# 3) 3 Shopkeepers (Bakery Chef & Florist keep uniforms; Bookshopkeeper unique)
	var shopkeepers: Array = [
		[Vector3(-36.0, 0.0, -5.6), 180.0, "#EFE5D1", "#B55035", "baker", {}],
		[Vector3(-43.0, 0.0, 2.2), 0.0, "#4B8442", "#D95E52", "florist", {}],
		[Vector3(-26.0, 0.0, -5.6), 180.0, "#7C3E4A", "#576146", "commuter", wardrobes[w_idx % wardrobes.size()]],
	]
	w_idx += 1
	for si: int in range(shopkeepers.size()):
		var sk: Array = shopkeepers[si]
		_create_citizen(
			sk[0], BusyCitizen.Routine.SHOPKEEPER, deg_to_rad(float(sk[1])), PackedVector3Array(),
			Color.html(sk[2]), Color.html(sk[3]),
			1 if si == 0 else 4, 0, si == 2, false, String(sk[4]), sk[5]
		)

	# 4) 6 Chatting Citizens (Central Plaza Fountain Pair + Cafés + Alpine Cottage Patio)
	var chatters: Array = [
		[Vector3(4.8, 0.0, -7.2), 90.0, 3, "tourist"],
		[Vector3(6.45, 0.0, -7.2), -90.0, 0, "florist"],
		[Vector3(-32.2, 0.0, 1.8), 110.0, 3, "waiter"],
		[Vector3(-33.6, 0.0, 1.8), -70.0, 0, "florist"],
		[Vector3(16.0, 0.0, -12.2), 140.0, 3, "commuter"],
		[Vector3(-36.2, 1.48, 36.2), 35.0, 5, "florist"],
	]
	for ci: int in range(chatters.size()):
		var ch: Array = chatters[ci]
		var cfg_c: Dictionary = wardrobes[w_idx % wardrobes.size()]
		w_idx += 1
		_create_citizen(
			ch[0], BusyCitizen.Routine.CHATTER, deg_to_rad(float(ch[1])), PackedVector3Array(),
			cfg_c["coat"], cfg_c["accent"],
			ci % 5, int(ch[2]), (ci == 2), false, String(ch[3]), cfg_c
		)

	# 5) Town Hall Mayor (standing behind podium at z=-35.2, facing South +Z toward the crowd!) + 4 Audience Citizens
	_mayor = _create_citizen(
		Vector3(0.0, 0.24, -36.1), BusyCitizen.Routine.MAYOR, PI, PackedVector3Array(),
		Color.html("#242D3C"), Color.html("#C4302B"), 5, 0, false, true, "mayor", {}
	) as MayorNPC
	_mayor.mayor_panicked.connect(_on_mayor_panicked)
	_mayor.reached_escape_car.connect(_on_mayor_reached_escape_car)

	var audience: Array = [
		[Vector3(-2.4, 0.24, -32.2), -24.0, "commuter"],
		[Vector3(-0.8, 0.24, -31.8), -8.0, "officer"],
		[Vector3(1.1, 0.24, -31.9), 10.0, "florist"],
		[Vector3(2.8, 0.24, -32.3), 24.0, "commuter"],
	]
	for ai: int in range(audience.size()):
		var aud: Array = audience[ai]
		var arch_a: String = String(aud[2])
		var cfg_a: Dictionary = {}
		if arch_a != "officer":
			cfg_a = wardrobes[w_idx % wardrobes.size()]
			w_idx += 1
		var ca := _create_citizen(
			aud[0], BusyCitizen.Routine.CHATTER, deg_to_rad(float(aud[1])), PackedVector3Array(),
			cfg_a.get("coat", Color.WHITE), cfg_a.get("accent", Color.WHITE),
			(ai + 2) % 5, 0, ai == 0, false, arch_a, cfg_a
		)
		if arch_a == "officer":
			_officers.append(ca)

	for c: BusyCitizen in _citizens:
		c.register_crowd_list(_citizens)

	if get_parent() != null:
		var env: Node = get_parent().get_node_or_null("Environment")
		if env != null:
			var pf: CityPathfinding = env.get_node_or_null("CityPathfinding") as CityPathfinding
			if pf != null:
				pf.register_citizens_for_debug(_citizens)


func _create_citizen(pos: Vector3, rout: int, facing_yaw: float, wps: PackedVector3Array, col: Color, sec_col: Color, hat: int, prop: int, glasses: bool, mayor: bool, arch: String = "commuter", wardrobe_cfg: Dictionary = {}) -> BusyCitizen:
	var c: BusyCitizen = (MAYOR_SCENE if mayor else CITIZEN_SCENE).instantiate() as BusyCitizen
	c.position = pos
	c.rotation.y = facing_yaw
	c.routine = rout
	c.home_facing_yaw = facing_yaw
	c.waypoints = wps
	c.outfit_color = col
	c.secondary_color = sec_col
	c.hat_style = hat
	c.prop_style = prop
	c.has_glasses = glasses
	c.is_mayor = mayor
	c.archetype = arch
	c.wardrobe_config = wardrobe_cfg
	if not wardrobe_cfg.is_empty():
		c.show_hat = bool(wardrobe_cfg.get("show_hat", true))
		c.hand_prop_mode = String(wardrobe_cfg.get("prop_mode", "auto"))
	c.infected.connect(_on_citizen_infected)
	c.citizen_calmed.connect(_on_citizen_calmed)
	c.officer_hijacked.connect(_on_officer_hijacked)
	c.officer_bumped.connect(_on_officer_bumped)
	c.officer_pursuit_escaped.connect(_on_officer_pursuit_escaped)
	c.officer_tripped_on_player.connect(_on_officer_tripped_on_player)
	c.officer_backup_requested.connect(_on_officer_backup_requested)
	c.tourist_photo_viral.connect(_on_tourist_photo_viral)
	c.journalist_reached_newsstand.connect(_on_journalist_reached_newsstand)
	c.gossip_huddle_completed.connect(_on_gossip_huddle_completed)
	c.flyer_read_completed.connect(_on_flyer_read_completed)
	add_child(c)
	_citizens.append(c)
	return c


func _build_courtyard_confetti_and_drop_prop() -> void:
	# Thin, fluttering multi-color paper strip confetti (replaces chunky yellow rectangles!)
	_courtyard_confetti = GPUParticles3D.new()
	_courtyard_confetti.position = Vector3(0.0, 1.8, -33.8)
	_courtyard_confetti.emitting = false
	_courtyard_confetti.amount = 54
	_courtyard_confetti.lifetime = 2.0
	_courtyard_confetti.one_shot = true
	_courtyard_confetti.explosiveness = 0.88

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 1.6
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 80.0
	pm.initial_velocity_min = 3.2
	pm.initial_velocity_max = 6.2
	pm.gravity = Vector3(0, -3.6, 0)
	pm.damping_min = 1.2
	pm.damping_max = 2.2
	pm.angular_velocity_min = -320.0
	pm.angular_velocity_max = 320.0
	pm.scale_min = 0.75
	pm.scale_max = 1.25
	var confetti_grad := Gradient.new()
	confetti_grad.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	confetti_grad.colors = PackedColorArray([
		Color.html("#F5C542"),
		Color.html("#E15A46"),
		Color.html("#38BDF8"),
		Color.html("#F8F4E6"),
	])
	var confetti_ramp := GradientTexture1D.new()
	confetti_ramp.gradient = confetti_grad
	pm.color_initial_ramp = confetti_ramp
	_courtyard_confetti.process_material = pm

	var qm := QuadMesh.new()
	qm.size = Vector2(0.095, 0.036)
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	qm.material = mat
	_courtyard_confetti.draw_pass_1 = qm
	add_child(_courtyard_confetti)

	# Lightweight curling white feathers burst during Twist 1 (3 Pigeons in a Suit)
	_pond_feathers = GPUParticles3D.new()
	_pond_feathers.name = "PondTwistFeathers"
	_pond_feathers.emitting = false
	_pond_feathers.amount = 26
	_pond_feathers.lifetime = 3.0
	_pond_feathers.one_shot = true
	_pond_feathers.explosiveness = 0.72
	var fpm := ParticleProcessMaterial.new()
	fpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	fpm.emission_sphere_radius = 1.2
	fpm.direction = Vector3(0.0, 1.0, 0.0)
	fpm.spread = 85.0
	fpm.initial_velocity_min = 1.8
	fpm.initial_velocity_max = 3.6
	fpm.gravity = Vector3(0.0, -1.2, 0.0)
	fpm.damping_min = 1.8
	fpm.damping_max = 2.8
	fpm.angular_velocity_min = -140.0
	fpm.angular_velocity_max = 140.0
	fpm.scale_min = 0.85
	fpm.scale_max = 1.35
	_pond_feathers.process_material = fpm
	var fqm := QuadMesh.new()
	fqm.size = Vector2(0.14, 0.055)
	var fmat := StandardMaterial3D.new()
	fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.albedo_color = Color.html("#F7F9FC")
	fqm.material = fmat
	_pond_feathers.draw_pass_1 = fqm
	add_child(_pond_feathers)

	_falling_drop_letter = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.46, 0.05, 0.32)
	var em := StandardMaterial3D.new()
	em.albedo_color = Color(0.98, 0.93, 0.78, 1.0)
	em.emission_enabled = true
	em.emission = Color(1.0, 0.86, 0.42, 1.0)
	em.emission_energy_multiplier = 0.55
	bm.material = em
	_falling_drop_letter.mesh = bm
	_falling_drop_letter.visible = false
	add_child(_falling_drop_letter)

	# Expanding Megaphone PA Shockwave Ring
	var rm := TorusMesh.new()
	rm.inner_radius = 0.85
	rm.outer_radius = 1.05
	_shockwave_mat = StandardMaterial3D.new()
	_shockwave_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shockwave_mat.albedo_color = Color(0.38, 0.78, 1.0, 0.9)
	_shockwave_mat.emission_enabled = true
	_shockwave_mat.emission = Color(0.38, 0.78, 1.0, 1.0)
	_shockwave_mat.emission_energy_multiplier = 0.85
	rm.material = _shockwave_mat
	_shockwave_ring = MeshInstance3D.new()
	_shockwave_ring.mesh = rm
	_shockwave_ring.visible = false
	_shockwave_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shockwave_ring)

	# Directional Forward Megaphone Cone Wave Visual (7.2m forward fan)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.35
	cm.bottom_radius = 4.8
	cm.height = 7.2
	cm.radial_segments = 20
	_megaphone_cone_mat = StandardMaterial3D.new()
	_megaphone_cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_megaphone_cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_megaphone_cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_megaphone_cone_mat.albedo_color = Color(0.35, 0.82, 1.0, 0.42)
	cm.material = _megaphone_cone_mat
	_megaphone_cone = MeshInstance3D.new()
	_megaphone_cone.mesh = cm
	_megaphone_cone.visible = false
	_megaphone_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_megaphone_cone)


func _build_gossip_arc_pool() -> void:
	var sm := SphereMesh.new()
	sm.radius = 0.11
	sm.height = 0.22
	sm.radial_segments = 8
	sm.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.84, 0.25, 1.0)
	sm.material = mat
	for i: int in range(36):
		var d := MeshInstance3D.new()
		d.mesh = sm
		d.visible = false
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(d)
		_arc_dots.append(d)


func _spawn_gossip_arc(from_pos: Vector3, to_pos: Vector3) -> void:
	var indices: Array[int] = []
	for i: int in range(_arc_dots.size()):
		if not _arc_dots[i].visible:
			indices.append(i)
			_arc_dots[i].visible = true
			_arc_dots[i].scale = Vector3.ONE
			if indices.size() >= 4:
				break
	if indices.is_empty():
		return
	_active_arcs.append({
		"from": from_pos,
		"to": to_pos,
		"t": 0.0,
		"dots": indices,
	})


func _update_gossip_arcs(delta: float) -> void:
	var keep: Array[Dictionary] = []
	for arc: Dictionary in _active_arcs:
		var t: float = float(arc["t"]) + delta * 2.2
		arc["t"] = t
		var dots: Array = arc["dots"]
		if t >= 1.0:
			for idx: int in dots:
				_arc_dots[idx].visible = false
			continue
		var a: Vector3 = arc["from"]
		var b: Vector3 = arc["to"]
		for k: int in range(dots.size()):
			var local_t: float = clampf(t - float(k) * 0.08, 0.0, 1.0)
			var p: Vector3 = a.lerp(b, local_t)
			p.y += sin(local_t * PI) * 1.4
			var dot: MeshInstance3D = _arc_dots[int(dots[k])]
			dot.global_position = p
			var s: float = (1.0 - float(k) * 0.16) * (1.0 - t * 0.4)
			dot.scale = Vector3(s, s, s)
		keep.append(arc)
	_active_arcs = keep


func _find_drop_candidate(pos: Vector3, radius: float) -> BusyCitizen:
	var best: BusyCitizen = null
	var best_d2: float = radius * radius
	for c: BusyCitizen in _citizens:
		if not is_instance_valid(c):
			continue
		var dx: float = c.global_position.x - pos.x
		var dz: float = c.global_position.z - pos.z
		var d2: float = dx * dx + dz * dz
		if d2 <= best_d2:
			if not c.is_infected or best == null:
				best_d2 = d2
				best = c
	return best


func _find_nearest_unaware_within(pos: Vector3, radius: float, skip_citizen: BusyCitizen = null) -> BusyCitizen:
	var best: BusyCitizen = null
	var best_d2: float = radius * radius
	for c: BusyCitizen in _citizens:
		if c == skip_citizen or not is_instance_valid(c) or c.is_infected:
			continue
		var d2: float = c.global_position.distance_squared_to(pos)
		if d2 <= best_d2:
			best_d2 = d2
			best = c
	return best


func _find_nearest_active_pickup(pos: Vector3) -> RumourLetterPickup:
	var best: RumourLetterPickup = null
	var best_d2: float = 1e12
	for lp: RumourLetterPickup in _pickups:
		if lp != null and is_instance_valid(lp) and not lp.is_collected and lp.visible:
			var d2: float = lp.global_position.distance_squared_to(pos)
			if d2 < best_d2:
				best_d2 = d2
				best = lp
	return best


func _on_extra_letter_picked_up(_p: PlayerPigeon) -> void:
	if sfx != null:
		sfx.play_pickup()
		sfx.play_check_ding()


func _on_pigeon_letters_changed(held: int, max_count: int) -> void:
	if objective_hud != null and gameplay_active:
		objective_hud.set_letter_pouch(held, max_count, held == 0)


func _on_pigeon_dropped_letter_detailed(drop_pos: Vector3, _has_ground: bool, is_perfect: bool) -> void:
	if not gameplay_active or pigeon == null or _finale_cutscene_active:
		return

	# Check Escape Car chase bonk!
	if town_decor != null and town_decor.is_escape_car_driving() and not _bonus_style_awarded:
		var car_pos: Vector3 = town_decor.get_escape_car_world_pos()
		if drop_pos.distance_squared_to(car_pos) <= 24.0 or pigeon.global_position.distance_squared_to(car_pos) <= 24.0:
			_launch_drop_prop(car_pos + Vector3(0.0, 1.4, 0.0), null, "car", is_perfect)
			return

	# Trigger Officer Pursuit if dropping inside an Officer's sight cone
	for off: BusyCitizen in _officers:
		if is_instance_valid(off) and not off.is_infected and off.is_pos_in_sight_cone(drop_pos):
			off.start_officer_pursuit(pigeon.global_position)

	# Smart Bypass: decoy drop near park bench valve shuts off lawn sprinklers for 12s!
	if town_decor != null and town_decor.has_method("shut_off_sprinklers"):
		if drop_pos.distance_squared_to(Vector3(-26.8, 0.22, 22.8)) <= 16.0:
			town_decor.call("shut_off_sprinklers", 12.0)
			if objective_hud != null:
				objective_hud.show_style_bonus_banner("SPRINKLERS OFF! (12s)")
	# Check Newsstand Bomb
	if _newsstand != null and _newsstand.is_pos_in_trigger_zone(drop_pos):
		_launch_drop_prop(_newsstand.global_position + Vector3(0.0, 1.4, 0.0), null, "newsstand", is_perfect)
		return

	var target: BusyCitizen = _find_drop_candidate(drop_pos, 2.2)
	if target == null:
		return
	_launch_drop_prop(target.global_position + Vector3(0.0, 1.35, 0.0), target, "citizen", is_perfect)


func _launch_drop_prop(end_world: Vector3, citizen_target: BusyCitizen, mode: String, is_perfect: bool = false) -> void:
	_drop_start_w = pigeon.global_position + Vector3(0.0, 0.35, 0.0)
	_drop_end_w = end_world
	_drop_anim_t = 0.0
	_drop_anim_active = true
	_pending_drop_citizen = citizen_target
	_pending_drop_mode = mode
	_pending_drop_perfect = is_perfect
	if _falling_drop_letter != null:
		_falling_drop_letter.visible = true
		_falling_drop_letter.global_position = _drop_start_w


func _complete_pending_drop() -> void:
	match _pending_drop_mode:
		"car":
			_trigger_car_bonk()
		"newsstand":
			if _newsstand != null:
				_newsstand.trigger_bomb()
		"citizen":
			if _pending_drop_citizen != null and is_instance_valid(_pending_drop_citizen):
				_apply_direct_letter_hit(_pending_drop_citizen, _pending_drop_perfect)
	_pending_drop_citizen = null
	_pending_drop_mode = ""
	_pending_drop_perfect = false


func _can_trigger_mayor() -> bool:
	var sp_cnt: int = int(_setpiece_news_hit) + int(_setpiece_bell_hit) + int(_setpiece_officer_hit)
	return infected_count >= 16 or (infected_count >= 10 and sp_cnt >= 1)


func _pop_score_world(world_pos: Vector3, pts: int, suffix: String = "", col: Color = Color.html("#F5C542")) -> void:
	if objective_hud == null or camera_rig == null or not gameplay_active:
		return
	var cam: Camera3D = camera_rig.get_active_camera()
	var txt: String = "+%d%s" % [pts, ("  " + suffix) if not suffix.is_empty() else ""]
	objective_hud.spawn_floating_score(world_pos, cam, txt, col)


func _apply_direct_letter_hit(center_citizen: BusyCitizen, is_perfect: bool) -> void:
	if center_citizen.is_mayor and not _can_trigger_mayor():
		if center_citizen._bubble != null:
			center_citizen._bubble.pop_line("Scheduled briefing in progress. Shoo.", 2.0)
		return

	var newly_scored: bool = (not center_citizen.is_infected and not center_citizen.is_mayor)
	var sm: Node = get_node_or_null("/root/ScoreManager")
	var pts: int = 250 if is_perfect else 100
	if newly_scored:
		_register_chain_spread()
		if sm != null and sm.has_method("record_direct_drop"):
			pts = int(sm.call("record_direct_drop", is_perfect))
		_perfect_drops_count = int(sm.get("perfect_drops_count")) if sm != null else (_perfect_drops_count + (1 if is_perfect else 0))

	if is_perfect and newly_scored:
		_add_buzz(22.0)
		_trigger_perfect_hitstop()
		var am: Node = get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_perfect_drop"):
			am.call("play_perfect_drop")
		var hm_pd: Node = get_node_or_null("/root/HapticsManager")
		if hm_pd != null and hm_pd.has_method("on_perfect_drop"):
			hm_pd.call("on_perfect_drop")
		if camera_rig != null:
			camera_rig.trigger_micro_shake(0.11, 0.14)
		_pop_score_world(center_citizen.global_position + Vector3(0.0, 2.2, 0.0), pts, "PERFECT!", Color.html("#FDE047"))
		if objective_hud != null:
			objective_hud.show_style_bonus_banner("IMPECCABLE DELIVERY (+%d)" % pts)
	else:
		_add_buzz(10.0)
		if sfx != null:
			sfx.play_rumour_drop(_chain_count)
		if newly_scored:
			_pop_score_world(center_citizen.global_position + Vector3(0.0, 2.1, 0.0), pts, "", Color.html("#FAF3E3"))

	# Strictly infects the direct hit citizen ONLY — zero wireless radius blast!
	center_citizen.catch_rumor(true, is_perfect and newly_scored)


func _trigger_perfect_hitstop() -> void:
	Engine.time_scale = 0.08
	_hitstop_end_msec = Time.get_ticks_msec() + 60
	_trigger_comic_speedlines(0.88, Color(1.0, 0.90, 0.36, 0.85))


func _get_seed_short_claim() -> String:
	match _active_story_twist:
		1:
			return "The Mayor is 3 pigeons in a coat"
		2:
			return "The Mayor hid the giant croissant"
		_:
			return "The Mayor's hat has an orbital permit"


func _mutate_rumor_for_archetype(archetype: String) -> String:
	var key: String = archetype.to_lower()
	match _active_story_twist:
		1:
			match key:
				"baker": return "3 pigeons kneading sourdough in City Hall"
				"florist": return "Suspicious molting near the tulip stand"
				"tourist": return "Rare triple-pigeon civic photo trending!"
				"journalist": return "BREAKING: Mayor coos during budget vote"
				"grandma": return "I saw six wings under that pinstripe suit!"
				"waiter": return "He ordered birdseed 'on the rocks'!"
				"officer": return "CODE 4B: Official is mostly feathers"
				_: return "Municipal decree signed with a talon"
		2:
			match key:
				"baker": return "Giant butter croissant missing from vault!"
				"florist": return "Mayor smells faintly of flaky glaze"
				"tourist": return "Selfie shows crumbs under his top hat"
				"journalist": return "EXTRA: Secret pastry tax rumored!"
				"grandma": return "He hoarded the whole Sunday bakery!"
				"waiter": return "VIP espresso served with stolen croissant"
				"officer": return "CODE CRUMB: Suspect armed with baguette"
				_: return "City seal replaced with a puff pastry"
		_:
			match key:
				"baker": return "Sourdough dossier says he's extraterrestrial"
				"florist": return "Mayor blinks sideways at the geraniums!"
				"tourist": return "Viral snap confirms green cheek glow"
				"journalist": return "BREAKING: Alien Mayor denies saucer!"
				"grandma": return "His umbrella is a mothership beacon!"
				"waiter": return "Blood type listed as 'Sparkling Comet'"
				"officer": return "CODE UFO: Top hat transmitting telemetry"
				_: return "Orbital permit stamped EYES ONLY"


func _trigger_comic_speedlines(peak: float = 0.72, col: Color = Color(1.0, 0.96, 0.84, 0.78)) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	if save_mgr != null and save_mgr.has_method("get_setting") and bool(save_mgr.call("get_setting", "reduce_motion", false)):
		return
	if _speedline_mat == null:
		return
	_speedline_intensity = maxf(_speedline_intensity, clampf(peak, 0.1, 1.0))
	_speedline_mat.set_shader_parameter("line_color", col)
	_speedline_mat.set_shader_parameter("intensity", _speedline_intensity)


func _build_comic_speedline_overlay() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var shader: Shader = load("res://shaders/anime_speedlines.gdshader") as Shader
	if shader == null:
		return
	_speedline_layer = CanvasLayer.new()
	_speedline_layer.name = "ComicSpeedlineLayer"
	_speedline_layer.layer = 40
	add_child(_speedline_layer)
	_speedline_rect = ColorRect.new()
	_speedline_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_speedline_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speedline_rect.color = Color(1, 1, 1, 1)
	_speedline_mat = ShaderMaterial.new()
	_speedline_mat.shader = shader
	_speedline_mat.set_shader_parameter("intensity", 0.0)
	_speedline_mat.set_shader_parameter("line_density", 64.0)
	_speedline_mat.set_shader_parameter("speed", 22.0)
	_speedline_rect.material = _speedline_mat
	_speedline_layer.add_child(_speedline_rect)


func _build_finale_cinema_overlay() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_finale_cinema_layer = CanvasLayer.new()
	_finale_cinema_layer.name = "FinaleCinemaLayer"
	_finale_cinema_layer.layer = 35
	_finale_cinema_layer.visible = false
	add_child(_finale_cinema_layer)

	var gold_line_sb := StyleBoxFlat.new()
	gold_line_sb.bg_color = Color.html("#131D2D")
	gold_line_sb.border_width_bottom = 2
	gold_line_sb.border_color = Color.html("#F5C542")

	_finale_bar_top = ColorRect.new()
	_finale_bar_top.color = Color.html("#131D2D")
	_finale_bar_top.anchor_left = 0.0
	_finale_bar_top.anchor_right = 1.0
	_finale_bar_top.anchor_top = 0.0
	_finale_bar_top.anchor_bottom = 0.0
	_finale_bar_top.offset_bottom = 58.0
	_finale_bar_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_finale_cinema_layer.add_child(_finale_bar_top)

	var top_trim := ColorRect.new()
	top_trim.color = Color.html("#F5C542")
	top_trim.anchor_left = 0.0
	top_trim.anchor_right = 1.0
	top_trim.anchor_top = 1.0
	top_trim.anchor_bottom = 1.0
	top_trim.offset_top = -2.0
	top_trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_finale_bar_top.add_child(top_trim)

	_finale_bar_bot = ColorRect.new()
	_finale_bar_bot.color = Color.html("#131D2D")
	_finale_bar_bot.anchor_left = 0.0
	_finale_bar_bot.anchor_right = 1.0
	_finale_bar_bot.anchor_top = 1.0
	_finale_bar_bot.anchor_bottom = 1.0
	_finale_bar_bot.offset_top = -62.0
	_finale_bar_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_finale_cinema_layer.add_child(_finale_bar_bot)

	var bot_trim := ColorRect.new()
	bot_trim.color = Color.html("#F5C542")
	bot_trim.anchor_left = 0.0
	bot_trim.anchor_right = 1.0
	bot_trim.anchor_top = 0.0
	bot_trim.anchor_bottom = 0.0
	bot_trim.offset_bottom = 2.0
	bot_trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_finale_bar_bot.add_child(bot_trim)

	_finale_stamp_panel = PanelContainer.new()
	var sp_sb := StyleBoxFlat.new()
	sp_sb.bg_color = Color(0.075, 0.114, 0.176, 0.94)
	sp_sb.border_color = Color.html("#F5C542")
	sp_sb.set_border_width_all(2)
	sp_sb.set_corner_radius_all(6)
	sp_sb.content_margin_left = 14.0
	sp_sb.content_margin_right = 14.0
	sp_sb.content_margin_top = 6.0
	sp_sb.content_margin_bottom = 6.0
	_finale_stamp_panel.add_theme_stylebox_override("panel", sp_sb)
	_finale_stamp_panel.anchor_left = 0.0
	_finale_stamp_panel.anchor_top = 1.0
	_finale_stamp_panel.anchor_bottom = 1.0
	_finale_stamp_panel.offset_left = 26.0
	_finale_stamp_panel.offset_top = -132.0
	_finale_stamp_panel.offset_bottom = -74.0
	_finale_stamp_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	_finale_stamp_kicker = Label.new()
	_finale_stamp_kicker.text = "BREAKING FINALE  •  THE DAILY CRUMB"
	_finale_stamp_kicker.add_theme_font_size_override("font_size", 10)
	_finale_stamp_kicker.add_theme_color_override("font_color", Color.html("#F5C542"))
	v.add_child(_finale_stamp_kicker)
	_finale_stamp_title = Label.new()
	_finale_stamp_title.text = "THE MAYOR BOLTS!"
	_finale_stamp_title.add_theme_font_size_override("font_size", 18)
	_finale_stamp_title.add_theme_color_override("font_color", Color.html("#F8F4E6"))
	v.add_child(_finale_stamp_title)
	_finale_stamp_panel.add_child(v)
	_finale_cinema_layer.add_child(_finale_stamp_panel)

	_finale_skip_lbl = Label.new()
	_finale_skip_lbl.text = "Press [SPACE] to Skip to Front Page"
	_finale_skip_lbl.anchor_left = 1.0
	_finale_skip_lbl.anchor_right = 1.0
	_finale_skip_lbl.anchor_top = 1.0
	_finale_skip_lbl.anchor_bottom = 1.0
	_finale_skip_lbl.offset_left = -290.0
	_finale_skip_lbl.offset_right = -24.0
	_finale_skip_lbl.offset_top = -42.0
	_finale_skip_lbl.offset_bottom = -16.0
	_finale_skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_finale_skip_lbl.add_theme_font_size_override("font_size", 12)
	_finale_skip_lbl.add_theme_color_override("font_color", Color(0.97, 0.96, 0.90, 0.78))
	_finale_skip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_finale_cinema_layer.add_child(_finale_skip_lbl)


func _set_finale_cinema_visible(vis: bool) -> void:
	if _finale_cinema_layer != null:
		_finale_cinema_layer.visible = vis


func _set_finale_beat_stamp(title_txt: String, kicker_txt: String = "BREAKING FINALE  •  THE DAILY CRUMB") -> void:
	if _finale_stamp_title != null:
		_finale_stamp_title.text = title_txt
	if _finale_stamp_kicker != null:
		_finale_stamp_kicker.text = kicker_txt
	if _finale_stamp_panel != null and _finale_cinema_layer != null and _finale_cinema_layer.visible:
		_finale_stamp_panel.pivot_offset = Vector2(0.0, _finale_stamp_panel.size.y * 0.5)
		_finale_stamp_panel.scale = Vector2(0.88, 0.88)
		var stw: Tween = create_tween()
		stw.tween_property(_finale_stamp_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _unhandled_input(event: InputEvent) -> void:
	if not _finale_cutscene_active or _victory_shown or _finale_skip_requested:
		return
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo and kev.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			_skip_finale_to_newspaper()


func _skip_finale_to_newspaper() -> void:
	if _finale_skip_requested or _victory_shown:
		return
	_finale_skip_requested = true
	if _finale_tween != null and _finale_tween.is_valid():
		_finale_tween.kill()
	_finale_tween = null
	var pond_c: Vector3 = town_decor.get_pond_center() if town_decor != null else Vector3(-23.5, 0.40, 23.8)
	var perch_pos: Vector3 = Vector3(-21.46, 0.66, 26.10)
	var cam_anchor: Vector3 = pond_c + Vector3(0.4, 1.15, -0.2)
	var cam_world_pos: Vector3 = cam_anchor + Vector3(-sin(deg_to_rad(32.0)) * cos(deg_to_rad(11.5)) * 8.0, sin(deg_to_rad(11.5)) * 8.0, cos(deg_to_rad(32.0)) * cos(deg_to_rad(11.5)) * 8.0)
	huddle_scheduler.reset()
	ComicBubble3D.clear_all_bubbles()
	for c: BusyCitizen in _citizens:
		if is_instance_valid(c) and not c.is_mayor:
			c.enter_finale_stand_frozen()
	if _mayor != null and is_instance_valid(_mayor):
		var arc_start: Vector3 = Vector3(-23.5, 0.66, 20.8)
		_mayor.begin_finale_sprint(arc_start)
		_mayor.reveal_story_twist(_active_story_twist)
		_mayor.begin_pond_bobbing(pond_c, cam_world_pos)
	if pigeon != null:
		pigeon.set_letters(0)
		pigeon.set_finale_clean_scarf(true)
		pigeon.set_cinematic_hero_pose(perch_pos, deg_to_rad(-82.0), false, 0.0, 0.2, 0.14, deg_to_rad(18.0), 0.38, false)
	if camera_rig != null:
		camera_rig.set_cinematic_pose(cam_anchor, deg_to_rad(-32.0), deg_to_rad(-11.5), 8.0, 52.0, true)
	_set_finale_cinema_visible(false)
	_capture_finale_snapshot_safe()
	_open_victory_newspaper()


func _build_chaos_atmosphere_refs() -> void:
	var p: Node = get_parent()
	if p != null:
		for ch: Node in p.get_children():
			if ch is DirectionalLight3D and _sun_light == null:
				_sun_light = ch as DirectionalLight3D
				_base_sun_color = _sun_light.light_color
				_base_sun_energy = minf(0.90, _sun_light.light_energy)
			elif ch is WorldEnvironment and _world_env == null:
				_world_env = ch as WorldEnvironment
				if _world_env.environment != null:
					_base_fog_color = _world_env.environment.fog_light_color
					_base_ambient_color = _world_env.environment.ambient_light_color
					_base_ambient_energy = _world_env.environment.ambient_light_energy
					if _world_env.environment.sky != null and _world_env.environment.sky.sky_material is ProceduralSkyMaterial:
						var psm: ProceduralSkyMaterial = _world_env.environment.sky.sky_material as ProceduralSkyMaterial
						_base_sky_top = psm.sky_top_color
						_base_sky_horizon = psm.sky_horizon_color
	# Warm golden plaza lanterns for Twilight Gala edition
	var lantern_positions: Array[Vector3] = [
		Vector3(0.0, 4.2, 0.0),       # Fountain glow
		Vector3(10.0, 4.0, 4.0),      # Newsstand
		Vector3(-9.5, 4.4, -14.0),    # Town square west
		Vector3(11.0, 4.8, -18.0),    # Town hall / clock approach
		Vector3(-22.0, 3.8, 22.0),    # Koi pond finale glow
	]
	for i: int in range(lantern_positions.size()):
		var lgt := OmniLight3D.new()
		lgt.name = "TwilightLantern_%d" % i
		lgt.light_color = Color(1.0, 0.74, 0.34, 1.0)
		lgt.light_energy = 2.8
		lgt.omni_range = 19.0
		lgt.shadow_enabled = false
		lgt.position = lantern_positions[i]
		lgt.visible = false
		add_child(lgt)
		_twilight_lanterns.append(lgt)
	# Camera flash light for viral tourist snaps
	_flash_light = OmniLight3D.new()
	_flash_light.name = "TouristFlashBurst"
	_flash_light.light_color = Color(1.0, 0.97, 0.85, 1.0)
	_flash_light.light_energy = 4.5
	_flash_light.omni_range = 10.5
	_flash_light.shadow_enabled = false
	_flash_light.visible = false
	add_child(_flash_light)
	# Loose windblown newspaper sheets revealed as panic rises
	var sheet_mesh := BoxMesh.new()
	sheet_mesh.size = Vector3(0.42, 0.012, 0.56)
	var sheet_mat := StandardMaterial3D.new()
	sheet_mat.albedo_color = Color.html("#F8F4E6")
	sheet_mat.roughness = 0.88
	sheet_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i: int in range(10):
		var mi := MeshInstance3D.new()
		mi.name = "ChaosPaper_%d" % i
		mi.mesh = sheet_mesh
		mi.material_override = sheet_mat
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_chaos_papers.append(mi)


func apply_twilight_mode(enabled: bool) -> void:
	_twilight_mode = enabled
	for lgt: OmniLight3D in _twilight_lanterns:
		if is_instance_valid(lgt):
			lgt.visible = enabled
	_apply_chaos_lighting(_cur_chaos_tint)


func _apply_chaos_lighting(t: float) -> void:
	if _sun_light != null and is_instance_valid(_sun_light):
		if _twilight_mode:
			var moon_col := Color(0.62, 0.72, 0.96, 1.0).lerp(Color(0.95, 0.72, 0.56, 1.0), t * 0.45)
			_sun_light.light_color = moon_col
			_sun_light.light_energy = 0.68
		else:
			var dramatic_sun := Color(1.0, 0.84, 0.64, 1.0)
			_sun_light.light_color = _base_sun_color.lerp(dramatic_sun, t * 0.72)
			# Respect art direction ceiling: DirectionalLight3D.light_energy <= 0.90
			_sun_light.light_energy = clampf(_base_sun_energy, 0.75, 0.90)
	if _world_env != null and is_instance_valid(_world_env) and _world_env.environment != null:
		var env: Environment = _world_env.environment
		if _twilight_mode:
			env.fog_light_color = Color(0.18, 0.22, 0.36, 1.0).lerp(Color(0.30, 0.22, 0.32, 1.0), t * 0.5)
			env.ambient_light_color = Color(0.26, 0.33, 0.54, 1.0)
			env.ambient_light_energy = 0.30
			if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
				var psm: ProceduralSkyMaterial = env.sky.sky_material as ProceduralSkyMaterial
				psm.sky_top_color = Color(0.055, 0.085, 0.19, 1.0)
				psm.sky_horizon_color = Color(0.32, 0.22, 0.38, 1.0).lerp(Color(0.55, 0.28, 0.26, 1.0), t * 0.45)
		else:
			var warm_fog := Color(0.88, 0.78, 0.68, 1.0)
			env.fog_light_color = _base_fog_color.lerp(warm_fog, t * 0.55)
			env.ambient_light_color = _base_ambient_color
			env.ambient_light_energy = _base_ambient_energy
			if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
				var psm2: ProceduralSkyMaterial = env.sky.sky_material as ProceduralSkyMaterial
				psm2.sky_top_color = _base_sky_top
				psm2.sky_horizon_color = _base_sky_horizon


func _update_chaos_papers(_delta: float, panic_norm: float) -> void:
	if _chaos_papers.is_empty():
		return
	var active_papers: int = 0
	if panic_norm >= 0.30:
		active_papers = clampi(int(round(lerpf(0.0, float(_chaos_papers.size()), (panic_norm - 0.30) / 0.70))), 0, _chaos_papers.size())
	for i: int in range(_chaos_papers.size()):
		var mi: MeshInstance3D = _chaos_papers[i]
		if not is_instance_valid(mi):
			continue
		if i >= active_papers:
			mi.visible = false
			continue
		mi.visible = true
		var ph: float = _chaos_phase_t * (0.42 + float(i % 3) * 0.14) + float(i) * 1.15
		var rad: float = 6.5 + float(i) * 1.9 + sin(ph * 1.3) * 2.2
		var x: float = cos(ph) * rad
		var z: float = sin(ph * 0.9) * rad
		var y: float = 1.6 + absf(sin(ph * 2.1 + float(i))) * (2.6 + panic_norm * 2.4)
		mi.global_position = Vector3(x, y, z)
		mi.rotation = Vector3(sin(ph * 3.1) * 0.7, ph * 2.0, cos(ph * 2.7) * 0.6)


func _add_buzz(amount: float) -> void:
	_buzz_value = clampf(_buzz_value + amount, 0.0, 100.0)
	_refresh_buzz_hype()


func _refresh_buzz_hype() -> void:
	var panic_now: int = get_panic_percent()
	if panic_now >= 65 or _buzz_value >= 75.0:
		_buzz_hype_mult = 3
		BusyCitizen.global_buzz_speed_mult = 1.25
		if pigeon != null and pigeon.has_method("set_perfect_window_tightness"):
			pigeon.call("set_perfect_window_tightness", 0.76)
	elif panic_now >= 30 or _buzz_value >= 35.0:
		_buzz_hype_mult = 2
		BusyCitizen.global_buzz_speed_mult = 1.20
		if pigeon != null and pigeon.has_method("set_perfect_window_tightness"):
			pigeon.call("set_perfect_window_tightness", 0.85)
	else:
		_buzz_hype_mult = 1
		BusyCitizen.global_buzz_speed_mult = 1.0
		if pigeon != null and pigeon.has_method("set_perfect_window_tightness"):
			pigeon.call("set_perfect_window_tightness", 1.05)


func _on_pigeon_swooped() -> void:
	if not gameplay_active or pigeon == null or _finale_cutscene_active:
		return

	if town_decor != null and town_decor.is_escape_car_driving() and not _bonus_style_awarded:
		if pigeon.global_position.distance_squared_to(town_decor.get_escape_car_world_pos()) <= 19.36:
			_trigger_car_bonk()
			return

	# Check Officer bump interrupt while shushing!
	for off: BusyCitizen in _officers:
		if is_instance_valid(off) and not off.is_infected and off.is_in_shush_warning_window():
			if off.global_position.distance_squared_to(pigeon.global_position) <= 10.24:
				off.react_to_swoop(false)
				break

	# Strict close-range Direct Whisper (<= 2.6m)
	var whispered: bool = false
	if _whisper_cooldown <= 0.0:
		var near_u: BusyCitizen = _find_nearest_unaware_within(pigeon.global_position, 2.6)
		if near_u != null:
			if near_u.is_mayor and not _can_trigger_mayor():
				if near_u._bubble != null:
					near_u._bubble.pop_line("SHOO, BIRD!", 1.8)
			else:
				_whisper_cooldown = 1.2
				_register_chain_spread()
				_add_buzz(8.0)
				var sm_w: Node = get_node_or_null("/root/ScoreManager")
				var w_pts: int = 80
				if sm_w != null and sm_w.has_method("record_swoop_whisper"):
					w_pts = int(sm_w.call("record_swoop_whisper"))
				_pop_score_world(near_u.global_position + Vector3(0.0, 2.1, 0.0), w_pts, "WHISPER", Color.html("#86EFAC"))
				near_u.catch_rumor(true, false)
				if sfx != null:
					sfx.play_rumour_drop(_chain_count)
				whispered = true

	var startled_any: bool = false
	for c: BusyCitizen in _citizens:
		if not is_instance_valid(c):
			continue
		if c.global_position.distance_squared_to(pigeon.global_position) <= 14.4:
			c.react_to_swoop(false)
			startled_any = true
	_check_wedding_photobomb(pigeon.global_position)
	if (startled_any or whispered) and sfx != null:
		sfx.play_chirp()


func _on_pigeon_taunt_chirp(origin: Vector3) -> void:
	if not gameplay_active or _finale_cutscene_active:
		return
	var lured_any: bool = false
	for off: BusyCitizen in _officers:
		if is_instance_valid(off) and not off.is_infected and off.global_position.distance_squared_to(origin) <= 90.25:
			if off.distract_by_chirp(origin):
				lured_any = true
	if lured_any:
		_pop_score_world(origin + Vector3(0.0, 1.8, 0.0), 0, "DECOY COO!", Color.html("#93C5FD"))
	_check_wedding_photobomb(origin)


func _check_wedding_photobomb(origin: Vector3) -> void:
	if _wedding_photobomb_done:
		return
	if origin.distance_squared_to(WEDDING_PHOTO_POS) <= 12.25:
		_wedding_photobomb_done = true
		var sm: Node = get_node_or_null("/root/ScoreManager")
		var w_pts: int = 200
		if sm != null and sm.has_method("record_wedding_photobomb"):
			w_pts = int(sm.call("record_wedding_photobomb"))
		var am: Node = get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_camera_shutter"):
			am.call("play_camera_shutter")
		_pop_score_world(WEDDING_PHOTO_POS + Vector3(0.0, 2.2, 0.0), w_pts, "PHOTOBOMB!", Color.html("#F472B6"))
		if objective_hud != null:
			objective_hud.show_style_bonus_banner("WEDDING PHOTOBOMB (+%d)" % w_pts)
		_sync_hud()


func _on_officer_pursuit_escaped(off: BusyCitizen) -> void:
	_officer_escapes_count += 1
	var sm: Node = get_node_or_null("/root/ScoreManager")
	var e_pts: int = 150
	if sm != null and sm.has_method("record_officer_escape"):
		e_pts = int(sm.call("record_officer_escape"))
	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	if save_mgr != null and save_mgr.has_method("record_officer_escape_stat"):
		save_mgr.call("record_officer_escape_stat")
	_pop_score_world(off.global_position + Vector3(0.0, 2.3, 0.0), e_pts, "CLEAN ESCAPE!", Color.html("#4ADE80"))
	if objective_hud != null:
		objective_hud.show_style_bonus_banner("CLEAN ESCAPE (+%d)" % e_pts)
	_sync_hud()


func _feed_compass_bar() -> void:
	if objective_hud == null or pigeon == null or camera_rig == null:
		return
	var cam: Camera3D = camera_rig.find_child("Camera3D", true, false) as Camera3D
	if cam == null:
		return
	var fwd: Vector3 = -cam.global_transform.basis.z
	var cam_yaw: float = atan2(fwd.x, -fwd.z)
	var p_pos: Vector3 = pigeon.global_position
	var markers: Array[Dictionary] = []

	# 1) Nearest Refill Pillar (envelope dot) ONLY when letters_held == 0
	if pigeon.letters_held <= 0:
		var f_dir: Vector3 = Vector3(0.0, 0.0, 0.0) - p_pos
		markers.append({
			"kind": "envelope",
			"bearing": atan2(f_dir.x, -f_dir.z),
			"color": Color(0.96, 0.77, 0.26, 1.0),
		})

	# 2) Closest alerted/chasing Officer (coral shield triangle)
	var best_off_d2: float = 1e9
	var best_off_pos: Vector3 = Vector3.ZERO
	for off: BusyCitizen in _officers:
		if is_instance_valid(off) and off.is_pursuing_player:
			var d2: float = p_pos.distance_squared_to(off.global_position)
			if d2 < best_off_d2:
				best_off_d2 = d2
				best_off_pos = off.global_position
	if best_off_d2 < 1e8:
		var o_dir: Vector3 = best_off_pos - p_pos
		markers.append({
			"kind": "shield",
			"bearing": atan2(o_dir.x, -o_dir.z),
			"color": Color(0.96, 0.34, 0.30, 1.0),
		})

	# 3) Nearest unaware citizen cluster (cyan spark circle)
	var best_c_d2: float = 1e9
	var best_c_pos: Vector3 = Vector3.ZERO
	for c: BusyCitizen in _citizens:
		if is_instance_valid(c) and not c.is_infected:
			var d2c: float = p_pos.distance_squared_to(c.global_position)
			if d2c < best_c_d2:
				best_c_d2 = d2c
				best_c_pos = c.global_position
	if best_c_d2 < 1e8:
		var c_dir: Vector3 = best_c_pos - p_pos
		markers.append({
			"kind": "spark",
			"bearing": atan2(c_dir.x, -c_dir.z),
			"color": Color(0.28, 0.84, 0.96, 1.0),
		})

	# 4) Mayor (once unlocked) or Pond Finale landmark (gold crown diamond)
	var m_pos: Vector3 = _mayor.global_position if (_mayor != null and is_instance_valid(_mayor)) else Vector3(24.0, 0.0, 12.0)
	var m_dir: Vector3 = m_pos - p_pos
	markers.append({
		"kind": "crown",
		"bearing": atan2(m_dir.x, -m_dir.z),
		"color": Color(1.0, 0.88, 0.28, 1.0),
	})

	objective_hud.update_compass(cam_yaw, markers)


func _on_officer_tripped_on_player(off: BusyCitizen) -> void:
	if pigeon != null:
		pigeon.dodge_hop_from_officer()
		pigeon.trigger_pouch_recovery(2.5)
	var sm: Node = get_node_or_null("/root/ScoreManager")
	if sm != null and sm.has_method("record_officer_calm"):
		sm.call("record_officer_calm")
	if sm != null and sm.has_method("record_badge_officer_tripped"):
		sm.call("record_badge_officer_tripped")
	if objective_hud != null and objective_hud.has_method("show_sound_caption"):
		objective_hud.show_sound_caption("[WHISTLE!]")
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_officer_trip"):
		am.call("play_officer_trip")
	if camera_rig != null:
		camera_rig.trigger_micro_shake(0.14, 0.16)
	_pop_score_world(off.global_position + Vector3(0.0, 2.0, 0.0), 0, "NICE TRY!", Color.html("#FBBF24"))
	_sync_hud()


func _on_officer_backup_requested(caller: BusyCitizen, target_pos: Vector3) -> void:
	if get_panic_percent() < 65:
		return
	var active_chasers: int = 0
	for off: BusyCitizen in _officers:
		if is_instance_valid(off) and off.is_pursuing_player:
			active_chasers += 1
	if active_chasers >= 2:
		return
	for off: BusyCitizen in _officers:
		if is_instance_valid(off) and off != caller and not off.is_infected and not off.is_pursuing_player:
			off.start_officer_pursuit(target_pos)
			if off._bubble != null:
				off._bubble.pop_line("BACKUP EN ROUTE!", 2.2)
			break


func _on_bonus_sky_ring_cleared(ring_pos: Vector3) -> void:
	_register_chain_spread()
	_add_buzz(16.0)
	var sm: Node = get_node_or_null("/root/ScoreManager")
	var r_pts: int = 150
	if sm != null and sm.has_method("record_officer_escape"):
		r_pts = int(sm.call("record_officer_escape"))
	if sm != null and sm.has_method("record_badge_ring_cleared"):
		sm.call("record_badge_ring_cleared")
	if objective_hud != null and objective_hud.has_method("show_sound_caption"):
		objective_hud.show_sound_caption("[WHOOSH!]")
	_pop_score_world(ring_pos, r_pts, "SKY RING!", Color.html("#FDE047"))
	if objective_hud != null:
		objective_hud.show_style_bonus_banner("BONUS SKY RING (+%d)" % r_pts)
	_sync_hud()


func _on_slalom_gust_triggered(pos: Vector3) -> void:
	_add_buzz(8.0)
	_pop_score_world(pos, 60, "SLICK FLYING!", Color.html("#38BDF8"))
	_sync_hud()


func _on_tourist_photo_viral(tourist: BusyCitizen) -> void:
	var sm: Node = get_node_or_null("/root/ScoreManager")
	var t_pts: int = 180
	if sm != null and sm.has_method("record_tourist_viral"):
		t_pts = int(sm.call("record_tourist_viral"))
	if objective_hud != null and objective_hud.has_method("show_sound_caption"):
		objective_hud.show_sound_caption("[SHUTTER!]")
	_trigger_comic_speedlines(0.60, Color(1.0, 0.97, 0.80, 0.78))
	if _flash_light != null and is_instance_valid(_flash_light):
		_flash_light.global_position = tourist.global_position + Vector3(0.0, 1.7, 0.0)
		_flash_light.light_energy = 5.5
		_flash_light.visible = true
		var ftw: Tween = create_tween()
		ftw.tween_property(_flash_light, "light_energy", 0.0, 0.30)
		ftw.tween_callback(func() -> void: _flash_light.visible = false)
	rumor_ledger.record_mutation_step("tourist", _mutate_rumor_for_archetype("tourist"), "viral_snap")
	_pop_score_world(tourist.global_position + Vector3(0.0, 2.3, 0.0), t_pts, "VIRAL SNAP!", Color.html("#FDE047"))
	# Lure up to 2 curious nearby unaware friends toward the Tourist's flash
	var lured: int = 0
	for c: BusyCitizen in _citizens:
		if is_instance_valid(c) and not c.is_infected and c != tourist and c.global_position.distance_squared_to(tourist.global_position) < 160.0:
			c.attract_by_clock_bell(tourist.global_position)
			lured += 1
			if lured >= 2:
				break
	_sync_hud()


func _on_journalist_reached_newsstand(journalist: BusyCitizen) -> void:
	rumor_ledger.record_mutation_step("journalist", _mutate_rumor_for_archetype("journalist"), "press_run")
	_trigger_comic_speedlines(0.68, Color(0.98, 0.58, 0.24, 0.78))
	if _newsstand != null and not _newsstand.is_triggered:
		_newsstand.trigger_bomb()
	else:
		_pop_score_world(journalist.global_position + Vector3(0.0, 2.2, 0.0), 120, "EXTRA EDITION!", Color.html("#FB923C"))
	_sync_hud()


func is_any_officer_pursuing() -> bool:
	for off: BusyCitizen in _officers:
		if is_instance_valid(off) and off.is_pursuing_player:
			return true
	return false


func _on_citizen_infected(_citizen: BusyCitizen) -> void:
	infected_count += 1
	_no_spread_timer = 0.0
	_register_chain_spread()
	_add_buzz(9.0)
	if not _mayor_melted_down and _mayor != null and is_instance_valid(_mayor) and not _mayor.is_infected and infected_count >= 16:
		_mayor.catch_rumor(true, false)
	_sync_hud()


func _on_citizen_calmed(_citizen: BusyCitizen) -> void:
	infected_count = maxi(0, infected_count - 1)
	_buzz_value = maxf(0.0, _buzz_value - 12.0)
	_refresh_buzz_hype()
	var sm: Node = get_node_or_null("/root/ScoreManager")
	if sm != null and sm.has_method("record_officer_calm"):
		sm.call("record_officer_calm")
	if sm != null and sm.has_method("record_badge_officer_tripped"):
		sm.call("record_badge_officer_tripped")
	if objective_hud != null and objective_hud.has_method("show_sound_caption"):
		objective_hud.show_sound_caption("[WHISTLE!]")
	_sync_hud()


func _on_officer_bumped(_off: BusyCitizen) -> void:
	_add_buzz(10.0)
	if camera_rig != null:
		camera_rig.trigger_micro_shake(0.10, 0.14)
	if sfx != null:
		sfx.play_chirp()


func _on_officer_hijacked(off: BusyCitizen) -> void:
	if not _setpiece_officer_hit:
		_setpiece_officer_hit = true
	_add_buzz(20.0)
	_trigger_comic_speedlines(0.80, Color(0.38, 0.72, 1.0, 0.80))
	rumor_ledger.record_mutation_step("officer", _mutate_rumor_for_archetype("officer"), "megaphone")
	if sfx != null:
		sfx.play_pa_squawk()
		sfx.play_check_ding(_chain_count)
	if camera_rig != null:
		camera_rig.trigger_micro_shake(0.14, 0.22)

	# Forward 7.2m +/-48 deg Megaphone Sound Cone Visual + Wall-Occluded Raycast Infection
	var off_fwd: Vector3 = -off.global_basis.z
	off_fwd.y = 0.0
	if off_fwd.length_squared() < 0.001:
		off_fwd = Vector3.FORWARD
	else:
		off_fwd = off_fwd.normalized()

	if _megaphone_cone != null and _megaphone_cone_mat != null:
		var yaw: float = atan2(-off_fwd.x, -off_fwd.z)
		_megaphone_cone.global_position = off.global_position + off_fwd * 3.6 + Vector3(0.0, 1.15, 0.0)
		_megaphone_cone.rotation = Vector3(-PI * 0.5, yaw, 0.0)
		_megaphone_cone.scale = Vector3(0.2, 0.2, 0.2)
		_megaphone_cone_mat.albedo_color.a = 0.55
		_megaphone_cone.visible = true
		var ctw: Tween = create_tween()
		ctw.set_parallel(true)
		ctw.tween_property(_megaphone_cone, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ctw.tween_property(_megaphone_cone_mat, "albedo_color:a", 0.0, 0.65)
		ctw.chain().tween_callback(func() -> void: _megaphone_cone.visible = false)

	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var eye_origin: Vector3 = off.global_position + Vector3(0.0, 1.35, 0.0)
	var cos_limit: float = cos(deg_to_rad(48.0))
	var max_r2: float = 7.2 * 7.2
	var cone_hits: int = 0

	for c: BusyCitizen in _citizens:
		if not is_instance_valid(c) or c.is_infected or c.is_mayor or c == off:
			continue
		var diff: Vector3 = c.global_position - off.global_position
		diff.y = 0.0
		var d2: float = diff.length_squared()
		if d2 > max_r2 or d2 < 0.01:
			continue
		var dir: Vector3 = diff.normalized()
		if dir.dot(off_fwd) < cos_limit:
			continue
		# Wall occlusion check (layer 1 world geometry)
		var q := PhysicsRayQueryParameters3D.create(eye_origin, c.global_position + Vector3(0.0, 1.35, 0.0), 1)
		var hit: Dictionary = space_state.intersect_ray(q)
		if not hit.is_empty():
			continue
		cone_hits += 1
		_spawn_gossip_arc(eye_origin, c.global_position + Vector3(0.0, 1.4, 0.0))
		c.catch_rumor(false)

	var sm: Node = get_node_or_null("/root/ScoreManager")
	if sm != null and sm.has_method("record_officer_hijack"):
		var o_pts: int = int(sm.call("record_officer_hijack", cone_hits))
		_pop_score_world(off.global_position + Vector3(0.0, 2.3, 0.0), o_pts, "PA HIJACK", Color.html("#60A5FA"))

	_sync_hud()


func _on_newsstand_triggered(origin: Vector3) -> void:
	_setpiece_news_hit = true
	_add_buzz(16.0)
	_trigger_comic_speedlines(0.78, Color(0.98, 0.62, 0.28, 0.80))
	rumor_ledger.record_mutation_step("NEWSSTAND", "EXTRA! Front-page flyers blanket the square!", "newsstand")
	if sfx != null:
		sfx.play_news_bomb()
		sfx.play_check_ding(_chain_count)
	if camera_rig != null:
		camera_rig.trigger_micro_shake(0.18, 0.25)
	_register_chain_spread()
	var sm: Node = get_node_or_null("/root/ScoreManager")
	if sm != null and sm.has_method("record_newsstand_clear"):
		var n_pts: int = int(sm.call("record_newsstand_clear"))
		_pop_score_world(origin + Vector3(0.0, 2.5, 0.0), n_pts, "PRINT MEDIA", Color.html("#FB923C"))
	_sync_hud()


func _on_flyer_read_completed(reader: BusyCitizen) -> void:
	var sm: Node = get_node_or_null("/root/ScoreManager")
	if sm != null and sm.has_method("record_flyer_reader") and is_instance_valid(reader):
		var f_pts: int = int(sm.call("record_flyer_reader"))
		_pop_score_world(reader.global_position + Vector3(0.0, 2.1, 0.0), f_pts, "SUBSCRIBER", Color.html("#FB923C"))
	_sync_hud()


func _on_newsstand_flyers_landed(landed_positions: Array[Vector3]) -> void:
	var claimed: Dictionary = {}
	for fpos: Vector3 in landed_positions:
		var best: BusyCitizen = null
		var best_d2: float = 26.0 * 26.0
		for c: BusyCitizen in _citizens:
			if not is_instance_valid(c) or c.is_infected or c.is_mayor or claimed.has(c.get_instance_id()):
				continue
			var d2: float = c.global_position.distance_squared_to(fpos)
			if d2 < best_d2:
				best_d2 = d2
				best = c
		if best != null:
			claimed[best.get_instance_id()] = true
			best.assign_flyer_pickup(fpos)


func _on_clock_bell_rung(origin: Vector3, first_time: bool) -> void:
	if sfx != null:
		sfx.play_bell_dong()
	var hm_bell: Node = get_node_or_null("/root/HapticsManager")
	if hm_bell != null and hm_bell.has_method("on_clock_bell_dong"):
		hm_bell.call("on_clock_bell_dong")
	if camera_rig != null:
		camera_rig.trigger_micro_shake(0.24, 0.36)
	if first_time:
		_setpiece_bell_hit = true
		_panic_bonus_pct += 14
		_add_buzz(18.0)
		_trigger_comic_speedlines(0.85, Color(0.96, 0.77, 0.26, 0.84))
		rumor_ledger.record_mutation_step("BELL", "Clocktower alarm echoes across Old Town!", "clock_bell")
		_register_chain_spread()
		var sm: Node = get_node_or_null("/root/ScoreManager")
		if sm != null and sm.has_method("record_clock_bell"):
			var b_pts: int = int(sm.call("record_clock_bell"))
			_pop_score_world(origin + Vector3(0.0, 14.0, 0.0), b_pts, "CHIME", Color.html("#F5C542"))

	# Physically lures up to 8 unaware citizens toward Central Square / Town Hall (NO instant wireless infection!)
	var candidates: Array[BusyCitizen] = []
	for c: BusyCitizen in _citizens:
		if is_instance_valid(c) and not c.is_infected and not c.is_mayor:
			if c.global_position.distance_squared_to(origin) <= 45.0 * 45.0:
				candidates.append(c)
	candidates.sort_custom(func(a: BusyCitizen, b: BusyCitizen) -> bool:
		return a.global_position.distance_squared_to(origin) < b.global_position.distance_squared_to(origin)
	)
	var lure_center := Vector3(0.0, 0.24, -18.5)
	for i: int in range(mini(8, candidates.size())):
		var off := Vector3(float((i % 3) - 1) * 2.2, 0.0, float(i / 3) * 1.8)
		candidates[i].attract_by_clock_bell(lure_center + off)

	_sync_hud()


func _on_gossip_huddle_completed(speaker: BusyCitizen, listener: BusyCitizen) -> void:
	if is_instance_valid(speaker) and is_instance_valid(listener):
		huddle_scheduler.release_huddle(speaker.get_instance_id())
		rumor_ledger.mark_briefed(listener.get_instance_id(), 1, "huddle")
		rumor_ledger.record_mutation_step(listener.archetype, _mutate_rumor_for_archetype(listener.archetype), "huddle")
		_spawn_gossip_arc(speaker.global_position + Vector3(0.0, 1.4, 0.0), listener.global_position + Vector3(0.0, 1.4, 0.0))
		var sm: Node = get_node_or_null("/root/ScoreManager")
		if sm != null and sm.has_method("record_huddle_confirmed"):
			var h_pts: int = int(sm.call("record_huddle_confirmed"))
			var mult: float = float(sm.call("get_chain_multiplier"))
			var tag: String = "%.1f× CHAIN" % mult if mult > 1.0 else "BRIEFED"
			_pop_score_world(listener.global_position + Vector3(0.0, 2.1, 0.0), h_pts, tag, Color.html("#F5C542"))
			_sync_hud()


func _on_mayor_panicked(mayor: BusyCitizen) -> void:
	_mayor_melted_down = true
	_add_buzz(25.0)
	_trigger_comic_speedlines(0.92, Color(0.98, 0.88, 0.30, 0.88))
	rumor_ledger.record_mutation_step("MAYOR", "Panics and flees straight for the koi pond!", "finale")
	var sm: Node = get_node_or_null("/root/ScoreManager")
	if sm != null and sm.has_method("record_mayor_exposed"):
		var m_pts: int = int(sm.call("record_mayor_exposed"))
		_pop_score_world(mayor.global_position + Vector3(0.0, 2.4, 0.0), m_pts, "MAYOR EXPOSED!", Color.html("#FDE047"))
	if sfx != null:
		sfx.play_rumour_drop(5)
		sfx.play_check_ding(5)
	if _courtyard_confetti != null:
		_courtyard_confetti.restart()
		_courtyard_confetti.emitting = true
	if camera_rig != null and not _chaos_continue_mode:
		camera_rig.play_hero_focus_punch(mayor.global_position, 0.85, 0.35)
	if objective_hud != null:
		objective_hud.show_style_bonus_banner("MAYOR EXPOSED! ROLLING FINALE...")
	_chase_timer = -1.0
	if not _chaos_continue_mode and not _finale_cutscene_active and not _victory_shown:
		_finale_pending_timer = 1.05
	_sync_hud()


func _on_mayor_reached_escape_car(_mayor_node: MayorNPC) -> void:
	# Play automated finale immediately without forcing the player to chase the car!
	if sfx != null:
		sfx.play_car_horn()
	if not _chaos_continue_mode and not _finale_cutscene_active and not _victory_shown:
		_chase_timer = -1.0
		_start_finale_cutscene()
	_sync_hud()


func _trigger_car_bonk() -> void:
	if _bonus_style_awarded or _finale_cutscene_active:
		return
	_bonus_style_awarded = true
	_chase_timer = -1.0
	if town_decor != null:
		town_decor.trigger_car_bonk_spinout()
	var sm: Node = get_node_or_null("/root/ScoreManager")
	var c_pts: int = 600
	if sm != null and sm.has_method("record_car_bonk"):
		c_pts = int(sm.call("record_car_bonk"))
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_bonk_spinout"):
		am.call("play_bonk_spinout")
	if sfx != null:
		sfx.play_car_horn()
		sfx.play_check_ding(8)
	if camera_rig != null:
		camera_rig.trigger_micro_shake(0.26, 0.32)
	if _courtyard_confetti != null:
		_courtyard_confetti.restart()
		_courtyard_confetti.emitting = true
	if objective_hud != null:
		objective_hud.show_style_bonus_banner("BUMPER CONCESSION (+%d)" % c_pts)
	_finale_pending_timer = 1.15


func _start_finale_cutscene() -> void:
	if _finale_cutscene_active or _victory_shown:
		return
	_finale_cutscene_active = true
	_finale_skip_requested = false
	gameplay_active = false
	_chase_timer = -1.0
	_finale_pending_timer = -1.0
	Engine.time_scale = 1.0
	_hitstop_end_msec = 0

	_sync_hud()
	if objective_hud != null:
		objective_hud.hide_all_gameplay_hud()
	clear_transient_vfx()
	huddle_scheduler.reset()
	ComicBubble3D.clear_all_bubbles()
	if pigeon != null:
		pigeon.controls_locked = true
		if pigeon.has_method("clear_all_hazard_statuses"):
			pigeon.call("clear_all_hazard_statuses")

	# Activate sleek Dossier Letterbox Overlay (works in BOTH Sunlit Old Town & Twilight Gala!)
	_set_finale_cinema_visible(true)
	var twist_tag: String = "OPERATION: ALIEN EXPOSURE"
	if _active_story_twist == 1:
		twist_tag = "OPERATION: THREE PIGEONS"
	elif _active_story_twist == 2:
		twist_tag = "OPERATION: CROISSANT HEIST"
	_set_finale_beat_stamp("THE MAYOR BOLTS!", twist_tag)

	var pond_c: Vector3 = town_decor.get_pond_center() if town_decor != null else Vector3(-23.5, 0.40, 23.8)
	# Verified 100% open cobblestone/grass coordinates (zero wall/building clipping anywhere!)
	var run_from_plaza: Vector3 = Vector3(-24.2, 0.0, 13.8)
	var car_pos: Vector3 = Vector3(-28.8, 0.0, 15.2)
	var car_reach_pos: Vector3 = Vector3(-26.8, 0.0, 16.5)
	var pond_run_start: Vector3 = Vector3(-26.0, 0.0, 18.2)
	var rim_start: Vector3 = Vector3(-23.5, 0.66, 20.8)
	var koi_school: KoiSchoolController = town_decor.get_koi_school() if town_decor != null else null

	# Park getaway car right in the open cobblestone courtyard (8m clear of SW townhouse, 5m clear of pond!)
	if town_decor != null:
		town_decor.park_car_for_finale(car_pos, -55.0)

	# 5 cleanly spaced dry-ground crowd slots around the West & North rims (ZERO wall overlap, ZERO green-mat NPC!)
	var crowd_slots: Array[Vector3] = [
		Vector3(-28.5, 0.22, 25.0),
		Vector3(-28.4, 0.22, 22.4),
		Vector3(-27.1, 0.22, 20.3),
		Vector3(-24.8, 0.22, 19.4),
		Vector3(-22.2, 0.22, 19.5),
	]
	var crowd_poses: PackedStringArray = ["point", "laugh", "clap", "tourist_flash", "fists"]
	var tourist_flash_pos: Vector3 = crowd_slots[3]
	var tourist_pick: BusyCitizen = null
	var non_mayor_pool: Array[BusyCitizen] = []
	for c: BusyCitizen in _citizens:
		if not is_instance_valid(c) or c.is_mayor:
			continue
		if tourist_pick == null and c.archetype == "tourist":
			tourist_pick = c
		else:
			non_mayor_pool.append(c)
	var ordered_crowd: Array[BusyCitizen] = []
	for si: int in range(crowd_slots.size()):
		if si == 3 and tourist_pick != null:
			ordered_crowd.append(tourist_pick)
		elif not non_mayor_pool.is_empty():
			ordered_crowd.append(non_mayor_pool.pop_front())
	for c: BusyCitizen in _citizens:
		if not is_instance_valid(c) or c.is_mayor:
			continue
		var oi: int = ordered_crowd.find(c)
		if oi >= 0 and oi < crowd_slots.size():
			c.global_position = crowd_slots[oi]
			c.rotation.y = atan2(-(pond_c.x - c.global_position.x), -(pond_c.z - c.global_position.z))
			c.enter_slapstick_crowd_dance(crowd_poses[oi])
		else:
			# Freeze all other citizens calmly so nobody runs across the finale background!
			c.enter_finale_stand_frozen()

	if _mayor != null and is_instance_valid(_mayor):
		_mayor.reveal_story_twist(_active_story_twist)
		_mayor.begin_finale_sprint(run_from_plaza, "NO COMMENT!! TO THE CAR!!")

	var am_fin: Node = get_node_or_null("/root/AudioManager")
	if am_fin != null and am_fin.has_method("play_voice_babble"):
		am_fin.call("play_voice_babble", "mayor_exposed")

	var cam_anchor_car: Vector3 = car_pos + Vector3(1.2, 1.25, 0.4)
	# SW-looking-NE pond framing: reveals open blue sky, Town Hall & Clock Tower rooflines, awnings, bunting, and trees!
	var cam_anchor_pond: Vector3 = pond_c + Vector3(0.4, 1.15, -0.2)
	var cam_pond_world: Vector3 = cam_anchor_pond + Vector3(-sin(deg_to_rad(32.0)) * cos(deg_to_rad(11.5)) * 8.0, sin(deg_to_rad(11.5)) * 8.0, cos(deg_to_rad(32.0)) * cos(deg_to_rad(11.5)) * 8.0)
	if camera_rig != null:
		camera_rig.mouse_capture_blocked = true
		camera_rig.set_cinematic_pose(run_from_plaza + Vector3(0.0, 1.2, 0.0), deg_to_rad(12.0), deg_to_rad(-16.0), 8.2, 50.0, true)

	# Hero Pigeon perches cleanly on flat SE coping rim top (y = 0.66), turned 3/4 side-front toward camera & Mayor
	var perch_pos: Vector3 = Vector3(-21.46, 0.66, 26.10)
	var swoop_start: Vector3 = perch_pos + Vector3(3.6, 4.2, 4.8)
	if pigeon != null:
		pigeon.set_letters(0)
		pigeon.set_finale_clean_scarf(true)
		pigeon.set_cinematic_hero_pose(swoop_start, deg_to_rad(145.0), true, 0.35, 1.4, 0.12, 0.0, 0.0, true)

	_finale_last_beat_t = 0.0
	if _finale_tween != null and _finale_tween.is_valid():
		_finale_tween.kill()
	_finale_tween = create_tween()

	# BEAT 1 (0.0s -> 1.6s): Mayor sprints frantically from plaza straight toward the honking getaway car!
	_finale_tween.tween_method(func(t: float) -> void:
		var dt: float = maxf(0.008, (t - _finale_last_beat_t) * 1.6)
		_finale_last_beat_t = t
		if _mayor != null and is_instance_valid(_mayor):
			var mp: Vector3 = run_from_plaza.lerp(car_reach_pos, t)
			_mayor.global_position = mp
			_mayor.rotation.y = atan2(-(car_reach_pos.x - run_from_plaza.x), -(car_reach_pos.z - run_from_plaza.z))
			_mayor.animate_finale_sprint(dt)
		if camera_rig != null:
			var ca: Vector3 = run_from_plaza.lerp(cam_anchor_car, t) + Vector3(0.0, 1.15, 0.0)
			camera_rig.set_cinematic_pose(ca, deg_to_rad(lerpf(28.0, 14.0, t)), deg_to_rad(lerpf(-14.0, -17.0, t)), lerpf(7.4, 8.0, t), 50.0, false)
	, 0.0, 1.0, 1.6).set_trans(Tween.TRANS_LINEAR)

	# BEAT 2 (1.6s -> 2.9s): Getaway car HONKS & spins out comically — blocking escape automatically!
	_finale_tween.tween_callback(func() -> void:
		_set_finale_beat_stamp("GETAWAY SPINOUT!", twist_tag)
		_trigger_comic_speedlines(0.84, Color(0.96, 0.77, 0.26, 0.85))
		if sfx != null:
			sfx.play_car_horn()
		if town_decor != null:
			town_decor.trigger_car_bonk_spinout()
		var am_b: Node = get_node_or_null("/root/AudioManager")
		if am_b != null and am_b.has_method("play_bonk_spinout"):
			am_b.call("play_bonk_spinout")
		if camera_rig != null:
			camera_rig.trigger_micro_shake(0.24, 0.30)
		if _mayor != null and is_instance_valid(_mayor):
			_mayor.show_finale_bubble("MY BRAKES!! RUN!!", 1.8)
		if _courtyard_confetti != null:
			_courtyard_confetti.position = car_pos + Vector3(0.0, 1.6, 0.0)
			_courtyard_confetti.restart()
			_courtyard_confetti.emitting = true
		_finale_last_beat_t = 0.0
	)
	_finale_tween.tween_method(func(t: float) -> void:
		var dt: float = maxf(0.008, (t - _finale_last_beat_t) * 1.15)
		_finale_last_beat_t = t
		if _mayor != null and is_instance_valid(_mayor):
			_mayor.global_position = car_reach_pos.lerp(pond_run_start, t)
			_mayor.rotation.y = atan2(-(pond_run_start.x - car_reach_pos.x), -(pond_run_start.z - car_reach_pos.z))
			_mayor.animate_finale_sprint(dt)
		if camera_rig != null:
			var ca2: Vector3 = cam_anchor_car.lerp(cam_anchor_pond, t * 0.55)
			camera_rig.set_cinematic_pose(ca2, deg_to_rad(lerpf(14.0, -14.0, t)), deg_to_rad(lerpf(-17.0, -13.0, t)), lerpf(8.0, 8.6, t), 51.0, false)
	, 0.0, 1.0, 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

	# BEAT 3 (2.9s -> 4.3s): Mayor sprints desperately straight to the Koi Pond rim while the crowd cheers!
	_finale_tween.tween_callback(func() -> void:
		_set_finale_beat_stamp("DASH TO THE KOI POND!", twist_tag)
		if koi_school != null:
			koi_school.trigger_rotational_vortex()
		_finale_last_beat_t = 0.0
	)
	_finale_tween.tween_method(func(t: float) -> void:
		var dt: float = maxf(0.008, (t - _finale_last_beat_t) * 1.35)
		_finale_last_beat_t = t
		if _mayor != null and is_instance_valid(_mayor):
			_mayor.global_position = pond_run_start.lerp(rim_start, t)
			_mayor.rotation.y = atan2(-(rim_start.x - pond_run_start.x), -(rim_start.z - pond_run_start.z))
			_mayor.animate_finale_sprint(dt)
		if camera_rig != null:
			camera_rig.set_cinematic_pose(cam_anchor_car.lerp(cam_anchor_pond, 0.55 + t * 0.45), deg_to_rad(lerpf(-14.0, -32.0, t)), deg_to_rad(lerpf(-13.0, -11.5, t)), lerpf(8.6, 8.2, t), 52.0, false)
	, 0.0, 1.0, 1.35).set_trans(Tween.TRANS_LINEAR)

	# BEAT 4 (4.3s -> 5.75s): Hat Rocket + Big Readable Dive into the Koi Pond!
	_finale_tween.tween_callback(func() -> void:
		_set_finale_beat_stamp("SPLASHDOWN!", twist_tag)
		if _mayor != null and is_instance_valid(_mayor):
			_mayor.start_finale_hat_rocket(rim_start)
		var am_w: Node = get_node_or_null("/root/AudioManager")
		if am_w != null and am_w.has_method("play_slide_whistle"):
			am_w.call("play_slide_whistle")
		if _courtyard_confetti != null:
			_courtyard_confetti.position = pond_c + Vector3(0.0, 2.2, 0.0)
			_courtyard_confetti.restart()
			_courtyard_confetti.emitting = true
		if _active_story_twist == 1 and _pond_feathers != null:
			_pond_feathers.position = pond_c + Vector3(0.0, 1.9, 0.0)
			_pond_feathers.restart()
			_pond_feathers.emitting = true
	)
	_finale_tween.tween_method(func(t: float) -> void:
		if _mayor != null and is_instance_valid(_mayor):
			var arc_p: Vector3 = rim_start.lerp(pond_c, t)
			arc_p.y = lerpf(rim_start.y, pond_c.y - 1.85, t * t) + sin(t * PI) * 2.25
			_mayor.global_position = arc_p
			_mayor.rotation.y = atan2(-(pond_c.x - rim_start.x), -(pond_c.z - rim_start.z))
	, 0.0, 1.0, 1.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

	# Towering Splashdown + Deep Bubbles + Mayor bobs clutching Lily Pad facing SW camera 3/4!
	_finale_tween.tween_callback(func() -> void:
		_trigger_comic_speedlines(0.92, Color(0.22, 0.74, 0.97, 0.85))
		if town_decor != null:
			WaterSplashVFX.spawn_splash(town_decor, pond_c, 1.9, true)
		var am_sp: Node = get_node_or_null("/root/AudioManager")
		if am_sp != null:
			if am_sp.has_method("play_splash_plop"):
				am_sp.call("play_splash_plop")
			if am_sp.has_method("play_voice_babble"):
				am_sp.call("play_voice_babble", "mayor_pond")
		var hm_pl: Node = get_node_or_null("/root/HapticsManager")
		if hm_pl != null and hm_pl.has_method("on_mayor_plunge"):
			hm_pl.call("on_mayor_plunge")
		if camera_rig != null:
			camera_rig.trigger_micro_shake(0.26, 0.32)
		if _mayor != null and is_instance_valid(_mayor):
			_mayor.begin_pond_bobbing(pond_c, cam_pond_world)
	)

	# BEAT 5 (5.75s -> 7.6s): Hero Pigeon glides in from offscreen (wearing equipped cosmetic, clean crimson scarf!) & perches smugly
	_finale_tween.tween_interval(0.45)
	_finale_tween.tween_callback(func() -> void:
		_set_finale_beat_stamp("FRONT PAGE NEWS!", twist_tag)
	)
	_finale_tween.tween_method(func(t: float) -> void:
		if pigeon != null:
			var p: Vector3 = swoop_start.lerp(perch_pos, t)
			p.y += sin(t * PI) * 1.1
			var flap: float = sin(t * 18.0) * 0.65 * (1.0 - t)
			pigeon.set_cinematic_hero_pose(p, lerpf(deg_to_rad(145.0), deg_to_rad(-82.0), t), t < 0.92, flap, 1.0 - t * 0.7, 0.14 * t, deg_to_rad(18.0) * t, 0.32 * t, t < 0.85)
		if camera_rig != null:
			camera_rig.set_cinematic_pose(cam_anchor_pond, deg_to_rad(-32.0), deg_to_rad(lerpf(-12.5, -11.5, t)), lerpf(8.3, 8.0, t), 52.0, false)
	, 0.0, 1.0, 1.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Smug perch settle + *coo!* + tourist camera flash + celebratory thin confetti & feathers
	_finale_tween.tween_callback(func() -> void:
		if pigeon != null:
			pigeon.set_cinematic_hero_pose(perch_pos, deg_to_rad(-82.0), false, 0.0, 0.2, 0.14, deg_to_rad(18.0), 0.38, false)
		var am2: Node = get_node_or_null("/root/AudioManager")
		if am2 != null:
			if am2.has_method("play_voice_babble"):
				am2.call("play_voice_babble", "pigeon_victory")
			elif am2.has_method("play_intro_coo"):
				am2.call("play_intro_coo")
		if _flash_light != null:
			_flash_light.global_position = tourist_flash_pos + Vector3(0.0, 1.65, 0.35)
			_flash_light.visible = true
			_flash_light.light_energy = 5.0
			var ftw: Tween = create_tween()
			ftw.tween_property(_flash_light, "light_energy", 0.0, 0.24)
			ftw.tween_callback(func() -> void: _flash_light.visible = false)
		if _courtyard_confetti != null:
			_courtyard_confetti.restart()
			_courtyard_confetti.emitting = true
		if _active_story_twist == 1 and _pond_feathers != null:
			_pond_feathers.restart()
			_pond_feathers.emitting = true
	)

	# Hide letterbox cleanly right before snapshot so the Daily Crumb photo is unobstructed!
	_finale_tween.tween_interval(1.25)
	_finale_tween.tween_callback(func() -> void:
		_set_finale_cinema_visible(false)
		_capture_finale_snapshot_safe()
	)

	# Open THE DAILY CRUMB Victory Drawer smoothly after comedy beat lands!
	_finale_tween.tween_interval(2.40)
	_finale_tween.tween_callback(func() -> void:
		_open_victory_newspaper()
	)


func _capture_finale_snapshot_safe() -> void:
	if DisplayServer.get_name() == "headless":
		_finale_snapshot = null
		return
	var hud_was_vis: bool = objective_hud != null and objective_hud.visible
	var p1_hud: CanvasLayer = get_parent().get_node_or_null("Phase1Hud") as CanvasLayer if get_parent() != null else null
	var p1_was_vis: bool = p1_hud != null and p1_hud.visible
	if objective_hud != null:
		objective_hud.visible = false
	if p1_hud != null:
		p1_hud.visible = false

	await get_tree().process_frame
	if not is_instance_valid(self) or not is_inside_tree():
		return
	await RenderingServer.frame_post_draw
	if not is_instance_valid(self) or not is_inside_tree():
		return

	_finale_snapshot = null
	var vp: Viewport = get_viewport()
	if vp != null and vp.get_texture() != null:
		var img: Image = vp.get_texture().get_image()
		if img != null and not img.is_empty():
			if img.is_compressed():
				img.decompress()
			if img.get_format() != Image.FORMAT_RGBA8:
				img.convert(Image.FORMAT_RGBA8)
			img.resize(512, 288, Image.INTERPOLATE_BILINEAR)
			_finale_snapshot = ImageTexture.create_from_image(img)

	if objective_hud != null:
		objective_hud.visible = hud_was_vis
		objective_hud.hide_all_gameplay_hud()
	if p1_hud != null:
		p1_hud.visible = p1_was_vis


func _register_chain_spread() -> void:
	_chain_timer = 4.5
	_chain_count += 1
	if _chain_count > _max_chain:
		_max_chain = _chain_count
	if objective_hud != null and gameplay_active and _chain_count >= 2:
		objective_hud.pop_combo_chain(_chain_count)


func _sync_hud() -> void:
	var total: int = _citizens.size()
	var sp_cnt: int = int(_setpiece_news_hit) + int(_setpiece_bell_hit) + int(_setpiece_officer_hit)
	var sm: Node = get_node_or_null("/root/ScoreManager")
	var pct: int = 0
	var score_val: int = 0
	var mult_val: float = 1.0
	if sm != null and sm.has_method("compute_panic_pct"):
		pct = int(sm.call("compute_panic_pct", infected_count, total, sp_cnt, _mayor_melted_down))
		score_val = int(sm.get("total_score"))
		mult_val = float(sm.call("get_chain_multiplier"))
	else:
		pct = clampi(roundi((float(infected_count) / maxf(1.0, float(total))) * 70.0) + sp_cnt * 6 + (12 if _mayor_melted_down else 0), 0, 100)
	if pct > _peak_panic_pct:
		_peak_panic_pct = pct

	# Escalating Officer Shush Patrol once panic >= 15%
	var shush_active: bool = gameplay_active and pct >= 15 and not _mayor_melted_down
	for off: BusyCitizen in _officers:
		if is_instance_valid(off):
			off.shush_patrol_enabled = shush_active
	if town_decor != null and town_decor.has_meta("wanted_alert_label"):
		var wl: Label3D = town_decor.get_meta("wanted_alert_label") as Label3D
		if wl != null and is_instance_valid(wl):
			wl.visible = gameplay_active and pct >= 25
			if pct >= 65:
				wl.text = "★★★ MOST WANTED ★★★\nARREST THAT PIGEON!"
			elif pct >= 40:
				wl.text = "★★ WANTED ★★\nDO NOT READ FLYERS"
			else:
				wl.text = "★ NOTICE ★\nSUSPICIOUS PIGEON"

	if not _mayor_spotlight_on and (infected_count >= 16 or (infected_count >= 10 and sp_cnt >= 1)):
		_mayor_spotlight_on = true
		if town_decor != null:
			town_decor.set_town_hall_spotlight_active(true)

	if objective_hud != null and gameplay_active and not _finale_cutscene_active:
		var seed_txt: String = "THE MAYOR IS AN ALIEN"
		if _active_story_twist == 1:
			seed_txt = "THE MAYOR IS 3 PIGEONS"
		elif _active_story_twist == 2:
			seed_txt = "THE MAYOR STOLE THE CROISSANT"
		objective_hud.set_gameplay_header(seed_txt, infected_count, total, pct, _mayor_melted_down, score_val, mult_val)
		objective_hud.set_buzz_gauge(roundi(_buzz_value), _buzz_hype_mult)
		objective_hud.update_mission_card(true, infected_count, 16, sp_cnt, _mayor_spotlight_on, _mayor_melted_down, _chase_timer)
		if pigeon != null:
			objective_hud.set_letter_pouch(pigeon.letters_held, pigeon.max_letters, pigeon.letters_held == 0)


func _build_witness_quotes() -> Array[String]:
	var pool: Array[String] = [
		"\"It took my megaphone and talked better than me.\" — Officer Miller",
		"\"I secured forty-two baguettes before panic set in.\" — Pierre, Master Baker",
		"\"A pigeon hijacked my megaphone with remarkably crisp diction.\" — Officer Miller",
		"\"He launched his own top hat. A textbook civic resignation.\" — Fountain Bystander",
		"\"Easily the most organized scandal on Tuesday's schedule.\" — Bench Reader",
	]
	pool.shuffle()
	return [pool[0], pool[1]]


func _open_victory_newspaper() -> void:
	if _victory_shown:
		return
	_victory_shown = true
	var gm: Node = get_parent().get_node_or_null("GameManager") if get_parent() != null else null
	if gm != null and gm.has_method("sync_mouse_mode"):
		gm.call("sync_mouse_mode")

	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_newspaper_thwap"):
		am.call("play_newspaper_thwap")

	var sp_cnt: int = int(_setpiece_news_hit) + int(_setpiece_bell_hit) + int(_setpiece_officer_hit)
	var sm: Node = get_node_or_null("/root/ScoreManager")
	var breakdown: Dictionary = {"total_score": 0, "drops_score": 0, "perfect_drops": 0, "chains_score": 0, "setpieces_score": 0, "finale_score": 0, "max_chain": maxi(1, _max_chain)}
	var stars: int = 1
	var pigeon_title: String = "ROOKIE WHISPERER"
	var perf_cnt: int = 0
	if sm != null and sm.has_method("get_breakdown"):
		breakdown = sm.call("get_breakdown") as Dictionary
		var sc: int = int(breakdown.get("total_score", 0))
		var mc: int = int(breakdown.get("max_chain", _max_chain))
		perf_cnt = int(breakdown.get("perfect_drops", 0))
		stars = int(sm.call("compute_stars", sc, sp_cnt, _bonus_style_awarded, _run_elapsed))
		pigeon_title = String(sm.call("compute_pigeon_title", stars, _bonus_style_awarded, sp_cnt, perf_cnt, mc, _run_elapsed))

	var final_score: int = int(breakdown.get("total_score", 0))
	var best_score: int = final_score
	var is_new_best: bool = false
	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	if save_mgr != null and save_mgr.has_method("record_world_result"):
		var prev_rec: Dictionary = save_mgr.call("get_world_record", "world_01_sunlit_town") as Dictionary
		is_new_best = final_score > int(prev_rec.get("best_score", 0)) and final_score > 0
		save_mgr.call("record_world_result", "world_01_sunlit_town", stars, _run_elapsed, _peak_panic_pct, final_score)
		if save_mgr.has_method("record_career_run") and (sm == null or not bool(sm.get("has_credited_career_this_run"))):
			if sm != null:
				sm.set("has_credited_career_this_run", true)
			save_mgr.call("record_career_run", final_score, perf_cnt, infected_count, _officer_escapes_count)
		var rec: Dictionary = save_mgr.call("get_world_record", "world_01_sunlit_town") as Dictionary
		best_score = maxi(final_score, int(rec.get("best_score", final_score)))

	var run_badges: Array = []
	if sm != null and sm.has_method("get_run_badges"):
		run_badges = sm.call("get_run_badges") as Array
	if save_mgr != null and save_mgr.has_method("unlock_cosmetic"):
		save_mgr.call("unlock_cosmetic", "spy_shades")
		if _setpiece_news_hit:
			save_mgr.call("unlock_cosmetic", "press_fedora")
		if _setpiece_officer_hit:
			save_mgr.call("unlock_cosmetic", "trench_collar")
		if stars >= 3:
			save_mgr.call("unlock_cosmetic", "golden_monocle")
	if save_mgr != null and save_mgr.has_method("record_earned_badges"):
		save_mgr.call("record_earned_badges", run_badges)

	victory_triggered.emit()

	if victory_overlay != null:
		victory_overlay.show_daily_crumb({
			"stars": stars,
			"run_badges": run_badges,
			"story_twist": _active_story_twist,
			"new_best": is_new_best,
			"peak_panic": _peak_panic_pct,
			"max_chain": int(breakdown.get("max_chain", maxi(1, _max_chain))),
			"set_pieces": sp_cnt,
			"clear_time": _run_elapsed,
			"style_bonus": _bonus_style_awarded,
			"perfect_drops": perf_cnt,
			"pigeon_title": pigeon_title,
			"witness_quotes": _build_witness_quotes(),
			"mutation_chain": rumor_ledger.get_compact_mutation_trail(4),
			"snapshot": _finale_snapshot,
			"total_score": final_score,
			"drops_score": int(breakdown.get("drops_score", 0)),
			"chains_score": int(breakdown.get("chains_score", 0)),
			"setpieces_score": int(breakdown.get("setpieces_score", 0)),
			"finale_score": int(breakdown.get("finale_score", 0)),
			"best_score": best_score,
		})
