class_name CuriosityHubDirector
extends Node3D

# Signature Open-Air Curiosity Stall + Mid-Size Centerpiece Display + Animated Vendor
# + Rotating Semi-Circle Gathering (5 shoppers cycling every 6-10s, min_spacing >= 1.35m)
# + 4 Energetic Running Children wearing level- & weather-matched NpcWardrobe outfits.

const HUB_NAMES: Dictionary = {
	"world_01": {"stall": "OldTownCurioStall", "center": "BrassBirdOrreryDisplay", "sign": "CLOCKWORK & CURIOS"},
	"world_02": {"stall": "AirportSouvenirBooth", "center": "DisplayJetlinerCenterpiece", "sign": "SKYLINE SOUVENIRS"},
	"world_03": {"stall": "AlpineCraftStall", "center": "ChaletSnowGlobeDisplay", "sign": "ALPINE GLASS & CRAFTS"},
	"world_04": {"stall": "HarborPearlStore", "center": "MidSizePearlDisplay", "sign": "PEARL MARKET"},
}

var level_id: String = "world_04"
var mood_kind: String = "moon"
var hub_origin: Vector3 = Vector3.ZERO
var _centerpiece_spin: Node3D = null
var _sparkles: Array[Node3D] = []
var _vendor: Node3D = null
var _shoppers: Array[Dictionary] = []
var _children: Array[Dictionary] = []
var _time_t: float = 0.0


func setup(p_level_id: String, p_origin: Vector3, p_mood_kind: String = "day", kid_loop_points: Array[Vector3] = []) -> void:
	level_id = p_level_id
	hub_origin = p_origin
	mood_kind = p_mood_kind
	position = Vector3.ZERO

	_build_stall_and_centerpiece()
	_spawn_rotating_shoppers()
	_spawn_running_children(kid_loop_points)


func get_running_children_count() -> int:
	return _children.size()


func get_children_nodes() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for c: Dictionary in _children:
		out.append(c["node"] as Node3D)
	return out


func get_shopper_count() -> int:
	return _shoppers.size()


