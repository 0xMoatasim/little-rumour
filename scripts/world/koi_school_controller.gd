class_name KoiSchoolController
extends Node3D

# Controls 12 vibrant Japanese Koi in the Koi Pond + 4 Goldfish in the Fountain:
# - Continuous natural curved/figure-8 swimming
# - Curious "Peeping Koi" idle gag (1-2 koi poke glossy eyes above water every 5-8s)
# - Rotational Koi Scare Vortex during Mayor Plunge Finale (~35% flip spin direction per loop!)

const KOI_KOHAKU: PackedScene = preload("res://assets/models/props/japanese_koi_kohaku.glb")
const KOI_ORANGE: PackedScene = preload("res://assets/models/props/japanese_koi_orange.glb")
const KOI_GOLD: PackedScene = preload("res://assets/models/props/japanese_koi_gold.glb")
const GOLDFISH_SCENE: PackedScene = preload("res://assets/models/props/pond_goldfish.glb")

const POND_RADIUS_X: float = 3.25
const POND_RADIUS_Z: float = 2.15
const FOUNTAIN_RADIUS: float = 2.85

# Lily pad offsets matching plaza_decor.gd so ZERO koi ever clip pads!
const LILY_PAD_CLEARANCE: Array[Vector3] = [
	Vector3(-1.85, 0.82, 0.82),
	Vector3(1.45, -0.92, 0.80),
	Vector3(-0.40, -1.35, 0.78),
	Vector3(2.10, 0.72, 0.82),
]

var _pond_center: Vector3 = Vector3(-23.5, 0.25, 23.8)
var _fountain_center: Vector3 = Vector3(0.0, 0.54, -1.0)
var _player_pigeon: Node3D = null

var _fish_entries: Array[Dictionary] = []
var _peep_timer: float = 5.5
var _vortex_active: bool = false
var _vortex_timer: float = 0.0
var _anim_t: float = 0.0


func populate(pond_center: Vector3, fountain_center: Vector3, player_ref: Node3D) -> void:
	_pond_center = pond_center
	_fountain_center = fountain_center
	_player_pigeon = player_ref

	var koi_scenes: Array[PackedScene] = [KOI_KOHAKU, KOI_ORANGE, KOI_GOLD]
	# 12 vibrant Japanese Pond Koi
	for ki: int in range(12):
		var sc_res: PackedScene = koi_scenes[ki % koi_scenes.size()]
		var koi: Node3D = sc_res.instantiate() as Node3D
		if koi != null:
			koi.scale = Vector3.ONE * randf_range(0.88, 1.24)
			add_child(koi)
			_fish_entries.append({
				"node": koi,
				"zone": "pond",
				"center": _pond_center,
				"rx": randf_range(1.15, 2.55),
				"rz": randf_range(0.82, 1.72),
				"speed": randf_range(0.55, 0.95) * (1.0 if ki % 2 == 0 else -1.0),
				"phase": float(ki) * 0.55,
				"base_y": _pond_center.y - randf_range(0.06, 0.12),
				"jump_t": -1.0,
				"peep_t": -1.0,
				"peep_lbl": _attach_peep_label(koi),
				"vortex_dir": 1.0 if ki % 3 != 0 else -1.0,
				"vortex_ang": (TAU * float(ki)) / 12.0,
				"vortex_h": float(ki) * 0.14,
				"vortex_loops": 0,
			})

	# 4 bright tiny Goldfish in Central Fountain
	for gi: int in range(4):
		var gf: Node3D = GOLDFISH_SCENE.instantiate() as Node3D
		if gf != null:
			gf.scale = Vector3.ONE * randf_range(0.85, 1.12)
			add_child(gf)
			_fish_entries.append({
				"node": gf,
				"zone": "fountain",
				"center": _fountain_center,
				"rx": randf_range(1.45, 2.15),
				"rz": randf_range(1.45, 2.15),
				"speed": randf_range(0.88, 1.28) * (1.0 if gi % 2 == 0 else -1.0),
				"phase": float(gi) * 1.55,
				"base_y": _fountain_center.y + 0.02,
				"jump_t": -1.0,
				"peep_t": -1.0,
				"peep_lbl": null,
				"vortex_dir": 1.0,
				"vortex_ang": 0.0,
				"vortex_h": 0.0,
				"vortex_loops": 0,
			})


