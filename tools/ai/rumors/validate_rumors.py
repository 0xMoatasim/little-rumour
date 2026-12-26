#!/usr/bin/env python3
"""Schema & hygiene validator for LITTLE RUMOUR rumor banks."""

from __future__ import annotations

import argparse
import json
import re
from pathlib import Path
from typing import Any

REQUIRED_FIELDS = {
    "id": str,
    "text": str,
    "speaker_archetype": str,
    "tone": str,
    "target": str,
    "hop_min": int,
    "hop_max": int,
    "spoiler_level": int,
    "weight": (int, float),
    "tags": list,
    "review_status": str,
}

VALID_ARCHETYPES = {
    "any", "commuter", "baker", "florist", "tourist",
    "journalist", "grandma", "waiter", "officer", "mayor",
}
VALID_TARGETS = {
    "drop_reaction", "huddle_whisper", "panic_shout", "mayor_gossip", "officer_grumble",
}
VALID_REVIEW_STATUSES = {"approved", "pending", "rejected"}

# Blocklist for trademarks, unlicensed IP, real people, and meme-speak
FORBIDDEN_PATTERNS = [
    r"\b(disney|marvel|nintendo|pokemon|pikachu|mario|batman|superman|star wars|harry potter)\b",
    r"\b(coca-cola|pepsi|starbucks|mcdonald|google|apple|microsoft|amazon|tiktok|instagram)\b",
    r"\b(elon musk|taylor swift|trump|biden|obama|celebrity)\b",
    r"\b(skibidi|rizz|gyatt|sigma|sus|bruh|yeet|no cap|bussin)\b",
]
MAX_TEXT_LEN = 128


def normalize_text(text: str) -> str:
    return re.sub(r"\s+", " ", re.sub(r"[^\w\s]", "", text.lower())).strip()


def validate_entry(entry: dict[str, Any], strict_approved: bool = False) -> list[str]:
    errors: list[str] = []
    for key, expected_type in REQUIRED_FIELDS.items():
        if key not in entry:
            errors.append(f"Missing required field '{key}'")
            continue
        if not isinstance(entry[key], expected_type):
            errors.append(f"Field '{key}' has wrong type {type(entry[key]).__name__}")

    if errors:
        return errors

    text = str(entry["text"]).strip()
    if not text:
        errors.append("Empty text")
    if len(text) > MAX_TEXT_LEN:
        errors.append(f"Text exceeds max length {MAX_TEXT_LEN} ({len(text)})")

    if entry["speaker_archetype"] not in VALID_ARCHETYPES:
        errors.append(f"Invalid speaker_archetype: {entry['speaker_archetype']}")
    if entry["target"] not in VALID_TARGETS:
        errors.append(f"Invalid target: {entry['target']}")
    if entry["hop_min"] < 0 or entry["hop_max"] < entry["hop_min"]:
        errors.append("Invalid hop_min / hop_max range")
    if float(entry["weight"]) <= 0.0:
        errors.append("Weight must be > 0")
    if entry["review_status"] not in VALID_REVIEW_STATUSES:
        errors.append(f"Invalid review_status: {entry['review_status']}")
    if strict_approved and entry["review_status"] != "approved":
        errors.append(f"Unapproved review_status: {entry['review_status']}")

    lowered = text.lower()
    for pat in FORBIDDEN_PATTERNS:
        if re.search(pat, lowered):
            errors.append(f"Forbidden term matched pattern: {pat}")

    return errors


def validate_collection(
    entries: list[dict[str, Any]],
    strict_approved: bool = False,
) -> tuple[list[dict[str, Any]], list[str]]:
    valid: list[dict[str, Any]] = []
    errors: list[str] = []
    seen_ids: set[str] = set()
    seen_texts: set[str] = set()

    for idx, entry in enumerate(entries):
        e_errs = validate_entry(entry, strict_approved=strict_approved)
        eid = str(entry.get("id", f"row_{idx}"))
        if eid in seen_ids:
            e_errs.append(f"Duplicate id: {eid}")
        seen_ids.add(eid)

        norm = normalize_text(str(entry.get("text", "")))
        if norm in seen_texts:
            e_errs.append(f"Duplicate normalized text: '{norm}'")
        seen_texts.add(norm)

        if e_errs:
            errors.append(f"[{eid}] " + "; ".join(e_errs))
        else:
            valid.append(entry)
    return valid, errors


def load_entries(path: Path) -> list[dict[str, Any]]:
    raw_text = path.read_text(encoding="utf-8").strip()
    if not raw_text:
        return []
    if path.suffix.lower() == ".jsonl":
        return [json.loads(line) for line in raw_text.splitlines() if line.strip()]
    data = json.loads(raw_text)
    if isinstance(data, dict) and "entries" in data:
        return list(data["entries"])
    if isinstance(data, list):
        return list(data)
    raise ValueError(f"Unsupported JSON structure in {path}")


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate rumor bank JSON/JSONL.")
    parser.add_argument("input", type=Path, help="Path to JSON or JSONL rumor file")
    parser.add_argument("--strict-approved", action="store_true", help="Fail if any entry is not review_status=approved")
    args = parser.parse_args()

    entries = load_entries(args.input)
    valid, errs = validate_collection(entries, strict_approved=args.strict_approved)
    print(f"[validate_rumors] Checked {len(entries)} entries: {len(valid)} valid, {len(errs)} errors")
    for err in errs:
        print(f"  ERROR: {err}")
    return 1 if errs else 0


if __name__ == "__main__":
    raise SystemExit(main())
