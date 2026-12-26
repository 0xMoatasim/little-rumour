# Build-Time Concept & Texture Generation (ComfyUI + SD 1.5)

**Guardrails:**
- Build-time ONLY. Never ship model weights or ComfyUI endpoints in the game.
- All generated images land in `../../art_source/generated/` (excluded from exports).
- No raw AI rasters in UI: all final UI icons must be clean hand-authored or traced SVGs in `little-rumour/assets/icons/`.
- Every shipped texture derived from generated concepts must be logged in `little-rumour/docs/ai/PROVENANCE.json` with `review_status: "approved"`.

## Usage
```bash
# Generate concept/texture into art_source/generated/ (falls back to offline placeholder if ComfyUI isn't running)
python comfy_client.py --prompt "stylized hand-painted cobblestone plaza tile, warm sunlit palette, roughness 0.86" --seed 42

# Post-process (crop, palette quantize, optional rembg & Real-ESRGAN)
python postprocess_art.py ../../art_source/generated/sample.png --colors 32 --max-size 512
```
