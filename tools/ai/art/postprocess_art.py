#!/usr/bin/env python3
"""Post-process generated concept/texture rasters: crop, resize, palette quantize, optional rembg & Real-ESRGAN."""

from __future__ import annotations

import argparse
import shutil
import subprocess
from pathlib import Path


def postprocess_image(
    src: Path,
    dst: Path,
    max_size: int = 512,
    colors: int = 32,
    remove_bg: bool = False,
    upscale: bool = False,
) -> None:
    try:
        from PIL import Image  # type: ignore
    except ImportError as exc:
        raise RuntimeError("Pillow (PIL) is required for postprocess_art.py") from exc

    work_path = src
    if remove_bg:
        try:
            import rembg  # type: ignore
            tmp_bg = dst.with_suffix(".nobg.png")
            tmp_bg.write_bytes(rembg.remove(src.read_bytes()))
            work_path = tmp_bg
        except ImportError:
            pass

    if upscale and shutil.which("realesrgan-ncnn-vulkan"):
        tmp_up = dst.with_suffix(".up.png")
        res = subprocess.run(
            ["realesrgan-ncnn-vulkan", "-i", str(work_path), "-o", str(tmp_up), "-s", "2"],
            capture_output=True,
        )
        if res.returncode == 0 and tmp_up.exists():
            work_path = tmp_up

    img = Image.open(work_path).convert("RGBA")
    bbox = img.getbbox()
    if bbox:
        img = img.crop(bbox)
    img.thumbnail((max_size, max_size), Image.Resampling.LANCZOS)
    if colors > 0:
        alpha = img.getchannel("A")
        rgb = img.convert("RGB").quantize(colors=colors, method=Image.Quantize.MEDIANCUT).convert("RGBA")
        rgb.putalpha(alpha)
        img = rgb

    dst.parent.mkdir(parents=True, exist_ok=True)
    img.save(dst, format="PNG")


def main() -> int:
    parser = argparse.ArgumentParser(description="Post-process generated art for human review.")
    parser.add_argument("input", type=Path)
    parser.add_argument("--out", type=Path, default=None)
    parser.add_argument("--max-size", type=int, default=512)
    parser.add_argument("--colors", type=int, default=32)
    parser.add_argument("--remove-bg", action="store_true")
    parser.add_argument("--upscale", action="store_true")
    args = parser.parse_args()

    out_path = args.out or args.input.with_name(args.input.stem + "_clean.png")
    postprocess_image(args.input, out_path, args.max_size, args.colors, args.remove_bg, args.upscale)
    print(f"[postprocess_art] Saved {out_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
