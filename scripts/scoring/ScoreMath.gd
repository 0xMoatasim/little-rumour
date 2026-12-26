class_name ScoreMath
extends RefCounted

# Single source of truth for scoring and timing calculations.
# HUD, Pigeon Ledger, Daily Crumb card, and career totals can all read ScoreBreakdown.


class ScoreBreakdown:
	extends RefCounted

	var direct_drop_points: int = 0
	var perfect_drop_bonus_points: int = 0
	var swoop_whisper_points: int = 0
	var drops_score: int = 0
	var direct_drops: int = 0
	var perfect_drops: int = 0

	var chains_score: int = 0
	var rumor_hops: int = 0

	var setpieces_score: int = 0
	var setpieces_count: int = 0

	var environmental_gag_score: int = 0
	var environmental_gags: int = 0

	var finale_score: int = 0
	var finale_count: int = 0

	var raw_subtotal: int = 0
	var multiplier: float = 1.0
	var time_bonus: int = 0
	var total_score: int = 0
	var crowns: int = 0

	var par_time_sec: float = 150.0
	var elapsed_sec: float = 0.0
	var perfect_window_sec: float = 0.20
	var good_window_sec: float = 0.40
	var crown_thresholds: PackedInt32Array = PackedInt32Array([1500, 2500, 4000])
	var hint: String = ""

	func to_dict() -> Dictionary:
		return {
			"direct_drop_points": direct_drop_points,
			"perfect_drop_bonus_points": perfect_drop_bonus_points,
			"swoop_whisper_points": swoop_whisper_points,
			"drops_score": drops_score,
			"direct_drops": direct_drops,
			"perfect_drops": perfect_drops,
			"chains_score": chains_score,
			"rumor_hops": rumor_hops,
			"setpieces_score": setpieces_score,
			"setpieces_count": setpieces_count,
			"environmental_gag_score": environmental_gag_score,
			"environmental_gags": environmental_gags,
			"finale_score": finale_score,
			"finale_count": finale_count,
			"raw_subtotal": raw_subtotal,
			"multiplier": multiplier,
			"time_bonus": time_bonus,
			"total_score": total_score,
			"crowns": crowns,
			"par_time_sec": par_time_sec,
			"elapsed_sec": elapsed_sec,
			"perfect_window_sec": perfect_window_sec,
			"good_window_sec": good_window_sec,
			"crown_thresholds": Array(crown_thresholds),
			"hint": hint,
		}

	func format_summary() -> String:
		return "Drops +%d | Chains +%d | Set-Pieces +%d | Finale +%d | Time +%d | TOTAL: %d (%d Crowns)" % [
			drops_score,
			chains_score,
			setpieces_score + environmental_gag_score,
			finale_score,
			time_bonus,
			total_score,
			crowns,
		]


static func compute(
	events: Array,
	profile: ScoringProfile = null,
	modifier: ScoringModifier = null,
	elapsed: float = 0.0
) -> ScoreBreakdown:
	var prof: ScoringProfile = profile if profile != null else ScoringProfile.new()
	var mod: ScoringModifier = modifier if modifier != null else ScoringModifier.new()
	var bd := ScoreBreakdown.new()

	bd.multiplier = maxf(0.1, mod.score_multiplier)
	bd.par_time_sec = mod.par_time_override if mod.par_time_override > 0.0 else prof.par_time_sec
	bd.perfect_window_sec = mod.perfect_window_override if mod.perfect_window_override > 0.0 else prof.perfect_window_sec
	bd.good_window_sec = mod.good_window_override if mod.good_window_override > 0.0 else prof.good_window_sec
	bd.crown_thresholds = mod.crown_thresholds_override if mod.crown_thresholds_override.size() == 3 else prof.crown_thresholds
	bd.hint = mod.hint
	bd.elapsed_sec = maxf(0.0, elapsed)

	for ev_var: Variant in events:
		if typeof(ev_var) != TYPE_DICTIONARY:
			continue
		var ev: Dictionary = ev_var as Dictionary
		var kind: String = String(ev.get("type", ""))
		var count: int = maxi(1, int(ev.get("count", 1)))
		match kind:
			"direct_drop":
				bd.direct_drops += count
				bd.direct_drop_points += prof.direct_drop_pts * count
				if bool(ev.get("perfect", false)):
					bd.perfect_drops += count
					bd.perfect_drop_bonus_points += prof.perfect_drop_bonus_pts * count
			"swoop_whisper":
				bd.swoop_whisper_points += prof.swoop_whisper_pts * count
			"rumor_hop":
				bd.rumor_hops += count
				bd.chains_score += prof.rumor_hop_pts * count
			"set_piece":
				bd.setpieces_count += count
				bd.setpieces_score += prof.set_piece_pts * count
			"environmental_gag":
				bd.environmental_gags += count
				bd.environmental_gag_score += prof.environmental_gag_pts * count
			"finale":
				bd.finale_count += count
				bd.finale_score += prof.finale_pts * count

	bd.drops_score = bd.direct_drop_points + bd.perfect_drop_bonus_points + bd.swoop_whisper_points
	bd.raw_subtotal = bd.drops_score + bd.chains_score + bd.setpieces_score + bd.environmental_gag_score + bd.finale_score

	var under_par: float = maxf(0.0, bd.par_time_sec - bd.elapsed_sec)
	if bd.elapsed_sec > 0.0 and under_par > 0.0:
		bd.time_bonus = roundi(under_par * float(prof.time_bonus_per_sec))
	else:
		bd.time_bonus = 0

	bd.total_score = roundi(float(bd.raw_subtotal) * bd.multiplier) + bd.time_bonus
	bd.crowns = compute_crowns(bd.total_score, bd.crown_thresholds)
	return bd


static func compute_crowns(total_score: int, thresholds: PackedInt32Array) -> int:
	var t1: int = thresholds[0] if thresholds.size() >= 1 else 1500
	var t2: int = thresholds[1] if thresholds.size() >= 2 else 2500
	var t3: int = thresholds[2] if thresholds.size() >= 3 else 4000
	if total_score >= t3:
		return 3
	if total_score >= t2:
		return 2
	if total_score >= t1:
		return 1
	return 0
