class_name CityPathfinding
extends Node3D

# Runtime NavigationRegion3D + NavigationObstacle3D + NavigationLink3D + F3 Telemetry & Debug Renderer.
# Bakes from Layer 1 + Layer 7 static colliders with agent_radius = 0.58m so citizens
# smoothly route around streetlamps, benches, planters, fountains & bridge parapets.

const BRIDGE_CENTERS_Z: PackedFloat32Array = [-1.0, -24.0]
const BRIDGE_LANE_OFFSET_Z: float = 0.65

var nav_region: NavigationRegion3D = null
var debug_enabled: bool = false
var _debug_mesh_inst: MeshInstance3D = null
var _debug_imm: ImmediateMesh = null
var _debug_mat: StandardMaterial3D = null
var _citizen_refs: Array = []

var _telemetry_layer: CanvasLayer = null
var _telemetry_label: Label = null
var _telemetry_accum: float = 0.0


func _ready() -> void:
	nav_region = NavigationRegion3D.new()
	nav_region.name = "CityNavigationRegion"
	if get_parent() != null:
		get_parent().call_deferred("add_child", nav_region)
	else:
		add_child(nav_region)

	_debug_imm = ImmediateMesh.new()
	_debug_mat = StandardMaterial3D.new()
	_debug_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_debug_mat.vertex_color_use_as_albedo = true
	_debug_mat.no_depth_test = true
	_debug_mesh_inst = MeshInstance3D.new()
	_debug_mesh_inst.name = "NavObstacleDebugMesh"
	_debug_mesh_inst.mesh = _debug_imm
	_debug_mesh_inst.material_override = _debug_mat
	_debug_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_debug_mesh_inst.visible = false
	add_child(_debug_mesh_inst)

	_build_telemetry_hud()
	call_deferred("_setup_obstacles_and_links")
	call_deferred("bake_city_navmesh")


func _build_telemetry_hud() -> void:
	_telemetry_layer = CanvasLayer.new()
	_telemetry_layer.name = "F3TelemetryLayer"
	_telemetry_layer.layer = 90
	_telemetry_layer.visible = false
	add_child(_telemetry_layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(14.0, 96.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.10, 0.16, 0.88)
	sb.border_color = Color(0.22, 0.74, 0.97, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel", sb)
	_telemetry_layer.add_child(panel)

	_telemetry_label = Label.new()
	_telemetry_label.add_theme_font_size_override("font_size", 12)
	_telemetry_label.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0, 1.0))
	_telemetry_label.text = "F3 TELEMETRY"
	panel.add_child(_telemetry_label)


func _setup_obstacles_and_links() -> void:
	# NavigationObstacle3D around thick props & pond/fountain
	for ob: Dictionary in ObstacleRegistry.get_all():
		var kind: String = String(ob.get("kind", ""))
		if kind in ["fountain", "pond", "wanted_board", "signpost"]:
			var nob := NavigationObstacle3D.new()
			nob.radius = float(ob.get("radius", 1.0))
			nob.height = 2.0
			nob.position = Vector3(float(ob["x"]), float(ob.get("y", 0.0)), float(ob["z"]))
			nob.avoidance_enabled = true
			add_child(nob)

	# NavigationLink3D across both canal bridge corridors
	for bz: float in BRIDGE_CENTERS_Z:
		var link := NavigationLink3D.new()
		link.bidirectional = true
		link.start_position = Vector3(19.0, 0.18, bz)
		link.end_position = Vector3(38.5, 0.18, bz)
		add_child(link)


