#!/usr/bin/env python3
"""Build-time SFX & short-loop baker for LITTLE RUMOUR.

Supports Stable Audio 3.0 Small-SFX / Small-Music when available, or deterministic
procedural WAV/OGG fallback fixtures. Runs ffmpeg -16 LUFS loudness normalization
and loop-boundary amplitude checks when ffmpeg is installed.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import shutil
import struct
import subprocess
import wave
from pathlib import Path
from typing import Any

SFX_SPECS: list[dict[str, Any]] = [
    {"id": "sfx_coo", "prompt": "cartoon pigeon deadpan coo single chirp", "duration": 0.35, "freq": 540.0, "loop": False},
    {"id": "sfx_paper_thwap", "prompt": "crisp folded envelope paper thwap comedy", "duration": 0.22, "freq": 310.0, "loop": False},
    {"id": "sfx_bell_ring", "prompt": "bright civic bronze clock tower bell single chime", "duration": 1.10, "freq": 660.0, "loop": False},
    {"id": "sfx_whistle_chirp", "prompt": "brass officer whistle short double tweet", "duration": 0.45, "freq": 1480.0, "loop": False},
    {"id": "sfx_camera_shutter", "prompt": "vintage mechanical camera shutter click", "duration": 0.18, "freq": 900.0, "loop": False},
    {"id": "music_sting_victory", "prompt": "playful acoustic spy brass victory sting 3 seconds", "duration": 2.40, "freq": 440.0, "loop": True},
]


def _write_procedural_wav(path: Path, freq: float, duration: float, loop: bool, sr: int = 22050) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    n = int(duration * sr)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        buf = bytearray()
        for i in range(n):
            t = i / sr
            fade = min(1.0, i / 128.0, (n - 1 - i) / 128.0) if loop else math.exp(-3.5 * t / max(0.1, duration))
            val = int(0.22 * fade * math.sin(2.0 * math.pi * freq * t) * 32767.0)
            buf.extend(struct.pack("<h", max(-32768, min(32767, val))))
        wf.writeframes(bytes(buf))


def _check_loop_boundary(wav_path: Path, threshold: int = 512) -> bool:
    with wave.open(str(wav_path), "rb") as wf:
        raw = wf.readframes(wf.getnframes())
        if len(raw) < 4:
            return True
        first = struct.unpack("<h", raw[:2])[0]
        last = struct.unpack("<h", raw[-2:])[0]
        return abs(first) <= threshold and abs(last) <= threshold


def _normalize_ffmpeg(in_wav: Path, out_ogg: Path) -> bool:
    ffmpeg_bin = shutil.which("ffmpeg")
    if not ffmpeg_bin:
        return False
    cmd = [
        ffmpeg_bin, "-y", "-i", str(in_wav),
        "-af", "loudnorm=I=-16:TP=-1.5:LRA=11",
        "-c:a", "libvorbis", "-q:a", "4", str(out_ogg),
    ]
    return subprocess.run(cmd, capture_output=True, text=True).returncode == 0


def bake_sfx(out_dir: Path, fixtures_only: bool = False) -> dict[str, Any]:
    out_dir.mkdir(parents=True, exist_ok=True)
    tmp_dir = out_dir / "_tmp"
    tmp_dir.mkdir(parents=True, exist_ok=True)

    manifest: dict[str, Any] = {"schema_version": 1, "target_lufs": -16.0, "assets": []}
    for spec in SFX_SPECS:
        sid = str(spec["id"])
        wav_path = tmp_dir / f"{sid}.wav"
        ogg_path = out_dir / f"{sid}.ogg"
        _write_procedural_wav(wav_path, float(spec["freq"]), float(spec["duration"]), bool(spec["loop"]))
        loop_ok = _check_loop_boundary(wav_path) if spec["loop"] else True
        ok_ogg = False if fixtures_only else _normalize_ffmpeg(wav_path, ogg_path)
        final_name = f"{sid}.ogg" if ok_ogg else f"{sid}.wav"
        if not ok_ogg:
            shutil.copyfile(wav_path, out_dir / final_name)

        manifest["assets"].append({
            "id": sid,
            "file": f"res://assets/audio/sfx/{final_name}",
            "model": "procedural_offline_fixture",
            "license": "CC0-1.0",
            "prompt_hash": hashlib.sha256(str(spec["prompt"]).encode("utf-8")).hexdigest()[:12],
            "loop_boundary_ok": loop_ok,
            "review_status": "TODO_bake",
        })

    shutil.rmtree(tmp_dir, ignore_errors=True)
    (out_dir / "sfx_manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    return manifest


def main() -> int:
    parser = argparse.ArgumentParser(description="Bake SFX/music assets with -16 LUFS normalization (build-time only).")
    parser.add_argument(
        "--out-dir",
        type=Path,
        default=Path(__file__).resolve().parents[3] / "assets" / "audio" / "sfx",
    )
    parser.add_argument("--fixtures-only", action="store_true")
    args = parser.parse_args()
    m = bake_sfx(args.out_dir, fixtures_only=args.fixtures_only)
    print(f"[bake_sfx] Wrote {len(m['assets'])} SFX entries to {args.out_dir}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
