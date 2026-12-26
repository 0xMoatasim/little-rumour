class_name WaterSplashVFX
extends RefCounted

# Spawns crisp layered cartoon water splash ripples, arcing droplets & rising bubble columns.


static func spawn_splash(parent_node: Node3D, surface_pos: Vector3, strength: float = 1.0, deep_bubbles: bool = false) -> void:
	if parent_node == null or not is_instance_valid(parent_node):
		return

	# 1. Expanding white-foam surface ripple ring
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.24 * strength
	tm.outer_radius = 0.34 * strength
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(0.92, 0.98, 1.0, 0.90)
	tm.material = rmat
	ring.mesh = tm
	ring.position = surface_pos + Vector3(0.0, 0.06, 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent_node.add_child(ring)

	var rtw: Tween = parent_node.create_tween()
	rtw.set_parallel(true)
	rtw.tween_property(ring, "scale", Vector3(4.2 * strength, 1.0, 4.2 * strength), 0.65)
	rtw.tween_property(rmat, "albedo_color:a", 0.0, 0.65)
	rtw.chain().tween_callback(func() -> void:
		if is_instance_valid(ring):
			ring.queue_free()
	)

	# 2. Arcing stylized splash droplets
	var drop_count: int = clampi(roundi(7.0 * strength), 5, 16)
	var d_mesh := SphereMesh.new()
	d_mesh.radius = 0.08 * clampf(strength, 0.8, 1.6)
	d_mesh.height = d_mesh.radius * 2.0
	d_mesh.radial_segments = 6
	d_mesh.rings = 4
	var d_mat := StandardMaterial3D.new()
	d_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	d_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	d_mat.albedo_color = Color(0.84, 0.95, 1.0, 0.92)
	d_mesh.material = d_mat

	for i: int in range(drop_count):
		var drop := MeshInstance3D.new()
		drop.mesh = d_mesh
		drop.position = surface_pos + Vector3(0.0, 0.12, 0.0)
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent_node.add_child(drop)
		var ang: float = (TAU * float(i)) / float(drop_count) + randf_range(-0.2, 0.2)
		var rad: float = randf_range(0.8, 1.9) * strength
		var peak_h: float = randf_range(0.85, 2.2) * strength
		var tw: Tween = parent_node.create_tween()
		tw.set_parallel(true)
		tw.tween_property(drop, "position:x", surface_pos.x + cos(ang) * rad, 0.52)
		tw.tween_property(drop, "position:z", surface_pos.z + sin(ang) * rad, 0.52)
		tw.tween_property(drop, "position:y", surface_pos.y + peak_h, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.chain().tween_property(drop, "position:y", surface_pos.y - 0.1, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			if is_instance_valid(drop):
				drop.queue_free()
		)

	# 3. Underwater rising bubbles for deep pond plunge / Mayor / slip!
	if deep_bubbles:
		for bi: int in range(8):
			var bub := MeshInstance3D.new()
			bub.mesh = d_mesh
			bub.scale = Vector3(0.8, 0.8, 0.8)
			bub.position = surface_pos + Vector3(randf_range(-0.55, 0.55), -1.6 + randf() * 0.6, randf_range(-0.55, 0.55))
			bub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent_node.add_child(bub)
			var btw: Tween = parent_node.create_tween()
			btw.tween_interval(float(bi) * 0.08)
			btw.tween_property(bub, "position:y", surface_pos.y + 0.14, 0.85).set_trans(Tween.TRANS_SINE)
			btw.tween_callback(func() -> void:
				if is_instance_valid(bub):
					bub.queue_free()
			)
