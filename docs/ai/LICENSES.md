# LITTLE RUMOUR — Third-Party & AI Tooling Licenses

All build-time AI tools and runtime addons are documented below. **Zero model weights or runtime AI network calls are shipped in the game binary or Web export.**

| Tool / Model / Addon | Role | Version | Source URL | License | Commercial Use |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Godot Engine** | Runtime Engine (GL Compatibility) | 4.8-stable | https://godotengine.org | MIT | Yes |
| **Dialogue Manager 3** *(optional adapter)* | Runtime Dialogue Presentation | 3.x | https://github.com/nathanhoad/dialogue_manager | MIT | Yes |
| **Beehave** *(optional behavior trees)* | Pure-GDScript NPC Behavior | 2.x | https://github.com/bitbrain/beehave | MIT | Yes |
| **Ollama + Qwen2.5-1.5B-Instruct** | Build-time Rumor Candidate Generation | 1.5B | https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct | Apache-2.0 | Yes |
| **Qwen2.5-Coder-1.5B** | Local Dev Test-Generation Only | 1.5B | https://huggingface.co/Qwen/Qwen2.5-Coder-1.5B | Apache-2.0 | Yes |
| **Kokoro-82M** | Build-time Cartoon Voice Barks | 82M (~326 MB) | https://huggingface.co/hexgrad/Kokoro-82M | Apache-2.0 | Yes |
| **whisper.cpp (tiny)** | Build-time Caption Alignment (optional) | tiny (~75 MB) | https://github.com/ggerganov/whisper.cpp | MIT | Yes |
| **Stable Audio 3.0 Small** *(or procedural fallback)* | Build-time Short SFX / Loops | Small (~1.1 GB) | https://huggingface.co/stabilityai | Stability AI Community License | Verify revenue threshold (<\$1M/yr free) |
| **ComfyUI + SD 1.5** | Build-time Concept & Texture Staging | 1.5 | https://github.com/comfyanonymous/ComfyUI | GPL-3.0 (tool) / CreativeML OpenRAIL-M (weights) | Yes (outputs) |
| **Real-ESRGAN / rembg** | Optional Build-time Art Postprocess | latest | https://github.com/xinntao/Real-ESRGAN | BSD-3-Clause / MIT | Yes |
| **Blender + Rigify** | 3D Modeling & Character Rigging | 5.3 | https://www.blender.org | GPL-2.0+ (tool; outputs owned) | Yes |
| **Playwright** | Dev-only Web Smoke Testing | latest | https://playwright.dev | Apache-2.0 | Yes (dev-only) |
| **GUT / gdUnit4 / gdtoolkit** | GDScript Testing & Linting | latest | https://github.com/bitwes/Gut | MIT | Yes (dev-only) |