func bake_city_navmesh() -> void:
	if nav_region == null:
		return
	# Use instant pre-built walkable islands (West Town/Plaza + East Park/Koi Pond) bridged
	# by NavigationLink3D + NavigationObstacle3D instead of slow runtime voxelization.
	var nm := NavigationMesh.new()
	nm.agent_radius = 0.58
	nm.agent_height = 1.75
	nm.agent_max_climb = 0.45
	nm.agent_max_slope = 34.0
	nm.vertices = PackedVector3Array([
		Vector3(-54.0, 0.05, -50.0), Vector3(19.5, 0.05, -50.0),
		Vector3(19.5, 0.05, 50.0), Vector3(-54.0, 0.05, 50.0),
		Vector3(36.0, 0.05, -50.0), Vector3(54.0, 0.05, -50.0),
		Vector3(54.0, 0.05, 50.0), Vector3(36.0, 0.05, 50.0),
	])
	nm.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	nm.add_polygon(PackedInt32Array([4, 5, 6, 7]))
	nav_region.navigation_mesh = nm


func register_citizens_for_debug(citizens: Array) -> void:
	_citizen_refs = citizens


func set_debug_enabled(enabled: bool) -> void:
	debug_enabled = enabled
	if _debug_mesh_inst != null:
		_debug_mesh_inst.visible = enabled
		if not enabled and _debug_imm != null:
			_debug_imm.clear_surfaces()
	if _telemetry_layer != null:
		_telemetry_layer.visible = enabled
		if enabled:
			_refresh_telemetry_text()


func _process(delta: float) -> void:
	if not debug_enabled:
		return
	if _debug_imm != null:
		_redraw_debug()
	_telemetry_accum += delta
	if _telemetry_accum >= 0.25:
		_telemetry_accum = 0.0
		_refresh_telemetry_text()


func get_telemetry_snapshot() -> Dictionary:
	var active_huddles: int = 0
	var max_tick_ms: float = 0.0
	var root_parent: Node = get_parent().get_parent() if get_parent() != null else null
	var director: Node = root_parent.get_node_or_null("CityPopulationDirector") if root_parent != null else null
	if director != null:
		var hs: Variant = director.get("huddle_scheduler")
		if hs != null and hs.has_method("get_telemetry"):
			var ht: Dictionary = hs.call("get_telemetry") as Dictionary
			active_huddles = int(ht.get("active_huddles", 0))
			max_tick_ms = float(ht.get("max_tick_ms", 0.0))

	var reserved_slots: int = 0
	for sl: Dictionary in StandingSlotRegistry.get_all_slots():
		if int(sl.get("claimed_by_npc_id", -1)) != -1:
			reserved_slots += 1

	var overlap_count: int = 0
	for i: int in range(_citizen_refs.size()):
		var ci: BusyCitizen = _citizen_refs[i] as BusyCitizen
		if ci == null or not is_instance_valid(ci):
			continue
		for j: int in range(i + 1, _citizen_refs.size()):
			var cj: BusyCitizen = _citizen_refs[j] as BusyCitizen
			if cj == null or not is_instance_valid(cj):
				continue
			var d2: float = Vector2(ci.global_position.x - cj.global_position.x, ci.global_position.z - cj.global_position.z).length_squared()
			if d2 < (1.15 * 1.15):
				overlap_count += 1

	return {
		"active_huddles": active_huddles,
		"reserved_slots": reserved_slots,
		"overlap_count": overlap_count,
		"stuck_count": BusyCitizen.stuck_recoveries_total,
		"path_failures": BusyCitizen.path_failures_total,
		"whistle_count": BusyCitizen.whistle_count_total,
		"max_tick_ms": max_tick_ms,
	}


func _refresh_telemetry_text() -> void:
	if _telemetry_label == null:
		return
	var snap: Dictionary = get_telemetry_snapshot()
	_telemetry_label.text = (
		"F3 NPC TELEMETRY\n"
		+ "Active Huddles: %d\n" % int(snap["active_huddles"])
		+ "Reserved Slots: %d\n" % int(snap["reserved_slots"])
		+ "Overlap Count:  %d\n" % int(snap["overlap_count"])
		+ "Stuck Count:    %d\n" % int(snap["stuck_count"])
		+ "Path Failures:  %d\n" % int(snap["path_failures"])
		+ "Whistle Count:  %d\n" % int(snap["whistle_count"])
		+ "Max Tick (ms):  %.2f" % float(snap["max_tick_ms"])
	)


