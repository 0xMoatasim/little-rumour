class_name ComedySlapstick
extends RefCounted

# Expressive slapstick comedy juice across ALL 4 levels:
# - Hat-pop (0.45m upward + crooked landing) & squash-and-stretch bounce on rumor hits
# - C-Chirp startle (citizens leap, spin around, and pop "WHO'S THERE?!")
# - Slide whistle / boing / gasp SFX hooks


static func pop_hat_and_bounce(node: Node3D) -> void:
	if node == null or not is_instance_valid(node):
		return
	var base_scale: Vector3 = node.scale
	var tw: Tween = node.create_tween()
	tw.tween_property(node, "scale", Vector3(base_scale.x * 1.18, base_scale.y * 0.80, base_scale.z * 1.18), 0.08)
	tw.tween_property(node, "scale", Vector3(base_scale.x * 0.90, base_scale.y * 1.16, base_scale.z * 0.90), 0.10)
	tw.tween_property(node, "scale", base_scale, 0.12)

	var hat: Node3D = node.find_child("HatPivot", true, false) as Node3D
	if hat != null and not hat.has_meta("hat_popping"):
		hat.set_meta("hat_popping", true)
		var hy: float = hat.position.y
		var htw: Tween = hat.create_tween()
		htw.tween_property(hat, "position:y", hy + 0.45, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		htw.tween_property(hat, "position:y", hy, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		htw.parallel().tween_property(hat, "rotation:z", randf_range(-0.26, 0.26), 0.22)
		htw.tween_callback(func() -> void:
			if is_instance_valid(hat):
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
