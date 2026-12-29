class_name OfficerAIController
extends Node

# Unified Slapstick Officer AI Controller across ALL 4 levels:
# - 4 distinct level profiles: "old_town", "airport", "alpine", "harbor"
# - Strict 3D altitude cap (player.y <= officer.y + 3.8m) so high-flying pigeons never trigger ground dodges
# - Zero stiff 45-degree tilt falls: uses ComedySlapstick hop + squash-stretch + crooked hat-pop + 2.2s recovery + 3.0s grace cooldown
# - Smart 18m leash + 1.5s hands-on-knees catch-breath ("TOO FAST!") + strict forward facing (-Z)

const MAX_CHASE_ALTITUDE: float = 3.8
const LEASH_RADIUS: float = 18.0
const DODGE_RECOVERY_SEC: float = 2.2
const DODGE_GRACE_SEC: float = 3.0
const CATCH_BREATH_SEC: float = 1.5

const PROFILES: Dictionary = {
	"old_town": {
		"chase": ["NO LITTERING!", "STOP, BIRD!"],
		"dodge": ["WHOA—MY HAT!", "MY WHISTLE!"],
		"speed": 3.7,
	},
	"airport": {
		"chase": ["NO FLIGHT PLAN!", "CLEAR RUNWAY!"],
		"dodge": ["WHOA—SLIPPERY!", "ABORT LANDING!"],
		"speed": 3.8,
	},
	"alpine": {
		"chase": ["OFF THE SLOPES!", "SLOW DOWN!"],
		"dodge": ["WHOA—BLACK ICE!", "SO COLD!"],
		"speed": 3.5,
	},
	"harbor": {
		"chase": ["NO STOWAWAYS!", "WHO'S THERE?!"],
		"dodge": ["WHOA—MY LANTERN!", "WATCH THE PLANKS!"],
		"speed": 3.7,
	},
}

var officer_profile: String = "old_town"
var _time_t: float = 0.0
var _whistle_cd: float = 0.0


func setup(p_profile: String) -> void:
	officer_profile = p_profile if PROFILES.has(p_profile) else "old_town"


func get_profile_id() -> String:
	return officer_profile


func get_dodge_line(idx: int = 0) -> String:
	var arr: Array = (PROFILES[officer_profile] as Dictionary)["dodge"] as Array
	return str(arr[idx % arr.size()])