func _mat(col: Color, rough: float = 0.85, metal: float = 0.0, emit_col: Color = Color.BLACK, emit_e: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = 0.16 if rough >= 0.80 else 0.72
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit_col
		m.emission_energy_multiplier = emit_e
	return m


func _box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, n_name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if n_name != "":
		mi.name = n_name
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, pos: Vector3, top_r: float, bot_r: float, h: float, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 12, n_name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if n_name != "":
		mi.name = n_name
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _sphere(parent: Node3D, pos: Vector3, r: float, mat: Material, n_name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if n_name != "":
		mi.name = n_name
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _build_stall_and_centerpiece() -> void:
	var info: Dictionary = HUB_NAMES.get(level_id, HUB_NAMES["world_04"]) as Dictionary
	var stall := Node3D.new()
	stall.name = str(info["stall"])
	stall.position = hub_origin
	add_child(stall)

	var wood_dark := _mat(Color.html("#593B28"), 0.87)
	var wood_warm := _mat(Color.html("#8B5F3C"), 0.86)
	var velvet := _mat(Color.html("#223659") if level_id == "world_04" else Color.html("#7E2E3B"), 0.90)
	var brass := _mat(Color.html("#E6BA4A"), 0.28, 0.78)
	var awning_col: String = "#1F6D7A"
	if level_id == "world_01":
		awning_col = "#B84739"
	elif level_id == "world_02":
		awning_col = "#2E6F9E"
	elif level_id == "world_03":
		awning_col = "#2D6A52"

	# Open timber canopy posts (grounded cleanly)
	for px: float in [-2.2, 2.2]:
		for pz: float in [-1.1, 1.1]:
			_cyl(stall, Vector3(px, 1.45, pz), 0.11, 0.13, 2.9, wood_dark)

	# Slanted open canopy roof + painted sign board (clean striped awning for Level 1)
	if level_id == "world_01":
		for si: int in range(5):
			var stripe_col: String = "#B84739" if si % 2 == 0 else "#EDE1CD"
			_box(stall, Vector3(-2.0 + float(si) * 1.0, 2.95, 0.0), Vector3(1.0, 0.22, 2.8), _mat(Color.html(stripe_col), 0.85), Vector3(8.0, 0.0, 0.0))
	else:
		_box(stall, Vector3(0.0, 2.95, 0.0), Vector3(5.0, 0.22, 2.8), _mat(Color.html(awning_col), 0.85), Vector3(8.0, 0.0, 0.0))
	_box(stall, Vector3(0.0, 2.66, 1.38), Vector3(3.4, 0.56, 0.14), wood_dark)
	var sign_lbl := Label3D.new()
	sign_lbl.text = str(info["sign"])
	sign_lbl.font_size = 40
	sign_lbl.modulate = Color.html("#FFE9A8")
	sign_lbl.outline_modulate = Color.html("#152236")
	sign_lbl.outline_size = 7
	sign_lbl.position = Vector3(0.0, 2.66, 1.48)
	stall.add_child(sign_lbl)

	# Velvet display counter & neat display trays
	_box(stall, Vector3(0.0, 0.55, 0.45), Vector3(3.8, 1.10, 1.05), wood_warm)
	_box(stall, Vector3(0.0, 1.13, 0.45), Vector3(3.9, 0.08, 1.12), velvet)
	for tx: float in [-1.1, 0.0, 1.1]:
		_box(stall, Vector3(tx, 1.20, 0.50), Vector3(0.75, 0.06, 0.55), brass)
		for ox: float in [-0.18, 0.0, 0.18]:
			_sphere(stall, Vector3(tx + ox, 1.28, 0.50), 0.085, _mat(Color.html("#F8F4F0") if level_id == "world_04" else Color.html("#F2C85B"), 0.18, 0.35))

	# Warm hanging lanterns under canopy (emissive, zero extra OmniLights!)
	var lantern_mat := _mat(Color.html("#FFD57E"), 0.40, 0.0, Color.html("#FFC857"), 1.65)
	for lx: float in [-1.7, 1.7]:
		_sphere(stall, Vector3(lx, 2.45, 1.08), 0.18, lantern_mat)

	# Animated Vendor behind the counter facing customers (+Z toward plaza = yaw PI)
	_vendor = NpcWardrobe.build_stylized_person(stall, "StallVendor", level_id, false, mood_kind, 2)
	_vendor.position = Vector3(0.0, 0.0, -0.58)
	_vendor.rotation_degrees = Vector3(0.0, 180.0, 0.0)

	# Mid-size Centerpiece Display Pedestal right beside the stall!
	var center := Node3D.new()
	center.name = str(info["center"])
	center.position = Vector3(3.45, 0.0, 0.65)
	stall.add_child(center)
	_cyl(center, Vector3(0.0, 0.52, 0.0), 0.72, 0.86, 1.04, velvet)
	_cyl(center, Vector3(0.0, 1.06, 0.0), 0.82, 0.82, 0.08, brass)

	_centerpiece_spin = Node3D.new()
	_centerpiece_spin.name = "CenterpieceSpin"
	_centerpiece_spin.position = Vector3(0.0, 1.12, 0.0)
	center.add_child(_centerpiece_spin)

	match level_id:
		"world_04":
			# Open clamshell + lustrous ~0.85m iridescent artificial pearl centerpiece!
			var shell_mat := _mat(Color.html("#E8D6CC"), 0.62, 0.10)
			_sphere(center, Vector3(0.0, 1.32, -0.05), 0.68, shell_mat).scale = Vector3(1.18, 0.34, 1.05)
			_box(center, Vector3(0.0, 1.78, -0.46), Vector3(1.36, 0.92, 0.24), shell_mat, Vector3(-28.0, 0.0, 0.0))
			var pearl_mat := _mat(Color.html("#FFF7FC"), 0.10, 0.32, Color.html("#FFEBF7"), 0.55)
			var pearl := _sphere(_centerpiece_spin, Vector3(0.0, 0.56, 0.05), 0.43, pearl_mat, "GiantArtificialPearl")
			pearl.set_meta("diameter_m", 0.86)
			# Soft sparkle ring around pearl
			for si: int in range(4):
				var sp := _sphere(_centerpiece_spin, Vector3(cos(si * TAU / 4.0) * 0.64, 0.58 + (si % 2) * 0.18, sin(si * TAU / 4.0) * 0.64), 0.07, _mat(Color.html("#FFF4B8"), 0.1, 0.0, Color.html("#FFF4B8"), 1.9))
				_sparkles.append(sp)
		"world_01":
			# Gleaming mid-size rotating brass bird-orrery centerpiece
			_cyl(_centerpiece_spin, Vector3(0.0, 0.35, 0.0), 0.06, 0.10, 0.70, brass)
			var ring := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.48
			tm.outer_radius = 0.56
			ring.mesh = tm
			ring.material_override = brass
			ring.position = Vector3(0.0, 0.65, 0.0)
			ring.rotation_degrees = Vector3(72.0, 0.0, 0.0)
			_centerpiece_spin.add_child(ring)
			_sphere(_centerpiece_spin, Vector3(0.0, 0.65, 0.0), 0.19, _mat(Color.html("#F2C85B"), 0.22, 0.82))
			for bi: int in range(3):
				var ba: float = float(bi) * (TAU / 3.0)
				_box(_centerpiece_spin, Vector3(cos(ba) * 0.52, 0.68, sin(ba) * 0.52), Vector3(0.24, 0.12, 0.14), _mat(Color.html("#E67A4A"), 0.35, 0.50))
		"world_02":
			# Spinning chrome-and-coral display jetliner centerpiece
			_cyl(_centerpiece_spin, Vector3(0.0, 0.42, 0.0), 0.06, 0.10, 0.84, brass)
			var hull := _cyl(_centerpiece_spin, Vector3(0.0, 0.86, 0.0), 0.16, 0.18, 1.35, _mat(Color.html("#ECEEF2"), 0.18, 0.78), Vector3(90.0, 0.0, 12.0))
			hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_box(_centerpiece_spin, Vector3(0.0, 0.86, 0.0), Vector3(1.18, 0.05, 0.28), _mat(Color.html("#E05A47"), 0.28, 0.45), Vector3(0.0, 0.0, 12.0))
			_box(_centerpiece_spin, Vector3(0.0, 1.06, -0.56), Vector3(0.06, 0.34, 0.24), _mat(Color.html("#E05A47"), 0.28, 0.45))
		"world_03":
			# Glowing mid-size miniature chalet snow-globe centerpiece!
			var glass_mat := _mat(Color(0.84, 0.94, 1.0, 0.36), 0.08, 0.20, Color.html("#B8E6FF"), 0.40, 0.36)
			_sphere(center, Vector3(0.0, 1.62, 0.0), 0.62, glass_mat, "SnowGlobeGlass")
			_box(_centerpiece_spin, Vector3(0.0, 1.34 - 1.12, 0.0), Vector3(0.38, 0.28, 0.34), _mat(Color.html("#7B5438"), 0.84))
			_box(_centerpiece_spin, Vector3(0.0, 1.54 - 1.12, 0.0), Vector3(0.46, 0.14, 0.42), _mat(Color.html("#B84A3A"), 0.84))
			for si: int in range(6):
				var sp := _sphere(_centerpiece_spin, Vector3(cos(si * TAU / 6.0) * 0.32, 0.45 + float(si % 3) * 0.16, sin(si * TAU / 6.0) * 0.32), 0.055, _mat(Color.html("#FFF8D6"), 0.1, 0.0, Color.html("#FFF8D6"), 1.8))
				_sparkles.append(sp)


func _spawn_rotating_shoppers() -> void:
	# 5 curious shoppers arranged in a semi-circle (min_spacing >= 1.35m), cycling every 6-10s
	for i: int in range(5):
		var s_node: Node3D = NpcWardrobe.build_stylized_person(self, "CuriosityShopper_%d" % i, level_id, false, mood_kind, i + 10)
		var ang: float = lerpf(-0.95, 0.95, float(i) / 4.0)
		var slot_p: Vector3 = hub_origin + Vector3(1.55 + sin(ang) * 3.1, 0.0, 2.45 + cos(ang) * 2.0)
		var away_p: Vector3 = slot_p + Vector3(sin(ang) * 5.2, 0.0, 4.4)
		s_node.position = slot_p
		var manpu := Label3D.new()
		manpu.text = "?" if i % 2 == 0 else "*"
		manpu.font_size = 44
		manpu.modulate = Color.html("#FFE47A")
		manpu.outline_modulate = Color.html("#162338")
		manpu.outline_size = 6
		manpu.position = Vector3(0.0, 2.15, 0.0)
		manpu.visible = false
		s_node.add_child(manpu)
		_shoppers.append({
			"node": s_node,
			"slot": slot_p,
			"away": away_p,
			"state": "browsing",
			"timer": randf_range(6.0, 10.0),
			"manpu": manpu,
			"has_pouch": false,
		})


func _spawn_running_children(loop_pts: Array[Vector3]) -> void:
	var pts: Array[Vector3] = loop_pts
	if pts.size() < 3:
		pts = [
			hub_origin + Vector3(-3.8, 0.0, 3.6),
			hub_origin + Vector3(3.6, 0.0, 4.2),
			hub_origin + Vector3(5.6, 0.0, 2.6),
			hub_origin + Vector3(0.8, 0.0, 6.2),
		]
	for i: int in range(4):
		var kid: Node3D = NpcWardrobe.build_stylized_person(self, "RunningChild_%d" % i, level_id, true, mood_kind, i + 30)
		var start_idx: int = i % pts.size()
		kid.position = pts[start_idx]
		kid.set_meta("is_running_child", true)
		_children.append({
			"node": kid,
			"pts": pts,
			"idx": (start_idx + 1) % pts.size(),
			"speed": randf_range(3.6, 4.4),
			"hop_phase": float(i) * 1.4,
		})


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_time_t += dt

	if _centerpiece_spin != null and is_instance_valid(_centerpiece_spin):
		_centerpiece_spin.rotation.y += dt * 0.72

	for si: int in range(_sparkles.size()):
		var sp: Node3D = _sparkles[si]
		if sp != null and is_instance_valid(sp):
			sp.scale = Vector3.ONE * (0.65 + 0.45 * absf(sin(_time_t * 3.1 + float(si) * 1.3)))

	if _vendor != null and is_instance_valid(_vendor):
		_vendor.position.y = absf(sin(_time_t * 2.2)) * 0.06
		_vendor.rotation_degrees.y = 180.0 + sin(_time_t * 1.4) * 18.0

	# Rotating semi-circle shoppers (browse -> buy pouch -> walk away -> return)
	var look_target: Vector3 = hub_origin + Vector3(1.8, 0.0, 0.5)
	for sh: Dictionary in _shoppers:
		var sn: Node3D = sh["node"] as Node3D
		var manpu: Label3D = sh["manpu"] as Label3D
		if sn == null or not is_instance_valid(sn):
			continue
		sh["timer"] = float(sh["timer"]) - dt
		var st: String = str(sh["state"])
		if st == "browsing":
			sn.position = sn.position.move_toward(sh["slot"] as Vector3, dt * 1.8)
			var to_c: Vector3 = look_target - sn.position
			to_c.y = 0.0
			if to_c.length_squared() > 0.05:
				sn.rotation.y = lerp_angle(sn.rotation.y, atan2(-to_c.x, -to_c.z), dt * 4.5)
			sn.position.y = absf(sin(_time_t * 2.6 + sn.position.x)) * 0.05
			if manpu != null:
				manpu.visible = sin(_time_t * 2.4 + sn.position.x) > 0.25
			if float(sh["timer"]) <= 0.0:
				NpcWardrobe.attach_shopping_pouch(sn, "#F4CF68" if level_id != "world_04" else "#FFEBF7")
				sh["has_pouch"] = true
				sh["state"] = "leaving"
				sh["timer"] = randf_range(3.5, 5.5)
		else:
			if manpu != null:
				manpu.visible = false
			var away_p: Vector3 = sh["away"] as Vector3
			var dir: Vector3 = away_p - sn.position
			dir.y = 0.0
			if dir.length() > 0.25:
				sn.position = sn.position.move_toward(away_p, dt * 1.9)
				sn.rotation.y = lerp_angle(sn.rotation.y, atan2(-dir.x, -dir.z), dt * 5.0)
			if float(sh["timer"]) <= 0.0:
				sh["state"] = "browsing"
				sh["timer"] = randf_range(6.0, 10.0)

	# Energetic running children looping around open plaza/boardwalk
	for ch: Dictionary in _children:
		var kn: Node3D = ch["node"] as Node3D
		if kn == null or not is_instance_valid(kn):
			continue
		var pts: Array[Vector3] = ch["pts"] as Array[Vector3]
		var idx: int = int(ch["idx"])
		var tgt: Vector3 = pts[idx]
		var dvec: Vector3 = tgt - kn.position
		dvec.y = 0.0
		if dvec.length() < 0.65:
			ch["idx"] = (idx + 1) % pts.size()
			continue
		var dir: Vector3 = dvec.normalized()
		var spd: float = float(ch["speed"])
		kn.position += dir * (spd * dt)
		kn.position.y = absf(sin(_time_t * 9.5 + float(ch["hop_phase"]))) * 0.16
		kn.rotation.y = lerp_angle(kn.rotation.y, atan2(-dir.x, -dir.z), dt * 8.0)
