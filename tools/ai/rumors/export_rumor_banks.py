#!/usr/bin/env python3
"""Export approved rumor entries into assets/data/rumor_banks/*.json."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
from typing import Any

from validate_rumors import load_entries, validate_collection


def export_banks(
    input_path: Path,
    out_dir: Path,
    bank_name: str = "town_square",
) -> tuple[int, int]:
    entries = load_entries(input_path)
    approved = [e for e in entries if e.get("review_status") == "approved"]
    valid, errs = validate_collection(approved, strict_approved=True)
    if errs:
        raise ValueError("Validation failed on approved entries:\n" + "\n".join(errs))

    out_dir.mkdir(parents=True, exist_ok=True)
    main_out = out_dir / f"{bank_name}.json"
    main_payload: dict[str, Any] = {
        "schema_version": 1,
        "world_id": bank_name,
        "approved_only": True,
        "entries": valid,
    }
    main_out.write_text(json.dumps(main_payload, indent=2, ensure_ascii=False), encoding="utf-8")

    # Deterministic authored fallback bank (always approved, minimal safe set)
    fallback_entries = [e for e in valid if int(e.get("hop_min", 0)) == 0][:10]
    if not fallback_entries:
        fallback_entries = valid[:10]
    fb_out = out_dir / "fallback.json"
    fb_payload: dict[str, Any] = {
        "schema_version": 1,
        "world_id": "fallback",
        "approved_only": True,
        "entries": fallback_entries,
    }
    fb_out.write_text(json.dumps(fb_payload, indent=2, ensure_ascii=False), encoding="utf-8")
    return len(valid), len(fallback_entries)


def main() -> int:
    parser = argparse.ArgumentParser(description="Export approved rumor banks to assets/data/rumor_banks/.")
    parser.add_argument("--input", type=Path, required=True, help="Reviewed JSON/JSONL source")
    parser.add_argument(
        "--out-dir",
        type=Path,
        default=Path(__file__).resolve().parents[3] / "assets" / "data" / "rumor_banks",
    )
    parser.add_argument("--bank", type=str, default="town_square")
    args = parser.parse_args()

    n_main, n_fb = export_banks(args.input, args.out_dir, args.bank)
    print(f"[export_rumor_banks] Exported {n_main} approved entries to {args.bank}.json and {n_fb} to fallback.json")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
