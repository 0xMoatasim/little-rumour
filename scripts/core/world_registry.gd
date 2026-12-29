class_name WorldRegistry
extends RefCounted

# Canonical ordered destination roster for DestinationsOverlay and THE PIGEON LEDGER.

static func get_all_worlds(cfg: ScoringConfig = null) -> Array[Dictionary]:
	var flyer_r: int = cfg.flyer_reader_pts if cfg != null else 120
	var news_b: int = cfg.newsstand_setpiece_pts if cfg != null else 200
	var bell_b: int = cfg.clock_bell_pts if cfg != null else 300
	var off_b: int = cfg.officer_hijack_pts if cfg != null else 350
	var off_c: int = cfg.officer_cone_hit_pts if cfg != null else 75
	var may_b: int = cfg.mayor_exposed_pts if cfg != null else 500
	var car_b: int = cfg.car_bonk_pts if cfg != null else 600
	var tour_b: int = cfg.tourist_viral_pts if cfg != null else 180
	var wed_b: int = cfg.wedding_photobomb_pts if cfg != null else 200

	return [
		{
			"order": 1,
			"id": "world_01_sunlit_town",
			"title": "Sunlit Old Town",
			"subtitle": "Cobblestone Square, Koi Pond, Market Street & Clock Tower Finale",
			"unlocked": true,
			"coming_soon": false,
			"max_stars": 3,
			"scene_path": "res://scenes/world/TestPlaza.tscn",
			"dossier": "Cobblestone square, Koi Pond, Market Street, Clock Tower, Town Hall Mayor Getaway Finale.",
			"bonuses": [
				{"title": "Newsstand Flyers", "val": "+%d / reader  •  +%d bonus" % [flyer_r, news_b], "note": "Unscheduled print circulation. Citizens read, gasp, and relocate."},
				{"title": "Clock Tower Bell", "val": "+%d" % bell_b, "note": "Civic bronze resonance. Encourages brisk square-wide curiosity."},
				{"title": "Officer Megaphone Hijack", "val": "+%d  •  +%d / hit" % [off_b, off_c], "note": "Approach from behind or above. Brass amplification is deeply persuasive."},
				{"title": "Mayor Exposed", "val": "+%d" % may_b, "note": "Reach sufficient town panic to rattle the podium schedule."},
				{"title": "Getaway Car Bonk", "val": "+%d" % car_b, "note": "Intercept the Mayor's fleeing town car for headline-grade closure."},
				{"title": "Tourist Photo Viral Bonus", "val": "+%d" % tour_b, "note": "Convince a camera-happy tourist; their flash summons curious onlookers."},
				{"title": "Wedding Photobomb", "val": "+%d" % wed_b, "note": "Swoop or chirp cleanly between the Fountain photo-op couple."},
			],
		},
		{
			"order": 2,
			"id": "world_02_skyline_airport",
			"title": "Skyline Airport",
			"subtitle": "Departure Hall, Luggage Carousel, Observation Deck & Sunlit Tarmac",
			"unlocked": true,
			"coming_soon": false,
			"max_stars": 3,
			"scene_path": "res://scenes/levels/SkylineAirport.tscn",
			"dossier": "Main Departure Hall, Security Plaza, Observation Deck, parked jet airliner, and Captain VIP target.",
			"bonuses": [
				{"title": "Split-Flap Departures Board", "val": "+320", "note": "Flip the side switch to rewrite every gate to DELAYED: PIGEON / GATE 999: MARS."},
				{"title": "Gate B PA Booth", "val": "+350  •  +75 / listener", "note": "Swoop onto the mic for a deadpan acoustic-cone broadcast inside Gate Plaza."},
				{"title": "Luggage Carousel Rogue Suitcase", "val": "+280  •  +110 / viewer", "note": "Dive onto the rotating belt to scatter spinning socks, neck pillows, and croissants."},
				{"title": "Captain Exposed", "val": "+500", "note": "Rattle the dignified aviation professional until panic fills the terminal."},
			],
		},
		{
			"order": 3,
			"id": "world_03_swiss_alps",
			"title": "Swiss Alpine Village",
			"subtitle": "Terraced Chalets, Cable-Car Gondolas, Echo Horns & Hot-Spring Spa",
			"unlocked": true,
			"coming_soon": false,
			"max_stars": 3,
			"scene_path": "res://scenes/levels/SwissAlpineVillage.tscn",
			"dossier": "Terraced chalets, moving cable-car gondolas, echo horns, giant cheese wheel ramp & steaming spa terrace.",
			"bonuses": [
				{"title": "Mountain Echo Horn", "val": "+340  •  +80 / listener", "note": "Swoop onto the alphorn overlook to echo rumors across visible terraces."},
				{"title": "Cable-Car Gondola Switch", "val": "+320", "note": "Release fluttering alpine flyers across the Lower Chalet Square."},
				{"title": "Giant Cheese-Wheel Stand", "val": "+300  •  +100 / viewer", "note": "Tip the wax-red wheel down the cobblestone ramp for village-wide gasps."},
				{"title": "Resort Mayor Exposed", "val": "+500", "note": "Rattle the feathered Tyrolean VIP until panic clears the slopes."},
			],
		},
		{
			"order": 4,
			"id": "world_04_harbor_night",
			"title": "Harbor Night Market",
			"subtitle": "Lantern Promenade, Cargo Quay, Tugboat Pier & Lantern Harbor Basin",
			"unlocked": true,
			"coming_soon": false,
			"max_stars": 3,
			"scene_path": "res://scenes/levels/HarborNightMarket.tscn",
			"dossier": "Glowing noodle stalls, rotating harbor crane, bobbing red tugboat, Grand Lantern Archway & Admiral Parrot.",
			"bonuses": [
				{"title": "Tugboat Foghorn", "val": "+360  •  +85 / listener", "note": "Swoop onto the brass wheelhouse horn for a deep dock-wide ripple cone."},
				{"title": "Rotating Harbor Crane", "val": "+340", "note": "Swing the cargo crate across its bounded arc to shower flyers below."},
				{"title": "Grand Paper-Lantern Archway", "val": "+320  •  +100 / viewer", "note": "Swoop through to cascade warm golden lantern waves & dragon-kite ribbons."},
				{"title": "Harbor Admiral Exposed", "val": "+500", "note": "Rattle the gold-braided bicorne VIP until panic ripples across the piers."},
			],
		},
		{
			"order": 5,
			"id": "world_05_sky_station",
			"title": "Grand Sky Station",
			"subtitle": "Departure Halls, Whistle Conductors & Runaway Suitcases",
			"unlocked": false,
			"coming_soon": true,
			"max_stars": 3,
			"scene_path": "",
			"dossier": "Departure halls, whistle conductors & runaway suitcases.",
			"bonuses_note": "Destination dossier sealed. Bonus entries pending.",
		},
	]


