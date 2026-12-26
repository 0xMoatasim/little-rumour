class_name AssetStyleApplier
extends RefCounted

# Reusable style & material harmonizer for .glb / .blend assets dropped into Little Rumour.
# Enforces GL Compatibility toon materials (DIFFUSE_TOON / SPECULAR_TOON / SHADING_MODE_PER_PIXEL),
# calibrated material roughness/specular bands, and subtle inverted-hull outlines (0.006-0.012).

const HERO_OUTLINE: Material = preload("res://resources/mat_pigeon_outline.tres")
const PROP_OUTLINE: Material = preload("res://resources/mat_prop_outline.tres")


static func instantiate_styled_glb(glb_path: String, preset: String = "prop") -> Node3D:
	var packed: PackedScene = load(glb_path) as PackedScene
	if packed == null:
		push_warning("[AssetStyleApplier] Failed to load model: " + glb_path)
		return null
	var root := packed.instantiate() as Node3D
	if root != null:
		apply_style_to_node(root, preset)
	return root


static func apply_style_to_node(root: Node, preset: String = "prop") -> void:
	# preset: "hero" | "character" | "prop" | "architecture"
	if root == null:
		return
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for child: Node in cur.get_children():
			stack.append(child)

		if cur is CollisionObject3D:
			(cur as CollisionObject3D).collision_layer = 3 if preset == "architecture" else 33

		if cur is MeshInstance3D:
			var mi: MeshInstance3D = cur as MeshInstance3D
			var mesh: Mesh = mi.mesh
			if mesh == null:
				continue
			for s_idx: int in range(mesh.get_surface_count()):
				var mat: Material = mi.get_surface_override_material(s_idx)
				if mat == null:
					mat = mesh.surface_get_material(s_idx)
				if mat is StandardMaterial3D:
					var std: StandardMaterial3D = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					std.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
					std.specular_mode = BaseMaterial3D.SPECULAR_TOON
					std.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
					var mat_name: String = std.resource_name.to_lower()
					var is_eye: bool = "eye" in mat_name or "catch" in mat_name
					var is_water_glass: bool = "water" in mat_name or "win" in mat_name or "glass" in mat_name
					var is_gold_crown: bool = "crown" in mat_name or "gold" in mat_name
					var is_metal: bool = "brass" in mat_name or "silver" in mat_name or "whistle" in mat_name or "metal" in mat_name
					var is_skin: bool = mat_name.begins_with("skin") or "face" in mat_name
					var is_hair: bool = "hair" in mat_name or "brow" in mat_name or "beard" in mat_name
					var is_leather: bool = "shoe" in mat_name or "leather" in mat_name or "boot" in mat_name
					var skip_outline: bool = (
						"catch" in mat_name
						or "blush" in mat_name
						or "eye" in mat_name
						or "brow" in mat_name
						or "glass" in mat_name
						or "water" in mat_name
						or "win" in mat_name
					)

					if is_gold_crown:
						std.metallic = 0.80
						std.roughness = 0.25
						std.metallic_specular = 0.80
					elif is_metal:
						std.roughness = maxf(std.roughness, 0.28)
						std.metallic = minf(std.metallic, 0.45)
						std.metallic_specular = 0.65
					elif is_eye:
						std.roughness = 0.10
						std.metallic = 0.0
						std.metallic_specular = 0.90
					elif is_leather:
						std.roughness = 0.38
						std.metallic = 0.0
						std.metallic_specular = 0.45
					elif is_skin:
						std.roughness = 0.65
						std.metallic = 0.0
						std.metallic_specular = 0.35
					elif is_hair:
						std.roughness = 0.75
						std.metallic = 0.0
						std.metallic_specular = 0.35
					elif not is_water_glass:
						# Cloth / matte architecture / stylized props
						std.roughness = clampf(maxf(std.roughness, 0.88), 0.86, 0.90) if (preset == "character" or preset == "hero") else maxf(std.roughness, 0.86)
						std.metallic = 0.0
						std.metallic_specular = 0.40
						std.rim_enabled = true
						std.rim = 0.22
						std.rim_tint = 0.45

					if preset == "hero" and not skip_outline:
						std.next_pass = HERO_OUTLINE
					elif preset == "character" and not skip_outline:
						std.next_pass = PROP_OUTLINE
					mi.set_surface_override_material(s_idx, std)


static func apply_wardrobe_tint(
	root: Node,
	primary_tint: Color,
	secondary_tint: Color,
	weight: float = 0.52
) -> void:
	if root == null:
		return
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for child: Node in cur.get_children():
			stack.append(child)
		if cur is MeshInstance3D:
			var mi: MeshInstance3D = cur as MeshInstance3D
			var mesh: Mesh = mi.mesh
			if mesh == null:
				continue
			for s_idx: int in range(mesh.get_surface_count()):
				var mat: Material = mi.get_surface_override_material(s_idx)
				if mat is StandardMaterial3D:
					var std: StandardMaterial3D = mat as StandardMaterial3D
					var mat_name: String = std.resource_name.to_lower()
					if "coatmain" in mat_name:
						std.albedo_color = std.albedo_color.lerp(primary_tint, weight)
					elif "outfitaccent" in mat_name:
						std.albedo_color = std.albedo_color.lerp(secondary_tint, weight)


static func apply_citizen_customization(root: Node, cfg: Dictionary) -> void:
	if root == null or cfg.is_empty():
		return
	var coat_col: Color = cfg.get("coat", Color(-1, 0, 0))
	var pants_col: Color = cfg.get("pants", Color(-1, 0, 0))
	var shirt_col: Color = cfg.get("shirt", Color(-1, 0, 0))
	var accent_col: Color = cfg.get("accent", shirt_col)
	var hat_col: Color = cfg.get("hat", accent_col)
	var hair_col: Color = cfg.get("hair", Color(-1, 0, 0))
	var skin_col: Color = cfg.get("skin", Color(-1, 0, 0))
	var shoe_col: Color = cfg.get("shoe", Color(-1, 0, 0))

	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for child: Node in cur.get_children():
			stack.append(child)
		if cur is MeshInstance3D:
			var mi: MeshInstance3D = cur as MeshInstance3D
			var mesh: Mesh = mi.mesh
			if mesh == null:
				continue
			for s_idx: int in range(mesh.get_surface_count()):
				var mat: Material = mi.get_surface_override_material(s_idx)
				if mat is StandardMaterial3D:
					var std: StandardMaterial3D = mat as StandardMaterial3D
					var mat_name: String = std.resource_name.to_lower()
					if "coatmain" in mat_name and coat_col.r >= 0.0:
						std.albedo_color = coat_col
					elif "trousers" in mat_name and pants_col.r >= 0.0:
						std.albedo_color = pants_col
					elif "shirtcream" in mat_name and shirt_col.r >= 0.0:
						std.albedo_color = shirt_col
					elif "outfitaccent" in mat_name and accent_col.r >= 0.0:
						std.albedo_color = accent_col
					elif "beret" in mat_name and hat_col.r >= 0.0:
						std.albedo_color = hat_col
					elif ("hairmat" in mat_name or "browmat" in mat_name) and hair_col.r >= 0.0:
						std.albedo_color = hair_col
					elif mat_name.begins_with("skin") and skin_col.r >= 0.0:
						std.albedo_color = skin_col
					elif "leathershoe" in mat_name and shoe_col.r >= 0.0:
						std.albedo_color = shoe_col
