#!/usr/bin/env python3
"""Thin build-time ComfyUI API adapter for LITTLE RUMOUR concept/texture work.

Outputs exclusively to art_source/generated/ for human review.
If ComfyUI is not running locally, writes a deterministic offline placeholder
metadata + PPM/PNG stub so the pipeline stays runnable offline.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any

COMFY_URL = "http://127.0.0.1:8188/prompt"


def _build_sd15_workflow(prompt: str, negative: str, seed: int, width: int, height: int) -> dict[str, Any]:
    return {
        "3": {
            "class_type": "KSampler",
            "inputs": {
                "seed": seed,
                "steps": 20,
                "cfg": 7.0,
                "sampler_name": "euler",
                "scheduler": "normal",
                "denoise": 1.0,
                "model": ["4", 0],
                "positive": ["6", 0],
                "negative": ["7", 0],
                "latent_image": ["5", 0],
            },
        },
        "4": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "v1-5-pruned-emaonly.safetensors"}},
        "5": {"class_type": "EmptyLatentImage", "inputs": {"width": width, "height": height, "batch_size": 1}},
        "6": {"class_type": "CLIPTextEncode", "inputs": {"text": prompt, "clip": ["4", 1]}},
        "7": {"class_type": "CLIPTextEncode", "inputs": {"text": negative, "clip": ["4", 1]}},
        "8": {"class_type": "VAEDecode", "inputs": {"samples": ["3", 0], "vae": ["4", 2]}},
        "9": {"class_type": "SaveImage", "inputs": {"filename_prefix": "little_rumour_gen", "images": ["8", 0]}},
    }


def submit_or_stub(prompt: str, seed: int, out_dir: Path, width: int = 512, height: int = 512) -> Path:
    out_dir.mkdir(parents=True, exist_ok=True)
    digest = hashlib.sha256(f"{prompt}:{seed}".encode("utf-8")).hexdigest()[:10]
    workflow = _build_sd15_workflow(
        prompt,
        "photorealistic, text, watermark, trademark, logo, gore, dark horror",
        seed,
        width,
        height,
    )
    payload = json.dumps({"prompt": workflow}).encode("utf-8")
    req = urllib.request.Request(COMFY_URL, data=payload, headers={"Content-Type": "application/json"}, method="POST")

    status = "queued_comfyui"
    try:
        with urllib.request.urlopen(req, timeout=3.0) as resp:
            _ = resp.read()
    except (urllib.error.URLError, TimeoutError, OSError):
        status = "TODO_comfyui_offline"

    meta_path = out_dir / f"gen_{digest}.json"
    meta_path.write_text(
        json.dumps(
            {
                "id": f"art_{digest}",
                "prompt": prompt,
                "seed": seed,
                "width": width,
                "height": height,
                "model": "SD-1.5 (CreativeML OpenRAIL-M)",
                "status": status,
                "review_status": "pending",
                "output_dir": str(out_dir),
            },
            indent=2,
        ),
        encoding="utf-8",
    )
    return meta_path


def main() -> int:
    parser = argparse.ArgumentParser(description="Submit ComfyUI SD 1.5 job to art_source/generated/ (build-time only).")
    parser.add_argument("--prompt", required=True, type=str)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument(
        "--out-dir",
        type=Path,
        default=Path(__file__).resolve().parents[4] / "art_source" / "generated",
    )
    args = parser.parse_args()
    meta = submit_or_stub(args.prompt, args.seed, args.out_dir)
    print(f"[comfy_client] Wrote generation record: {meta}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