static func get_total_possible_stars() -> int:
	var total: int = 0
	for w: Dictionary in get_all_worlds():
		if not bool(w.get("coming_soon", false)):
			total += int(w.get("max_stars", 3))
	return maxi(3, total)


const LEGACY_TO_CANONICAL: Dictionary = {
	"world_01_sunlit_town": "sunlit_old_town",
	"world_02_skyline_airport": "skyline_airport",
	"world_03_swiss_alps": "swiss_alps",
	"world_04_harbor_night": "harbor_night",
	"world_05_sky_station": "sky_station",
}

const CANONICAL_TO_LEGACY: Dictionary = {
	"sunlit_old_town": "world_01_sunlit_town",
	"skyline_airport": "world_02_skyline_airport",
	"swiss_alps": "world_03_swiss_alps",
	"harbor_night": "world_04_harbor_night",
	"sky_station": "world_05_sky_station",
}


static func canonical_level_id(level_id: String) -> String:
	return String(LEGACY_TO_CANONICAL.get(level_id, level_id))


static func legacy_world_id(level_id: String) -> String:
	return String(CANONICAL_TO_LEGACY.get(level_id, level_id))


static func get_entries(load_scenes: bool = false) -> Array[LevelEntry]:
	var specs: Array[Dictionary] = [
		{
			"id": "sunlit_old_town",
			"order": 1,
			"display_name": "Sunlit Old Town",
			"scene_path": "res://scenes/world/TestPlaza.tscn",
			"coming_soon": false,
			"unlocked_by_default": true,
			"unlock_requires": "",
			"estimated_minutes": Vector2(2.0, 3.5),
		},
		{
			"id": "skyline_airport",
			"order": 2,
			"display_name": "Skyline Airport",
			"scene_path": "res://scenes/levels/SkylineAirport.tscn",
			"coming_soon": false,
			"unlocked_by_default": true,
			"unlock_requires": "sunlit_old_town",
			"estimated_minutes": Vector2(2.5, 4.0),
		},
		{
			"id": "swiss_alps",
			"order": 3,
			"display_name": "Swiss Alpine Village",
			"scene_path": "res://scenes/levels/SwissAlpineVillage.tscn",
			"coming_soon": false,
			"unlocked_by_default": true,
			"unlock_requires": "skyline_airport",
			"estimated_minutes": Vector2(3.0, 4.5),
		},
		{
			"id": "harbor_night",
			"order": 4,
			"display_name": "Harbor Night Market",
			"scene_path": "res://scenes/levels/HarborNightMarket.tscn",
			"coming_soon": false,
			"unlocked_by_default": true,
			"unlock_requires": "swiss_alps",
			"estimated_minutes": Vector2(3.0, 4.5),
		},
		{
			"id": "sky_station",
			"order": 5,
			"display_name": "Grand Sky Station",
			"scene_path": "",
			"coming_soon": true,
			"unlocked_by_default": false,
			"unlock_requires": "harbor_night",
			"estimated_minutes": Vector2(3.5, 5.0),
		},
	]
	var out: Array[LevelEntry] = []
	for sp: Dictionary in specs:
		var e := LevelEntry.new()
		e.id = String(sp["id"])
		e.order = int(sp["order"])
		e.display_name = String(sp["display_name"])
		e.coming_soon = bool(sp["coming_soon"])
		e.unlocked_by_default = bool(sp["unlocked_by_default"])
		e.unlock_requires = String(sp["unlock_requires"])
		e.estimated_minutes = sp["estimated_minutes"] as Vector2
		if not e.coming_soon:
			var ld := LevelData.new()
			ld.id = e.id
			ld.title = e.display_name
			e.level_data = ld
			e.scoring_profile = ScoringProfile.new()
			e.scoring_modifier = ScoringModifier.new()
			var sc_path: String = String(sp["scene_path"])
			e.scene_path = sc_path
			if load_scenes and not sc_path.is_empty() and ResourceLoader.exists(sc_path):
				e.scene = ResourceLoader.load(sc_path) as PackedScene
		out.append(e)
	return out


