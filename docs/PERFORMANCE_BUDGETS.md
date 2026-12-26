# LITTLE RUMOUR — Performance & Web Export Budgets

**Target Hardware:** Windows Laptop (GeForce RTX 3050 Laptop GPU, 4 GB VRAM) + Web/HTML5 on itch.io (`thread_support=false`, `extensions_support=false`, GL Compatibility / OpenGL 3.3).

| Metric | Target Budget | Measurement / Notes |
| :--- | :--- | :--- |
| **Initial Web Download** | <= 25 MB (compressed) | Exclude `art_source/*, tools/*, docs/*, *.blend, *.py, *.bat` |
| **Total Web Download** | <= 45 MB | Baked OGGs (-16 LUFS, mono where possible) + compressed GLBs |
| **Desktop 1080p FPS (RTX 3050)** | 60 FPS locked | Acceptable >= 30 FPS fallback on integrated graphics |
| **Draw Calls** | <= 350 | Use MultiMesh for micro-foliage & shared `StandardMaterial3D` |
| **Visible Triangles** | <= 120,000 | Characters <= 12k tris, props <= 6k tris (`validate_glb.py`) |
| **Texture Memory** | <= 128 MB VRAM | Max 512–1024px stylized textures; crisp SVGs for UI |
| **Audio Memory** | <= 32 MB | Streamed OGG music; 10-slot voice pool, 12-slot SFX pool |
| **NPC Simulation Tick** | 10 Hz (`HuddleScheduler`) | Max 3 active huddles; 8 raycasts/frame budget (`VisionRadar3D`); far NPC LOD |
