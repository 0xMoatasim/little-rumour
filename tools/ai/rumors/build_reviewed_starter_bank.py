#!/usr/bin/env python3
"""Builds and validates the human-reviewed starter rumor bank (20+ variants per category)."""

from __future__ import annotations

import hashlib
import json
from pathlib import Path

from export_rumor_banks import export_banks
from validate_rumors import validate_collection

CATEGORIES: dict[str, dict] = {
    "drop_reaction": {
        "hop_min": 0,
        "hop_max": 1,
        "tones": ["bureaucratic", "deadpan", "alarmed"],
        "archetypes": ["commuter", "baker", "florist", "tourist", "journalist", "grandma", "waiter"],
        "lines": [
            "According to this damp pamphlet, the Mayor's top hat has an orbital permit.",
            "This envelope is stamped 'EYES ONLY' in sourdough ink. Who authorized this?!",
            "Clause 4B says the Mayor blinks horizontally on alternate Tuesdays!",
            "My croissant receipt does NOT mention an extraterrestrial annex!",
            "Why is this municipal memo notarized with a pigeon footprint?!",
            "Section 9 states his umbrella doubles as a long-range saucer beacon!",
            "Wait—this leaflet lists the Mayor's blood type as 'Sparkling Comet'!",
            "Who filed Form 88-Z: 'Unexplained Hovering Behind the Town Hall'?!",
            "This flyer says the Mayor's pocket watch runs on moon-cheese!",
            "I only asked for the weather forecast, not an intergalactic audit!",
            "Exhibit A clearly shows the Mayor saluting a streetlamp at dawn!",
            "Why does this briefing warn citizens against 'suspiciously polite antennae'?!",
            "Page two claims the Mayor's briefcase hums in F-sharp!",
            "Is 'Certified Human Official' supposed to be spelled with three asterisks?!",
            "This dossier says the Mayor refuses to sit in chairs with fewer than six legs!",
            "Someone stamped 'CONFIDENTIAL: DO NOT FEED' across the Mayor's portrait!",
            "My morning paper didn't mention a UFO parking permit in Zone B!",
            "Why is there a diagram of the Mayor's hat labeled 'DOCKING BAY'?!",
            "Regulation 12-C forbids citizens from asking why his shadow glows green!",
            "This leaflet is signed 'Special Agent Coo.' Should I be concerned?!",
        ],
    },
    "huddle_whisper": {
        "hop_min": 1,
        "hop_max": 4,
        "tones": ["conspiratorial", "bureaucratic", "deadpan"],
        "archetypes": ["commuter", "baker", "florist", "tourist", "journalist", "grandma", "waiter"],
        "lines": [
            "Keep your voice down—the baker's cousin saw him filing taxes in binary.",
            "Form 12-P states his umbrella is actually a folding telemetry dish.",
            "Have you noticed he never orders decaf? Only 'high-octane unleaded'!",
            "A very authoritative pigeon just dropped a notarized memo on my shoulder.",
            "My neighbor heard the Mayor practicing human laughter in the stairwell.",
            "Apparently his top hat requires two AAA batteries and a clearance badge.",
            "Wait until you hear about the secret saucer bay under the fountain!",
            "Word on Market Street is he pays parking tickets in glowing pebbles.",
            "The florist says his roses lean away whenever the Mayor walks past.",
            "I heard he failed his basic gravity compliance inspection last Thursday!",
            "Sources confirm the Mayor's mustache is clipped on with magnetic clamps.",
            "They say he only eats soup with a protractor. Very suspicious.",
            "Check the ledger: three crates of 'cloud polish' were billed to City Hall!",
            "My uncle's barber's cat saw the Mayor's hat blink twice at noon.",
            "Confidentially, he refers to Tuesday as 'Earth Rotation Cycle 2.'",
            "A reliable courier bird confirmed the Mayor's shoes have hover-soles.",
            "Don't repeat this, but his birth certificate is printed on tin foil.",
            "The café waiter swears the Mayor tipped him in meteorite dust.",
            "Rumor is the Town Clock chimes extra loud to drown out his spacesuit!",
            "Every pigeon in the square has a higher security clearance than us!",
        ],
    },
    "panic_shout": {
        "hop_min": 2,
        "hop_max": 6,
        "tones": ["alarmed", "theatrical"],
        "archetypes": ["commuter", "baker", "florist", "tourist", "journalist", "grandma", "waiter"],
        "lines": [
            "CHECK HIS TOP HAT! THERE IS A BLINKING ANTENNA UNDER THE RIBBON!",
            "THE KOI FISH SIGNED A NON-DISCLOSURE AGREEMENT! WE ARE DOOMED!",
            "CANCEL THE RIBBON-CUTTING! HE IS PHONING MOTHERSHIP CITY HALL!",
            "EVEN THE FOUNTAIN PIGEONS HAVE CLEARANCE LEVEL FIVE!",
            "HIS UMBRELLA JUST UNFOLDED INTO A SATELLITE DISH!",
            "ALERT THE PRESS! THE MAYOR'S SHADOW HAS THREE EXTRA ANTENNAE!",
            "EVERYONE TO THE SQUARE! HE IS CHARGING HIS HAT AT THE LAMPPOST!",
            "DO NOT ACCEPT HIS COMPLIMENTARY MINTS! THEY ARE TELEMETRY BEACONS!",
            "THE TOWN HALL BASEMENT IS FULL OF HOVERING FILING CABINETS!",
            "SOMEONE CALL AN ACCOUNTANT! HIS TAXES ARE WRITTEN IN STAR-CHARTS!",
            "THE MAYOR JUST SNEEZED IN MORSE CODE! RUN FOR THE FOUNTAIN!",
            "HIDE THE CROISSANTS! HE IS SCANNING OUR BAKERY INVENTORY!",
            "I SAW HIS MONOCLE PROJECT A HOLOGRAM OF SATURN!",
            "THE PIGEON WAS RIGHT! THE MAYOR IS THREE ALIENS IN A FROCK COAT!",
            "EMERGENCY AUDIT! INSPECT THAT MAN'S RIBBON-CUTTING SCISSORS!",
            "THE MAYOR'S CAR DOESN'T EVEN HAVE A GAS TANK—IT RUNS ON GOSSIP!",
            "SOUND THE CLOCK TOWER BELL! THE EXTRATERRESTRIAL BRIEFING IS LIVE!",
            "NO MORE SILENCE! DEMAND TO SEE HIS EARTHLING PERMIT!",
            "HE TRIED TO BRIBE THE JOURNALIST WITH A GLOWING PAPERCLIP!",
            "THE MAYOR'S TOP HAT IS ABOUT TO ACHIEVE LOW EARTH ORBIT!",
        ],
    },
    "mayor_gossip": {
        "hop_min": 0,
        "hop_max": 6,
        "tones": ["pompous", "flustered", "deadpan"],
        "archetypes": ["mayor", "journalist", "grandma", "tourist"],
        "lines": [
            "My top hat is regulation civic felt! Stop inspecting the ventilation!",
            "I have a perfectly normal human number of elbows, thank you!",
            "This koi pond was scheduled for a routine buoyancy audit, nothing more!",
            "Who gave a street pigeon access to the municipal stationery?!",
            "That rhythmic beeping is merely my... very punctual pocket watch!",
            "Citizens! Please disregard any airborne pamphlets bearing beak-marks!",
            "My ribbon-cutting scissors are 100% terrestrial stainless steel!",
            "I am a lifelong resident of Earth—specifically the upper atmosphere!",
            "Stop staring at my hat! Every respectable mayor has a cooling fan inside!",
            "This is a smear campaign orchestrated by an overqualified bird!",
            "I demand to know which department approved 'Operation Alien Mayor'!",
            "My limousine is parked nearby for purely... ceremonial jogging!",
            "Do not listen to the croissants! Listen to your elected official!",
            "I have never once parked a saucer in a loading zone!",
            "My green tint is simply an artisanal kale smoothie!",
            "Security! Confiscate that pigeon's tiny briefcase immediately!",
            "I am NOT fleeing—I am conducting a high-speed municipal tour!",
            "Who leaked Form 99-X?! That was classified under Bird Law!",
            "My monocle is for reading fine print, not scanning orbital trajectories!",
            "Splashdown in the koi pond was an authorized aquatic inspection!",
        ],
    },
    "officer_grumble": {
        "hop_min": 0,
        "hop_max": 6,
        "tones": ["bureaucratic", "grumpy"],
        "archetypes": ["officer"],
        "lines": [
            "Move along! Unlicensed whispering in a public plaza is a Class-C nuisance!",
            "That pigeon is violating Airspace Ordinance 7 and basic civic dignity!",
            "I just ironed this uniform—do not drop classified stationery on my brim!",
            "Cease all unauthorized huddles immediately! Where is my whistle?!",
            "No loitering, no gossiping, and definitely no airborne espionage!",
            "Who taught a pigeon to fold corners with bureaucratic precision?!",
            "Put that pamphlet down! It has not been stamped by the Clerk's Office!",
            "Keep a sensible 1.5-meter civic distance during all rumors, please!",
            "I am confiscating every unverified whisper in Sector 4!",
            "Stop chirping in tactical formation! This is a peaceful square!",
            "Hey! That bird just swooped past my megaphone at Mach 0.2!",
            "No unauthorized photobombing near the Fountain! Show some decorum!",
            "If I trip over one more flyer, I am filing a triple-carbon report!",
            "Disperse! The Mayor's hat is strictly none of your municipal business!",
            "Halt! You are exceeding the posted speed limit for dramatic gasps!",
            "Why are twelve citizens huddled around a damp envelope?! Break it up!",
            "I swear that pigeon is wearing tiny spy sunglasses! Stay right there!",
            "Do NOT ring the Clock Tower bell without a noise permit!",
            "My brass whistle is calibrated for maximum civic disappointment!",
            "Report to the bench! Unapproved panic is prohibited before lunch!",
        ],
    },
}