func step_officers(
	dt: float,
	officers: Array[Dictionary],
	pigeon: Node3D,
	cone_dist: float,
	max_chasers: int,
	los_fn: Callable,
	banner_fn: Callable,
	chain_reset_fn: Callable,
	clamp_bounds: Rect2 = Rect2()
) -> void:
	_time_t += dt
	if _whistle_cd > 0.0:
		_whistle_cd = maxf(0.0, _whistle_cd - dt)
	if pigeon == null or not is_instance_valid(pigeon):
		return

	var prof: Dictionary = PROFILES.get(officer_profile, PROFILES["old_town"]) as Dictionary
	var chase_lines: Array = prof["chase"] as Array
	var dodge_lines: Array = prof["dodge"] as Array
	var chase_spd: float = float(prof["speed"])
	var active_chasers: int = 0

	for oi: int in range(officers.size()):
		var od: Dictionary = officers[oi]
		var onode: Node3D = od.get("node") as Node3D
		var obub: ComicBubble3D = od.get("bubble") as ComicBubble3D
		if onode == null or not is_instance_valid(onode):
			continue
		onode.set_meta("officer_profile", officer_profile)
		if not od.has("home"):
			od["home"] = onode.position
		var home_p: Vector3 = od["home"] as Vector3

		# Keep upright (never stiff 45-degree tilt!)
		onode.rotation.x = 0.0
		onode.rotation.z = 0.0

		if float(od.get("sneeze_t", 0.0)) > 0.0:
			od["sneeze_t"] = maxf(0.0, float(od["sneeze_t"]) - dt)
			continue
		if float(od.get("grace_t", 0.0)) > 0.0:
			od["grace_t"] = maxf(0.0, float(od["grace_t"]) - dt)
		if float(od.get("tripped_t", 0.0)) > 0.0:
			od["tripped_t"] = maxf(0.0, float(od["tripped_t"]) - dt)
			if float(od["tripped_t"]) <= 0.0:
				ComedySlapstick.reset_hat_to_rest(onode)
			continue
		if float(od.get("breath_t", 0.0)) > 0.0:
			od["breath_t"] = maxf(0.0, float(od["breath_t"]) - dt)
			onode.position.y = home_p.y + absf(sin(_time_t * 8.0)) * 0.05
			continue

		var p_pos: Vector3 = pigeon.global_position
		var o_pos: Vector3 = onode.global_position
		var horiz_vec: Vector3 = Vector3(p_pos.x - o_pos.x, 0.0, p_pos.z - o_pos.z)
		var horiz_dist: float = horiz_vec.length()
		var alt_diff: float = p_pos.y - o_pos.y
		var within_alt: bool = alt_diff <= MAX_CHASE_ALTITUDE
		var within_leash: bool = o_pos.distance_to(home_p) <= LEASH_RADIUS

		# High overhead pigeon: Officer stays grounded, glares up ("GET DOWN HERE!"), never dodges
		if not within_alt and horiz_dist <= 9.0:
			if horiz_dist > 0.1:
				var dn: Vector3 = horiz_vec.normalized()
				onode.rotation.y = lerp_angle(onode.rotation.y, atan2(-dn.x, -dn.z), minf(1.0, dt * 6.0))
			if obub != null and is_instance_valid(obub) and not obub.visible and int(_time_t) % 5 == oi % 2:
				obub.pop_line("GET DOWN HERE!", 1.8)
			od["chasing"] = false
			continue

		var can_see: bool = within_alt and within_leash and horiz_dist <= cone_dist and float(od.get("grace_t", 0.0)) <= 0.0
		if can_see and los_fn.is_valid():
			var los_cd: float = float(od.get("los_cd", 0.0)) - dt
			if los_cd <= 0.0:
				od["los_cd"] = 0.18 + float(oi % 3) * 0.03
				od["cached_los"] = bool(los_fn.call(o_pos, p_pos))
			else:
				od["los_cd"] = los_cd
			can_see = bool(od.get("cached_los", true))
		elif not can_see:
			od["los_cd"] = 0.0

		if can_see and active_chasers < max_chasers:
			active_chasers += 1
			if not bool(od.get("chasing", false)) and _whistle_cd <= 0.0:
				_whistle_cd = 5.5
				var am: Node = onode.get_node_or_null("/root/AudioManager")
				if am != null and am.has_method("play_officer_whistle"):
					am.call("play_officer_whistle")
				if obub != null and is_instance_valid(obub):
					obub.pop_line(str(chase_lines[oi % chase_lines.size()]), 2.0)
			od["chasing"] = true

			if horiz_dist > 0.15:
				var dir: Vector3 = horiz_vec.normalized()
				var next_p: Vector3 = onode.global_position + dir * (chase_spd * dt)
				if clamp_bounds.size != Vector2.ZERO:
					next_p.x = clampf(next_p.x, clamp_bounds.position.x, clamp_bounds.end.x)
					next_p.z = clampf(next_p.z, clamp_bounds.position.y, clamp_bounds.end.y)
				onode.global_position = next_p
				onode.rotation.y = lerp_angle(onode.rotation.y, atan2(-dir.x, -dir.z), minf(1.0, dt * 8.0))

			# Ground-level dodge contact (strictly requires within_alt!)
			if horiz_dist < 1.85 and within_alt:
				od["chasing"] = false
				od["tripped_t"] = DODGE_RECOVERY_SEC
				od["grace_t"] = DODGE_RECOVERY_SEC + DODGE_GRACE_SEC
				if pigeon.has_method("dodge_hop_from_officer"):
					pigeon.call("dodge_hop_from_officer")
				ComedySlapstick.pop_hat_and_bounce(onode)
				if obub != null:
					obub.pop_line(str(dodge_lines[oi % dodge_lines.size()]), 2.2)
				if chain_reset_fn.is_valid():
					chain_reset_fn.call()
				if banner_fn.is_valid():
					banner_fn.call("SLIPPED PAST! Chain reset to 1.0x", 2.0)
		else:
			if bool(od.get("chasing", false)):
				od["chasing"] = false
				od["breath_t"] = CATCH_BREATH_SEC
				if obub != null:
					obub.pop_line("TOO FAST!", 1.5)
			else:
				# Brisk return to patrol home + distinct per-level idle gesture
				var to_home: Vector3 = Vector3(home_p.x - o_pos.x, 0.0, home_p.z - o_pos.z)
				if to_home.length() > 0.6:
					var hdir: Vector3 = to_home.normalized()
					onode.global_position += hdir * (2.6 * dt)
					onode.rotation.y = lerp_angle(onode.rotation.y, atan2(-hdir.x, -hdir.z), minf(1.0, dt * 6.0))
				else:
					_animate_patrol_gesture(onode, od, oi)


func _animate_patrol_gesture(onode: Node3D, od: Dictionary, oi: int) -> void:
	match officer_profile:
		"airport":
			var wands: Array = od.get("wands", []) as Array
			for wi: int in range(wands.size()):
				var wn: Node3D = wands[wi] as Node3D
				if wn != null:
					var side: float = -1.0 if wi % 2 == 0 else 1.0
					wn.rotation.z = side * (0.45 + sin(_time_t * 5.2 + float(oi)) * 0.42)
		"harbor":
			onode.rotation.y = sin(_time_t * 1.1 + float(oi)) * 0.55
		"alpine":
			onode.position.y = (od["home"] as Vector3).y + absf(sin(_time_t * 4.5 + float(oi))) * 0.06
		_:
			onode.rotation.y = sin(_time_t * 0.8 + float(oi)) * 0.35
