# LITTLE RUMOUR — Release Go / No-Go Checklist

- [ ] `sanity_check.gd` passes (`0` failures)
- [ ] `unit_tests.gd` passes (`0` failures)
- [ ] `stress_check.gd` passes (`0` failures, stable orphan count across 5 resets, 5-min NPC soak <= 3 active huddles)
- [ ] `WorldRegistry.validate().ok == true`
- [ ] `SaveManager` atomic write, `.bak` fallback, future-schema preservation, and `LR1.` save code round-trip verified
- [ ] Web smoke (`web_smoke.mjs`) passes without `SharedArrayBuffer` / COOP / COEP headers
- [ ] Pond fish orbit factor <= `0.92` and height <= `water_y + 0.35`; zero standing slots inside pond + `0.45 m`
- [ ] `DirectionalLight3D` energy `0.85–0.90`, ambient `0.25–0.35`, light fog enabled, no SSAO/SSR/volumetrics
- [ ] `validate_glb.py` clean on all newly imported/cleaned assets
