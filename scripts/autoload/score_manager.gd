extends Node

# Single source of truth for scoring, chain multipliers, panic %, star ratings, and titles.
# Reads all tunable thresholds dynamically from res://resources/config/scoring_config.tres.

signal score_changed(total_score: int, chain_events: int, chain_mult: float)

const CONFIG_PATH: String = "res://resources/config/scoring_config.tres"

var config: ScoringConfig = null
var scoring_profile: ScoringProfile = ScoringProfile.new()
var scoring_modifier: ScoringModifier = ScoringModifier.new()
var _canonical_events: Array[Dictionary] = []

var total_score: int = 0
var drops_score: int = 0
var direct_drop_points: int = 0
var perfect_drop_bonus_points: int = 0
var swoop_whisper_points: int = 0
var perfect_drops_count: int = 0
var chains_score: int = 0
var setpieces_score: int = 0
var finale_score: int = 0
var has_credited_career_this_run: bool = false

var chain_events: int = 0
var max_chain: int = 0
var chain_timer: float = 0.0
var shush_panic_offset: int = 0

# Run Badges tracking (reset every run; persisted to SaveManager on victory)
var badge_officer_tripped: bool = false
var badge_ring_cleared: bool = false
var badge_sky_acrobat_earned: bool = false
var badge_pond_rescue_seen: bool = false
var badge_wedding_photobomb: bool = false
var badge_tourist_photo: bool = false


func _ready() -> void:
	reload_config()


func reload_config() -> void:
	var res: Resource = ResourceLoader.load(CONFIG_PATH, "", ResourceLoader.CACHE_MODE_IGNORE)
	if res is ScoringConfig:
		config = res as ScoringConfig
	elif config == null:
		config = ScoringConfig.new()


func reset_run() -> void:
	reload_config()
	total_score = 0
	drops_score = 0
	direct_drop_points = 0
	perfect_drop_bonus_points = 0
	swoop_whisper_points = 0
	perfect_drops_count = 0
	chains_score = 0
	setpieces_score = 0
	finale_score = 0
	has_credited_career_this_run = false
	_canonical_events.clear()
	chain_events = 0
	max_chain = 0
	chain_timer = 0.0
	shush_panic_offset = 0
	badge_officer_tripped = false
	badge_ring_cleared = false
	badge_sky_acrobat_earned = false
	badge_pond_rescue_seen = false
	badge_wedding_photobomb = false
	badge_tourist_photo = false
	score_changed.emit(total_score, chain_events, get_chain_multiplier())


func tick(delta: float) -> void:
	if chain_timer > 0.0:
		chain_timer -= delta
		if chain_timer <= 0.0:
			chain_timer = 0.0
			if chain_events > 0:
				chain_events = 0
				score_changed.emit(total_score, chain_events, get_chain_multiplier())


func get_chain_multiplier(events_override: int = -1) -> float:
	var ev: int = chain_events if events_override < 0 else events_override
	if ev >= 8:
		return 2.5
	if ev >= 5:
		return 2.0
	if ev >= 3:
		return 1.5
	return 1.0


func _bump_chain() -> void:
	chain_events += 1
	if chain_events > max_chain:
		max_chain = chain_events
	chain_timer = config.chain_window_sec if config != null else 5.5


func record_direct_drop(is_perfect: bool) -> int:
	_canonical_events.append({"type": "direct_drop", "perfect": is_perfect})
	_bump_chain()
	var base_p: int = config.direct_drop_pts
	var perf_p: int = config.perfect_drop_bonus_pts if is_perfect else 0
	if is_perfect:
		perfect_drops_count += 1
	direct_drop_points += base_p
	perfect_drop_bonus_points += perf_p
	var pts: int = base_p + perf_p
	drops_score = direct_drop_points + perfect_drop_bonus_points + swoop_whisper_points
	total_score = drops_score + chains_score + setpieces_score + finale_score
	score_changed.emit(total_score, chain_events, get_chain_multiplier())
	return pts


func record_huddle_confirmed() -> int:
	_canonical_events.append({"type": "rumor_hop"})
	_bump_chain()
	var mult: float = get_chain_multiplier()
	var pts: int = roundi(float(config.confirmed_huddle_base_pts) * mult)
	chains_score += pts
	total_score += pts
	score_changed.emit(total_score, chain_events, mult)
	return pts


func record_swoop_whisper() -> int:
	_canonical_events.append({"type": "swoop_whisper"})
	_bump_chain()
	var pts: int = config.swoop_whisper_pts
	swoop_whisper_points += pts
	drops_score = direct_drop_points + perfect_drop_bonus_points + swoop_whisper_points
	total_score = drops_score + chains_score + setpieces_score + finale_score
	score_changed.emit(total_score, chain_events, get_chain_multiplier())
	return pts


func record_flyer_reader() -> int:
	_bump_chain()
	var pts: int = config.flyer_reader_pts
	setpieces_score += pts
	total_score += pts
	score_changed.emit(total_score, chain_events, get_chain_multiplier())
	return pts


func record_newsstand_clear() -> int:
	_canonical_events.append({"type": "set_piece"})
	_bump_chain()
	var pts: int = config.newsstand_setpiece_pts
	setpieces_score += pts
	total_score += pts
	score_changed.emit(total_score, chain_events, get_chain_multiplier())
	return pts


func record_clock_bell() -> int:
	_canonical_events.append({"type": "set_piece"})
	_bump_chain()
	var pts: int = config.clock_bell_pts
	setpieces_score += pts
	total_score += pts
	score_changed.emit(total_score, chain_events, get_chain_multiplier())
	return pts


