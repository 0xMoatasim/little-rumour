# LITTLE RUMOUR — Save Format & Portability Spec (v3)

## 1. Envelope (`schema_version = 3`)
```json
{
  "schema_version": 3,
  "checksum": "sha256-of-canonical-payload",
  "payload": {
    "progression": {
      "selected_level": "sunlit_old_town",
      "levels": {
        "sunlit_old_town": {
          "unlocked": true,
          "completed": true,
          "best_score": 3690,
          "best_time_sec": 158.0,
          "crowns": 2,
          "badges": ["clean_feathers"],
          "collectibles": ["breadcrumb_1"],
          "twist_state": {"active_id": "alien", "seen": ["alien"]}
        }
      }
    },
    "settings": {}
  }
}
```

## 2. Persistence & Recovery
- **Canonical JSON (`SaveCodec`):** sorted keys recursively, UTF-8, SHA-256 over canonical `payload`.
- **Atomic Write (`SaveManager`):** `save.tmp` → flush/close → read-back verify → rotate `save.json` to `save.bak` → rename `save.tmp` to `save.json`.
- **Load Priority:** `save.json` → `save.bak` → Web `localStorage` (`little_rumour_save_v3`) → new profile.
- **Corrupt / Future Files:** Corrupt files are preserved as `save.corrupt.json`. Unknown future schema (`schema_version > 3`) is refused and never overwritten.
- **Web Private Mode:** Checks `OS.is_userfs_persistent()`; shows `"Private mode or blocked storage: export a save code."` when false.
- **Save Code (`LR1`):** `LR1.<base64(deflate(canonical_json))>.<first-8-hex-of-sha256>` with 256 KB decompression cap.