func _attach_peep_label(fish: Node3D) -> Label3D:
	var lbl := Label3D.new()
	lbl.position = Vector3(0.0, 0.36, -0.15)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 28
	lbl.outline_size = 6
	lbl.modulate = Color.html("#F8FAFC")
	lbl.text = "?"
	lbl.visible = false
	fish.add_child(lbl)
	return lbl


func get_pond_fish_count() -> int:
	var c: int = 0
	for fe: Dictionary in _fish_entries:
		if String(fe["zone"]) == "pond":
			c += 1
	return c


func get_fountain_fish_count() -> int:
	var c: int = 0
	for fe: Dictionary in _fish_entries:
		if String(fe["zone"]) == "fountain":
			c += 1
	return c


func trigger_leap(zone: String, max_leapers: int = 3) -> void:
	var count: int = 0
	for fe: Dictionary in _fish_entries:
		if String(fe["zone"]) == zone and float(fe["jump_t"]) < 0.0:
			fe["jump_t"] = 0.0
			fe["peep_t"] = -1.0
			count += 1
			if count >= max_leapers:
				break


func trigger_rotational_vortex() -> void:
	_vortex_active = true
	_vortex_timer = 0.0
	for idx: int in range(_fish_entries.size()):
		var fe: Dictionary = _fish_entries[idx]
		if String(fe["zone"]) == "pond":
			fe["peep_t"] = -1.0
			fe["jump_t"] = -1.0
			fe["vortex_ang"] = (TAU * float(idx)) / 12.0
			fe["vortex_h"] = float(idx % 5) * 0.25
			fe["vortex_dir"] = 1.0 if (idx % 3 != 0) else -1.0
			fe["vortex_loops"] = 0


func reset_school() -> void:
	_vortex_active = false
	_vortex_timer = 0.0
	for fe: Dictionary in _fish_entries:
		fe["jump_t"] = -1.0
		fe["peep_t"] = -1.0
		var lbl: Label3D = fe.get("peep_lbl") as Label3D
		if lbl != null:
			lbl.visible = false
		var fn: Node3D = fe.get("node") as Node3D
		if fn != null:
			fn.rotation.x = 0.0
			fn.rotation.z = 0.0


func _deflect_clear_of_pads(world_p: Vector3, avoid_mayor: bool = false) -> Vector3:
	var out: Vector3 = world_p
	var rel := Vector2(out.x - _pond_center.x, out.z - _pond_center.z)
	for pad: Vector3 in LILY_PAD_CLEARANCE:
		var pc := Vector2(pad.x, pad.y)
		var min_r: float = pad.z
		var d: Vector2 = rel - pc
		var dist: float = d.length()
		if dist < min_r:
			var push_dir: Vector2 = d / maxf(dist, 0.001) if dist > 0.001 else Vector2(0.0, 1.0)
			rel = pc + push_dir * min_r
	if avoid_mayor:
		var md: float = rel.length()
		if md < 0.92:
			var mdir: Vector2 = rel / maxf(md, 0.001) if md > 0.001 else Vector2(1.0, 0.0)
			rel = mdir * 0.92
	out.x = _pond_center.x + rel.x
	out.z = _pond_center.z + rel.y
	return PondBasin.clamp_world_point(out, _pond_center, POND_RADIUS_X, POND_RADIUS_Z, _pond_center.y)


