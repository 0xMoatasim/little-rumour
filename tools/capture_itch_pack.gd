extends SceneTree

# Automated itch.io cover & screenshot capture script (1280x720).
# Run WITHOUT --headless so OpenGL 3.3 renders actual frames:
#   Godot_v4.8-stable_win64_console.exe --path "little-rumour" --resolution 1280x720 --script res://tools/capture_itch_pack.gd

const OUT_DIR: String = "res://dist/itch_pack/"


func _init() -> void:
	call_deferred("_capture_all")


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _save_shot(filename: String) -> Image:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	if img != null and not img.is_empty():
		var abs_path: String = ProjectSettings.globalize_path(OUT_DIR + filename)
		img.save_png(abs_path)
		print("[CAPTURE OK] %s (%dx%d)" % [abs_path, img.get_width(), img.get_height()])
	return img


func _capture_all() -> void:
	var dir_abs: String = ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(dir_abs)

	# 1) Main Menu (Toy Planetoid) + cover.png (630x500 Lanczos center-crop)
	var plaza_sc: PackedScene = load("res://scenes/world/TestPlaza.tscn") as PackedScene
	var plaza: Node = plaza_sc.instantiate()
	root.add_child(plaza)
	await _wait_frames(18)
	var gm: GameManager = plaza.get_node_or_null("GameManager") as GameManager
	if gm != null:
		gm.enter_title_screen()
	await _wait_frames(56)
	var menu_img: Image = await _save_shot("screenshot_1_menu.png")
	# Capture clean Hero + 4-Quadrant Planetoid + TINY RUMOR logo cover.png (630x500, zero half-sliced buttons)
	var t_ov: CanvasLayer = plaza.get_node_or_null("TitleOverlay") as CanvasLayer
	var hidden_nodes: Array[CanvasItem] = []
	var top_emblem: Control = null
	var orig_left: float = 36.0
	var orig_right: float = 720.0
	var orig_top: float = 42.0
	if t_ov != null:
		top_emblem = t_ov.get_node_or_null("TopEmblem") as Control
		if top_emblem != null:
			orig_left = top_emblem.offset_left
			orig_right = top_emblem.offset_right
			orig_top = top_emblem.offset_top
			var box_w: float = maxf(684.0, orig_right - orig_left)
			top_emblem.offset_left = 406.0
			top_emblem.offset_right = 406.0 + box_w
			top_emblem.offset_top = 28.0
		for ch: Node in t_ov.get_children():
			if ch == top_emblem:
				continue
			var ci: CanvasItem = ch as CanvasItem
			if ci != null and ci.visible:
				ci.visible = false
				hidden_nodes.append(ci)
	await _wait_frames(4)
	await RenderingServer.frame_post_draw
	var raw_cover: Image = root.get_viewport().get_texture().get_image()
	if raw_cover != null and not raw_cover.is_empty():
		var src_w: int = raw_cover.get_width()
		var src_h: int = raw_cover.get_height()
		var target_aspect: float = 630.0 / 500.0
		var crop_h: int = src_h
		var crop_w: int = mini(src_w, int(round(float(crop_h) * target_aspect)))
		var crop_x: int = maxi(0, src_w - crop_w)
		var cover: Image = raw_cover.get_region(Rect2i(crop_x, 0, crop_w, crop_h))
		cover.resize(630, 500, Image.INTERPOLATE_LANCZOS)
		var cover_path: String = ProjectSettings.globalize_path(OUT_DIR + "cover.png")
		cover.save_png(cover_path)
		print("[CAPTURE OK] %s (%dx%d)" % [cover_path, cover.get_width(), cover.get_height()])
	elif menu_img != null and not menu_img.is_empty():
		menu_img.resize(630, 500, Image.INTERPOLATE_LANCZOS)
		menu_img.save_png(ProjectSettings.globalize_path(OUT_DIR + "cover.png"))
	if top_emblem != null:
		top_emblem.offset_left = orig_left
		top_emblem.offset_right = orig_right
		top_emblem.offset_top = orig_top
	for ci: CanvasItem in hidden_nodes:
		ci.visible = true

	# 2) Level 1: Sunlit Old Town
	if gm != null:
		gm.start_level1_gameplay()
	await _wait_frames(16)
	await _save_shot("screenshot_2_old_town.png")
	plaza.queue_free()
	await _wait_frames(4)

	# 3) Level 2: Skyline Airport
	var air_sc: PackedScene = load("res://scenes/levels/SkylineAirport.tscn") as PackedScene
	var air: Node = air_sc.instantiate()
	root.add_child(air)
	await _wait_frames(18)
	await _save_shot("screenshot_3_airport.png")
	air.queue_free()
	await _wait_frames(4)

	# 4) Level 3: Swiss Alpine Village (with grounded lift)
	var alp_sc: PackedScene = load("res://scenes/levels/SwissAlpineVillage.tscn") as PackedScene
	var alp: Node = alp_sc.instantiate()
	root.add_child(alp)
	await _wait_frames(18)
	await _save_shot("screenshot_4_alpine.png")
	alp.queue_free()
	await _wait_frames(4)

	# 5) Level 4: Harbor Night Market (twilight piers, lighthouse, unique cast)
	var har_sc: PackedScene = load("res://scenes/levels/HarborNightMarket.tscn") as PackedScene
	var har: Node = har_sc.instantiate()
	root.add_child(har)
	await _wait_frames(18)
	await _save_shot("screenshot_5_harbor.png")
	har.queue_free()
	await _wait_frames(4)

	print("=== ALL ITCH PACK CAPTURES COMPLETE ===")
	quit(0)