func record_officer_hijack(cone_hits: int) -> int:
	_canonical_events.append({"type": "set_piece"})
	_bump_chain()
	var pts: int = config.officer_hijack_pts + maxi(0, cone_hits) * config.officer_cone_hit_pts
	setpieces_score += pts
	total_score += pts
	score_changed.emit(total_score, chain_events, get_chain_multiplier())
	return pts


func record_officer_escape() -> int:
	_bump_chain()
	var pts: int = config.officer_escape_pts
	chains_score += pts
	total_score += pts
	score_changed.emit(total_score, chain_events, get_chain_multiplier())
	return pts


func record_tourist_viral() -> int:
	_canonical_events.append({"type": "environmental_gag"})
	badge_tourist_photo = true
	_bump_chain()
	var pts: int = config.tourist_viral_pts
	setpieces_score += pts
	total_score += pts
	score_changed.emit(total_score, chain_events, get_chain_multiplier())
	return pts


func record_wedding_photobomb() -> int:
	_canonical_events.append({"type": "environmental_gag"})
	badge_wedding_photobomb = true
	_bump_chain()
	var pts: int = config.wedding_photobomb_pts
	setpieces_score += pts
	total_score += pts
	score_changed.emit(total_score, chain_events, get_chain_multiplier())
	return pts


func record_mayor_exposed() -> int:
	_canonical_events.append({"type": "finale"})
	_bump_chain()
	var pts: int = config.mayor_exposed_pts
	finale_score += pts
	total_score += pts
	score_changed.emit(total_score, chain_events, get_chain_multiplier())
	return pts


func record_car_bonk() -> int:
	_bump_chain()
	var pts: int = config.car_bonk_pts
	finale_score += pts
	total_score += pts
	score_changed.emit(total_score, chain_events, get_chain_multiplier())
	return pts


func record_officer_calm() -> void:
	# Fair & comedic: loses 2% panic and breaks active chain multiplier, never subtracts points!
	shush_panic_offset += config.shush_panic_penalty
	chain_events = 0
	chain_timer = 0.0
	score_changed.emit(total_score, chain_events, get_chain_multiplier())


func record_badge_officer_tripped() -> void:
	badge_officer_tripped = true


func record_badge_ring_cleared() -> void:
	badge_ring_cleared = true


func record_badge_dive_drop_landed() -> void:
	if badge_ring_cleared:
		badge_sky_acrobat_earned = true


func record_badge_pond_rescue() -> void:
	badge_pond_rescue_seen = true


func get_run_badges() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not badge_officer_tripped:
		out.append({"id": "clean_feathers", "label": "Clean Feathers"})
	if badge_sky_acrobat_earned:
		out.append({"id": "sky_acrobat", "label": "Sky Acrobat"})
	if badge_pond_rescue_seen:
		out.append({"id": "soggy_neighborhood", "label": "Soggy Neighborhood"})
	if badge_wedding_photobomb and badge_tourist_photo:
		out.append({"id": "tabloid_menace", "label": "Tabloid Menace"})
	return out


func compute_panic_pct(infected_citizens: int, total_citizens: int, set_pieces_hit: int, mayor_exposed: bool) -> int:
	var denom: float = maxf(1.0, float(total_citizens))
	var base: float = (float(infected_citizens) / denom) * config.panic_citizen_weight
	var sp: float = float(set_pieces_hit) * config.panic_setpiece_weight
	var may: float = config.panic_mayor_bonus if mayor_exposed else 0.0
	var raw: int = roundi(base + sp + may) - shush_panic_offset
	if mayor_exposed:
		raw = maxi(raw, 88)
	return clampi(raw, 0, 100)


func compute_stars(score_val: int, set_pieces_hit: int, car_bonked: bool, clear_time: float) -> int:
	if (
		score_val >= config.star3_score_req
		and set_pieces_hit >= config.star3_setpieces_req
		and (car_bonked or (clear_time <= config.star3_fast_time_sec and set_pieces_hit >= 3))
	):
		return 3
	if score_val >= config.star2_score_req or set_pieces_hit >= config.star2_setpieces_req:
		return 2
	return 1


func compute_pigeon_title(stars: int, car_bonked: bool, set_pieces_hit: int, perfect_drops: int, run_max_chain: int, clear_time: float) -> String:
	if stars >= 3 and car_bonked:
		return "ROYAL MENACE"
	if set_pieces_hit >= 3:
		return "TOWN DRAMATIST"
	if perfect_drops >= 4:
		return "SNIPER COURIER"
	if run_max_chain >= 6:
		return "GOSSIP ENGINE"
	if clear_time < 105.0:
		return "SPEEDY BEAK"
	return "ROOKIE WHISPERER"


func get_breakdown() -> Dictionary:
	drops_score = direct_drop_points + perfect_drop_bonus_points + swoop_whisper_points
	total_score = drops_score + chains_score + setpieces_score + finale_score
	return {
		"total_score": total_score,
		"drops_score": drops_score,
		"direct_drop_points": direct_drop_points,
		"perfect_drop_bonus_points": perfect_drop_bonus_points,
		"swoop_whisper_points": swoop_whisper_points,
		"perfect_drops": perfect_drops_count,
		"chains_score": chains_score,
		"setpieces_score": setpieces_score,
		"finale_score": finale_score,
		"max_chain": max_chain,
		"chain_mult": get_chain_multiplier(),
	}


func compute_canonical_breakdown(elapsed_sec: float = 0.0) -> ScoreMath.ScoreBreakdown:
	return ScoreMath.compute(_canonical_events, scoring_profile, scoring_modifier, elapsed_sec)


func get_canonical_events() -> Array[Dictionary]:
	return _canonical_events.duplicate(true)
