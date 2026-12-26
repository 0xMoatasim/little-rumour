#!/usr/bin/env python3
"""Build-time voice bark & caption baker for LITTLE RUMOUR.

Uses Kokoro-82M (Apache-2.0, ~326 MB fp32, CPU-friendly) + ffmpeg pitch/formant
variation + -16 LUFS normalization -> OGG Vorbis + captions.json.
If Kokoro or ffmpeg is unavailable, emits deterministic offline WAV/OGG fixtures
and marks review_status="TODO_bake" so the project remains 100% runnable offline.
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

DEFAULT_BARKS: list[dict[str, Any]] = [
    {"id": "pigeon_coo", "speaker": "pigeon", "text": "Coo. Memorandum delivered.", "pitch_semitones": 2.5, "rate": 1.05, "freq_hz": 520.0},
    {"id": "pigeon_victory", "speaker": "pigeon_victory", "text": "Case closed. Breadcrumbs secured.", "pitch_semitones": 3.0, "rate": 1.02, "freq_hz": 640.0},
    {"id": "citizen_drop", "speaker": "citizen_drop", "text": "Wait—who notarized this pigeon memo?!", "pitch_semitones": 1.0, "rate": 1.0, "freq_hz": 380.0},
    {"id": "citizen_huddle", "speaker": "citizen_huddle", "text": "Keep it quiet—check the Mayor's top hat!", "pitch_semitones": 0.5, "rate": 1.04, "freq_hz": 350.0},
    {"id": "citizen_slip", "speaker": "citizen_slip", "text": "Whoa—loose pamphlet!", "pitch_semitones": 1.8, "rate": 1.08, "freq_hz": 440.0},
    {"id": "citizen_rescue", "speaker": "citizen_rescue", "text": "Thank goodness! The koi were staring!", "pitch_semitones": 0.8, "rate": 1.0, "freq_hz": 390.0},
    {"id": "mayor_calm", "speaker": "mayor_calm", "text": "Everything is strictly terrestrial!", "pitch_semitones": -1.5, "rate": 0.96, "freq_hz": 220.0},
    {"id": "mayor_exposed", "speaker": "mayor_exposed", "text": "My orbital permit is purely ceremonial!", "pitch_semitones": -0.8, "rate": 1.05, "freq_hz": 260.0},
    {"id": "mayor_pond", "speaker": "mayor_pond", "text": "Routine buoyancy inspection! Nothing to see!", "pitch_semitones": -1.0, "rate": 1.02, "freq_hz": 240.0},
    {"id": "officer_hey", "speaker": "officer_hey", "text": "Halt! Unlicensed whispering in Zone B!", "pitch_semitones": -2.0, "rate": 1.0, "freq_hz": 210.0},
    {"id": "officer_oof", "speaker": "officer_oof", "text": "Oof! Filing a triple-carbon complaint!", "pitch_semitones": -2.5, "rate": 0.95, "freq_hz": 185.0},
]


def _write_tone_wav(out_wav: Path, freq_hz: float, duration_s: float = 0.45, sample_rate: int = 22050) -> None:
    out_wav.parent.mkdir(parents=True, exist_ok=True)
    n_samples = int(duration_s * sample_rate)
    with wave.open(str(out_wav), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        frames = bytearray()
        for i in range(n_samples):
            t = i / sample_rate
            env = math.sin(math.pi * min(1.0, i / max(1, n_samples - 1)))
            val = int(0.18 * env * math.sin(2.0 * math.pi * freq_hz * t) * 32767.0)
            frames.extend(struct.pack("<h", max(-32768, min(32767, val))))
        wf.writeframes(bytes(frames))


def _try_kokoro_tts(text: str, out_wav: Path) -> bool:
    try:
        from kokoro import KPipeline  # type: ignore
        import soundfile as sf  # type: ignore

        pipeline = KPipeline(lang_code="a")
        for _, _, audio in pipeline(text, voice="af_heart", speed=1.0):
            sf.write(str(out_wav), audio, 24000)
            return True
    except Exception:
        return False
    return False


def _postprocess_ffmpeg(in_wav: Path, out_ogg: Path, pitch_semitones: float, rate: float) -> bool:
    ffmpeg_bin = shutil.which("ffmpeg")
    if not ffmpeg_bin:
        return False
    pitch_factor = 2.0 ** (pitch_semitones / 12.0)
    tempo_comp = max(0.5, min(2.0, rate / pitch_factor))
    af = (
        f"asetrate=24000*{pitch_factor:.4f},"
        f"aresample=22050,"
        f"atempo={tempo_comp:.4f},"
        "loudnorm=I=-16:TP=-1.5:LRA=11"
    )
    cmd = [
        ffmpeg_bin, "-y", "-i", str(in_wav),
        "-af", af, "-c:a", "libvorbis", "-q:a", "4", str(out_ogg),
    ]
    res = subprocess.run(cmd, capture_output=True, text=True)
    return res.returncode == 0


def bake_all(out_dir: Path, fixtures_only: bool = False) -> dict[str, Any]:
    out_dir.mkdir(parents=True, exist_ok=True)
    tmp_dir = out_dir / "_tmp"
    tmp_dir.mkdir(parents=True, exist_ok=True)

    captions: dict[str, Any] = {"schema_version": 1, "target_lufs": -16.0, "entries": {}}
    for item in DEFAULT_BARKS:
        bid = str(item["id"])
        wav_path = tmp_dir / f"{bid}.wav"
        ogg_path = out_dir / f"{bid}.ogg"
        used_kokoro = False if fixtures_only else _try_kokoro_tts(str(item["text"]), wav_path)
        if not used_kokoro:
            _write_tone_wav(wav_path, float(item["freq_hz"]))

        encoded_ogg = False if fixtures_only else _postprocess_ffmpeg(
            wav_path, ogg_path, float(item["pitch_semitones"]), float(item["rate"])
        )
        final_file = f"{bid}.ogg" if encoded_ogg else f"{bid}.wav"
        if not encoded_ogg:
            shutil.copyfile(wav_path, out_dir / final_file)

        status = "pending" if used_kokoro else "TODO_bake"
        captions["entries"][str(item["speaker"])] = {
            "id": bid,
            "file": f"res://assets/audio/voices/{final_file}",
            "text": str(item["text"]),
            "model": "Kokoro-82M" if used_kokoro else "offline_tone_fixture",
            "license": "Apache-2.0" if used_kokoro else "CC0-1.0",
            "prompt_hash": hashlib.sha256(str(item["text"]).encode("utf-8")).hexdigest()[:12],
            "review_status": status,
        }

    shutil.rmtree(tmp_dir, ignore_errors=True)
    cap_path = out_dir / "captions.json"
    cap_path.write_text(json.dumps(captions, indent=2, ensure_ascii=False), encoding="utf-8")
    return captions


def main() -> int:
    parser = argparse.ArgumentParser(description="Bake Kokoro-82M voice barks + captions.json (build-time only).")
    parser.add_argument(
        "--out-dir",
        type=Path,
        default=Path(__file__).resolve().parents[3] / "assets" / "audio" / "voices",
    )
    parser.add_argument("--fixtures-only", action="store_true", help="Emit deterministic offline fixtures.")
    args = parser.parse_args()

    res = bake_all(args.out_dir, fixtures_only=args.fixtures_only)
    print(f"[bake_voice] Wrote {len(res['entries'])} voice entries and captions.json to {args.out_dir}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
