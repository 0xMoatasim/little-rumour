# LITTLE RUMOUR — Art Direction & Asset Spec

## 1. Visual Identity & Color Palette
- **Tone:** Sunlit European plaza meets deadpan mid-century spy dossier.
- **Primary Navy Ink:** `#131D2D` (UI cards, outlines, typography framing)
- **Dossier Gold:** `#F5C542` (Primary CTAs, Crown Stars, envelopes, objective highlights)
- **Paper Cream:** `#F8F4E6` (Casebook pages, comic speech bubbles)
- **Alert Coral:** `#EF4444` / `#E15A46` (Officer sight/pursuit warnings, panic accents)
- **Rumor Cyan:** `#38BDF8` (Unaware citizen cluster markers, whisper arcs)

## 2. Materials, Roughness & Lighting
- **Roughness Target:** `0.85 – 0.88` on matte stone, plaster, fabric, and painted wood (`stylized_surface.gdshader` / `StandardMaterial3D`) to avoid plastic specular glare in GL Compatibility.
- **Lighting Ceiling:** `DirectionalLight3D.light_energy <= 0.90` (warm key, soft cool ambient fill) so highlights never blow out `Paper Cream` surfaces.
- **Toon Outlines:** `toon_outline.gdshader` inverse-hull outlines kept subtle (`1.2–2.0px` screen-space feel); no noisy micro-detail.

## 3. Manpu & 3D Comic Readability
- **Speech Bubbles & Manpu (`ComicBubble3D`):** High-contrast cream cards with dark navy ink border, bold uppercase deadpan text, and distance-compensated billboard scaling so bubbles remain legible from rooftop height without obscuring close-up huddles.
- **Silhouette Clarity:** Citizens use distinct color-coded silhouettes (`commuter`, `baker`, `florist`, `tourist`, `journalist`, `grandma`, `waiter`, `officer`, `mayor`).

## 4. UI Icon & AI Asset Rules
- **NO RAW AI UI ICONS:** All shipped HUD, Casebook, Compass, and Menu icons MUST be clean, crisp SVG vectors in `res://assets/icons/`.
- **Generated Art Staging:** Build-time ComfyUI/SD 1.5 concept/texture outputs go exclusively to `art_source/generated/` for human review and cleanup (`postprocess_art.py`). Nothing ships without `PROVENANCE.json` entry and `review_status: "approved"`.
- **Character Rigging:** Blender + Rigify only (`tools/blender/*.py`). Do NOT use Cascadeur Free for commercial outputs or Mixamo cloud dependencies.
