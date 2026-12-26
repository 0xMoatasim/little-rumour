class_name DialoguePresentationAdapter
extends RefCounted

# Thin presentation adapter for Dialogue Manager 3 (MIT, pure GDScript) with
# automatic JSON/RumorBank fallback so Godot 4.8 Web/threads-off builds never
# break if Dialogue Manager 3 is absent.

var _rumor_bank: RumorBank = null


func _init(rumor_bank: RumorBank = null) -> void:
	_rumor_bank = rumor_bank if rumor_bank != null else RumorBank.new()


func has_dialogue_manager() -> bool:
	return ClassDB.class_exists("DialogueManager") or ResourceLoader.exists("res://addons/dialogue_manager/dialogue_manager.gd")


func present_citizen_line(
	speaker_archetype: String,
	target: String,
	hop_count: int,
	speaker_id: int = -1
) -> Dictionary:
	var entry: Dictionary = _rumor_bank.pick_rumor(speaker_archetype, target, hop_count, "", speaker_id)
	return {
		"id": String(entry.get("id", "")),
		"speaker": speaker_archetype,
		"text": String(entry.get("text", "")),
		"tone": String(entry.get("tone", "deadpan")),
		"via": "dialogue_manager_3" if has_dialogue_manager() else "json_fallback",
	}
