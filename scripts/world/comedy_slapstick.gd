class_name ComedySlapstick
extends RefCounted

# Expressive slapstick comedy juice across ALL 4 levels:
# - Hat-pop (0.42m upward + brief crooked tilt + guaranteed exact rest_pos/rest_rot restore)
# - Kills any prior hat-pop tween before starting a new one so hats NEVER drift or float
# - C-Chirp startle (citizens leap, spin around, and pop "WHO'S THERE?!")


static func _find_hat_target(node: Node3D) -> Node3D:
	if node == null or not is_instance_valid(node):
		return null
	var hat: Node3D = node.find_child("HatPivot", true, false) as Node3D
	if hat != null:
		return hat
	return node.find_child("HeadSocket", true, false) as Node3D


static func reset_hat_to_rest(node: Node3D) -> void:
	var hat: Node3D = _find_hat_target(node)
	if hat == null or not is_instance_valid(hat):
		return
	if hat.has_meta("hat_pop_tween"):
		var old_v: Variant = hat.get_meta("hat_pop_tween")
		if old_v is Tween and is_instance_valid(old_v):
			(old_v as Tween).kill()
		hat.remove_meta("hat_pop_tween")
	if hat.has_meta("rest_pos"):
		hat.position = hat.get_meta("rest_pos") as Vector3
	if hat.has_meta("rest_rot"):
		hat.rotation = hat.get_meta("rest_rot") as Vector3
	hat.set_meta("hat_popping", false)


static func pop_hat_and_bounce(node: Node3D) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.has_meta("scale_pop_tween"):
		var old_stw: Variant = node.get_meta("scale_pop_tween")
		if old_stw is Tween and is_instance_valid(old_stw):
			(old_stw as Tween).kill()
	if not node.has_meta("base_scale"):
		node.set_meta("base_scale", node.scale)
	var base_scale: Vector3 = node.get_meta("base_scale") as Vector3
	node.scale = base_scale
	var tw: Tween = node.create_tween()
	node.set_meta("scale_pop_tween", tw)
	tw.tween_property(node, "scale", Vector3(base_scale.x * 1.18, base_scale.y * 0.80, base_scale.z * 1.18), 0.08)
	tw.tween_property(node, "scale", Vector3(base_scale.x * 0.90, base_scale.y * 1.16, base_scale.z * 0.90), 0.10)
	tw.tween_property(node, "scale", base_scale, 0.12)

	var hat: Node3D = _find_hat_target(node)
	if hat != null and is_instance_valid(hat):
		if not hat.has_meta("rest_pos"):
			hat.set_meta("rest_pos", hat.position)
			hat.set_meta("rest_rot", hat.rotation)
		var rest_pos: Vector3 = hat.get_meta("rest_pos") as Vector3
		var rest_rot: Vector3 = hat.get_meta("rest_rot") as Vector3

		if hat.has_meta("hat_pop_tween"):
			var old_htw: Variant = hat.get_meta("hat_pop_tween")
			if old_htw is Tween and is_instance_valid(old_htw):
				(old_htw as Tween).kill()
		hat.position = rest_pos
		hat.rotation = rest_rot
		hat.set_meta("hat_popping", true)

		var htw: Tween = hat.create_tween()
		hat.set_meta("hat_pop_tween", htw)
		htw.tween_property(hat, "position:y", rest_pos.y + 0.42, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		htw.parallel().tween_property(hat, "rotation:z", rest_rot.z + randf_range(-0.24, 0.24), 0.16)
		htw.tween_property(hat, "position:y", rest_pos.y, 0.20).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		htw.tween_interval(0.32)
		htw.tween_property(hat, "position", rest_pos, 0.18).set_trans(Tween.TRANS_SINE)
		htw.parallel().tween_property(hat, "rotation", rest_rot, 0.18).set_trans(Tween.TRANS_SINE)
		htw.tween_callback(func() -> void:
			if is_instance_valid(hat):
				hat.position = rest_pos
				hat.rotation = rest_rot
				hat.set_meta("hat_popping", false)
		)

	var am: Node = node.get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_slide_whistle"):
		am.call("play_slide_whistle")


static func startle_chirp_nearby(root_node: Node, pigeon_pos: Vector3, radius: float = 8.5) -> int:
	if root_node == null:
		return 0
	var count: int = 0
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is ComicBubble3D:
			var bub: ComicBubble3D = cur as ComicBubble3D
			var owner_n: Node3D = bub.get_parent() as Node3D
			if owner_n != null and owner_n.global_position.distance_to(pigeon_pos) <= radius:
				bub.pop_line("WHO'S THERE?!", 2.0)
				pop_hat_and_bounce(owner_n)
				var stw: Tween = owner_n.create_tween()
				stw.tween_property(owner_n, "rotation:y", owner_n.rotation.y + PI, 0.22)
				count += 1
				if count >= 3:
					break
		for ch: Node in cur.get_children():
			stack.append(ch)
	return count
