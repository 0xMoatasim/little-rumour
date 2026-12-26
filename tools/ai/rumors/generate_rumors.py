#!/usr/bin/env python3
"""Build-time only rumor candidate generator for LITTLE RUMOUR.

Calls local Ollama (Qwen2.5-1.5B-Instruct) when available; otherwise generates
deterministic offline fixture candidates with review_status="pending".
NEVER import or invoke this script from game runtime.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any

OLLAMA_URL = "http://127.0.0.1:11434/api/generate"
DEFAULT_MODEL = "qwen2.5:1.5b-instruct"


def _prompt_for_seed(seed_text: str, target: str, archetype: str, tone: str) -> str:
    return (
        "You are writing one short, family-friendly comedy line for LITTLE RUMOUR, "
        "a deadpan slapstick game about a self-important spy pigeon.\n"
        f"Category: {target}. Speaker: {archetype}. Tone: {tone}.\n"
        "Style: bureaucratic case-file language, absurd specificity, no meme slang, "
        "no real people, no brand names, max 110 characters.\n"
        f"Seed example: {seed_text}\n"
        "Output ONLY the single line of dialogue, no quotes."
    )


def _call_ollama(model: str, prompt: str, timeout_s: float = 8.0) -> str | None:
    payload = json.dumps({
        "model": model,
        "prompt": prompt,
        "stream": False,
        "options": {"temperature": 0.7, "num_predict": 48},
    }).encode("utf-8")
    req = urllib.request.Request(
        OLLAMA_URL,
        data=payload,
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=timeout_s) as resp:
            data = json.loads(resp.read().decode("utf-8"))
            text = str(data.get("response", "")).strip().strip('"').strip("'")
            return text if text else None
    except (urllib.error.URLError, TimeoutError, ValueError, OSError):
        return None


def _offline_fixture_variant(seed_text: str, idx: int, target: str) -> str:
    prefixes = [
        "Per Memo 44-B:",
        "Field note:",
        "Confirmed:",
        "Wait—",
        "Check the ledger:",
        "Urgent addendum:",
    ]
    prefix = prefixes[idx % len(prefixes)]
    if idx == 0:
        return seed_text
    if target == "panic_shout":
        return f"{seed_text.upper()}"
    return f"{prefix} {seed_text}"


def generate_candidates(
    seeds_path: Path,
    out_jsonl: Path,
    model: str,
    offline_only: bool = False,
) -> list[dict[str, Any]]:
    raw = json.loads(seeds_path.read_text(encoding="utf-8"))
    candidates: list[dict[str, Any]] = []
    seen_norm: set[str] = set()

    for cat in raw.get("categories", []):
        target = str(cat["target"])
        archetypes = list(cat["speaker_archetypes"])
        tones = list(cat["tones"])
        hop_min = int(cat.get("hop_min", 0))
        hop_max = int(cat.get("hop_max", 6))
        seeds = list(cat["seeds"])

        for s_idx, seed_text in enumerate(seeds):
            archetype = archetypes[s_idx % len(archetypes)]
            tone = tones[s_idx % len(tones)]
            prompt = _prompt_for_seed(seed_text, target, archetype, tone)
            text = None if offline_only else _call_ollama(model, prompt)
            source = f"ollama:{model}" if text else "offline_fixture"
            if not text:
                text = _offline_fixture_variant(seed_text, s_idx, target)

            norm = " ".join(text.lower().split())
            if norm in seen_norm:
                continue
            seen_norm.add(norm)

            digest = hashlib.sha256(f"{target}:{archetype}:{text}".encode("utf-8")).hexdigest()[:10]
            candidates.append({
                "id": f"{target}_{digest}",
                "text": text,
                "speaker_archetype": archetype,
                "tone": tone,
                "target": target,
                "hop_min": hop_min,
                "hop_max": hop_max,
                "spoiler_level": 0 if hop_max <= 2 else 1,
                "weight": 1.0,
                "tags": [target, archetype, tone, source],
                "review_status": "pending",
            })

    out_jsonl.parent.mkdir(parents=True, exist_ok=True)
    with out_jsonl.open("w", encoding="utf-8") as f:
        for row in candidates:
            f.write(json.dumps(row, ensure_ascii=False) + "\n")
    return candidates


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate candidate rumor lines (build-time only).")
    parser.add_argument("--seeds", type=Path, default=Path(__file__).parent / "seeds" / "town_square_seeds.json")
    parser.add_argument("--out", type=Path, default=Path(__file__).parent / "candidates.jsonl")
    parser.add_argument("--model", type=str, default=DEFAULT_MODEL)
    parser.add_argument("--offline", action="store_true", help="Skip Ollama and emit deterministic offline fixtures.")
    args = parser.parse_args()

    rows = generate_candidates(args.seeds, args.out, args.model, offline_only=args.offline)
    print(f"[generate_rumors] Wrote {len(rows)} candidates to {args.out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
