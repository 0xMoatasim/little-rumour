class_name WardrobeManager
extends RefCounted

# 100% Unlocked Mix-and-Match Wardrobe Catalog across all 4 levels:
# Slots: "head", "eyes", "neck". Zero lock conditions!

const ITEMS: Array[Dictionary] = [
	{"id": "default", "label": "Default Scarf", "slot": "neck"},
	{"id": "golden_bowtie", "label": "Golden Bowtie", "slot": "neck"},
	{"id": "trench_collar", "label": "Detective Trench Collar", "slot": "neck"},
	{"id": "spy_shades", "label": "Mini Spy Sunglasses", "slot": "eyes"},
	{"id": "golden_monocle", "label": "Golden Monocle", "slot": "eyes"},
	{"id": "press_fedora", "label": "Press Fedora", "slot": "head"},
	{"id": "aviator_goggles", "label": "Aviator Goggles & Cap", "slot": "head"},
	{"id": "alpine_beanie", "label": "Alpine Knit Beanie", "slot": "head"},
	{"id": "harbor_cap", "label": "Harbor Captain Cap", "slot": "head"},
	{"id": "pearl_tiara", "label": "Pearl Market Tiara", "slot": "head"},
]

const WORLD_AUTO_OUTFITS: Dictionary = {
	"world_01": {"head": "press_fedora", "eyes": "", "neck": "default"},
	"world_02": {"head": "aviator_goggles", "eyes": "", "neck": "default"},
	"world_03": {"head": "alpine_beanie", "eyes": "", "neck": "default"},
	"world_04": {"head": "pearl_tiara", "eyes": "", "neck": "default"},
}


static func get_all_items() -> Array[Dictionary]:
	return ITEMS.duplicate()


static func get_all_item_ids() -> Array[String]:
	var ids: Array[String] = []
	for it: Dictionary in ITEMS:
		ids.append(str(it["id"]))
	return ids


static func is_unlocked(_item_id: String) -> bool:
	return true


static func get_item_slot(item_id: String) -> String:
	for it: Dictionary in ITEMS:
		if str(it["id"]) == item_id:
			return str(it["slot"])
	return ""


static func get_world_auto_slots(level_id: String) -> Dictionary:
	return (WORLD_AUTO_OUTFITS.get(level_id, WORLD_AUTO_OUTFITS["world_01"]) as Dictionary).duplicate()


static func get_equipped_slots(save_mgr: Node) -> Dictionary:
	if save_mgr != null and save_mgr.has_method("get_equipped_slots"):
		return (save_mgr.call("get_equipped_slots") as Dictionary).duplicate()
	return {"head": "", "eyes": "", "neck": "default"}


static func toggle_item(save_mgr: Node, item_id: String) -> Dictionary:
	var slots: Dictionary = get_equipped_slots(save_mgr)
	var slot_name: String = get_item_slot(item_id)
	if slot_name == "":
		return slots
	if str(slots.get(slot_name, "")) == item_id:
		slots[slot_name] = ""
	else:
		slots[slot_name] = item_id
	if save_mgr != null and save_mgr.has_method("set_equipped_slots"):
		save_mgr.call("set_equipped_slots", slots)
	return slots


static func clear_all(save_mgr: Node) -> Dictionary:
	var empty_slots: Dictionary = {"head": "", "eyes": "", "neck": ""}
	if save_mgr != null and save_mgr.has_method("set_equipped_slots"):
		save_mgr.call("set_equipped_slots", empty_slots)
	if save_mgr != null and save_mgr.has_method("set_equipped_cosmetic"):
		save_mgr.call("set_equipped_cosmetic", "none")
	return empty_slots
