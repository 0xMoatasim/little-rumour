class_name LevelContract
extends RefCounted

# Validates LevelEntry definitions and instantiated level scenes.


static func validate_entry(entry: LevelEntry) -> Array[String]:
	var errors: Array[String] = []
	if entry == null:
		errors.append("LevelEntry is null")
		return errors
	if entry.id.strip_edges().is_empty():
		errors.append("LevelEntry.id is empty")
	if entry.order < 1:
		errors.append("LevelEntry '%s' has invalid order %d (< 1)" % [entry.id, entry.order])
	if entry.display_name.strip_edges().is_empty():
		errors.append("LevelEntry '%s' has empty display_name" % entry.id)
	if not entry.coming_soon:
		if entry.scene == null and (entry.scene_path.is_empty() or not ResourceLoader.exists(entry.scene_path)):
			errors.append("Playable LevelEntry '%s' missing scene" % entry.id)
		if entry.level_data == null:
			errors.append("Playable LevelEntry '%s' missing level_data" % entry.id)
		if entry.scoring_profile == null:
			errors.append("Playable LevelEntry '%s' missing scoring_profile" % entry.id)
	return errors


static func validate_scene(root: Node) -> Array[String]:
	var errors: Array[String] = []
	if root == null:
		errors.append("Scene root is null")
		return errors
	for req_name: String in [
		"GameManager",
		"PlayerPigeon",
		"HeroCameraRig",
		"CityPopulationDirector",
		"ObjectiveHUD",
		"VictoryOverlay",
	]:
		if root.get_node_or_null(req_name) == null:
			errors.append("Missing required scene node: " + req_name)
	return errors