func _process(delta: float) -> void:
	_anim_t += delta
	if _vortex_active:
		_vortex_timer += delta
		for fe: Dictionary in _fish_entries:
			if String(fe["zone"]) != "pond":
				continue
			var fn: Node3D = fe["node"] as Node3D
			var lbl: Label3D = fe.get("peep_lbl") as Label3D
			if lbl != null:
				lbl.visible = false
			var dir_sign: float = float(fe["vortex_dir"])
			var prev_ang: float = float(fe["vortex_ang"])
			var new_ang: float = prev_ang + dir_sign * 3.6 * delta
			# Every swirl loop, ~35% of koi visibly flip/reverse rotational direction!
			var prev_loop: int = int(floor(absf(prev_ang) / TAU))
			var cur_loop: int = int(floor(absf(new_ang) / TAU))
			if cur_loop > prev_loop and randf() < 0.35:
				fe["vortex_dir"] = -dir_sign
			fe["vortex_ang"] = new_ang

			var h_cycle: float = fmod(float(fe["vortex_h"]) + _vortex_timer * 0.95, 1.8)
			var raw_swirl: Vector3 = PondVortex3D.compute_swirl_position(
				_pond_center, POND_RADIUS_X * 0.80, POND_RADIUS_Z * 0.80, new_ang, minf(h_cycle, 0.14), _pond_center.y - 0.11
			)
			# Keep cruising/swirling koi visibly submerged below translucent water & clear of lily pads/Mayor!
			raw_swirl.y = _pond_center.y - 0.10 + sin(_anim_t * 3.5 + new_ang) * 0.025
			fn.position = _deflect_clear_of_pads(raw_swirl, true)
			var tx: float = -sin(new_ang) * dir_sign
			var tz: float = cos(new_ang) * dir_sign
			fn.rotation.y = atan2(-tx, -tz)
			fn.rotation.x = 0.06 * sin(_anim_t * 4.5 + new_ang)
			fn.rotation.z = dir_sign * 0.16
		return

	# Curious Peeping Idle Gag every 5-8s
	_peep_timer -= delta
	if _peep_timer <= 0.0:
		_peep_timer = randf_range(5.0, 8.0)
		var peeped: int = 0
		var max_peep: int = 1 + (randi() % 2)
		for fe: Dictionary in _fish_entries:
			if String(fe["zone"]) == "pond" and float(fe["peep_t"]) < 0.0 and float(fe["jump_t"]) < 0.0:
				fe["peep_t"] = 0.0
				WaterSplashVFX.spawn_splash(self, (fe["node"] as Node3D).position, 0.35, false)
				peeped += 1
				if peeped >= max_peep:
					break

	for fe: Dictionary in _fish_entries:
		var fn: Node3D = fe["node"] as Node3D
		if fn == null:
			continue
		var lbl: Label3D = fe.get("peep_lbl") as Label3D
		var center: Vector3 = fe["center"] as Vector3

		var pt: float = float(fe["peep_t"])
		if pt >= 0.0:
			pt += delta
			if pt >= 1.8:
				fe["peep_t"] = -1.0
				if lbl != null:
					lbl.visible = false
				fn.rotation.x = 0.0
				WaterSplashVFX.spawn_splash(self, fn.position, 0.30, false)
			else:
				fe["peep_t"] = pt
				fn.position.y = _pond_center.y + 0.14
				fn.rotation.x = 0.55
				if lbl != null:
					lbl.visible = true
				if _player_pigeon != null:
					var to_p: Vector3 = _player_pigeon.global_position - fn.position
					if Vector2(to_p.x, to_p.z).length_squared() > 0.05:
						fn.rotation.y = lerp_angle(fn.rotation.y, atan2(-to_p.x, -to_p.z), minf(1.0, delta * 5.0))
			continue

		if lbl != null:
			lbl.visible = false
		fe["phase"] = float(fe["phase"]) + delta * float(fe["speed"])
		var ph: float = float(fe["phase"])
		var rx: float = float(fe["rx"])
		var rz: float = float(fe["rz"])
		var nx: float = center.x + cos(ph) * rx
		var nz: float = center.z + sin(ph) * rz
		var vx: float = -sin(ph) * rx * float(fe["speed"])
		var vz: float = cos(ph) * rz * float(fe["speed"])

		var y_val: float = float(fe["base_y"]) + sin(_anim_t * 3.0 + ph) * 0.02
		var jt: float = float(fe["jump_t"])
		if jt >= 0.0:
			jt += delta * 1.45
			if jt >= 1.0:
				fe["jump_t"] = -1.0
				fn.rotation.x = 0.0
			else:
				fe["jump_t"] = jt
				y_val += sin(jt * PI) * 0.32
				fn.rotation.x = lerpf(0.45, -0.45, jt)

		var is_pond: bool = String(fe["zone"]) == "pond"
		var bound_rx: float = POND_RADIUS_X if is_pond else FOUNTAIN_RADIUS
		var bound_rz: float = POND_RADIUS_Z if is_pond else FOUNTAIN_RADIUS
		var next_p: Vector3 = PondBasin.clamp_world_point(
			Vector3(nx, y_val, nz), center, bound_rx, bound_rz, center.y
		)
		if is_pond:
			next_p = _deflect_clear_of_pads(next_p, false)
		fn.position = next_p
		fn.rotation.y = atan2(-vx, -vz) + sin(_anim_t * 9.0 + ph) * 0.14
		fn.rotation.z = 0.0
