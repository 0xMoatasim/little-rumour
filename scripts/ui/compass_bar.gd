class_name CompassBar
extends Control

# Modern sleek rounded glass-navy compass pill drawn via _draw():
# - Minor 15° heading ticks + clear N / NE / E / SE / S / SW / W / NW bearings
# - North highlighted in Dossier Gold (#F5C542); subtle top center forward caret (▼)
# - Soft edge fade + crisp outlined vector markers:
#     * Envelope (gold rect): Nearest Refill Pillar (when empty)
#     * Spark (cyan ring): Nearest unaware citizen cluster
#     * Shield (coral triangle): Closest alerted/chasing Officer
#     * Crown/Objective (gold diamond): Mayor / Active Landmark

var _cam_yaw: float = 0.0
var _markers: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(340.0, 34.0)
	size = Vector2(340.0, 34.0)


func update_compass(cam_yaw_rad: float, markers: Array[Dictionary]) -> void:
	_cam_yaw = cam_yaw_rad
	_markers = markers
	queue_redraw()


func _angle_to_x(target_bearing: float, half_fov_rad: float, w: float) -> float:
	var diff: float = wrapf(target_bearing - _cam_yaw, -PI, PI)
	var t: float = clampf(diff / half_fov_rad, -1.0, 1.0)
	return w * 0.5 + t * (w * 0.44)


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 10.0 or h < 6.0:
		return

	# 1) Modern rounded translucent navy glass pill + subtle drop shadow
	var sh_sb := StyleBoxFlat.new()
	sh_sb.bg_color = Color(0.03, 0.05, 0.09, 0.38)
	sh_sb.set_corner_radius_all(int(h * 0.5))
	draw_style_box(sh_sb, Rect2(Vector2(0.0, 2.0), size))

	var pill_sb := StyleBoxFlat.new()
	pill_sb.bg_color = Color(0.075, 0.114, 0.176, 0.84)
	pill_sb.border_color = Color(0.96, 0.77, 0.26, 0.42)
	pill_sb.set_border_width_all(1)
	pill_sb.set_corner_radius_all(int(h * 0.5))
	draw_style_box(pill_sb, Rect2(Vector2.ZERO, size))

	# Subtle thin horizon rail inside the pill
	var rail_y: float = 11.0
	draw_line(Vector2(20.0, rail_y), Vector2(w - 20.0, rail_y), Color(0.97, 0.96, 0.90, 0.14), 1.0)

	# 2) Half visible compass arc (~90 deg each side)
	var half_arc: float = deg_to_rad(90.0)
	var font: Font = ThemeDB.fallback_font

	# Minor heading ticks every 15° with smooth edge fade
	for deg_i: int in range(0, 360, 15):
		if deg_i % 45 == 0:
			continue
		var tick_ang: float = deg_to_rad(float(deg_i))
		var tdiff: float = absf(wrapf(tick_ang - _cam_yaw, -PI, PI))
		if tdiff > half_arc:
			continue
		var edge_a: float = clampf(1.0 - (tdiff / half_arc) * 0.85, 0.0, 1.0)
		var tx: float = _angle_to_x(tick_ang, half_arc, w)
		var tick_len: float = 4.5 if (deg_i % 30 == 0) else 2.5
		draw_line(Vector2(tx, rail_y - tick_len * 0.5), Vector2(tx, rail_y + tick_len * 0.5), Color(0.97, 0.96, 0.90, 0.30 * edge_a), 1.0)

	# 3) Cardinal & intercardinal labels (N highlighted in Dossier Gold!)
	var bearings: Array[Dictionary] = [
		{"lbl": "N",  "ang": 0.0,            "major": true,  "gold": true},
		{"lbl": "NE", "ang": PI * 0.25,      "major": false, "gold": false},
		{"lbl": "E",  "ang": PI * 0.5,       "major": true,  "gold": false},
		{"lbl": "SE", "ang": PI * 0.75,      "major": false, "gold": false},
		{"lbl": "S",  "ang": PI,             "major": true,  "gold": false},
		{"lbl": "SW", "ang": -PI * 0.75,     "major": false, "gold": false},
		{"lbl": "W",  "ang": -PI * 0.5,      "major": true,  "gold": false},
		{"lbl": "NW", "ang": -PI * 0.25,     "major": false, "gold": false},
	]
	for b: Dictionary in bearings:
		var ang: float = float(b["ang"])
		var diff: float = absf(wrapf(ang - _cam_yaw, -PI, PI))
		if diff > half_arc:
			continue
		var edge_a: float = clampf(1.0 - pow(diff / half_arc, 2.2), 0.12, 1.0)
		var x: float = _angle_to_x(ang, half_arc, w)
		var is_major: bool = bool(b["major"])
		var is_gold: bool = bool(b["gold"])
		var tick_col: Color = Color(0.96, 0.77, 0.26, edge_a) if is_gold else Color(0.97, 0.96, 0.90, (0.78 if is_major else 0.42) * edge_a)
		draw_line(Vector2(x, 6.0 if is_major else 8.0), Vector2(x, 14.0), tick_col, 1.8 if is_major else 1.1)
		if font != null:
			var fsz: int = 12 if is_major else 9
			var txt_col: Color = Color(0.96, 0.77, 0.26, edge_a) if is_gold else Color(0.97, 0.96, 0.90, (0.94 if is_major else 0.56) * edge_a)
			var tw: float = 22.0
			draw_string(font, Vector2(x - tw * 0.5, 26.0 if is_major else 24.5), String(b["lbl"]), HORIZONTAL_ALIGNMENT_CENTER, tw, fsz, txt_col)

	# 4) Crisp top-center forward heading caret (▼) in Dossier Gold
	var cx: float = w * 0.5
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 5.0, 1.0),
		Vector2(cx + 5.0, 1.0),
		Vector2(cx, 7.5),
	]), Color.html("#F5C542"))

	# 5) Draw up to 4 crisp vector waypoint markers sitting cleanly along the pill band
	var drawn: int = 0
	for m: Dictionary in _markers:
		if drawn >= 4:
			break
		var bearing: float = float(m.get("bearing", 0.0))
		var kind: String = String(m.get("kind", "spark"))
		var col: Color = m.get("color", Color.WHITE) as Color
		var x: float = _angle_to_x(bearing, half_arc, w)
		var cy: float = h * 0.5
		match kind:
			"envelope":
				draw_rect(Rect2(x - 6.0, cy - 4.5, 12.0, 9.0), col, true)
				draw_rect(Rect2(x - 6.0, cy - 4.5, 12.0, 9.0), Color.html("#131D2D"), false, 1.1)
				draw_polyline(PackedVector2Array([
					Vector2(x - 5.5, cy - 4.0), Vector2(x, cy + 0.8), Vector2(x + 5.5, cy - 4.0)
				]), Color.html("#131D2D"), 1.2)
			"spark":
				draw_circle(Vector2(x, cy), 4.2, col)
				draw_arc(Vector2(x, cy), 6.2, 0.0, TAU, 16, Color(col.r, col.g, col.b, 0.60), 1.3)
			"shield":
				draw_colored_polygon(PackedVector2Array([
					Vector2(x, cy - 6.5),
					Vector2(x + 6.0, cy + 5.0),
					Vector2(x - 6.0, cy + 5.0),
				]), col)
				draw_polyline(PackedVector2Array([
					Vector2(x, cy - 6.5), Vector2(x + 6.0, cy + 5.0), Vector2(x - 6.0, cy + 5.0), Vector2(x, cy - 6.5)
				]), Color.html("#131D2D"), 1.2)
			"crown", "objective":
				draw_colored_polygon(PackedVector2Array([
					Vector2(x, cy - 7.5),
					Vector2(x + 6.8, cy),
					Vector2(x, cy + 7.5),
					Vector2(x - 6.8, cy),
				]), col)
				draw_polyline(PackedVector2Array([
					Vector2(x, cy - 7.5), Vector2(x + 6.8, cy), Vector2(x, cy + 7.5), Vector2(x - 6.8, cy), Vector2(x, cy - 7.5)
				]), Color.html("#131D2D"), 1.3)
		drawn += 1