func _redraw_debug() -> void:
	_debug_imm.clear_surfaces()
	_debug_imm.surface_begin(Mesh.PRIMITIVE_LINES)

	# 1) Explicit Canal Bridge Westbound / Eastbound Passing Lanes (Cyan & Mint)
	for bz: float in BRIDGE_CENTERS_Z:
		for lane_sign: float in [-1.0, 1.0]:
			var lz: float = bz + lane_sign * BRIDGE_LANE_OFFSET_Z
			var col: Color = Color.html("#38BDF8") if lane_sign > 0.0 else Color.html("#34D399")
			var pts: Array[Vector3] = [
				Vector3(19.0, 0.18, lz),
				Vector3(24.2, 0.75, lz),
				Vector3(29.5, 1.52, lz),
				Vector3(34.8, 0.75, lz),
				Vector3(38.5, 0.18, lz),
			]
			for pi: int in range(pts.size() - 1):
				_debug_imm.surface_set_color(col)
				_debug_imm.surface_add_vertex(pts[pi])
				_debug_imm.surface_set_color(col)
				_debug_imm.surface_add_vertex(pts[pi + 1])

	# 2) Registered Obstacle Clearance Rings (Amber for lamps, Orange for props)
	for ob: Dictionary in ObstacleRegistry.get_all():
		var ox: float = float(ob["x"])
		var oz: float = float(ob["z"])
		var oy: float = float(ob.get("y", 0.0)) + 0.18
		var r: float = float(ob["radius"])
		var col: Color = Color.html("#FBBF24") if String(ob["kind"]) == "lamp" else Color.html("#FB923C")
		var segs: int = 12
		for si: int in range(segs):
			var a0: float = (TAU * float(si)) / float(segs)
			var a1: float = (TAU * float(si + 1)) / float(segs)
			_debug_imm.surface_set_color(col)
			_debug_imm.surface_add_vertex(Vector3(ox + cos(a0) * r, oy, oz + sin(a0) * r))
			_debug_imm.surface_set_color(col)
			_debug_imm.surface_add_vertex(Vector3(ox + cos(a1) * r, oy, oz + sin(a1) * r))

	# 3) Active Citizen Target Lines (Magenta)
	for c_var: Variant in _citizen_refs:
		if not is_instance_valid(c_var):
			continue
		var c: BusyCitizen = c_var as BusyCitizen
		if c == null:
			continue
		var tgt: Vector3 = c.get_debug_target_pos()
		if tgt.distance_squared_to(c.global_position) > 0.25:
			_debug_imm.surface_set_color(Color.html("#F472B6"))
			_debug_imm.surface_add_vertex(c.global_position + Vector3(0.0, 0.4, 0.0))
			_debug_imm.surface_set_color(Color.html("#F472B6"))
			_debug_imm.surface_add_vertex(tgt + Vector3(0.0, 0.4, 0.0))

	_debug_imm.surface_end()


static func get_bridge_lane_waypoint(pos: Vector3, going_east: bool) -> Vector3:
	# Right-hand traffic on bridges: Eastbound uses +0.65m Z, Westbound uses -0.65m Z
	var lane_z_off: float = BRIDGE_LANE_OFFSET_Z if going_east else -BRIDGE_LANE_OFFSET_Z
	var best_z: float = BRIDGE_CENTERS_Z[0]
	var best_d: float = absf(pos.z - best_z)
	for bz: float in BRIDGE_CENTERS_Z:
		var d: float = absf(pos.z - bz)
		if d < best_d:
			best_d = d
			best_z = bz
	return Vector3(pos.x, pos.y, best_z + lane_z_off)
