# Little Rumour

**One pigeon. Zero manners.**

You play a crown-wearing pigeon with a postal pouch full of wildly untrue gossip. Dive-bomb unsuspecting townsfolk, start panic chains across four crowded 3D worlds, dodge local security, and stick around to watch the VIP snap in public.

Built in Godot 4.8 (OpenGL 3.3 Compatibility) with low-poly models made in Blender 5.3.

## Four Playable Worlds (All Open)

1. **Sunlit Old Town**: Cobblestone square, town clock bell, lawn sprinklers, and a very embarrassed mayor in the koi pond.
2. **Skyline Airport**: Split-flap departures board, terminal sliding doors, baguette-obsessed travelers, and runway crosswinds.
3. **Swiss Alpine Village**: Cable-car gondolas, snowy chalet eaves, chimney thermals, a giant rolling cheese wheel, and a hot spring.
4. **Harbor Night Market**: Hanging paper lanterns, steaming dumpling carts, cargo crane drops, and an inflatable duck regatta.
5. **Grand Sky Station**: Coming soon.

## Controls

| Action | Keyboard + Mouse | Controller |
| :--- | :--- | :--- |
| Move | `WASD` or Arrows | Left Stick |
| Fly / Flap | `Space` | `A` |
| Dive Boost | `Shift` | `LT` |
| Hover | `Q` | `LB` |
| Drop Letter | `Left Click` or `E` | `X` or `RT` |
| Swoop Tease | `Right Click` or `F` | `B` |
| Chirp | `C` | `Y` |
| Camera / Aim | Free Cursor (`Esc` Pause) | Right Stick |

Out of envelopes? Follow the pigeon-only yellow markers or swing over any bright Mail Post and your pouch refills automatically. Equip hats, glasses, scarves, or coats in the Wardrobe anytime, and tap/click the pigeon three times if you ever want them off.

## Local Tests & Builds

```powershell
# Re-import project assets
C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . --import --quit

# Automated sanity & soak checks
C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tools/tests/sanity_check.gd
C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tools/tests/stress_check.gd

# Build itch.io Web & Windows release zips into dist/
.\tools\build_release.ps1
```

## Repo Layout

- `scenes/` and `scripts/`: Gameplay, UI, levels, and automated directors
- `assets/` and `shaders/`: Exported `.glb` models, UI icons, rumor banks, and toon shaders
- `resources/`: Lighting, materials, and world registry resources
- `art_source/` and `tools/`: Blender `.blend` generators, release packer, and test suite
