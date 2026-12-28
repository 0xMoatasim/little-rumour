class_name NpcWardrobe
extends RefCounted

# Unified recurring character wardrobe system across all 4 levels:
# - Strictly ONE hat mounted cleanly on HeadSocket (inside HatPivot/Head), NEVER floating above skull!
# - Preserves GLB HatPivot cap when matching role, or hides base hat meshes cleanly when swapping.

const LEVEL_OLD_TOWN: String = "world_01"
const LEVEL_AIRPORT: String = "world_02"
const LEVEL_ALPINE: String = "world_03"
const LEVEL_HARBOR: String = "world_04"

const UNIFORM_LABELS: Dictionary = {
	"world_01": "old_town_summer_blue",
	"world_02": "airport_highvis_security",
	"world_03": "alpine_winter_parka",
	"world_04": "harbor_coastal_peacoat",
}


static func _make_mat(col: Color, rough: float = 0.85, metal: float = 0.0, emit_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = 0.16 if rough >= 0.80 else 0.50
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit_e
	return m


static func _add_box(parent: Node3D, node_name: String, pos: Vector3, sz: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var existing: Node = parent.get_node_or_null(node_name)
	if existing != null:
		existing.queue_free()
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, node_name: String, pos: Vector3, top_r: float, bot_r: float, h: float, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var existing: Node = parent.get_node_or_null(node_name)
	if existing != null:
		existing.queue_free()
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _clear_old_wardrobe(node: Node3D) -> void:
	var old: Node = node.get_node_or_null("WardrobeGear")
	if old != null:
		old.queue_free()
	var hs: Node = node.find_child("HeadSocket", true, false)
	if hs != null:
		for ch: Node in hs.get_children():
			ch.queue_free()


static func _ensure_gear_root(node: Node3D) -> Node3D:
	_clear_old_wardrobe(node)
	var gear := Node3D.new()
	gear.name = "WardrobeGear"
	node.add_child(gear)
	return gear


static func _set_base_hat_meshes_visible(hat_pivot: Node3D, vis: bool) -> void:
	if hat_pivot == null:
		return
	hat_pivot.visible = true
	for ch: Node in hat_pivot.get_children():
		if ch.name == "HeadSocket":
			continue
		if ch is Node3D:
			(ch as Node3D).visible = vis


static func _ensure_head_socket(node: Node3D) -> Node3D:
	var hat_pivot: Node3D = node.find_child("HatPivot", true, false) as Node3D
	if hat_pivot != null:
		if not hat_pivot.has_meta("rest_pos"):
			hat_pivot.set_meta("rest_pos", hat_pivot.position)
			hat_pivot.set_meta("rest_rot", hat_pivot.rotation)
		var existing: Node3D = hat_pivot.get_node_or_null("HeadSocket") as Node3D
		if existing != null:
			for ch: Node in existing.get_children():
				ch.queue_free()
			return existing
		var hs := Node3D.new()
		hs.name = "HeadSocket"
		hs.position = Vector3.ZERO
		hat_pivot.add_child(hs)
		return hs
	var head: Node3D = node.find_child("Head", true, false) as Node3D
	if head != null:
		var existing2: Node3D = head.get_node_or_null("HeadSocket") as Node3D
		if existing2 != null:
			for ch: Node in existing2.get_children():
				ch.queue_free()
			return existing2
		var hs2 := Node3D.new()
		hs2.name = "HeadSocket"
		hs2.position = Vector3(0.0, 0.43, 0.0)
		head.add_child(hs2)
		return hs2
	var gear: Node3D = node.get_node_or_null("WardrobeGear") as Node3D
	var hs3 := Node3D.new()
	hs3.name = "HeadSocket"
	hs3.position = Vector3(0.0, 1.68, 0.0)
	if gear != null:
		gear.add_child(hs3)
	else:
		node.add_child(hs3)
	return hs3


static func _attach_head_shades(node: Node3D, mat: Material, node_name: String = "Sunglasses") -> void:
	var head: Node3D = node.find_child("Head", true, false) as Node3D
	if head != null:
		# Blender GLB Head faces +Z locally inside Rig (rotated PI when calibrated)
		_add_box(head, node_name, Vector3(0.0, 0.06, 0.19), Vector3(0.28, 0.08, 0.05), mat)
	else:
		var gear: Node3D = node.get_node_or_null("WardrobeGear") as Node3D
		if gear != null:
			_add_box(gear, node_name, Vector3(0.0, 1.44, -0.19), Vector3(0.28, 0.08, 0.05), mat)


static func calibrate_character_forward(node: Node3D) -> void:
	if node == null or (node.has_meta("visual_forward_calibrated") and bool(node.get_meta("visual_forward_calibrated"))):
		return
	var rig: Node3D = node.get_node_or_null("CharacterRig") as Node3D
	if rig != null:
		rig.rotation.y = PI
	else:
		for ch: Node in node.get_children():
			if ch is Node3D and ch.name != "WardrobeGear" and ch.name != "ShoppingPouch" and not ch.name.contains("Bubble") and not ch.name.contains("Area"):
				var c3: Node3D = ch as Node3D
				if absf(c3.rotation.y) < 0.1:
					c3.rotation.y = PI
	node.set_meta("visual_forward_calibrated", true)


static func apply_officer_uniform(node: Node3D, level_id: String, mood_kind: String = "day") -> void:
	if node == null:
		return
	if not node.is_class("CharacterBody3D"):
		calibrate_character_forward(node)
	var gear: Node3D = _ensure_gear_root(node)
	var hat_pivot: Node3D = node.find_child("HatPivot", true, false) as Node3D
	var head_sock: Node3D = _ensure_head_socket(node)
	var uniform_name: String = str(UNIFORM_LABELS.get(level_id, "old_town_summer_blue"))

	match level_id:
		LEVEL_OLD_TOWN:
			# citizen_officer.glb already has HatPivot blue peaked cap, badge & whistle!
			# Keep strictly that ONE built-in cap (NEVER spawn a duplicate PeakedCap on top!)
			if hat_pivot != null:
				_set_base_hat_meshes_visible(hat_pivot, true)
			else:
				_add_cyl(head_sock, "PeakedCap", Vector3(0.0, 0.04, 0.0), 0.22, 0.24, 0.14, _make_mat(Color.html("#224A7E"), 0.84))
		LEVEL_AIRPORT:
			# Keep base cap OR wear aviation cap cleanly + High-Vis vest + shades on Head + wands
			if hat_pivot != null:
				_set_base_hat_meshes_visible(hat_pivot, true)
			_add_box(gear, "HiVisVest", Vector3(0.0, 1.02, 0.0), Vector3(0.49, 0.44, 0.34), _make_mat(Color.html("#A6E22E"), 0.80))
			_add_box(gear, "HiVisStripe", Vector3(0.0, 0.94, 0.0), Vector3(0.51, 0.08, 0.36), _make_mat(Color.html("#FF6E4A"), 0.76, 0.0, 0.20))
			_attach_head_shades(node, _make_mat(Color.html("#151C28"), 0.25, 0.65), "Sunglasses")
			var wand_mat := _make_mat(Color.html("#FF7B1C"), 0.45, 0.0, 1.65)
			_add_cyl(gear, "MarshalWandL", Vector3(-0.30, 1.12, -0.22), 0.032, 0.032, 0.40, wand_mat, Vector3(38.0, 0.0, 14.0))
			_add_cyl(gear, "MarshalWandR", Vector3(0.30, 1.12, -0.22), 0.032, 0.032, 0.40, wand_mat, Vector3(38.0, 0.0, -14.0))
		LEVEL_ALPINE:
			# Hide base police cap mesh & attach strictly ONE WinterCap inside HeadSocket
			_set_base_hat_meshes_visible(hat_pivot, false)
			_add_box(gear, "WinterParka", Vector3(0.0, 0.98, 0.0), Vector3(0.54, 0.52, 0.38), _make_mat(Color.html("#B83238"), 0.88))
			_add_box(gear, "ParkaTrim", Vector3(0.0, 0.76, 0.0), Vector3(0.56, 0.10, 0.40), _make_mat(Color.html("#1B3358"), 0.88))
			_add_cyl(gear, "WarmScarf", Vector3(0.0, 1.24, 0.0), 0.22, 0.24, 0.12, _make_mat(Color.html("#F2C45A"), 0.90))
			_add_box(gear, "ScarfTail", Vector3(0.14, 1.06, -0.18), Vector3(0.10, 0.30, 0.06), _make_mat(Color.html("#F2C45A"), 0.90), Vector3(0.0, 0.0, -10.0))
			var wc := _add_cyl(head_sock, "WinterCap", Vector3(0.0, 0.02, 0.0), 0.16, 0.23, 0.18, _make_mat(Color.html("#1B3358"), 0.88))
			_add_box(wc, "CapPom", Vector3(0.0, 0.12, 0.0), Vector3(0.09, 0.09, 0.09), _make_mat(Color.html("#E8544A"), 0.90))
		LEVEL_HARBOR:
			# Hide base police cap mesh & attach strictly ONE NauticalCap inside HeadSocket
			_set_base_hat_meshes_visible(hat_pivot, false)
			_add_box(gear, "CoastalPeacoat", Vector3(0.0, 0.94, 0.0), Vector3(0.52, 0.58, 0.36), _make_mat(Color.html("#162840"), 0.82))
			_add_box(gear, "CoatButtons", Vector3(0.0, 1.02, -0.19), Vector3(0.16, 0.30, 0.03), _make_mat(Color.html("#E5C04B"), 0.36, 0.72))
			var nc := _add_cyl(head_sock, "NauticalCap", Vector3(0.0, 0.02, 0.0), 0.23, 0.22, 0.14, _make_mat(Color.html("#EFEBE0"), 0.85))
			_add_box(nc, "NauticalBand", Vector3(0.0, -0.04, 0.0), Vector3(0.45, 0.05, 0.45), _make_mat(Color.html("#182C48"), 0.84))
			_add_cyl(gear, "HarborLantern", Vector3(0.32, 0.96, -0.20), 0.09, 0.08, 0.20, _make_mat(Color.html("#FFD074"), 0.40, 0.0, 1.90))
			_add_cyl(gear, "LanternCap", Vector3(0.32, 1.08, -0.20), 0.05, 0.11, 0.06, _make_mat(Color.html("#222B36"), 0.55, 0.65))

	if mood_kind == "sun" and level_id != LEVEL_AIRPORT:
		_attach_head_shades(node, _make_mat(Color.html("#1A2230"), 0.28, 0.55), "MoodSunglasses")

	node.set_meta("wardrobe_unified_officer", true)
	node.set_meta("wardrobe_level", level_id)
	node.set_meta("wardrobe_outfit", uniform_name)


static func apply_citizen_outfit(node: Node3D, level_id: String, is_child: bool = false, mood_kind: String = "day", seed_idx: int = 0) -> void:
	if node == null:
		return
	if not node.is_class("CharacterBody3D"):
		calibrate_character_forward(node)
	var gear: Node3D = _ensure_gear_root(node)
	var hat_pivot: Node3D = node.find_child("HatPivot", true, false) as Node3D
	var head_sock: Node3D = _ensure_head_socket(node)
	var palette_ot: Array[String] = ["#F2C45A", "#E87D6A", "#68B5A8", "#9BC46E"]
	var palette_ap: Array[String] = ["#3A7CA5", "#E86F51", "#4A5A70", "#E9C46A"]
	var palette_al: Array[String] = ["#B83A43", "#2F6F5E", "#D98A3C", "#425B84"]
	var palette_hb: Array[String] = ["#D95D4E", "#2C6E7F", "#E6B34C", "#4D5F82"]

	var accent_hex: String = palette_ot[seed_idx % palette_ot.size()]
	var outfit_tag: String = "old_town_summer"
	match level_id:
		LEVEL_OLD_TOWN:
			accent_hex = palette_ot[seed_idx % palette_ot.size()]
			outfit_tag = "old_town_summer_kid" if is_child else "old_town_summer"
			if seed_idx % 2 == 0 or is_child:
				_set_base_hat_meshes_visible(hat_pivot, false)
				_add_cyl(head_sock, "SunHat", Vector3(0.0, 0.01, 0.0), 0.15, 0.28, 0.09, _make_mat(Color.html("#EED6A1"), 0.88))
		LEVEL_AIRPORT:
			accent_hex = palette_ap[seed_idx % palette_ap.size()]
			outfit_tag = "airport_travel_kid" if is_child else "airport_travel"
			_add_box(gear, "TravelJacket", Vector3(0.0, 1.00, 0.0), Vector3(0.46, 0.42, 0.30), _make_mat(Color.html(accent_hex), 0.84))
			_add_box(gear, "Backpack", Vector3(0.0, 1.04, 0.21), Vector3(0.32, 0.36, 0.14), _make_mat(Color.html("#34445B"), 0.86))
		LEVEL_ALPINE:
			accent_hex = palette_al[seed_idx % palette_al.size()]
			outfit_tag = "alpine_winter_kid" if is_child else "alpine_winter"
			_set_base_hat_meshes_visible(hat_pivot, false)
			_add_box(gear, "PuffyCoat", Vector3(0.0, 0.98, 0.0), Vector3(0.52, 0.48, 0.36), _make_mat(Color.html(accent_hex), 0.89))
			_add_cyl(head_sock, "Beanie", Vector3(0.0, 0.02, 0.0), 0.14, 0.22, 0.17, _make_mat(Color.html(accent_hex), 0.90))
			_add_cyl(gear, "WinterScarf", Vector3(0.0, 1.24, 0.0), 0.20, 0.22, 0.10, _make_mat(Color.html("#F0DFB8"), 0.90))
		LEVEL_HARBOR:
			accent_hex = palette_hb[seed_idx % palette_hb.size()]
			outfit_tag = "harbor_coastal_kid" if is_child else "harbor_coastal"
			_add_box(gear, "CoastalSweater", Vector3(0.0, 0.98, 0.0), Vector3(0.48, 0.44, 0.32), _make_mat(Color.html(accent_hex), 0.86))
			if seed_idx % 3 == 0:
				_set_base_hat_meshes_visible(hat_pivot, false)
				_add_cyl(head_sock, "RainHat", Vector3(0.0, 0.01, 0.0), 0.15, 0.27, 0.11, _make_mat(Color.html("#E6B34C"), 0.78))

	if mood_kind == "sun" and seed_idx % 2 == 0:
		_attach_head_shades(node, _make_mat(Color.html("#1C2430"), 0.30, 0.50), "SunShades")
	elif (mood_kind == "moon" or mood_kind == "dusk") and level_id != LEVEL_ALPINE:
		_add_cyl(gear, "EveningScarf", Vector3(0.0, 1.23, 0.0), 0.19, 0.21, 0.09, _make_mat(Color.html("#E8B968"), 0.88))

	node.set_meta("wardrobe_level", level_id)
	node.set_meta("wardrobe_outfit", outfit_tag)
	node.set_meta("is_child_npc", is_child)


static func attach_shopping_pouch(node: Node3D, col_hex: String = "#F0C85E") -> Node3D:
	if node == null:
		return null
	var existing: Node = node.get_node_or_null("ShoppingPouch")
	if existing != null:
		existing.visible = true
		return existing as Node3D
	var pouch := _add_box(node, "ShoppingPouch", Vector3(0.26, 0.82, -0.18), Vector3(0.16, 0.18, 0.12), _make_mat(Color.html(col_hex), 0.82))
	return pouch


const L1_CITIZEN_GLBS: Array[String] = [
	"res://assets/models/characters/citizen_commuter.glb",
	"res://assets/models/characters/citizen_tourist.glb",
	"res://assets/models/characters/citizen_journalist.glb",
	"res://assets/models/characters/citizen_grandma.glb",
	"res://assets/models/characters/citizen_waiter.glb",
	"res://assets/models/characters/citizen_baker.glb",
	"res://assets/models/characters/citizen_florist.glb",
]
const L1_OFFICER_GLB: String = "res://assets/models/characters/citizen_officer.glb"


static func build_stylized_person(parent: Node3D, node_name: String, level_id: String, is_child: bool = false, mood_kind: String = "day", seed_idx: int = 0) -> Node3D:
	return build_unified_person(parent, node_name, level_id, is_child, mood_kind, seed_idx)


static func build_unified_person(parent: Node3D, node_name: String, level_id: String, is_child: bool = false, mood_kind: String = "day", seed_idx: int = 0) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	var glb_path: String = L1_CITIZEN_GLBS[seed_idx % L1_CITIZEN_GLBS.size()]
	var ps: PackedScene = load(glb_path) as PackedScene
	if ps != null:
		var inst: Node3D = ps.instantiate() as Node3D
		if inst != null:
			inst.name = "CharacterRig"
			root.add_child(inst)
			if is_child:
				var head: Node3D = inst.find_child("Head", true, false) as Node3D
				if head != null:
					head.scale = Vector3.ONE * 1.14
	if is_child:
		root.scale = Vector3.ONE * 0.68
	apply_citizen_outfit(root, level_id, is_child, mood_kind, seed_idx)
	root.set_meta("unified_l1_glb", true)
	parent.add_child(root)
	return root