def main() -> int:
    entries: list[dict] = []
    for target, cfg in CATEGORIES.items():
        archetypes = cfg["archetypes"]
        tones = cfg["tones"]
        hop_min = int(cfg["hop_min"])
        hop_max = int(cfg["hop_max"])
        for idx, text in enumerate(cfg["lines"]):
            arch = archetypes[idx % len(archetypes)]
            tone = tones[idx % len(tones)]
            digest = hashlib.sha256(f"{target}:{idx}:{text}".encode("utf-8")).hexdigest()[:10]
            entries.append({
                "id": f"{target}_{idx + 1:02d}_{digest}",
                "text": text,
                "speaker_archetype": arch,
                "tone": tone,
                "target": target,
                "hop_min": hop_min,
                "hop_max": hop_max,
                "spoiler_level": 0 if hop_max <= 2 else 1,
                "weight": 1.0,
                "tags": [target, arch, tone, "authored_reviewed"],
                "review_status": "approved",
            })

    valid, errs = validate_collection(entries, strict_approved=True)
    if errs:
        raise RuntimeError("Starter bank validation failed:\n" + "\n".join(errs))

    reviewed_path = Path(__file__).parent / "reviewed_town_square.json"
    reviewed_path.write_text(json.dumps({"entries": valid}, indent=2, ensure_ascii=False), encoding="utf-8")

    out_dir = Path(__file__).resolve().parents[3] / "assets" / "data" / "rumor_banks"
    n_main, n_fb = export_banks(reviewed_path, out_dir, "town_square")
    print(f"[build_reviewed_starter_bank] Validated {len(valid)} entries; exported {n_main} main + {n_fb} fallback.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