static func get_entry(level_id: String, load_scene: bool = false) -> LevelEntry:
	var cid: String = canonical_level_id(level_id)
	for e: LevelEntry in get_entries(false):
		if e.id == cid:
			if load_scene and e.scene == null and not e.scene_path.is_empty() and ResourceLoader.exists(e.scene_path):
				e.scene = ResourceLoader.load(e.scene_path) as PackedScene
			return e
	return null


static func get_scene_path(level_id: String) -> String:
	var e: LevelEntry = get_entry(level_id, false)
	if e != null and not e.coming_soon:
		return e.scene_path
	return ""


static func validate(entries_override: Array[LevelEntry] = []) -> Dictionary:
	var entries: Array[LevelEntry] = entries_override if not entries_override.is_empty() else get_entries()
	var errors: Array[String] = []
	var seen_ids: Dictionary = {}
	var sorted: Array[LevelEntry] = entries.duplicate()
	sorted.sort_custom(func(a: LevelEntry, b: LevelEntry) -> bool: return a.order < b.order)

	for idx: int in range(sorted.size()):
		var e: LevelEntry = sorted[idx]
		if e == null:
			errors.append("Null LevelEntry at index %d" % idx)
			continue
		if e.id.strip_edges().is_empty():
			errors.append("Empty LevelEntry id at index %d" % idx)
		elif seen_ids.has(e.id):
			errors.append("Duplicate LevelEntry id: %s" % e.id)
		seen_ids[e.id] = true

		var expected_order: int = idx + 1
		if e.order != expected_order:
			errors.append("Non-contiguous order on '%s': got %d, expected %d" % [e.id, e.order, expected_order])

		if idx == 0:
			if not e.unlock_requires.is_empty():
				errors.append("Level 1 '%s' must not require prior unlock ('%s')" % [e.id, e.unlock_requires])
		else:
			var prev: LevelEntry = sorted[idx - 1]
			if e.unlock_requires != prev.id:
				errors.append("Level '%s' unlock_requires='%s' does not match previous level '%s' (skip/broken chain)" % [e.id, e.unlock_requires, prev.id])

	return {
		"ok": errors.is_empty(),
		"errors": errors,
	}
